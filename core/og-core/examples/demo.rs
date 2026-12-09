//! `cargo run --example demo` – zeigt Text-Kompression und ein simuliertes Mesh.

use og_core::content::{Content, Position};
use og_core::mesh::Event;
use og_core::pack;
use og_core::sim::{LinkParams, Sim};

fn main() {
    println!("== og-pack 1: text-kompression ==");
    let msgs = [
        "bin gleich am treffpunkt, bringe wasser mit",
        "alles ok bei uns, strom ist weg",
        "wo seid ihr? wir warten am nordtor",
        "hast du noch akku fuer die xiao?",
        "treffen morgen um 8 uhr an der bruecke?",
        "Papa: Alles gut, wir bleiben heute Nacht im Camp.",
        "on my way, see you at the bridge",
        "Die Wasserstelle ist 200 m östlich vom Zelt.",
    ];
    let (mut tr, mut tp) = (0, 0);
    for m in msgs {
        let (r, p) = pack::sizes(m);
        tr += r;
        tp += p;
        println!("{r:>4} B -> {p:>3} B  {:>4.1} bit/zeichen  {m}", p as f64 * 8.0 / m.chars().count() as f64);
    }
    println!("summe {tr} B -> {tp} B ({:.0} %)\n", 100.0 * tp as f64 / tr as f64);

    println!("== mesh: 7x7-gitter, lora-aehnlich ==");
    let mut s = Sim::grid(7, 7, 42, LinkParams::default());
    let t0 = s.tx_frames;
    let id = s.send(0, 24, &Content::Text("hallo aus der ecke".into()));
    s.run(20_000);
    let hops = s.events[24].iter().find_map(|e| match e {
        Event::Message { hops, .. } => Some(*hops),
        _ => None,
    });
    println!("nachricht ecke -> mitte: hops {hops:?}, zugestellt {}, funkrahmen {}",
        s.events[0].contains(&Event::Delivered { msg_id: id }), s.tx_frames - t0);
    let t1 = s.tx_frames;
    s.send(0, 24, &Content::Text("zweite nachricht".into()));
    s.run(20_000);
    println!("zweite nachricht ueber gelernten weg: funkrahmen {}", s.tx_frames - t1);

    let t2 = s.tx_frames;
    let now = s.now;
    s.nodes[10].send_sos(Position::from_degrees(50.1109, 8.6821, 9.0, 0), 2, None, now);
    s.run(20_000);
    let reached = s.events.iter().filter(|e| e.iter().any(|x| matches!(x, Event::Sos { .. }))).count();
    println!("sos von knoten 10: erreicht {reached}/48 knoten, funkrahmen {}", s.tx_frames - t2);
}
