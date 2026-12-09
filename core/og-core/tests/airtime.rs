//! LoRa-Sendezeit (Punkt 7): Wiederholungen ohne Quittung kommen mit
//! wachsendem Abstand (30 s, 2 min, 8 min), Fotos/Sprache gleichmaessig.

use og_core::content::Content;
use og_core::sim::Sim;

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

#[test]
fn retry_schedule_grows() {
    let s = Sim::new(1, 1);
    let n = &s.nodes[0];
    let at: Vec<u64> = (0..4).map(|r| n.retry_at(0, r, true)).collect();
    assert_eq!(at, vec![30_000, 150_000, 630_000, 1_110_000]);
    let flat: Vec<u64> = (0..3).map(|r| n.retry_at(0, r, false)).collect();
    assert_eq!(flat, vec![30_000, 60_000, 90_000]);
}

#[test]
fn unreachable_contact_costs_little_airtime() {
    // 0 - 1 ueber LoRa, Kontakt 2 ist nirgends: nur Wiederholungen
    let mut s = Sim::new(3, 5);
    s.all_contacts();
    s.connect(0, 1, Default::default());
    s.run(1_000);
    s.send(0, 2, &text("bist du da?"));
    let frames = |s: &mut Sim, until: u64| {
        let t0 = s.now;
        s.run(until.saturating_sub(t0));
        s.tx_frames
    };
    let start = s.now;
    let first = frames(&mut s, start + 25_000);
    // zwischen den Wiederholungen bleibt die Luft frei
    assert_eq!(frames(&mut s, start + 29_000), first);
    let r1 = frames(&mut s, start + 40_000);
    assert!(r1 > first, "erste Wiederholung nach 30 s");
    assert_eq!(frames(&mut s, start + 145_000), r1);
    let r2 = frames(&mut s, start + 160_000);
    assert!(r2 > r1, "zweite nach 2,5 min");
    assert_eq!(frames(&mut s, start + 625_000), r2);
    let r3 = frames(&mut s, start + 640_000);
    assert!(r3 > r2, "dritte nach 10,5 min");
    // danach ist Schluss
    assert_eq!(frames(&mut s, start + 3_600_000), r3);
    println!("rahmen in 1 h fuer eine unerreichbare nachricht: {r3}");
}

#[test]
fn delayed_contact_still_gets_it() {
    // Empfaenger kommt erst nach 9 Minuten in Reichweite: die Wiederholung nach
    // 10,5 min erreicht ihn noch
    let mut s = Sim::new(3, 6);
    s.all_contacts();
    s.connect(0, 1, Default::default());
    s.run(1_000);
    s.send(0, 2, &text("melde dich"));
    s.run(9 * 60_000);
    assert!(s.messages(2).is_empty());
    s.connect(1, 2, Default::default());
    s.run(3 * 60_000);
    assert_eq!(s.messages(2).len(), 1);
}
