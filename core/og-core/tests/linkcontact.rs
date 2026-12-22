//! Kontakt per Link: ohne sich je begegnet zu sein, und nur mit gueltigem Link.

use og_core::content::Content;
use og_core::crypto;
use og_core::mesh::Event;
use og_core::sim::{LinkParams, Sim};
use og_core::wire::{self, Kind};

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

fn know(s: &mut Sim, a: usize, b: usize) {
    let (pa, pb) = (s.nodes[a].public(), s.nodes[b].public());
    s.nodes[a].add_contact(pb);
    s.nodes[b].add_contact(pa);
}

/// 1 hat den Link von 0 geoeffnet; dazwischen tragen Fremde weiter.
fn opened(n: usize, seed: u64) -> Sim {
    let mut s = Sim::new(n, seed);
    for i in 1..n {
        s.connect(i - 1, i, LinkParams::default());
    }
    s.run(500);
    let p = s.nodes[0].public();
    let i = s.nodes[0].my_invite(false);
    let last = n - 1;
    s.nodes[last].link_contact(p, i);
    s
}

fn by_link(s: &Sim, i: usize) -> usize {
    let new = |e: &&Event| matches!(e, Event::LinkContact { .. });
    s.events[i].iter().filter(new).count()
}

#[test]
fn a_link_opens_a_chat_both_ways() {
    let mut s = opened(4, 1);
    let (p0, p3) = (s.nodes[0].public(), s.nodes[3].public());
    assert_eq!(s.nodes[3].link_waiting(), [p0]);
    let id = s.send(3, 0, &text("hallo, hier ist ben"));
    assert!(s.nodes[3].sending_to(&p0));
    s.run(8_000);
    assert!(s.events[0].contains(&Event::LinkContact { key: p3 }));
    assert_eq!(s.messages(0).len(), 1);
    // angekommen: er kennt mich, ab jetzt ohne Schluessel davor
    assert!(s.events[3].contains(&Event::Delivered { msg_id: id }));
    assert!(s.nodes[3].link_waiting().is_empty());
    assert!(!s.nodes[3].sending_to(&p0));
    s.send(0, 3, &text("hallo ben"));
    s.send(3, 0, &text("ein sehr langer text ".repeat(60).as_str()));
    s.run(20_000);
    assert_eq!(s.messages(3).len(), 1);
    assert_eq!(s.messages(0).len(), 2);
    assert_eq!(by_link(&s, 0), 1, "nur einmal gemeldet");
}

#[test]
fn a_large_first_message_works_too() {
    let mut s = opened(3, 2);
    let long: String = (0..400)
        .map(|i| format!("{} ", i * 7919 % 10_007))
        .collect();
    s.send(2, 0, &text(&long));
    s.run(30_000);
    assert_eq!(s.messages(0).len(), 1);
    assert_eq!(by_link(&s, 0), 1);
}

#[test]
fn strangers_old_links_and_blocked_people_stay_out() {
    // ohne Link
    let mut s = opened(2, 3);
    let p0 = s.nodes[0].public();
    s.nodes[1].link_contact(p0, [0x55; 16]);
    let id = s.send(1, 0, &text("lass mich rein"));
    s.run(8_000);
    assert!(s.messages(0).is_empty());
    assert!(!s.events[1].contains(&Event::Delivered { msg_id: id }));
    assert_eq!(s.nodes[1].link_waiting(), [p0]);
    // der erneuerte Link macht den alten ungueltig
    let mut s = opened(2, 4);
    s.nodes[0].my_invite(true);
    s.send(1, 0, &text("alter link"));
    s.run(8_000);
    assert!(s.messages(0).is_empty());
    // blockiert bleibt blockiert
    let mut s = opened(2, 5);
    let p1 = s.nodes[1].public();
    s.nodes[0].set_blocked(p1, true);
    s.send(1, 0, &text("ich nochmal"));
    s.run(8_000);
    assert!(s.messages(0).is_empty());
}

