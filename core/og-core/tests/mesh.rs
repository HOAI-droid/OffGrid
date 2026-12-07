//! Mesh-Verhalten im Simulator.

use og_core::content::{Content, Phrase, Position};
use og_core::mesh::{Event, RxInfo};
use og_core::sim::{LinkParams, Sim};
use og_core::wire::{self, Header, Kind, Prio};

const H: u64 = 3_600_000;

fn lora() -> LinkParams {
    LinkParams::default()
}

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

#[test]
fn chain_delivers_and_acks_come_back() {
    let mut s = Sim::chain(5, 1, lora());
    let id = s.send(0, 4, &text("bin am treffpunkt am nordtor"));
    s.run(10_000);

    let got = s.messages(4);
    assert_eq!(got.len(), 1);
    let Event::Message { content, hops, from, msg_id } = got[0] else { unreachable!() };
    assert_eq!(content, &text("bin am treffpunkt am nordtor"));
    assert_eq!(*hops, 4);
    assert_eq!(*from, s.nodes[0].public());
    assert_eq!(*msg_id, id);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));

    // gelesen -> lesebestaetigung
    s.mark_read(4, id);
    s.run(10_000);
    assert!(s.events[0].contains(&Event::Read { msg_id: id }));
    // zwischenknoten haben ihre kopie nach der quittung geloescht
    assert!((1..4).all(|i| s.nodes[i].stored() == 0));
}

#[test]
fn learned_route_uses_fewer_transmissions() {
    // ecke zu ecke im 4x4-gitter: 6 hops
    let mut s = Sim::grid(4, 4, 2, lora());
    let start = s.tx_frames;
    s.send(0, 15, &text("erste nachricht"));
    s.run(15_000);
    let first = s.tx_frames - start;
    s.send(0, 15, &text("zweite nachricht"));
    s.run(15_000);
    let second = s.tx_frames - start - first;
    assert_eq!(s.messages(15).len(), 2);
    // gelernter weg: genau 6 hops hin + 6 quittungen zurueck
    assert_eq!(second, 12, "erste {first} rahmen, zweite {second}");
    assert!(first > second);
}

#[test]
fn flood_reaches_far_corner_without_storm() {
    // ecke zur mitte im 7x7-gitter: 6 hops
    let mut s = Sim::grid(7, 7, 3, lora());
    let before = s.tx_frames;
    s.send(0, 24, &Content::Status(vec![Phrase::new(1)]));
    s.run(20_000);
    assert_eq!(s.messages(24).len(), 1);
    // jeder knoten sendet hoechstens einmal (+ quittungen auf dem rueckweg)
    let used = s.tx_frames - before;
    assert!(used <= 49 + 12, "{used} rahmen");
}

#[test]
fn store_and_forward_via_carrier() {
    // 0 und 2 sehen sich nie; 1 traegt die nachricht von 0 zu 2
    let mut s = Sim::new(3, 4);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.send(0, 2, &text("bitte melde dich"));
    s.run(5_000);
    assert!(s.messages(2).is_empty());
    assert_eq!(s.nodes[1].stored(), 1);

    s.disconnect(0, 1);
    s.skip(3 * H); // 3 stunden spaeter trifft 1 auf 2
    s.connect(1, 2, lora());
    s.run(5_000);
    assert_eq!(s.messages(2).len(), 1);
}

#[test]
fn messages_expire_after_24h() {
    let mut s = Sim::new(3, 5);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.send(0, 2, &text("zu spaet"));
    s.run(5_000);
    s.disconnect(0, 1);
    s.skip(25 * H);
    assert_eq!(s.nodes[1].stored(), 0);
    s.connect(1, 2, lora());
    s.run(5_000);
    assert!(s.messages(2).is_empty());
}

#[test]
fn relays_cannot_read_and_strangers_are_ignored() {
    let mut s = Sim::chain(3, 6, lora());
    s.send(0, 2, &text("geheim"));
    s.run(5_000);
    assert!(s.messages(1).is_empty(), "relais darf nichts lesen");
    assert_eq!(s.messages(2).len(), 1);

    // fremder rahmen (z. B. meshtastic) wird verworfen
    let now = s.now;
    assert!(s.nodes[1].on_frame(0, &[0x2b, 0xff, 1, 2, 3, 4, 5, 6, 7, 8, 9], RxInfo::default(), now).is_err());
}

