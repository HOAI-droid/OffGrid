//! Quittungen kann nur der Empfaenger bilden (PROTOKOLL.md 3.6).

use og_core::content::{Content, Image, Position};
use og_core::crypto;
use og_core::identity::NodeId;
use og_core::mesh::{Action, Event, RxInfo};
use og_core::sim::{LinkParams, Sim};
use og_core::wire::{self, Header, Kind, Prio};

fn lora() -> LinkParams {
    LinkParams::default()
}

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

fn ack(id: [u8; 4], list: &[wire::Ack]) -> Vec<u8> {
    let h = Header::new(Kind::Ack, Prio::STATUS, id, NodeId::REVERSE);
    wire::frame(&h, &wire::encode_acks(list))
}

/// Rahmen, die ein Knoten gerade senden will.
fn frames(s: &mut Sim, i: usize) -> Vec<Vec<u8>> {
    let a = s.nodes[i].take_actions();
    a.into_iter()
        .map(|a| match a {
            Action::Send { frame, .. } | Action::Broadcast { frame, .. } => frame,
        })
        .collect()
}

fn done(s: &Sim, i: usize) -> bool {
    s.events[i]
        .iter()
        .any(|e| matches!(e, Event::Delivered { .. } | Event::Read { .. }))
}

#[test]
fn invented_acks_delete_nothing_and_fake_no_ticks() {
    // 0 -- 1 -- (2 ausser Reichweite); ein Fremder an 0 und 1 probiert alles
    let mut s = Sim::new(3, 7);
    s.all_contacts();
    s.connect(0, 1, lora());
    let ids: Vec<_> = (0..20)
        .map(|k| s.send(0, 2, &text(&format!("nachricht {k}"))))
        .collect();
    s.run(10_000);
    assert_eq!((s.nodes[0].stored(), s.nodes[1].stored()), (20, 20));
    // jeder Bezug mit erfundenem Nachweis, dazu das Schloss selbst als Nachweis
    let all: Vec<wire::Ack> = (0..=u16::MAX)
        .map(|r| (r, [r as u8; 8]))
        .chain(ids.iter().map(|id| (wire::ack_ref(*id), [0; 8])))
        .collect();
    let now = s.now;
    for (k, part) in all.chunks(wire::ACKS_MAX).enumerate() {
        let f = ack((0xf000_0000 | k as u32).to_be_bytes(), part);
        for i in [0, 1] {
            let _ = s.nodes[i].on_frame(99, &f, RxInfo::default(), now);
        }
    }
    s.pump(0);
    s.pump(1);
    assert_eq!((s.nodes[0].stored(), s.nodes[1].stored()), (20, 20));
    assert!(!done(&s, 0));
    // der echte Empfaenger quittiert weiterhin
    s.connect(1, 2, lora());
    s.run(60_000);
    assert_eq!(s.messages(2).len(), 20);
    assert!(ids
        .iter()
        .all(|id| s.events[0].contains(&Event::Delivered { msg_id: *id })));
    assert_eq!((s.nodes[0].stored(), s.nodes[1].stored()), (0, 0));
}

#[test]
fn delivered_cannot_be_turned_into_read() {
    // der Weiterleiter 1 kennt den Nachweis "angekommen", mehr nicht
    let mut s = Sim::new(2, 8);
    s.all_contacts();
    let to = s.nodes[1].public();
    let id = s.nodes[0].send(&to, &text("hallo"), s.now).unwrap();
    let f = frames(&mut s, 0).remove(0);
    let now = s.now;
    s.nodes[1].link_up(5, now);
    s.nodes[1].on_frame(5, &f, RxInfo::default(), now).unwrap();
    s.nodes[1].tick(now + 1_000);
    let a = frames(&mut s, 1)
        .into_iter()
        .find(|f| Header::decode(f).unwrap().0.kind == Kind::Ack)
        .unwrap();
    let got = wire::decode_acks(&a[wire::HEADER_LEN..]).unwrap()[0].1;
    let lock: [u8; 8] = f[wire::HEADER_LEN..][..8].try_into().unwrap();
    assert_eq!(
        wire::check_ack(id, lock, got),
        Some(wire::AckState::Delivered)
    );
    for fake in [crypto::step(id, got), lock, [0; 8]] {
        assert_ne!(wire::check_ack(id, lock, fake), Some(wire::AckState::Read));
    }
}

