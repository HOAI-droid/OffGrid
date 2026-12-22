//! Wie lange dauert es, viele fremde Nachrichten anzunehmen und aufzuheben?
//!   cargo run --release --example flood
use og_core::identity::{Identity, NodeId};
use og_core::mesh::{Config, Node, RxInfo};
use og_core::util::TestRng;
use og_core::wire::{self, Header, Kind, Prio};
use std::time::Instant;

fn main() {
    for n in [3_000u32, 12_000, 40_000] {
        let me = Identity::from_secret([1; 32]);
        let mut node = Node::new(me, Box::new(TestRng(1)), Config::default());
        node.link_up(0, 0);
        let t = Instant::now();
        for i in 0..n {
            let id = i.wrapping_mul(2_654_435_761).to_be_bytes();
            let h = Header::new(Kind::Data, Prio::MESSAGE, id, NodeId([1, 2, 3]));
            let f = wire::frame(&h, &[7; 150]);
            node.on_frame(0, &f, RxInfo::default(), i as u64).unwrap();
        }
        let us = t.elapsed().as_micros() as f64 / n as f64;
        println!(
            "{n} nachrichten: {us:.1} us je nachricht, {} im speicher",
            node.stored()
        );
    }
}
