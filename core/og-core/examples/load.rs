//! `cargo run --release --example load` – Last-Test: viele Handys, viele Nachrichten.
//!
//! 100 Handys im 10x10-Gitter (jedes sieht seine Nachbarn), N zufaellige
//! Paare schreiben sich in einer Minute. Gemessen: wie viele ankommen,
//! wie viele Funkrahmen das kostet, wie viel jedes Handy im Schnitt senden muss.
//! Der Simulator kennt keine Kanal-Kollisionen: die Bytes je Handy sind die
//! Last, die der Funk tragen muss (siehe Ausgabe am Ende).

use og_core::content::Content;
use og_core::mesh::Event;
use og_core::sim::{Airtime, LinkParams, Sim};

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

/// Stau: 300 Nachrichten in 10 s ueber langsamen Funk (lora-aehnlich), dann ein
/// Notruf aus der Ecke. Wie lange bis zur gegenueberliegenden Ecke?
fn jam(mode: Airtime) -> (u64, u64) {
    let slow = LinkParams {
        rssi: -90,
        latency_ms: 20,
        ms_per_byte: 4.5,
        loss_permille: 20,
    };
    let mut s = Sim::grid(6, 6, 3, slow);
    s.airtime = mode;
    let mut r = 17u64;
    for i in 0..300 {
        r = r
            .wrapping_mul(6364136223846793005)
            .wrapping_add(1442695040888963407);
        let a = (r >> 33) as usize % 36;
        let b = (a + 1 + (r >> 40) as usize % 35) % 36;
        s.send(
            a,
            b,
            &Content::Text(format!("lagebericht {i}: alles ruhig hier")),
        );
        s.run(33);
    }
    let t0 = s.now;
    s.sos(0, 1);
    while !s.events[35].iter().any(|e| matches!(e, Event::Sos { .. })) && s.now - t0 < 600_000 {
        s.run(100);
    }
    (s.now - t0, s.backlog() as u64)
}

fn main() {
    println!("== 100 handys (10x10, bluetooth), zufaellige paare, 1 minute ==");
    for m in [100, 300, 1000, 3000] {
        run(m, 7);
    }
    println!();
    println!("== stau: 36 handys, langsamer funk (lora, 4,5 ms/byte), 300 nachrichten in 10 s, dann ein notruf ==");
    for (name, m) in [("reihenfolge", Airtime::Fifo), ("vorrang", Airtime::Prio)] {
        let (ms, backlog) = jam(m);
        println!("  {name:<12} notruf quer durchs netz nach {:>5.1} s (noch {backlog} sprueche in den warteschlangen)", ms as f64 / 1000.0);
    }
    println!();
    println!("tragfaehigkeit grob: bluetooth le ~ 10 000-50 000 b/s je verbindung, wlan > 1 000 000 b/s,");
    println!("lora (sf9, 868 mhz, 1 % sendezeit in der eu) ~ 2 b/s im mittel je geraet.");
}
