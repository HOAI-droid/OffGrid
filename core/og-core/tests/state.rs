//! Zustand ueber einen Neustart der App: speichern, verschluesselt, laden.

use og_core::content::Content;
use og_core::mesh::Event;
use og_core::sim::{LinkParams, Sim};

const H: u64 = 3_600_000;

fn lora() -> LinkParams {
    LinkParams::default()
}

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

#[test]
fn carried_message_survives_carrier_restart() {
    // 0 -- 1    2: Bote 1 traegt die Nachricht, startet neu, trifft dann 2
    let mut s = Sim::new(3, 11);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.send(0, 2, &text("wasser am rathaus"));
    s.run(5_000);
    assert_eq!(s.nodes[1].stored(), 1);
    s.disconnect(0, 1);

    s.restart(1);
    assert_eq!(s.nodes[1].stored(), 1);

    s.connect(1, 2, lora());
    s.run(5_000);
    assert_eq!(s.messages(2).len(), 1);
    // die Quittung geht ueber den neu gestarteten Boten zurueck
    // (spaetestens bei der naechsten Wiederholung)
    s.connect(0, 1, lora());
    s.run(60_000);
    assert!(s.events[0]
        .iter()
        .any(|e| matches!(e, Event::Delivered { .. })));
}

#[test]
fn own_outbox_survives_restart_and_is_delivered_later() {
    let mut s = Sim::new(2, 12);
    s.all_contacts();
    let id = s.send(0, 1, &text("bin unterwegs"));
    s.run(1_000);
    s.restart(0);
    s.connect(0, 1, lora());
    s.run(5_000);
    assert_eq!(s.messages(1).len(), 1);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));
}

#[test]
fn nothing_is_shown_twice_after_restart() {
    let mut s = Sim::chain(2, 13, lora());
    s.send(0, 1, &text("einmal reicht"));
    s.run(5_000);
    assert_eq!(s.messages(1).len(), 1);
    // Empfaenger startet neu, Absender verbindet sich erneut
    s.restart(1);
    s.disconnect(0, 1);
    s.connect(0, 1, lora());
    s.run(5_000);
    assert_eq!(s.messages(1).len(), 1);
}

#[test]
fn sos_survives_restart_of_the_sender() {
    let mut s = Sim::new(2, 14);
    s.all_contacts();
    s.sos(0, 1);
    s.restart(0);
    s.connect(0, 1, lora());
    s.run(5_000);
    assert!(s.events[1].iter().any(|e| matches!(e, Event::Sos { .. })));
}

#[test]
fn map_votes_founds_and_safes_survive_restart() {
    let mut s = Sim::chain(3, 15, lora());
    let m = s.mark(0, 1, 50.1, 8.6);
    s.run(5_000);
    s.vote(2, m, true);
    s.found(2, 0);
    s.send_safe(2, 0, 1, "ben weber");
    s.run(5_000);
    let before = s.nodes[1].marks(s.now);
    assert_eq!(before.len(), 1);
    assert_eq!(before[0].yes, 2);
    assert_eq!(s.nodes[1].founds().len(), 1);
    assert_eq!(s.nodes[1].safes().len(), 1);

    s.restart(1);
    let after = s.nodes[1].marks(s.now);
    assert_eq!(after.len(), 1);
    assert_eq!(after[0].id, m);
    assert_eq!(after[0].yes, 2);
    assert_eq!(s.nodes[1].founds().len(), 1);
    assert_eq!(s.nodes[1].safes().len(), 1);

    // eigener Punkt bleibt "meiner"
    s.restart(0);
    assert_eq!(s.nodes[0].marks(s.now)[0].mine, Some(true));

    // neuer Nachbar bekommt die Lagekarte vom neu gestarteten Knoten
    s.disconnect(0, 1);
    s.disconnect(1, 2);
    s.restart_with(0, None);
    s.connect(0, 1, lora());
    s.run(10_000);
    assert_eq!(s.nodes[0].marks(s.now).len(), 1);
}

#[test]
fn foreign_or_broken_state_is_refused() {
    let mut s = Sim::new(2, 16);
    s.all_contacts();
    s.send(0, 1, &text("geheim"));
    let now = s.now;
    let blob = s.nodes[0].save_state(now);

    // anderer Schluessel
    assert!(s.nodes[1].load_state(&blob, now).is_err());
    assert_eq!(s.nodes[1].stored(), 0);

    // jedes gekippte Bit faellt auf
    let mut bad = blob.clone();
    let last = bad.len() - 1;
    bad[last] ^= 1;
    assert!(s.nodes[0]
        .fresh(Box::new(og_core::util::TestRng(1)))
        .load_state(&bad, now)
        .is_err());
    assert!(!s.restart_with(0, Some(&bad[..10])));
    assert_eq!(s.nodes[0].stored(), 0);

    // dasselbe Abbild zweimal laden schadet nicht
    assert!(s.restart_with(0, Some(&blob)));
    let now = s.now;
    s.nodes[0].load_state(&blob, now).unwrap();
    assert_eq!(s.nodes[0].stored(), 1);
}

#[test]
fn expired_items_are_dropped_on_load() {
    let mut s = Sim::new(2, 17);
    s.all_contacts();
    s.send(0, 1, &text("alt"));
    let now = s.now;
    let blob = s.nodes[0].save_state(now);
    s.skip(25 * H);
    assert!(s.restart_with(0, Some(&blob)));
    assert_eq!(s.nodes[0].stored(), 0);
}

#[test]
fn state_is_encrypted() {
    let mut s = Sim::new(2, 18);
    s.all_contacts();
    // Sicherheitsmeldungen gehen offen ueber Funk, im Abbild nicht
    s.send_safe(0, 0, 1, "ben weber");
    let now = s.now;
    let blob = s.nodes[0].save_state(now);
    assert!(!blob.windows(5).any(|w| w == b"weber"));
    // zweimal speichern ergibt verschiedene Bytes (neue Nonce)
    assert_ne!(blob, s.nodes[0].save_state(now));
}

/// Abbild einer App vor Funkformat 2 (echt erzeugt mit dem Stand davor): Notruf,
/// Lagekarte und Gruppen bleiben, Nachrichten im alten Format entfallen.
#[test]
fn state_from_before_wire_version_2_still_loads() {
    let old = include_bytes!("data/state_v3.bin");
    let mut s = Sim::chain(3, 21, lora());
    s.run(30_000);
    // gleicher Startwert wie beim Erzeugen (gleiche Schluessel): der Nachbar
    // braucht anderen Zufall, sonst wiederholt er IDs aus dem Abbild
    s.nodes[1] = s.nodes[1].fresh(Box::new(og_core::util::TestRng(500)));
    assert!(s.restart_with(0, Some(old)));
    let now = s.now;
    assert_eq!(s.nodes[0].extra, b"gruppen");
    assert_eq!(s.nodes[0].sos_list(now).len(), 1);
    assert_eq!(s.nodes[0].safes().len(), 1);
    // der Punkt bleibt, die Stimme ohne Unterschrift nicht
    let m = &s.nodes[0].marks(now)[0];
    assert_eq!((m.yes, m.yes_known), (1, 0));
    // alles, was er jetzt weitergibt, verstehen die anderen
    s.run(20_000);
    assert_eq!(s.nodes[1].marks(now).len(), 1);
    // und das neue Abbild laedt wieder
    s.restart(0);
    assert_eq!(s.nodes[0].sos_list(now).len(), 1);
}
