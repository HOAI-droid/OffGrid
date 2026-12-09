//! Rueckkanal zum Notruf: gehoert, ich komme, antworten ohne Kontakt,
//! Wiederholung mit Akku, Entwarnung.

use og_core::content::{Content, Position};
use og_core::mesh::{Event, SOS_KEEP_MS};
use og_core::sim::{LinkParams, Sim};
use og_core::wire::{self, Sos};

fn lora() -> LinkParams {
    LinkParams::default()
}

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

fn heard(s: &Sim, i: usize) -> u32 {
    s.events[i]
        .iter()
        .filter_map(|e| match e {
            Event::SosHeard { count, .. } => Some(*count),
            _ => None,
        })
        .max()
        .unwrap_or(0)
}

#[test]
fn sender_sees_how_many_phones_showed_the_sos() {
    let mut s = Sim::chain(4, 1, lora());
    s.sos(0, 1);
    s.run(10_000);
    assert_eq!(heard(&s, 0), 3);
    let now = s.now;
    let me = &s.nodes[0].sos_list(now)[0];
    assert!(me.mine);
    assert_eq!(me.heard, 3);
    // die anderen kennen den Notruf auch ohne Kontakt
    let other = &s.nodes[3].sos_list(now)[0];
    assert!(!other.mine);
    assert_eq!(other.sos.sender, s.nodes[0].public());
    assert_eq!(other.hops, 3);
}

#[test]
fn heard_is_capped_per_relay() {
    // 0 -- 1 -- {2..32}: 31 Handys hoeren den Notruf ueber 1
    let mut s = Sim::new(33, 2);
    s.connect(0, 1, lora());
    for i in 2..33 {
        s.connect(1, i, lora());
    }
    s.run(500);
    s.sos(0, 1);
    s.run(30_000);
    // 1 selbst + hoechstens 20 weitergeleitete
    assert_eq!(heard(&s, 0), 21);
}

#[test]
fn coming_reaches_sender_and_other_helpers_and_can_be_updated() {
    let mut s = Sim::chain(3, 3, lora());
    s.sos(0, 1);
    s.run(5_000);
    s.coming(2, 0, 15);
    s.run(5_000);
    let now = s.now;
    for i in [0, 1] {
        let l = s.nodes[i].sos_list(now);
        assert_eq!(l[0].coming.len(), 1, "knoten {i}");
        assert_eq!(l[0].coming[0].eta_min, 15);
        assert_eq!(l[0].coming[0].helper, s.nodes[2].public());
    }
    assert!(s.events[0]
        .iter()
        .any(|e| matches!(e, Event::Coming { .. })));
    // neue Zeit ersetzt die alte
    s.skip(2_000);
    s.coming(2, 0, 5);
    s.run(5_000);
    let now = s.now;
    let l = s.nodes[0].sos_list(now);
    assert_eq!(l[0].coming.len(), 1);
    assert_eq!(l[0].coming[0].eta_min, 5);
}

#[test]
fn coming_reaches_a_phone_that_turns_up_later() {
    let mut s = Sim::new(4, 4);
    s.connect(0, 1, lora());
    s.connect(1, 2, lora());
    s.run(500);
    s.sos(0, 1);
    s.run(5_000);
    s.coming(1, 0, 10);
    s.run(5_000);
    // 3 kommt spaeter dazu: Notruf und "ich komme" sind gespeichert
    s.connect(2, 3, lora());
    s.run(10_000);
    let now = s.now;
    let l = s.nodes[3].sos_list(now);
    assert_eq!(l.len(), 1);
    assert_eq!(l[0].coming.len(), 1);
}

#[test]
fn reply_without_contact_opens_a_chat_both_ways() {
    // niemand kennt niemanden
    let mut s = Sim::new(2, 5);
    s.connect(0, 1, lora());
    s.run(500);
    s.sos(0, 1);
    s.run(3_000);
    s.reply_sos(1, 0, &text("ich sehe dich, wo genau?"));
    s.run(5_000);
    let me = s.nodes[1].public();
    assert!(s.events[0].contains(&Event::SosContact { key: me }));
    let got = s.messages(0);
    assert_eq!(got.len(), 1);
    // der Notrufende antwortet ganz normal
    s.send(0, 1, &text("keller, hinterhof"));
    s.run(5_000);
    assert_eq!(s.messages(1).len(), 1);
    // danach braucht der Helfer den Schluessel nicht mehr mitzuschicken
    let before = s.tx_bytes;
    s.send(1, 0, &text("bin gleich da"));
    s.run(5_000);
    assert_eq!(s.messages(0).len(), 2);
    let small = s.tx_bytes - before;
    let before = s.tx_bytes;
    let p0 = s.nodes[0].public();
    s.nodes[1].sos_contact(p0);
    s.send(1, 0, &text("bin gleich da"));
    s.run(5_000);
    assert_eq!(s.tx_bytes - before, small + 32);
}

#[test]
fn strangers_cannot_write_without_an_sos() {
    let mut s = Sim::new(2, 6);
    s.connect(0, 1, lora());
    s.run(500);
    s.reply_sos(1, 0, &text("hallo"));
    s.run(5_000);
    assert!(s.messages(0).is_empty());
    assert!(!s.events[0]
        .iter()
        .any(|e| matches!(e, Event::SosContact { .. })));
}