#[test]
fn changed_frame_is_neither_shown_nor_acked() {
    let mut s = Sim::new(2, 9);
    s.all_contacts();
    let to = s.nodes[1].public();
    let big = Content::Image(Image {
        width: 64,
        height: 24,
        levels: 16,
        color: false,
        dots: false,
        codec: 0,
        data: (0..768u32).map(|i| (i * 7) as u8).collect(),
    });
    let now = s.now;
    s.nodes[0].send(&to, &text("treffen um 8"), now).unwrap();
    s.nodes[0].send(&to, &big, now).unwrap();
    let all = frames(&mut s, 0);
    assert!(all.len() > 3, "dazu Stuecke");
    s.nodes[1].link_up(5, now);
    for f in &all {
        let mut bad = f.clone();
        *bad.last_mut().unwrap() ^= 1;
        let _ = s.nodes[1].on_frame(5, &bad, RxInfo::default(), now);
    }
    s.nodes[1].tick(now + 1_000);
    assert!(frames(&mut s, 1)
        .iter()
        .all(|f| Header::decode(f).unwrap().0.kind != Kind::Ack));
    assert!(s.nodes[1]
        .take_events()
        .iter()
        .all(|e| !matches!(e, Event::Message { .. })));
}

#[test]
fn long_answer_to_an_sos_opens_even_if_the_first_piece_comes_last() {
    let mut s = Sim::new(2, 10);
    let now = s.now;
    s.nodes[1].send_sos(Position::from_degrees(50.0, 8.0, 10.0, 0), 1, None, now);
    let sos = frames(&mut s, 1).remove(0);
    s.nodes[0]
        .on_frame(5, &sos, RxInfo::default(), now)
        .unwrap();
    let _ = frames(&mut s, 0);
    let to = s.nodes[1].public();
    s.nodes[0].sos_contact(to);
    // Ziffern lassen sich schlecht packen: mehrere Stuecke
    let long = text(
        &(0..220u32)
            .map(|i| format!("{} ", i.wrapping_mul(2654435761) >> 12))
            .collect::<String>(),
    );
    let id = s.nodes[0].send(&to, &long, now).unwrap();
    let mut parts = frames(&mut s, 0);
    assert!(parts.len() >= 3);
    parts.reverse();
    s.nodes[1].link_up(5, now);
    for f in &parts {
        s.nodes[1].on_frame(5, f, RxInfo::default(), now).unwrap();
    }
    let ev = s.nodes[1].take_events();
    assert!(ev.iter().any(
        |e| matches!(e, Event::Message { content, msg_id, .. } if *content == long && *msg_id == id)
    ));
    // und jedes Stueck ist quittiert
    s.nodes[1].tick(now + 1_000);
    let n: usize = frames(&mut s, 1)
        .iter()
        .filter(|f| Header::decode(f).unwrap().0.kind == Kind::Ack)
        .map(|f| wire::decode_acks(&f[wire::HEADER_LEN..]).unwrap().len())
        .sum();
    assert_eq!(n, parts.len());
}

