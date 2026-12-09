//! Akku (Punkt 6): Knoten nur wecken, wenn Daten kommen oder `next_due`
//! erreicht ist, aendert nichts am Ergebnis, spart aber fast alle Aufrufe.

use og_core::content::Content;
use og_core::mesh::{Event, GC_EVERY_MS};
use og_core::sim::{LinkParams, Sim};

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

/// Was am Ende bei jedem Knoten angekommen ist (ohne IDs und Zeiten).
fn outcome(s: &Sim) -> Vec<(usize, Vec<String>)> {
    let now = s.now;
    (0..s.nodes.len())
        .map(|i| {
            let mut v: Vec<String> = s.events[i]
                .iter()
                .filter_map(|e| match e {
                    Event::Message {
                        content: Content::Text(t),
                        hops,
                        ..
                    } => Some(format!("msg {t} {hops}")),
                    Event::Delivered { .. } => Some("delivered".into()),
                    Event::Sos { .. } => Some("sos".into()),
                    Event::Safe { .. } => Some("safe".into()),
                    _ => None,
                })
                .collect();
            v.push(format!("marks {}", s.nodes[i].marks(now).len()));
            v.push(format!("stored {}", s.nodes[i].stored()));
            v.sort();
            (i, v)
        })
        .collect()
}

fn scenario(lazy: bool) -> (Sim, Vec<(usize, Vec<String>)>) {
    let mut s = Sim::chain(4, 11, LinkParams::default());
    s.lazy = lazy;
    s.all_contacts();
    s.send(0, 3, &text("hallo"));
    s.run(5_000);
    // Luecke: Wiederholungen ohne Quittung, dann wieder verbunden
    s.disconnect(2, 3);
    s.send(0, 3, &text("spaeter"));
    s.run(45_000);
    s.connect(2, 3, LinkParams::default());
    s.run(45_000);
    s.sos(1, 1);
    s.mark(2, 1, 50.1, 8.6);
    s.send_safe(3, 0, 1, "dora");
    s.run(10_000);
    let before = outcome(&s);
    // einen Tag spaeter: Abgelaufenes ist weg, auch ohne Dauertakt
    s.skip(25 * 3_600_000);
    s.run(GC_EVERY_MS * 2);
    (s, before)
}

#[test]
fn waking_only_when_due_changes_nothing() {
    let (busy, busy_before) = scenario(false);
    let (lazy, o) = scenario(true);
    assert_eq!(o, busy_before);
    assert_eq!(outcome(&lazy), outcome(&busy));
    assert!(o[3].1.iter().any(|x| x.starts_with("msg hallo")), "{o:?}");
    assert!(o[3].1.iter().any(|x| x.starts_with("msg spaeter")), "{o:?}");
    assert_eq!(
        o[0].1.iter().filter(|x| *x == "delivered").count(),
        2,
        "{o:?}"
    );
    assert!(
        o.iter().all(|(_, v)| v.contains(&"marks 1".to_string())),
        "{o:?}"
    );
    println!(
        "aufrufe: alle 10 ms {} / nach bedarf {}",
        busy.ticks, lazy.ticks
    );
    assert!(
        lazy.ticks * 20 < busy.ticks,
        "{} vs {}",
        lazy.ticks,
        busy.ticks
    );
}

#[test]
fn idle_node_sleeps_until_data() {
    let mut s = Sim::new(1, 3);
    s.run(100);
    let now = s.now;
    // nichts zu tun: schlafen, bis Daten kommen (aufgeraeumt wird beim naechsten Aufwachen)
    assert_eq!(s.nodes[0].next_due(now), u64::MAX);
}

#[test]
fn unanswered_message_wakes_for_the_retry() {
    let mut s = Sim::new(2, 4);
    s.all_contacts();
    s.run(GC_EVERY_MS + 100); // erstes Aufraeumen vorbei
    let t0 = s.now;
    s.send(0, 1, &text("x")); // kein Nachbar: keine Quittung
    let retry = og_core::mesh::Config::default().retry_ms;
    let due = s.nodes[0].next_due(t0);
    assert!(due <= t0 + retry, "{} > {}", due - t0, retry);
}