#[test]
fn repeat_updates_position_and_battery_in_one_entry() {
    let mut s = Sim::chain(2, 7, lora());
    s.sos_battery(0, 1, 80, 50.1);
    s.run(3_000);
    s.skip(300_000);
    s.sos_battery(0, 1, 74, 50.2);
    s.run(3_000);
    let now = s.now;
    let l = s.nodes[1].sos_list(now);
    assert_eq!(l.len(), 1);
    assert_eq!(l[0].count, 2);
    assert_eq!(l[0].sos.battery, Some(74));
    assert!((l[0].sos.position.lat() - 50.2).abs() < 1e-4);
    assert!(l[0].first_s < l[0].sos.time_s);
    let mine = &s.nodes[0].sos_list(now)[0];
    assert_eq!(mine.count, 2);
    // dasselbe Handy hat beide Fassungen gesehen: zaehlt einmal
    assert_eq!(mine.heard, 1);
}

#[test]
fn safe_message_ends_the_sos_everywhere() {
    // ohne Kontakte: 2 ist ein Unbekannter
    let mut s = Sim::new(3, 8);
    s.connect(0, 1, lora());
    s.connect(1, 2, lora());
    s.run(500);
    s.sos(0, 1);
    s.run(5_000);
    s.skip(60_000);
    s.send_safe(0, 0, 1, "anna");
    s.run(5_000);
    let now = s.now;
    for (i, n) in s.nodes.iter().enumerate() {
        let l = n.sos_list(now);
        assert!(l[0].ended_s.is_some(), "knoten {i}");
    }
    // 72 h nach der Entwarnung ist der Notruf weg
    s.skip(SOS_KEEP_MS + 1_000);
    let now = s.now;
    assert!(s.nodes[2].sos_list(now).is_empty());
    assert!(s.nodes[0].sos_list(now).is_empty());
    // und Unbekannte koennen nicht mehr schreiben
    s.reply_sos(2, 0, &text("noch da?"));
    s.run(5_000);
    assert!(s.messages(0).is_empty());
}

#[test]
fn new_sos_after_all_clear_starts_a_new_series() {
    let mut s = Sim::chain(2, 9, lora());
    s.sos(0, 1);
    s.run(3_000);
    s.skip(10_000);
    s.send_safe(0, 0, 1, "anna");
    s.run(3_000);
    s.skip(10_000);
    s.sos(0, 2);
    s.run(3_000);
    let now = s.now;
    let mine = &s.nodes[0].sos_list(now)[0];
    assert_eq!(mine.count, 1);
    assert!(mine.ended_s.is_none());
    assert_eq!(mine.sos.code, 2);
}

#[test]
fn sos_help_survives_restart() {
    let mut s = Sim::chain(3, 10, lora());
    s.sos_battery(0, 1, 50, 50.1);
    s.run(5_000);
    s.coming(2, 0, 20);
    s.run(5_000);
    s.restart(0);
    s.restart(1);
    let now = s.now;
    let mine = &s.nodes[0].sos_list(now)[0];
    assert_eq!(mine.heard, 2);
    assert_eq!(mine.coming.len(), 1);
    let other = &s.nodes[1].sos_list(now)[0];
    assert_eq!(other.sos.battery, Some(50));
    assert_eq!(other.coming[0].eta_min, 20);
    // "gehoert" fuer eine Wiederholung nach dem Neustart zaehlt weiter
    s.skip(60_000);
    s.sos(0, 1);
    s.run(5_000);
    let now = s.now;
    assert_eq!(s.nodes[0].sos_list(now)[0].heard, 2);
    assert_eq!(s.nodes[0].sos_list(now)[0].count, 2);
}

#[test]
fn intro_survives_restart_of_the_helper() {
    let mut s = Sim::new(2, 11);
    s.sos(0, 1);
    let p0 = s.nodes[0].public();
    s.nodes[1].sos_contact(p0);
    let _ = s.send(1, 0, &text("halte durch"));
    s.restart(1);
    s.connect(0, 1, lora());
    s.run(10_000);
    assert_eq!(s.messages(0).len(), 1);
}

#[test]
fn sos_with_and_without_battery_both_verify() {
    let me = og_core::identity::Identity::from_secret([3; 32]);
    let pos = Position::from_degrees(50.0, 8.0, 10.0, 0);
    let old = Sos::new(&me, [1, 2, 3, 4], pos, 1, 100, None);
    let new = Sos::new(&me, [1, 2, 3, 4], pos, 1, 100, Some(42));
    assert_eq!(old.encode().len(), 112);
    assert_eq!(new.encode().len(), 113);
    for x in [old, new] {
        let d = Sos::decode(&x.encode()).unwrap();
        assert_eq!(d, x);
        d.verify([1, 2, 3, 4]).unwrap();
    }
    // Akku gefaelscht: Signatur passt nicht mehr
    let mut b = Sos::new(&me, [1, 2, 3, 4], pos, 1, 100, Some(42)).encode();
    b[48] = 99;
    assert!(Sos::decode(&b).unwrap().verify([1, 2, 3, 4]).is_err());
    let _ = wire::MAX_FRAME;
}