#[test]
fn trace_lists_every_hop() {
    let mut s = Sim::chain(4, 7, lora());
    let dst = s.nodes[3].node_id();
    let now = s.now;
    let id = s.nodes[0].send_trace(dst, now);
    s.run(10_000);
    let hops = s.events[0]
        .iter()
        .find_map(|e| match e {
            Event::Trace { msg_id, hops } if *msg_id == id => Some(hops.clone()),
            _ => None,
        })
        .expect("trace-antwort");
    let ids: Vec<_> = hops.iter().map(|h| h.node).collect();
    assert_eq!(ids, vec![s.nodes[1].node_id(), s.nodes[2].node_id(), s.nodes[3].node_id()]);
    assert_eq!(hops[0].rssi_neg, 90);
}

#[test]
fn sos_reaches_everyone_and_forgery_fails() {
    let mut s = Sim::grid(4, 4, 8, lora());
    let now = s.now;
    let pos = Position::from_degrees(50.1109, 8.6821, 9.0, 0);
    s.nodes[5].send_sos(pos, 2, now);
    s.run(15_000);
    for i in (0..16).filter(|&i| i != 5) {
        assert!(
            s.events[i].iter().any(|e| matches!(e, Event::Sos { sos, .. } if sos.code == 2 && sos.position == pos)),
            "knoten {i}"
        );
    }

    // gefaelschter notruf: position nachtraeglich veraendert
    let mut fake = og_core::wire::Sos::new(&og_core::identity::Identity::from_secret([9; 32]), [1, 2, 3, 4], pos, 2, 0);
    fake.position.lat_e7 += 1;
    let f = wire::frame(&Header::new(Kind::Sos, Prio::SOS, [1, 2, 3, 4], og_core::identity::NodeId::BROADCAST), &fake.encode());
    let now = s.now;
    assert!(s.nodes[0].on_frame(1, &f, RxInfo::default(), now).is_err());
}

#[test]
fn lossy_links_still_deliver_with_retry() {
    let mut s = Sim::new(4, 9);
    s.all_contacts();
    let bad = LinkParams { loss_permille: 300, ..lora() };
    // zwei parallele wege 0-1-3 und 0-2-3
    s.connect(0, 1, bad);
    s.connect(1, 3, bad);
    s.connect(0, 2, bad);
    s.connect(2, 3, bad);
    s.run(1_000);
    let mut delivered = 0;
    for k in 0..20 {
        let id = s.send(0, 3, &text(&format!("nachricht {k}")));
        s.run(60_000);
        if s.events[0].contains(&Event::Delivered { msg_id: id }) {
            delivered += 1;
        }
    }
    let received = s.messages(3).len();
    assert!(received >= 18, "nur {received}/20 angekommen");
    assert!(delivered >= 14, "nur {delivered}/20 quittiert");
}

#[test]
fn hop_limit_is_seven() {
    let mut s = Sim::chain(9, 11, lora());
    s.send(0, 7, &text("7 hops"));
    s.send(0, 8, &text("8 hops"));
    s.run(30_000);
    assert_eq!(s.messages(7).len(), 1);
    assert!(s.messages(8).is_empty());
}

#[test]
fn overhead_is_28_bytes() {
    let mut s = Sim::chain(2, 10, lora());
    let before = s.tx_bytes;
    s.send(0, 1, &Content::Status(vec![Phrase::new(1)]));
    // nur den ersten rahmen messen
    let frame_len = s.tx_bytes - before;
    assert_eq!(frame_len as usize, 28 + 2, "kopf 10 + hinweis 2 + tag 16 + typ 1 + code 1");
}

// ------------------------------------------------------------ grosse nachrichten

fn image(n: usize) -> Content {
    use og_core::content::Image;
    Content::Image(Image {
        width: 64,
        height: 32,
        levels: 16,
        color: false,
        dots: false,
        codec: 0,
        data: (0..n).map(|i| (i * 31 % 251) as u8).collect(),
    })
}

