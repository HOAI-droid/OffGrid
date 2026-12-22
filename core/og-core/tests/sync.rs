//! Abgleich beim Treffen (PROTOKOLL 3.4.2): Bereichsabgleich statt
//! Bloom-Filter, nur Fehlendes, das Wichtigste zuerst, alte Gegenstellen.

use og_core::content::Content;
use og_core::identity::NodeId;
use og_core::mesh::{Action, Config, RxInfo};
use og_core::sim::{LinkParams, Sim};
use og_core::wire::{self, Header, Kind, Prio, SyncMsg, SyncPart};

fn ble() -> LinkParams {
    LinkParams {
        rssi: -60,
        latency_ms: 20,
        ms_per_byte: 0.01,
        loss_permille: 0,
    }
}

fn text(s: String) -> Content {
    Content::Text(s)
}

fn rx() -> RxInfo {
    RxInfo {
        rssi: -60,
        snr_q: 20,
        transport: 0,
    }
}

/// Drei Handys, 0 und 1 verbunden, 2 nie erreichbar: alles an 2 bleibt liegen.
fn setup(shared: usize) -> Sim {
    let cfg = Config {
        relay_per_s: 100_000,
        relay_burst: 100_000,
        ..Config::default()
    };
    let mut s = Sim::with_config(3, 7, cfg);
    s.all_contacts();
    s.connect(0, 1, ble());
    for k in 0..shared {
        s.send(0, 2, &text(format!("gemeinsam {k}")));
    }
    s.run(1_000);
    s
}

fn sync_frame(msg: &SyncMsg) -> Vec<u8> {
    let mut h = Header::new(Kind::SyncReq, Prio::STATUS, [9, 9, 9, 9], NodeId::REVERSE);
    h.max_hops = 0;
    wire::frame(&h, &msg.encode())
}

fn sent(actions: Vec<Action>) -> Vec<Vec<u8>> {
    actions
        .into_iter()
        .filter_map(|a| match a {
            Action::Send { frame, .. } => Some(frame),
            _ => None,
        })
        .collect()
}

#[test]
fn meeting_again_sends_only_what_is_new() {
    let mut s = setup(1500);
    let now = s.now;
    assert_eq!(s.nodes[0].known_ids(now), s.nodes[1].known_ids(now));
    assert!(s.nodes[1].known_ids(now).len() >= 1500);

    s.disconnect(0, 1);
    for k in 0..30 {
        s.send(0, 2, &text(format!("neu von 0: {k}")));
        s.send(1, 2, &text(format!("neu von 1: {k}")));
    }
    s.run(100);
    let before = s.tx_bytes;
    s.connect(0, 1, ble());
    s.run(2_000);
    let cost = s.tx_bytes - before;

    let now = s.now;
    let a = s.nodes[0].known_ids(now);
    assert_eq!(a, s.nodes[1].known_ids(now), "beide wissen dasselbe");
    assert_eq!(a.len(), 1560);
    // 60 neue Nachrichten (je ~56 B, zusammen ~3,4 kB) plus Abgleich;
    // frueher gingen hier rund 1400 alte Nachrichten (~80 kB) noch einmal raus
    println!("abgleich: {cost} B");
    assert!(cost < 10_000, "{cost} B");

    // gleich wieder getroffen: nur die beiden Uebersichten
    s.disconnect(0, 1);
    let before = s.tx_bytes;
    s.connect(0, 1, ble());
    s.run(2_000);
    let again = s.tx_bytes - before;
    println!("erneut: {again} B");
    assert!(again < 450, "{again} B");
}

#[test]
fn many_differences_on_both_sides_leave_no_gaps() {
    let mut s = setup(800);
    s.disconnect(0, 1);
    for k in 0..400 {
        s.send(0, 2, &text(format!("a{k}")));
        s.send(1, 2, &text(format!("b{k}")));
    }
    s.run(100);
    s.connect(0, 1, ble());
    s.run(5_000);
    let now = s.now;
    let a = s.nodes[0].known_ids(now);
    assert_eq!(a.len(), 1600);
    assert_eq!(a, s.nodes[1].known_ids(now));
}