#[test]
fn nobody_on_the_way_sees_who_introduces_himself() {
    let mut s = opened(3, 6);
    let p2 = s.nodes[2].public();
    s.send(2, 0, &text("psst"));
    s.run(8_000);
    assert_eq!(by_link(&s, 0), 1);
    let frames = s.nodes[1].stored_frames();
    assert!(frames
        .iter()
        .all(|f| !f.windows(32).any(|w| w == p2.0) && wire::Header::decode(f).is_ok()));
    // beim Notruf steht er offen darin, hier nicht
    assert_ne!(crypto::invite_mask(&[1; 16], [1; 4], &p2.0), p2.0);
}

#[test]
fn both_open_each_others_link() {
    let mut s = opened(2, 7);
    let (p1, i1) = (s.nodes[1].public(), s.nodes[1].my_invite(false));
    s.nodes[0].link_contact(p1, i1);
    s.send(0, 1, &text("a"));
    s.send(1, 0, &text("b"));
    s.run(8_000);
    assert_eq!((s.messages(0).len(), s.messages(1).len()), (1, 1));
    assert!(s.nodes.iter().all(|n| n.link_waiting().is_empty()));
}

#[test]
fn links_survive_a_restart() {
    let mut s = opened(2, 8);
    let now = s.now;
    let mine = s.nodes[0].my_invite(true);
    let p0 = s.nodes[0].public();
    s.nodes[1].link_contact(p0, mine);
    for (i, old) in s.nodes.iter_mut().enumerate() {
        let st = old.save_state(now);
        let mut n = old.fresh(Box::new(rand_core::OsRng));
        n.load_state(&st, now).unwrap();
        assert_eq!(n.link_waiting(), old.link_waiting());
        assert_eq!(n.net_inbox(now), old.net_inbox(now));
        if i == 0 {
            assert_eq!(n.my_invite(false), mine);
        }
    }
}

#[test]
fn internet_tags_meet() {
    let s = opened(2, 9);
    let now = s.now;
    let n0 = s.nodes[0].node_id();
    let to = s.nodes[1].net_tag(n0, now).unwrap();
    assert!(s.nodes[0].net_inbox(now).contains(&to));
    // wer nie einen Link gezeigt hat, hoert auch auf keine Einladung
    assert!(s.nodes[1].net_inbox(now).iter().all(|t| *t != to));
}

#[test]
fn a_deleted_message_is_not_sent_any_more() {
    let mut s = Sim::new(2, 10);
    know(&mut s, 0, 1);
    let long: String = (0..400)
        .map(|i| format!("{} ", i * 7919 % 10_007))
        .collect();
    for t in ["kurz", long.as_str()] {
        let id = s.send(0, 1, &text(t));
        s.nodes[0].cancel(id);
    }
    let keep = s.send(0, 1, &text("bleibt"));
    s.connect(0, 1, LinkParams::default());
    s.run(30_000);
    assert_eq!(s.messages(1).len(), 1);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: keep }));
}

#[test]
fn own_state_leaves_out_what_belongs_to_others() {
    let mut s = Sim::new(4, 11);
    for (a, b) in [(0, 1), (1, 2)] {
        s.connect(a, b, LinkParams::default());
    }
    for (a, b) in [(0, 3), (1, 3)] {
        know(&mut s, a, b);
    }
    s.run(500);
    s.send(0, 3, &text("fremd: 1 traegt das nur"));
    s.send(1, 3, &text("eigen"));
    s.run(8_000);
    let now = s.now;
    let data = |n: &og_core::mesh::Node| {
        let f = n.stored_frames();
        let kind = |f: &Vec<u8>| wire::Header::decode(f).unwrap().0.kind;
        f.iter().filter(|f| kind(f) == Kind::Data).count()
    };
    assert_eq!(data(&s.nodes[1]), 2);
    let st = s.nodes[1].save_own_state(now);
    let mut n = s.nodes[1].fresh(Box::new(rand_core::OsRng));
    n.load_state(&st, now).unwrap();
    assert_eq!(data(&n), 1);
}
