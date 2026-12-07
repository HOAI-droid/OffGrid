//! `cargo run --release --example load` – Last-Test: viele Handys, viele Nachrichten.
//!
//! 100 Handys im 10x10-Gitter (jedes sieht seine Nachbarn), N zufaellige
//! Paare schreiben sich in einer Minute. Gemessen: wie viele ankommen,
//! wie viele Funkrahmen das kostet, wie viel jedes Handy im Schnitt senden muss.
//! Der Simulator kennt keine Kanal-Kollisionen: die Bytes je Handy sind die
//! Last, die der Funk tragen muss (siehe Ausgabe am Ende).

use og_core::content::Content;
use og_core::mesh::Event;
use og_core::sim::{LinkParams, Sim};

fn run(n_msgs: usize, seed: u64) {
    let side: usize = std::env::var("SIDE")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(10);
    let n = side * side;
    let ble = LinkParams {
        rssi: -70,
        latency_ms: 30,
        ms_per_byte: 0.05,
        loss_permille: std::env::var("LOSS")
            .ok()
            .and_then(|v| v.parse().ok())
            .unwrap_or(20),
    };
    let mut s = Sim::grid(side, side, seed, ble);
    let mut rng = seed.wrapping_mul(6364136223846793005).wrapping_add(1);
    let mut next = || {
        rng = rng
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        (rng >> 33) as usize
    };
    let texts = [
        "bin am sammelpunkt, alles ok",
        "habt ihr wasser? wir sind zu dritt",
        "strasse nach norden ist gesperrt",
        "brauche hilfe beim tragen, nordtor",
        "wo seid ihr? wir warten an der schule",
    ];
    let (f0, b0) = (s.tx_frames, s.tx_bytes);
    let mut sent = vec![];
    let gap = 60_000 / n_msgs as u64;
    for i in 0..n_msgs {
        let a = next() % n;
        let mut b = next() % n;
        if a == b {
            b = (b + 1) % n;
        }
        s.send(a, b, &Content::Text(texts[i % texts.len()].into()));
        sent.push(b);
        s.run(gap.max(10));
    }
    s.run(60_000);
    let got: usize = (0..n)
        .map(|i| {
            s.events[i]
                .iter()
                .filter(|e| matches!(e, Event::Message { .. }))
                .count()
        })
        .sum();
    let frames = s.tx_frames - f0;
    let bytes = s.tx_bytes - b0;
    let per_node_s = bytes as f64 / n as f64 / 120.0;
    println!(
        "{n_msgs:>5} nachrichten/min · angekommen {got:>5} ({:>5.1} %) · funkrahmen {frames:>7} ({:>5.1} je nachricht) · \
         je handy {:>6.0} b/s",
        100.0 * got as f64 / n_msgs as f64,
        frames as f64 / n_msgs as f64,
        per_node_s
    );
}

fn main() {
    println!("== 100 handys (10x10, bluetooth), zufaellige paare, 1 minute ==");
    for m in [100, 300, 1000, 3000] {
        run(m, 7);
    }
    println!();
    println!("tragfaehigkeit grob: bluetooth le ~ 10 000-50 000 b/s je verbindung, wlan > 1 000 000 b/s,");
    println!("lora (sf9, 868 mhz, 1 % sendezeit in der eu) ~ 2 b/s im mittel je geraet.");
}