#[test]
fn most_important_goes_first() {
    let mut s = Sim::new(3, 3);
    s.all_contacts();
    // gross und kaum komprimierbar: Fragmente
    let mut x = 12345u32;
    let big: String = (0..600)
        .map(|_| {
            x = x.wrapping_mul(1_103_515_245).wrapping_add(12345);
            (b'!' + (x >> 16) as u8 % 90) as char
        })
        .collect();
    s.send(0, 2, &text(big));
    s.mark(0, 1, 50.1, 8.6);
    s.send(0, 2, &text("hallo".into()));
    s.send_safe(0, 0, 1, "anna");
    s.sos(0, 1);
    s.run(100);
    let now = s.now;
    // Gegenstelle hat nichts
    let empty = SyncMsg {
        lo: 0,
        open: None,
        parts: vec![SyncPart::Ids {
            hi: u32::MAX,
            ids: vec![],
        }],
    };
    let n = &mut s.nodes[0];
    n.take_actions();
    n.on_frame(5, &sync_frame(&empty), rx(), now).unwrap();
    let kinds: Vec<Kind> = sent(n.take_actions())
        .iter()
        .map(|f| Header::decode(f).unwrap().0.kind)
        .collect();
    assert_eq!(
        &kinds[..5],
        &[Kind::Sos, Kind::Safe, Kind::Data, Kind::Mark, Kind::Frag],
        "{kinds:?}"
    );
    assert!(kinds[4..].iter().all(|k| *k == Kind::Frag));
}

#[test]
fn old_neighbour_gets_and_gives_with_the_bloom_filter() {
    let mut s = Sim::new(3, 4);
    s.all_contacts();
    for k in 0..3 {
        s.send(0, 2, &text(format!("m{k}")));
    }
    s.run(100);
    let now = s.now;
    let mut h = Header::new(
        Kind::SyncOffer,
        Prio::BACKGROUND,
        [7, 7, 7, 7],
        NodeId::REVERSE,
    );
    h.max_hops = 0;
    let offer = wire::frame(&h, &[0u8; 64]);
    let n = &mut s.nodes[0];
    n.take_actions();
    n.on_frame(5, &offer, rx(), now).unwrap();
    let out = sent(n.take_actions());
    let kinds: Vec<Kind> = out
        .iter()
        .map(|f| Header::decode(f).unwrap().0.kind)
        .collect();
    assert_eq!(kinds.iter().filter(|k| **k == Kind::Data).count(), 3);
    assert_eq!(
        kinds.iter().filter(|k| **k == Kind::SyncOffer).count(),
        1,
        "eigener Filter"
    );
    // zweiter Filter: nichts doppelt, kein zweiter eigener Filter
    let mut h2 = h;
    h2.msg_id = [8, 8, 8, 8];
    n.on_frame(5, &wire::frame(&h2, &[0u8; 64]), rx(), now)
        .unwrap();
    assert!(sent(n.take_actions()).is_empty());
}

#[test]
fn sync_messages_fit_a_frame_and_round_trip() {
    let parts = vec![
        SyncPart::Skip { hi: 10 },
        SyncPart::Split {
            hi: 1 << 30,
            kids: vec![(300, 0xdead_beef); 16],
        },
        SyncPart::Ids {
            hi: u32::MAX,
            ids: (0..24).collect(),
        },
        SyncPart::Want {
            ids: (100..200).collect(),
        },
    ];
    let room = wire::MAX_FRAME - wire::HEADER_LEN;
    let msgs = SyncMsg::pack(0, None, parts, room);
    assert!(msgs.len() >= 3);
    let mut wants = 0;
    for m in &msgs {
        let b = m.encode();
        assert!(b.len() <= room, "{}", b.len());
        assert_eq!(&SyncMsg::decode(&b).unwrap(), m);
        for p in &m.parts {
            if let SyncPart::Want { ids } = p {
                wants += ids.len();
            }
        }
    }
    assert_eq!(wants, 100);
    // Folgenachricht beginnt hinter dem letzten Bereich
    assert_eq!(msgs.last().unwrap().lo, 0);
}

