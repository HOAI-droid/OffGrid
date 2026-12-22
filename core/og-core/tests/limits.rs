//! Obergrenzen: eine Flut fremder Meldungen fuellt den Speicher nicht endlos,
//! und die Stimmen meiner Kontakte kommen trotzdem durch.
use og_core::content::Position;
use og_core::identity::{Identity, NodeId};
use og_core::mesh::{Config, Node, RxInfo, COMING_KEEP_MS, GC_EVERY_MS, VOTERS_MAX};
use og_core::util::TestRng;
use og_core::wire::{self, Coming, Header, Kind, Prio, Sos, SosHelp, Vote};

const T0: u64 = 1_796_601_600_000;

fn node(seed: u8) -> Node {
    let cfg = Config {
        relay_burst: 1_000_000,
        ..Config::default()
    };
    Node::new(
        Identity::from_secret([seed; 32]),
        Box::new(TestRng(seed as u64)),
        cfg,
    )
}

fn stranger(i: u32) -> Identity {
    let mut s = [9u8; 32];
    s[..4].copy_from_slice(&i.to_be_bytes());
    Identity::from_secret(s)
}

fn frame(kind: Kind, id: u32, body: &[u8]) -> Vec<u8> {
    let h = Header::new(kind, Prio::STATUS, id.to_be_bytes(), NodeId::BROADCAST);
    wire::frame(&h, body)
}

fn here() -> Position {
    Position {
        lat_e7: 501_000_000,
        lon_e7: 87_000_000,
        acc: 64,
        age_s: 0,
    }
}

#[test]
fn strangers_cannot_flood_votes_but_contacts_still_count() {
    let mut n = node(1);
    n.link_up(0, T0);
    let mark = n.send_mark(0, here(), T0).unwrap();
    let t = (T0 / 1000) as u32;
    for i in 0..VOTERS_MAX as u32 + 50 {
        let v = Vote::sign(&stranger(i), mark, true, t);
        n.on_frame(
            0,
            &frame(Kind::Vote, i + 1, &v.encode()),
            RxInfo::default(),
            T0,
        )
        .unwrap();
    }
    assert_eq!(n.marks(T0)[0].yes as usize, 1 + VOTERS_MAX);
    // voll, aber ein Kontakt und ich selbst zaehlen weiter
    let anna = Identity::from_secret([2; 32]);
    n.add_contact(anna.public());
    let v = Vote::sign(&anna, mark, true, t);
    n.on_frame(
        0,
        &frame(Kind::Vote, 99_999, &v.encode()),
        RxInfo::default(),
        T0,
    )
    .unwrap();
    n.vote(mark, false, T0).unwrap();
    let m = &n.marks(T0)[0];
    assert_eq!((m.yes as usize, m.no, m.yes_known), (2 + VOTERS_MAX, 1, 1));
}

#[test]
fn coming_is_forgotten_after_a_day() {
    let mut n = node(1);
    n.link_up(0, T0);
    let (hurt, t) = (stranger(1), (T0 / 1000) as u32);
    let sos = Sos::new(&hurt, 4u32.to_be_bytes(), here(), 1, t, None);
    n.on_frame(
        0,
        &frame(Kind::Sos, 4, &sos.encode()),
        RxInfo::default(),
        T0,
    )
    .unwrap();
    let c = Coming::new(&stranger(2), hurt.public(), 10, None, t, "ben");
    let f = frame(Kind::SosHelp, 5, &SosHelp::Coming(c).encode());
    n.on_frame(0, &f, RxInfo::default(), T0).unwrap();
    let coming = |n: &Node, now| n.sos_list(now)[0].coming.len();
    let end = T0 + COMING_KEEP_MS;
    n.tick(end - 1000);
    assert_eq!(coming(&n, end - 1000), 1);
    n.tick(end + GC_EVERY_MS);
    assert_eq!(coming(&n, end + GC_EVERY_MS), 0);
}