#[test]
fn votes_need_a_signature_and_contacts_are_counted_apart() {
    let mut s = Sim::chain(4, 11, lora());
    let m = s.mark(0, 0, 50.0, 8.0);
    s.run(8_000);
    s.vote(2, m, true);
    s.vote(3, m, true);
    s.run(8_000);
    // 100 Stimmen mit erfundenen Unterschriften: zaehlen nicht, wandern nicht weiter
    let now = s.now;
    for k in 0..100u8 {
        let mut v = wire::Vote::sign(s.nodes[3].identity(), m, false, (now / 1000) as u32 + 1);
        v.voter.0[0] ^= k + 1;
        let h = Header::new(
            Kind::Vote,
            Prio::BACKGROUND,
            [0xee, 0, 0, k],
            NodeId::BROADCAST,
        );
        let f = wire::frame(&h, &v.encode());
        assert!(s.nodes[1].on_frame(0, &f, RxInfo::default(), now).is_err());
    }
    s.run(5_000);
    let c = s.nodes[2].public();
    assert_eq!(s.nodes.len(), 4);
    for (i, n) in s.nodes.iter().enumerate() {
        let info = &n.marks(now)[0];
        assert_eq!((info.yes, info.no), (3, 0), "knoten {i}");
    }
    // in der Kette kennt jeder jeden; ohne 2 bleibt fuer 0 nur die Stimme von 3
    assert_eq!(s.nodes[0].marks(now)[0].yes_known, 2);
    s.nodes[0].remove_contact(&c);
    assert_eq!(s.nodes[0].marks(now)[0].yes_known, 1);
}

#[test]
fn net_tags_match_between_the_two_and_nobody_else() {
    let mut s = Sim::new(3, 12);
    let k: Vec<_> = s.nodes.iter().map(|n| n.public()).collect();
    s.nodes[0].add_contact(k[1]);
    s.nodes[1].add_contact(k[0]);
    s.nodes[2].add_contact(k[1]);
    let now = s.now;
    let t = s.nodes[0].net_tag(k[1].node_id(), now).unwrap();
    assert!(s.nodes[1].net_inbox(now).contains(&t));
    assert!(
        s.nodes[1].net_inbox(now + 86_400_000).contains(&t),
        "auch morgen noch"
    );
    assert!(!s.nodes[1].net_inbox(now + 2 * 86_400_000).contains(&t));
    // ein anderer schreibt unter einer anderen Marke
    assert_ne!(s.nodes[2].net_tag(k[1].node_id(), now), Some(t));
    // die Antwort kommt dort an, wo ich ohnehin lausche
    let r = s.nodes[0].net_reply(&t, now).unwrap();
    assert!(s.nodes[0].net_inbox(now).contains(&r));
    assert_eq!(s.nodes[1].net_tag(k[0].node_id(), now), Some(r));
    // kein Kontakt: keine Marke
    assert!(s.nodes[0].net_tag(k[2].node_id(), now).is_none());
    // Notruf: solange er laeuft, lausche ich auf der offenen Marke
    let before = s.nodes[1].net_inbox(now).len();
    s.nodes[1].send_sos(Position::from_degrees(50.0, 8.0, 10.0, 0), 1, None, now);
    s.nodes[0].remove_contact(&k[1]);
    s.nodes[0].sos_contact(k[1]);
    let open = s.nodes[0].net_tag(k[1].node_id(), now).unwrap();
    assert_eq!(open, crypto::open_tag(&k[1], (now / 86_400_000) as u32));
    let inbox = s.nodes[1].net_inbox(now);
    assert!(inbox.len() > before && inbox.contains(&open));
}

#[test]
fn a_neighbour_with_an_older_version_gets_only_what_it_understands() {
    let mut s = Sim::new(2, 13);
    s.all_contacts();
    let (now, to) = (s.now, s.nodes[1].public());
    s.nodes[0].link_up_old(7, now);
    let _ = frames(&mut s, 0);
    s.nodes[0].send(&to, &text("hallo"), now).unwrap();
    s.nodes[0].send_sos(Position::from_degrees(50.0, 8.0, 10.0, 0), 1, None, now);
    let ok: Vec<_> = frames(&mut s, 0)
        .into_iter()
        .filter(|f| s.nodes[0].understands(7, f))
        .map(|f| Header::decode(&f).unwrap().0.kind)
        .collect();
    assert_eq!(ok, [Kind::Sos]);
    // "unterwegs" heisst es erst, wenn jemand die Nachricht wirklich hat
    let handed = |s: &mut Sim| {
        s.nodes[0]
            .take_events()
            .iter()
            .any(|e| matches!(e, Event::Handed { .. }))
    };
    assert!(!handed(&mut s));
    s.nodes[0].link_up(8, now);
    s.nodes[0].tick(now + 31_000);
    assert!(handed(&mut s));
}