#[test]
fn broken_sync_messages_are_harmless() {
    let mut s = Sim::new(1, 5);
    let now = s.now;
    let bad = SyncMsg {
        lo: 100,
        open: None,
        parts: vec![
            SyncPart::Split {
                hi: 5,
                kids: vec![(1, 1)],
            },
            SyncPart::Ids {
                hi: 2,
                ids: vec![1, 2, 3],
            },
        ],
    };
    let n = &mut s.nodes[0];
    n.on_frame(5, &sync_frame(&bad), rx(), now).unwrap();
    let mut h = Header::new(Kind::SyncReq, Prio::STATUS, [1, 1, 1, 1], NodeId::REVERSE);
    h.max_hops = 0;
    assert!(n
        .on_frame(5, &wire::frame(&h, &[1, 0, 0, 0, 0, 0, 7]), rx(), now)
        .is_err());
    assert!(n.on_frame(5, &wire::frame(&h, &[2]), rx(), now).is_err());
}

/// Mit den echten Standardwerten der Sendebremse: beim Treffen darf nichts
/// verloren gehen, und es muss auch bei den schon verbundenen Nachbarn ankommen.
#[test]
fn brake_delays_carried_messages_but_loses_none() {
    let mut s = Sim::new(4, 7);
    s.all_contacts();
    s.connect(1, 2, ble());
    for k in 0..1000 {
        s.send(0, 3, &text(format!("getragen {k}")));
    }
    s.run(100);
    s.connect(0, 1, ble());
    s.run(5_000);
    assert_eq!(s.nodes[1].stored(), 1000, "gleich alles gespeichert");
    assert!(s.nodes[2].stored() < 1000, "weitergegeben wird gebremst");
    s.disconnect(0, 1);
    s.run(60_000);
    assert_eq!(s.nodes[2].stored(), 1000, "und kommt trotzdem an");
    // der Empfaenger taucht erst beim letzten auf
    s.connect(2, 3, ble());
    s.run(5_000);
    assert_eq!(s.messages(3).len(), 1000);
}

#[test]
fn braked_frames_never_push_out_others() {
    let cfg = Config {
        store_bytes: 60_000,
        ..Config::default()
    };
    let mut s = Sim::with_config(3, 7, cfg);
    s.all_contacts();
    for k in 0..50 {
        s.send(0, 2, &text(format!("eigene {k}")));
    }
    let now = s.now;
    let mine = s.nodes[0].known_ids(now);
    s.nodes[0].link_up(77, now);
    // ein Nachbar schuettet 5000 fremde Nachrichten aus
    for i in 0..5000u32 {
        let h = Header::new(
            Kind::Data,
            Prio::MESSAGE,
            (i + 1).to_be_bytes(),
            NodeId([1, 2, 3]),
        );
        let _ = s.nodes[0].on_frame(77, &wire::frame(&h, &[7; 150]), rx(), now);
    }
    // der Speicher ist voll, dann kommen noch eigene dazu: es weicht die Flut
    for k in 50..80 {
        s.send(0, 2, &text(format!("eigene {k}")));
    }
    let mine: Vec<_> = {
        let all = s.nodes[0].known_ids(now);
        let own = |id: &u32| mine.contains(id) || *id > 5000;
        all.into_iter().filter(own).collect()
    };
    assert_eq!(mine.len(), 80);
    // alle eigenen Nachrichten sind noch da: sie gehen an einen neuen Nachbarn
    s.nodes[0].take_actions();
    s.nodes[0].link_up(78, now);
    s.nodes[0].take_actions();
    let want = SyncMsg {
        lo: 0,
        open: None,
        parts: vec![SyncPart::Want { ids: mine.clone() }],
    };
    s.nodes[0]
        .on_frame(78, &sync_frame(&want), rx(), now)
        .unwrap();
    assert_eq!(sent(s.nodes[0].take_actions()).len(), mine.len());
}