fn frames_of(s: &Sim) -> u64 {
    s.tx_frames
}

#[test]
fn big_message_is_split_and_reassembled() {
    let mut s = Sim::chain(4, 21, lora());
    let img = image(1500);
    let id = s.send(0, 3, &img);
    s.run(30_000);
    let got = s.messages(3);
    assert_eq!(got.len(), 1, "genau einmal zusammengesetzt");
    let Event::Message { content, msg_id, hops, .. } = got[0] else { unreachable!() };
    assert_eq!(content, &img);
    assert_eq!(*msg_id, id, "gleiche ID wie beim Senden");
    assert_eq!(*hops, 3);
    // zugestellt erst, wenn alle teile quittiert sind (genau ein ereignis)
    let delivered: Vec<_> = s.events[0].iter().filter(|e| matches!(e, Event::Delivered { .. })).collect();
    assert_eq!(delivered, vec![&Event::Delivered { msg_id: id }]);
    // weiterleiter haben nach den quittungen nichts mehr gespeichert
    assert!((1..3).all(|i| s.nodes[i].stored() == 0));
    // kein rahmen groesser als MAX_FRAME (eigener zaehler: bytes / rahmen)
    assert!(s.tx_bytes / frames_of(&s) <= wire::MAX_FRAME as u64);

    s.mark_read(3, id);
    s.run(10_000);
    assert!(s.events[0].contains(&Event::Read { msg_id: id }));
}

#[test]
fn big_message_survives_lossy_links() {
    let mut s = Sim::new(3, 22);
    s.all_contacts();
    let bad = LinkParams { loss_permille: 200, ..lora() };
    s.connect(0, 1, bad);
    s.connect(1, 2, bad);
    s.run(1_000);
    let id = s.send(0, 2, &image(2000));
    s.run(200_000);
    assert_eq!(s.messages(2).len(), 1);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));
}

#[test]
fn big_message_via_carrier() {
    let mut s = Sim::new(3, 23);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.send(0, 2, &image(900));
    s.run(10_000);
    assert!(s.nodes[1].stored() >= 5, "traeger hat alle teile");
    s.disconnect(0, 1);
    s.skip(2 * H);
    s.connect(1, 2, lora());
    s.run(20_000);
    assert_eq!(s.messages(2).len(), 1);
}

#[test]
fn relays_see_only_fragments() {
    // der weiterleiter bekommt keine nachricht, auch wenn alle teile durch ihn gehen
    let mut s = Sim::chain(3, 24, lora());
    s.send(0, 2, &image(1200));
    s.run(20_000);
    assert!(s.messages(1).is_empty());
    assert_eq!(s.messages(2).len(), 1);
}

#[test]
#[ignore]
fn big_message_loss_statistics() {
    let mut ok = 0;
    for seed in 100..140 {
        let mut s = Sim::new(3, seed);
        s.all_contacts();
        let bad = LinkParams { loss_permille: 200, ..lora() };
        s.connect(0, 1, bad);
        s.connect(1, 2, bad);
        s.run(1_000);
        s.send(0, 2, &image(2000));
        s.run(200_000);
        ok += s.messages(2).len();
    }
    println!("angekommen: {ok}/40");
}

// ------------------------------------------------------------ sicher und suche

fn safes_at(s: &Sim, node: usize) -> Vec<&og_core::wire::Safe> {
    s.events[node]
        .iter()
        .filter_map(|e| match e {
            Event::Safe { safe, .. } => Some(safe),
            _ => None,
        })
        .collect()
}

#[test]
fn safe_reaches_everyone_and_is_signed() {
    let mut s = Sim::grid(4, 4, 11, lora());
    s.send_safe(0, 2, 3, "maria lopez");
    s.run(20_000);
    for n in 1..16 {
        let got = safes_at(&s, n);
        assert_eq!(got.len(), 1, "knoten {n}");
        assert_eq!((got[0].name.as_str(), got[0].status, got[0].people), ("maria lopez", 2, 3));
        assert!(got[0].verify().is_ok());
    }
    // jedes handy kennt sie jetzt, ein zweites mal kommt kein ereignis
    assert_eq!(s.nodes[15].safes().len(), 1);
    // eine neuere meldung ersetzt die alte
    s.run(2_000);
    s.send_safe(0, 0, 3, "maria lopez");
    s.run(20_000);
    assert_eq!(safes_at(&s, 15).len(), 2);
    assert_eq!(s.nodes[15].safes()[0].status, 0);
    assert_eq!(s.nodes[15].safes().len(), 1);
}

#[test]
fn forged_safe_is_dropped() {
    use og_core::identity::Identity;
    use og_core::wire::Safe;
    let mut s = Sim::chain(2, 4, lora());
    let mallory = Identity::from_secret([9; 32]);
    let mut fake = Safe::new(&mallory, 0, 0, None, 1000, "maria");
    fake.name = "ben".into(); // name nachtraeglich geaendert
    let h = Header::new(Kind::Safe, Prio::MESSAGE, [1, 2, 3, 4], og_core::identity::NodeId::BROADCAST);
    let r = s.nodes[1].on_frame(0, &wire::frame(&h, &fake.encode()), RxInfo::default(), s.now);
    assert!(r.is_err());
    assert!(s.nodes[1].safes().is_empty());
}

#[test]
fn seek_finds_an_old_report_and_answers_stay_few() {
    // 0..5 in einer kette, aber zuerst nur 0-1-2 verbunden
    let mut s = Sim::chain(6, 21, lora());
    s.disconnect(2, 3);
    s.send_safe(0, 0, 1, "ben weber");
    s.run(20_000);
    assert_eq!(safes_at(&s, 2).len(), 1);
    assert!(safes_at(&s, 5).is_empty());
    // zwei tage spaeter: speicher abgelaufen, aber 0, 1, 2 kennen ben noch
    s.skip(48 * 3_600_000);
    s.connect(2, 3, lora());
    s.run(5_000);
    assert!(safes_at(&s, 5).is_empty(), "nichts mehr im speicher");
    let before = s.tx_frames;
    s.seek(5, "Weber");
    s.run(30_000);
    let got = safes_at(&s, 5);
    assert_eq!(got.len(), 1);
    assert_eq!(got[0].name, "ben weber");
    // drei handys kennen ben, aber nur wenige senden die meldung erneut
    let seeks = s.events[0].iter().filter(|e| matches!(e, Event::Seek { .. })).count();
    assert_eq!(seeks, 1, "die suche kommt bei ben an");
    let used = s.tx_frames - before;
    // suche: 6 handys; antwort: hoechstens zwei laufen durch das netz
    assert!(used <= 6 + 2 * 6, "{used} rahmen");
    // zu kurze suche
    assert!(s.nodes[5].send_seek("b", s.now).is_err());
}

#[test]
fn many_know_the_report_but_only_one_or_two_answer() {
    // 5x5-gitter, alle kennen anna; knoten 25 kommt spaeter an der ecke dazu
    let mut s = Sim::new(26, 31);
    for y in 0..5 {
        for x in 0..5 {
            let i = y * 5 + x;
            if x < 4 {
                s.connect(i, i + 1, lora());
            }
            if y < 4 {
                s.connect(i, i + 5, lora());
            }
        }
    }
    s.send_safe(12, 1, 0, "anna");
    s.run(30_000);
    s.skip(30 * 3_600_000);
    s.connect(24, 25, lora());
    s.run(5_000);
    s.seek(25, "anna");
    s.run(60_000);
    assert_eq!(safes_at(&s, 25).len(), 1, "gefunden");
    // wie oft wurde die meldung erneut ausgesendet? (verschiedene ids beim suchenden)
    let echoes: std::collections::BTreeSet<[u8; 4]> = s.events[24]
        .iter()
        .chain(s.events[25].iter())
        .filter_map(|e| match e {
            Event::Safe { msg_id, .. } => Some(*msg_id),
            _ => None,
        })
        .collect();
    let told = (0..25).filter(|&n| s.events[n].iter().any(|e| matches!(e, Event::Seek { .. }))).count();
    assert!(told >= 20, "die suche erreicht fast alle (sprunggrenze 7): {told}");
    assert!(echoes.len() <= 2, "{} antworten", echoes.len());
}
