//! Mesh-Verhalten im Simulator.

use og_core::content::{Content, Phrase, Position};
use og_core::mesh::{Event, RxInfo};
use og_core::sim::{Airtime, LinkParams, Sim};
use og_core::wire::{self, Header, Kind, Prio};

const H: u64 = 3_600_000;

fn lora() -> LinkParams {
    LinkParams::default()
}

fn text(s: &str) -> Content {
    Content::Text(s.into())
}

#[test]
fn chain_delivers_and_acks_come_back() {
    let mut s = Sim::chain(5, 1, lora());
    let id = s.send(0, 4, &text("bin am treffpunkt am nordtor"));
    s.run(10_000);

    let got = s.messages(4);
    assert_eq!(got.len(), 1);
    let Event::Message {
        content,
        hops,
        from,
        msg_id,
    } = got[0]
    else {
        unreachable!()
    };
    assert_eq!(content, &text("bin am treffpunkt am nordtor"));
    assert_eq!(*hops, 4);
    assert_eq!(*from, s.nodes[0].public());
    assert_eq!(*msg_id, id);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));

    // gelesen -> lesebestaetigung
    s.mark_read(4, id);
    s.run(10_000);
    assert!(s.events[0].contains(&Event::Read { msg_id: id }));
    // zwischenknoten haben ihre kopie nach der quittung geloescht
    assert!((1..4).all(|i| s.nodes[i].stored() == 0));
}

#[test]
fn learned_route_uses_fewer_transmissions() {
    // ecke zu ecke im 4x4-gitter: 6 hops
    let mut s = Sim::grid(4, 4, 2, lora());
    let start = s.tx_frames;
    s.send(0, 15, &text("erste nachricht"));
    s.run(15_000);
    let first = s.tx_frames - start;
    s.send(0, 15, &text("zweite nachricht"));
    s.run(15_000);
    let second = s.tx_frames - start - first;
    assert_eq!(s.messages(15).len(), 2);
    // gelernter weg: genau 6 hops hin + 6 quittungen zurueck
    assert_eq!(second, 12, "erste {first} rahmen, zweite {second}");
    assert!(first > second);
}

#[test]
fn flood_reaches_far_corner_without_storm() {
    // ecke zur mitte im 7x7-gitter: 6 hops
    let mut s = Sim::grid(7, 7, 3, lora());
    let before = s.tx_frames;
    s.send(0, 24, &Content::Status(vec![Phrase::new(1)]));
    s.run(20_000);
    assert_eq!(s.messages(24).len(), 1);
    // jeder knoten sendet hoechstens einmal (+ quittungen auf dem rueckweg)
    let used = s.tx_frames - before;
    assert!(used <= 49 + 12, "{used} rahmen");
}

#[test]
fn store_and_forward_via_carrier() {
    // 0 und 2 sehen sich nie; 1 traegt die nachricht von 0 zu 2
    let mut s = Sim::new(3, 4);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.send(0, 2, &text("bitte melde dich"));
    s.run(5_000);
    assert!(s.messages(2).is_empty());
    assert_eq!(s.nodes[1].stored(), 1);

    s.disconnect(0, 1);
    s.skip(3 * H); // 3 stunden spaeter trifft 1 auf 2
    s.connect(1, 2, lora());
    s.run(5_000);
    assert_eq!(s.messages(2).len(), 1);
}

#[test]
fn messages_expire_after_24h() {
    let mut s = Sim::new(3, 5);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.send(0, 2, &text("zu spaet"));
    s.run(5_000);
    s.disconnect(0, 1);
    s.skip(25 * H);
    assert_eq!(s.nodes[1].stored(), 0);
    s.connect(1, 2, lora());
    s.run(5_000);
    assert!(s.messages(2).is_empty());
}

#[test]
fn relays_cannot_read_and_strangers_are_ignored() {
    let mut s = Sim::chain(3, 6, lora());
    s.send(0, 2, &text("geheim"));
    s.run(5_000);
    assert!(s.messages(1).is_empty(), "relais darf nichts lesen");
    assert_eq!(s.messages(2).len(), 1);

    // fremder rahmen (z. B. meshtastic) wird verworfen
    let now = s.now;
    assert!(s.nodes[1]
        .on_frame(
            0,
            &[0x2b, 0xff, 1, 2, 3, 4, 5, 6, 7, 8, 9],
            RxInfo::default(),
            now
        )
        .is_err());
}

#[test]
fn trace_lists_every_hop() {
    let mut s = Sim::chain(4, 7, lora());
    let dst = s.nodes[3].node_id();
    let now = s.now;
    let id = s.nodes[0].send_trace(dst, now);
    s.run(10_000);
    let hops = s.events[0]
        .iter()
        .find_map(|e| match e {
            Event::Trace { msg_id, hops } if *msg_id == id => Some(hops.clone()),
            _ => None,
        })
        .expect("trace-antwort");
    let ids: Vec<_> = hops.iter().map(|h| h.node).collect();
    assert_eq!(
        ids,
        vec![
            s.nodes[1].node_id(),
            s.nodes[2].node_id(),
            s.nodes[3].node_id()
        ]
    );
    assert_eq!(hops[0].rssi_neg, 90);
}

#[test]
fn sos_reaches_everyone_and_forgery_fails() {
    let mut s = Sim::grid(4, 4, 8, lora());
    let now = s.now;
    let pos = Position::from_degrees(50.1109, 8.6821, 9.0, 0);
    s.nodes[5].send_sos(pos, 2, None, now);
    s.run(15_000);
    for i in (0..16).filter(|&i| i != 5) {
        assert!(
            s.events[i].iter().any(
                |e| matches!(e, Event::Sos { sos, .. } if sos.code == 2 && sos.position == pos)
            ),
            "knoten {i}"
        );
    }

    // gefaelschter notruf: position nachtraeglich veraendert
    let mut fake = og_core::wire::Sos::new(
        &og_core::identity::Identity::from_secret([9; 32]),
        [1, 2, 3, 4],
        pos,
        2,
        0,
        None,
    );
    fake.position.lat_e7 += 1;
    let f = wire::frame(
        &Header::new(
            Kind::Sos,
            Prio::SOS,
            [1, 2, 3, 4],
            og_core::identity::NodeId::BROADCAST,
        ),
        &fake.encode(),
    );
    let now = s.now;
    assert!(s.nodes[0].on_frame(1, &f, RxInfo::default(), now).is_err());
}

#[test]
fn lossy_links_still_deliver_with_retry() {
    let mut s = Sim::new(4, 9);
    s.all_contacts();
    let bad = LinkParams {
        loss_permille: 300,
        ..lora()
    };
    // zwei parallele wege 0-1-3 und 0-2-3
    s.connect(0, 1, bad);
    s.connect(1, 3, bad);
    s.connect(0, 2, bad);
    s.connect(2, 3, bad);
    s.run(1_000);
    let mut delivered = 0;
    for k in 0..20 {
        let id = s.send(0, 3, &text(&format!("nachricht {k}")));
        // Wiederholungen nach 30 s und 2,5 min
        s.run(180_000);
        if s.events[0].contains(&Event::Delivered { msg_id: id }) {
            delivered += 1;
        }
    }
    let received = s.messages(3).len();
    assert!(received >= 18, "nur {received}/20 angekommen");
    assert!(delivered >= 14, "nur {delivered}/20 quittiert");
}

#[test]
fn reach_grows_with_retries_like_rings_on_water() {
    let mut s = Sim::chain(17, 11, lora());
    s.send(0, 7, &text("7 hops"));
    s.send(0, 8, &text("8 hops"));
    s.send(0, 16, &text("16 hops"));
    // erster versuch: 7 spruenge
    s.run(15_000);
    assert_eq!(s.messages(7).len(), 1);
    assert!(s.messages(8).is_empty());
    // keine quittung: die wiederholung streut weiter (11, dann 15 spruenge)
    s.run(120_000);
    assert_eq!(s.messages(8).len(), 1);
    assert!(s.messages(16).is_empty(), "mehr als 15 spruenge nie");
}

#[test]
fn learned_route_carries_beyond_the_reach() {
    // 0 - 1 - ... - 9: der erste kontakt braucht die wiederholung (9 spruenge),
    // danach kennt jeder auf dem weg die richtung: die naechste nachricht laeuft
    // gezielt und mit der normalen reichweite von 7 spruengen trotzdem bis ans ende
    let mut s = Sim::chain(10, 12, lora());
    s.send(0, 9, &text("erste"));
    s.run(60_000);
    assert_eq!(s.messages(9).len(), 1);
    let before = s.tx_frames;
    let id = s.send(0, 9, &text("zweite"));
    s.run(12_000);
    assert_eq!(s.messages(9).len(), 2, "ohne wiederholung angekommen");
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));
    // gezielt: ein funkspruch je sprung (plus quittungen), keine flut
    assert!(
        s.tx_frames - before <= 2 * 9 + 2,
        "{} rahmen",
        s.tx_frames - before
    );
}

#[test]
fn overhead_is_34_bytes() {
    let mut s = Sim::chain(2, 10, lora());
    let before = s.tx_bytes;
    s.send(0, 1, &Content::Status(vec![Phrase::new(1)]));
    // nur den ersten rahmen messen
    let frame_len = s.tx_bytes - before;
    assert_eq!(
        frame_len as usize,
        34 + 2,
        "kopf 10 + schloss 8 + tag 16 + typ 1 + code 1"
    );
}

// ------------------------------------------------------------ grosse nachrichten

fn image(n: usize) -> Content {
    use og_core::content::Image;
    Content::Image(Image {
        width: 64,
        height: 32,
        levels: 16,
        color: false,
        dots: false,
        codec: 0,
        data: (0..n).map(|i| (i * 31 % 251) as u8).collect(),
    })
}

fn frames_of(s: &Sim) -> u64 {
    s.tx_frames
}

#[test]
fn big_message_is_split_and_reassembled() {
    let mut s = Sim::chain(4, 21, lora());
    let img = image(1500);
    let id = s.send(0, 3, &img);
    s.run(30_000);
    let got = s.messages(3);
    assert_eq!(got.len(), 1, "genau einmal zusammengesetzt");
    let Event::Message {
        content,
        msg_id,
        hops,
        ..
    } = got[0]
    else {
        unreachable!()
    };
    assert_eq!(content, &img);
    assert_eq!(*msg_id, id, "gleiche ID wie beim Senden");
    assert_eq!(*hops, 3);
    // zugestellt erst, wenn alle teile quittiert sind (genau ein ereignis)
    let delivered: Vec<_> = s.events[0]
        .iter()
        .filter(|e| matches!(e, Event::Delivered { .. }))
        .collect();
    assert_eq!(delivered, vec![&Event::Delivered { msg_id: id }]);
    // weiterleiter haben nach den quittungen nichts mehr gespeichert
    assert!((1..3).all(|i| s.nodes[i].stored() == 0));
    // kein rahmen groesser als MAX_FRAME (eigener zaehler: bytes / rahmen)
    assert!(s.tx_bytes / frames_of(&s) <= wire::MAX_FRAME as u64);

    s.mark_read(3, id);
    s.run(10_000);
    assert!(s.events[0].contains(&Event::Read { msg_id: id }));
}

#[test]
fn big_message_survives_lossy_links() {
    let mut s = Sim::new(3, 22);
    s.all_contacts();
    let bad = LinkParams {
        loss_permille: 200,
        ..lora()
    };
    s.connect(0, 1, bad);
    s.connect(1, 2, bad);
    s.run(1_000);
    let id = s.send(0, 2, &image(2000));
    // Bild: Wiederholungen gleichmaessig alle 30 s (geht nicht ueber LoRa-Module)
    s.run(300_000);
    assert_eq!(s.messages(2).len(), 1);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));
}

#[test]
fn big_message_via_carrier() {
    let mut s = Sim::new(3, 23);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.send(0, 2, &image(900));
    s.run(10_000);
    assert!(s.nodes[1].stored() >= 5, "traeger hat alle teile");
    s.disconnect(0, 1);
    s.skip(2 * H);
    s.connect(1, 2, lora());
    s.run(20_000);
    assert_eq!(s.messages(2).len(), 1);
}

#[test]
fn relays_see_only_fragments() {
    // der weiterleiter bekommt keine nachricht, auch wenn alle teile durch ihn gehen
    let mut s = Sim::chain(3, 24, lora());
    s.send(0, 2, &image(1200));
    s.run(20_000);
    assert!(s.messages(1).is_empty());
    assert_eq!(s.messages(2).len(), 1);
}

#[test]
#[ignore]
fn big_message_loss_statistics() {
    let mut ok = 0;
    for seed in 100..140 {
        let mut s = Sim::new(3, seed);
        s.all_contacts();
        let bad = LinkParams {
            loss_permille: 200,
            ..lora()
        };
        s.connect(0, 1, bad);
        s.connect(1, 2, bad);
        s.run(1_000);
        s.send(0, 2, &image(2000));
        s.run(200_000);
        ok += s.messages(2).len();
    }
    println!("angekommen: {ok}/40");
}

// ------------------------------------------------------------ sicher und suche

fn safes_at(s: &Sim, node: usize) -> Vec<&og_core::wire::Safe> {
    s.events[node]
        .iter()
        .filter_map(|e| match e {
            Event::Safe { safe, .. } => Some(safe),
            _ => None,
        })
        .collect()
}

#[test]
fn safe_reaches_everyone_and_is_signed() {
    let mut s = Sim::grid(4, 4, 11, lora());
    s.send_safe(0, 2, 3, "maria lopez");
    s.run(20_000);
    for n in 1..16 {
        let got = safes_at(&s, n);
        assert_eq!(got.len(), 1, "knoten {n}");
        assert_eq!(
            (got[0].name.as_str(), got[0].status, got[0].people),
            ("maria lopez", 2, 3)
        );
        assert!(got[0].verify().is_ok());
    }
    // jedes handy kennt sie jetzt, ein zweites mal kommt kein ereignis
    assert_eq!(s.nodes[15].safes().len(), 1);
    // eine neuere meldung ersetzt die alte
    s.run(2_000);
    s.send_safe(0, 0, 3, "maria lopez");
    s.run(20_000);
    assert_eq!(safes_at(&s, 15).len(), 2);
    assert_eq!(s.nodes[15].safes()[0].status, 0);
    assert_eq!(s.nodes[15].safes().len(), 1);
}

#[test]
fn forged_safe_is_dropped() {
    use og_core::identity::Identity;
    use og_core::wire::Safe;
    let mut s = Sim::chain(2, 4, lora());
    let mallory = Identity::from_secret([9; 32]);
    let mut fake = Safe::new(&mallory, 0, 0, None, 1000, "maria");
    fake.name = "ben".into(); // name nachtraeglich geaendert
    let h = Header::new(
        Kind::Safe,
        Prio::MESSAGE,
        [1, 2, 3, 4],
        og_core::identity::NodeId::BROADCAST,
    );
    let r = s.nodes[1].on_frame(
        0,
        &wire::frame(&h, &fake.encode()),
        RxInfo::default(),
        s.now,
    );
    assert!(r.is_err());
    assert!(s.nodes[1].safes().is_empty());
}

#[test]
fn seek_finds_an_old_report_and_answers_stay_few() {
    // 0..5 in einer kette, aber zuerst nur 0-1-2 verbunden
    let mut s = Sim::chain(6, 21, lora());
    s.disconnect(2, 3);
    s.send_safe(0, 0, 1, "ben weber");
    s.run(20_000);
    assert_eq!(safes_at(&s, 2).len(), 1);
    assert!(safes_at(&s, 5).is_empty());
    // zwei tage spaeter: speicher abgelaufen, aber 0, 1, 2 kennen ben noch
    s.skip(48 * 3_600_000);
    s.connect(2, 3, lora());
    s.run(5_000);
    assert!(safes_at(&s, 5).is_empty(), "nichts mehr im speicher");
    let before = s.tx_frames;
    s.seek(5, "Weber");
    s.run(30_000);
    let got = safes_at(&s, 5);
    assert_eq!(got.len(), 1);
    assert_eq!(got[0].name, "ben weber");
    // drei handys kennen ben, aber nur wenige senden die meldung erneut
    let seeks = s.events[0]
        .iter()
        .filter(|e| matches!(e, Event::Seek { .. }))
        .count();
    assert_eq!(seeks, 1, "die suche kommt bei ben an");
    let used = s.tx_frames - before;
    // suche: 6 handys; antwort: hoechstens zwei laufen durch das netz
    assert!(used <= 6 + 2 * 6, "{used} rahmen");
    // zu kurze suche
    assert!(s.nodes[5].send_seek("b", s.now).is_err());
}

#[test]
fn many_know_the_report_but_only_one_or_two_answer() {
    // 5x5-gitter, alle kennen anna; knoten 25 kommt spaeter an der ecke dazu
    let mut s = Sim::new(26, 31);
    for y in 0..5 {
        for x in 0..5 {
            let i = y * 5 + x;
            if x < 4 {
                s.connect(i, i + 1, lora());
            }
            if y < 4 {
                s.connect(i, i + 5, lora());
            }
        }
    }
    s.send_safe(12, 1, 0, "anna");
    s.run(30_000);
    s.skip(30 * 3_600_000);
    s.connect(24, 25, lora());
    s.run(5_000);
    s.seek(25, "anna");
    s.run(60_000);
    assert_eq!(safes_at(&s, 25).len(), 1, "gefunden");
    // wie oft wurde die meldung erneut ausgesendet? (verschiedene ids beim suchenden)
    let echoes: std::collections::BTreeSet<[u8; 4]> = s.events[24]
        .iter()
        .chain(s.events[25].iter())
        .filter_map(|e| match e {
            Event::Safe { msg_id, .. } => Some(*msg_id),
            _ => None,
        })
        .collect();
    let told = (0..25)
        .filter(|&n| s.events[n].iter().any(|e| matches!(e, Event::Seek { .. })))
        .count();
    assert!(
        told >= 20,
        "die suche erreicht fast alle (sprunggrenze 7): {told}"
    );
    assert!(echoes.len() <= 2, "{} antworten", echoes.len());
}

// ---------------------------------------------------------------- gefunden / lagekarte

#[test]
fn found_reaches_everyone_once() {
    let mut s = Sim::grid(4, 4, 21, lora());
    s.found(0, 15);
    s.run(20_000);
    let me = s.nodes[15].public();
    for (n, ev) in s.events.iter().enumerate().skip(1) {
        let got: Vec<_> = ev
            .iter()
            .filter(|e| matches!(e, Event::Found { .. }))
            .collect();
        assert_eq!(got.len(), 1, "knoten {n}");
        let Event::Found { found, .. } = got[0] else {
            unreachable!()
        };
        assert_eq!(found.found, me);
        assert!(found.verify().is_ok());
    }
    // ein zweiter retter meldet dieselbe person: niemand flutet erneut
    let f0 = s.tx_frames;
    s.found(5, 15);
    s.run(20_000);
    assert!(
        s.tx_frames - f0 <= 6,
        "nur die direkten nachbarn hoeren es: {}",
        s.tx_frames - f0
    );
    assert_eq!(s.nodes[3].founds().len(), 1);
    assert_eq!(s.nodes[3].founds()[0].finder, s.nodes[0].public());
}

#[test]
fn marks_and_votes_are_counted_everywhere() {
    use og_core::wire::mark_kind;
    let mut s = Sim::grid(4, 4, 22, lora());
    let w = s.mark(0, mark_kind::WATER, 50.11, 8.68);
    s.run(20_000);
    for (n, ev) in s.events.iter().enumerate().skip(1) {
        assert_eq!(
            ev.iter()
                .filter(|e| matches!(e, Event::Mark { .. }))
                .count(),
            1,
            "knoten {n}"
        );
    }
    let m = &s.nodes[15].marks(s.now)[0];
    assert_eq!(
        (m.id, m.mark.kind, m.yes, m.no),
        (w, mark_kind::WATER, 1, 0),
        "wer setzt, bestaetigt"
    );
    assert!((m.mark.position.lat() - 50.11).abs() < 1e-6);
    s.vote(5, w, false);
    s.vote(9, w, true);
    s.run(20_000);
    let m = &s.nodes[15].marks(s.now)[0];
    assert_eq!((m.yes, m.no, m.mine), (2, 1, None));
    assert_eq!(s.nodes[5].marks(s.now)[0].mine, Some(false));
    // meinung geaendert: die neuere stimme zaehlt
    s.run(2_000);
    s.vote(5, w, true);
    s.run(20_000);
    let m = &s.nodes[15].marks(s.now)[0];
    assert_eq!((m.yes, m.no), (3, 0));
    // unbekannte art wird abgelehnt
    assert!(s.nodes[0]
        .send_mark(99, Position::from_degrees(0.0, 0.0, 1.0, 0), s.now)
        .is_err());
}

#[test]
fn marks_outlive_the_24h_store_and_expire_by_kind() {
    use og_core::wire::mark_kind;
    let mut s = Sim::new(3, 23);
    s.all_contacts();
    s.connect(0, 1, lora());
    s.run(500);
    s.mark(0, mark_kind::SHELTER, 50.0, 8.0); // 72 h
    s.mark(0, mark_kind::FIRE, 50.0, 8.1); // 6 h
    s.run(10_000);
    assert_eq!(s.nodes[1].marks(s.now).len(), 2);
    // 30 h spaeter: knoten 2 taucht neben 1 auf (0 ist weg)
    s.disconnect(0, 1);
    for _ in 0..30 {
        s.skip(H);
    }
    s.connect(1, 2, lora());
    s.run(10_000);
    let got = s.nodes[2].marks(s.now);
    assert_eq!(got.len(), 1, "feuer ist abgelaufen, unterkunft gilt noch");
    assert_eq!(got[0].mark.kind, mark_kind::SHELTER);
    for _ in 0..43 {
        s.skip(H);
    }
    assert!(s.nodes[2].marks(s.now).is_empty(), "nach 72 h weg");
}

// ---------------------------------------------------------------- schutzmodus

#[test]
fn protect_hidden_receives_but_never_relays_or_acks() {
    use og_core::mesh::Protect;
    let mut s = Sim::chain(3, 31, lora());
    s.nodes[1].cfg.set_protect(Protect::Hidden);
    // 1 empfaengt, quittiert aber nicht
    let id = s.send(0, 1, &text("hallo"));
    s.run(10_000);
    assert_eq!(s.messages(1).len(), 1);
    assert!(!s.events[0]
        .iter()
        .any(|e| matches!(e, Event::Delivered { msg_id } if *msg_id == id)));
    // 0 -> 2 geht nicht ueber den unsichtbaren
    s.send(0, 2, &text("ueber 1?"));
    s.run(30_000);
    assert!(s.messages(2).is_empty());
    assert_eq!(s.nodes[1].stored(), 0, "bewahrt nichts fuer andere auf");
}

#[test]
fn protect_quiet_relays_but_does_not_answer_seeks() {
    use og_core::mesh::Protect;
    // 1 kennt marias meldung schon laenger als der speicher haelt; 2 sucht
    let answers = |p: Protect| {
        let mut s = Sim::new(3, 32);
        s.all_contacts();
        s.connect(0, 1, lora());
        s.run(500);
        s.send_safe(0, 0, 0, "maria");
        s.run(10_000);
        s.disconnect(0, 1);
        s.skip(25 * H);
        s.nodes[1].cfg.set_protect(p);
        s.connect(1, 2, lora());
        s.run(2_000);
        s.seek(2, "maria");
        s.run(20_000);
        s.nodes[2].safes().len()
    };
    assert_eq!(answers(Protect::Normal), 1);
    assert_eq!(answers(Protect::Quiet), 0);

    // nachrichten werden weiter weitergeleitet und quittiert
    let mut s = Sim::chain(3, 33, lora());
    s.nodes[1].cfg.set_protect(Protect::Quiet);
    let id = s.send(0, 2, &text("durch den leisen"));
    s.run(10_000);
    assert_eq!(s.messages(2).len(), 1);
    assert!(s.events[0]
        .iter()
        .any(|e| matches!(e, Event::Delivered { msg_id } if *msg_id == id)));
}

/// Wie lange braucht ein Notruf durch eine volle Leitung?
fn sos_delay(mode: Airtime) -> u64 {
    let mut s = Sim::chain(5, 21, lora());
    s.airtime = mode;
    // 40 nachrichten von 0 an 4 stauen sich (lora: ~0,3 s je spruch und sprung)
    for k in 0..40 {
        s.send(
            0,
            4,
            &text(&format!("lagebericht nummer {k}, alles ruhig hier")),
        );
    }
    let t0 = s.now;
    s.sos(0, 1);
    while !s.events[4].iter().any(|e| matches!(e, Event::Sos { .. })) {
        s.run(100);
        assert!(s.now - t0 < 120_000, "notruf kam nie an");
    }
    s.now - t0
}

#[test]
fn sos_overtakes_queued_messages() {
    let fifo = sos_delay(Airtime::Fifo);
    let prio = sos_delay(Airtime::Prio);
    assert!(fifo > 10_000, "stau zu klein fuer den vergleich: {fifo} ms");
    // ein laufender spruch wird nicht unterbrochen: je sprung bleibt etwas wartezeit
    assert!(
        prio * 3 < fifo && prio < 4_000,
        "vorrang: {prio} ms, reihenfolge: {fifo} ms"
    );
}

#[test]
fn brake_limits_one_flooding_phone_not_the_others() {
    let run = |brake: bool| {
        let mut s = Sim::grid(
            4,
            4,
            22,
            LinkParams {
                ms_per_byte: 0.05,
                latency_ms: 30,
                ..lora()
            },
        );
        if !brake {
            for n in &mut s.nodes {
                n.cfg.relay_per_s = 1_000_000;
                n.cfg.relay_burst = 1_000_000;
            }
        }
        let before = s.tx_frames;
        // knoten 0 schickt 600 nachrichten auf einmal quer durchs netz
        for k in 0..600 {
            s.send(0, 15, &text(&format!("spam {k}")));
        }
        s.send(12, 3, &text("echte nachricht"));
        s.run(5_000);
        let braked: u64 = s.nodes.iter().map(|n| n.braked).sum();
        (s.tx_frames - before, braked, s.messages(3).len())
    };
    let (open, b0, got0) = run(false);
    let (held, b1, got1) = run(true);
    assert_eq!(b0, 0);
    assert!(b1 > 0);
    assert!(held * 2 < open, "gebremst {held} rahmen, offen {open}");
    assert_eq!((got0, got1), (1, 1), "die anderen kommen trotzdem durch");
}

#[test]
fn repeated_sos_from_one_sender_is_shown_but_not_reflooded() {
    let mut s = Sim::chain(4, 23, lora());
    for _ in 0..5 {
        s.sos(0, 1);
        s.run(2_000);
    }
    let count = |s: &Sim, i: usize| {
        s.events[i]
            .iter()
            .filter(|e| matches!(e, Event::Sos { .. }))
            .count()
    };
    assert_eq!(count(&s, 1), 5, "der nachbar sieht jeden");
    assert_eq!(count(&s, 3), 1, "weiter weg nur der erste in 20 s");
    s.run(20_000);
    s.sos(0, 1);
    s.run(5_000);
    assert_eq!(count(&s, 3), 2, "nach der pause wieder weitergeleitet");
}

#[test]
fn handed_only_when_a_neighbour_got_it() {
    let mut s = Sim::new(3, 31);
    s.all_contacts();
    // allein: die Nachricht wartet
    let id = s.send(0, 2, &text("hallo"));
    s.run(5_000);
    assert!(!s.events[0]
        .iter()
        .any(|e| matches!(e, Event::Handed { .. })));
    // ein Nachbar kommt: beim Abgleich geht sie raus, genau ein Ereignis je Verbindung
    s.connect(0, 1, lora());
    s.run(10_000);
    let handed: Vec<_> = s.events[0]
        .iter()
        .filter(|e| matches!(e, Event::Handed { msg_id, .. } if *msg_id == id))
        .collect();
    assert_eq!(handed.len(), 1, "{handed:?}");
    // weiter bis zum Empfaenger: zugestellt, kein weiteres Handed von 0
    s.connect(1, 2, lora());
    s.run(60_000);
    assert!(s.events[0].contains(&Event::Delivered { msg_id: id }));
    assert_eq!(
        s.events[0]
            .iter()
            .filter(|e| matches!(e, Event::Handed { .. }))
            .count(),
        1
    );
}

#[test]
fn handed_for_a_big_message_names_the_whole() {
    let mut s = Sim::chain(2, 32, lora());
    let big = image(900);
    let before = s.tx_frames;
    let id = s.send(0, 1, &big);
    s.run(30_000);
    assert!(s.tx_frames - before > 3, "fragmentiert");
    let ids: Vec<_> = s.events[0]
        .iter()
        .filter_map(|e| match e {
            Event::Handed { msg_id, .. } => Some(*msg_id),
            _ => None,
        })
        .collect();
    assert_eq!(ids, vec![id]);
}

// ------------------------------------------------------------ kanaele (gruppen, punkt 10)

fn channel_events(s: &Sim, node: usize) -> Vec<(og_core::identity::NodeId, Vec<u8>, u8)> {
    s.events[node]
        .iter()
        .filter_map(|e| match e {
            Event::Channel { ch, body, hops, .. } => Some((*ch, body.clone(), *hops)),
            _ => None,
        })
        .collect()
}

#[test]
fn channel_reaches_all_listeners_through_strangers() {
    use og_core::identity::NodeId;
    let ch = NodeId([0x12, 0x34, 0x56]);
    // 0 - 1 - 2 - 3 - 4: 0, 2 und 4 sind in der Gruppe, 1 und 3 nicht
    let mut s = Sim::chain(5, 41, lora());
    for i in [0, 2, 4] {
        s.nodes[i].set_channels([ch]);
    }
    let body = b"verschluesselt, nur fuer die gruppe".to_vec();
    let now = s.now;
    let id = s.nodes[0]
        .send_channel(ch, &body, Prio::MESSAGE, None, now)
        .unwrap();
    s.pump(0);
    s.run(20_000);
    for i in [2, 4] {
        let got = channel_events(&s, i);
        assert_eq!(got.len(), 1, "knoten {i}: {got:?}");
        assert_eq!(got[0].0, ch);
        assert_eq!(got[0].1, body);
    }
    assert_eq!(channel_events(&s, 4)[0].2, 4);
    // fremde und der absender selbst bekommen nichts
    for i in [0, 1, 3] {
        assert!(channel_events(&s, i).is_empty(), "knoten {i}");
    }
    // unterwegs: genau ein Handed fuer das Ganze
    assert_eq!(
        s.events[0]
            .iter()
            .filter(|e| matches!(e, Event::Handed { msg_id, .. } if *msg_id == id))
            .count(),
        1
    );
}

#[test]
fn channel_big_message_is_reassembled_and_carried_later() {
    use og_core::identity::NodeId;
    let ch = NodeId([0xab, 0xcd, 0x01]);
    let mut s = Sim::new(3, 42);
    s.nodes[2].set_channels([ch]);
    let body: Vec<u8> = (0..1500u32).map(|i| (i * 7) as u8).collect();
    let now = s.now;
    s.nodes[0]
        .send_channel(ch, &body, Prio::BACKGROUND, None, now)
        .unwrap();
    s.pump(0);
    s.run(5_000);
    // 0 trifft 1, spaeter trifft 1 die 2: gespeichert und weitergetragen
    s.connect(0, 1, lora());
    s.run(60_000);
    s.disconnect(0, 1);
    s.connect(1, 2, lora());
    s.run(120_000);
    let got = channel_events(&s, 2);
    assert_eq!(got.len(), 1, "{got:?}");
    assert_eq!(got[0].1, body);
}

#[test]
fn extra_state_survives_restart() {
    let mut s = Sim::new(1, 43);
    s.nodes[0].extra = vec![1, 2, 3, 4];
    s.restart(0);
    assert_eq!(s.nodes[0].extra, vec![1, 2, 3, 4]);
}

// ---------------------------------------------------------------- vorrang und alte meldungen

fn near() -> og_core::mesh::RxInfo {
    og_core::mesh::RxInfo {
        rssi: -60,
        snr_q: 20,
        transport: 0,
    }
}

#[test]
fn sos_priority_is_only_for_real_sos() {
    use og_core::identity::NodeId;
    use og_core::wire::{self, Header, Kind, Prio};
    let mut s = Sim::new(1, 7);
    let now = s.now;
    s.nodes[0].link_up(77, now);
    for i in 0..5000u32 {
        let h = Header::new(
            Kind::Data,
            Prio::SOS,
            (i + 1).to_be_bytes(),
            NodeId([1, 2, 3]),
        );
        let f = wire::frame(&h, &[7u8; 150]);
        assert_eq!(Header::decode(&f).unwrap().0.prio, Prio::MESSAGE);
        s.nodes[0].on_frame(77, &f, near(), now).unwrap();
    }
    assert!(s.nodes[0].braked >= 4_800, "{}", s.nodes[0].braked);
    // ein echter Notruf behaelt ihn, egal was im Kopf steht
    let h = Header::new(Kind::Sos, Prio::BACKGROUND, [1; 4], NodeId::BROADCAST);
    assert_eq!(
        Header::decode(&wire::frame(&h, &[])).unwrap().0.prio,
        Prio::SOS
    );
}

/// Ersten Rundspruch eines Knotens mitschneiden.
fn record(s: &mut Sim) -> Vec<u8> {
    s.nodes[0]
        .take_actions()
        .into_iter()
        .find_map(|a| match a {
            og_core::mesh::Action::Broadcast { frame, .. } => Some(frame),
            _ => None,
        })
        .unwrap()
}

#[test]
fn replayed_old_reports_are_ignored() {
    const DAY: u64 = 86_400_000;
    let mut s = Sim::new(2, 9);
    let now = s.now;
    let (me, pos) = (
        s.nodes[1].public(),
        Position::from_degrees(50.0, 8.0, 10.0, 0),
    );
    let mut got = vec![];
    s.nodes[0].send_sos(pos, 1, None, now);
    got.push((record(&mut s), 2 * DAY, 4 * DAY));
    s.nodes[0].send_safe(0, 1, None, "anna", now);
    got.push((record(&mut s), 6 * DAY, 8 * DAY));
    s.nodes[0].send_found(me, now);
    got.push((record(&mut s), 2 * DAY, 4 * DAY));
    s.nodes[0].send_coming(me, 10, None, "anna", now);
    got.push((record(&mut s), DAY / 2, 2 * DAY));
    for (i, (f, ok, old)) in got.into_iter().enumerate() {
        s.nodes[1].take_events();
        s.nodes[1].on_frame(5, &f, near(), now + old).unwrap();
        assert!(s.nodes[1].take_events().is_empty(), "alt, meldung {i}");
        // dieselbe Meldung rechtzeitig bei einem anderen Handy: gilt
        let mut other = s.nodes[1].fresh(Box::new(og_core::util::TestRng(1)));
        other.on_frame(5, &f, near(), now + ok).unwrap();
        assert_eq!(other.take_events().len(), 1, "gueltig, meldung {i}");
        // innerhalb der Frist noch einmal abgespielt: kein zweiter Alarm
        if i == 0 {
            other.tick(now + ok + 25 * 3_600_000 - DAY / 2);
            other.on_frame(5, &f, near(), now + ok + DAY / 2).unwrap();
            assert!(other.take_events().is_empty(), "wiederholter notruf");
        }
    }
}

#[test]
fn sos_from_a_fast_clock_still_counts() {
    let mut s = Sim::new(2, 9);
    let now = s.now;
    let pos = Position::from_degrees(50.0, 8.0, 10.0, 0);
    s.nodes[0].send_sos(pos, 1, None, now + 400 * 86_400_000);
    let f = record(&mut s);
    s.nodes[1].on_frame(5, &f, near(), now).unwrap();
    assert_eq!(s.nodes[1].take_events().len(), 1);
    // Uhr gestellt: die naechste Wiederholung (scheinbar aelter) kommt auch an
    s.nodes[0].send_sos(pos, 1, None, now + 300_000);
    let f = record(&mut s);
    s.nodes[1].on_frame(5, &f, near(), now + 300_000).unwrap();
    assert_eq!(s.nodes[1].take_events().len(), 1);
}

// ---------------------------------------------------------------- loeschen und blockieren

/// Bluetooth: schnell, ohne Verluste.
fn fast() -> LinkParams {
    LinkParams {
        rssi: -60,
        ms_per_byte: 0.01,
        ..LinkParams::default()
    }
}

/// Text, der sich kaum packen laesst: geht in mehreren Stuecken raus.
fn long() -> String {
    let mut x = 88_172_645u32;
    (0..600)
        .map(|_| {
            x ^= x << 13;
            x ^= x >> 17;
            x ^= x << 5;
            char::from(b'a' + (x % 26) as u8)
        })
        .collect()
}

/// 0 kennt 1, aber 1 kennt 0 nicht (mehr): nichts kommt an, und bei 0 steht
/// nie "angekommen", auch nicht nach Wiederholungen und bei grossen Nachrichten.
#[test]
fn blocked_and_removed_senders_get_no_receipt() {
    for block in [true, false] {
        for relay in [true, false] {
            let cfg = og_core::mesh::Config {
                relay,
                ..Default::default()
            };
            let mut s = Sim::with_config(2, 11, cfg);
            s.all_contacts();
            s.connect(0, 1, fast());
            let (a, b) = (s.nodes[0].public(), s.nodes[1].public());
            s.send(0, 1, &text("vorher"));
            s.run(2_000);
            assert_eq!(s.messages(1).len(), 1);
            if block {
                s.nodes[1].set_blocked(a, true);
            } else {
                s.nodes[1].remove_contact(&a);
            }
            let done = |s: &Sim| {
                s.events[0]
                    .iter()
                    .filter(|e| matches!(e, Event::Delivered { .. }))
                    .count()
            };
            let before = done(&s);
            s.send(0, 1, &text("kurz"));
            s.send(0, 1, &text(&long()));
            s.run(20 * 60_000);
            assert_eq!(s.messages(1).len(), 1, "blockiert {block}, relay {relay}");
            assert_eq!(done(&s), before, "blockiert {block}, relay {relay}");
            // der Notruf kommt durch
            let now = s.now;
            s.nodes[0].send_sos(Position::from_degrees(50.0, 8.0, 10.0, 0), 1, None, now);
            s.run(2_000);
            assert!(s.events[1].iter().any(|e| matches!(e, Event::Sos { .. })));
            // wieder zugelassen: Neues kommt an und wird quittiert
            s.nodes[1].set_blocked(a, false);
            s.send(0, 1, &text("wieder da"));
            s.send(1, 0, &text("ja"));
            s.run(5_000);
            assert!(s
                .messages(1)
                .iter()
                .any(|c| format!("{c:?}").contains("wieder da")));
            assert!(done(&s) > before);
            let _ = b;
        }
    }
}

#[test]
fn removing_a_contact_drops_what_was_still_waiting() {
    let mut s = Sim::new(2, 12);
    s.all_contacts();
    s.send(0, 1, &text("kurz"));
    s.send(0, 1, &text(&long()));
    let waiting = s.nodes[0].stored();
    assert!(waiting > 2, "{waiting}");
    let b = s.nodes[1].public();
    s.nodes[0].remove_contact(&b);
    assert_eq!(s.nodes[0].stored(), 0);
}

#[test]
fn state_is_only_written_when_something_changed() {
    let mut s = Sim::new(2, 13);
    s.all_contacts();
    let now = s.now;
    assert!(s.nodes[0].save_state_if_changed(now).is_some());
    assert!(s.nodes[0].save_state_if_changed(now + 1000).is_none());
    s.send(0, 1, &text("neu"));
    let d = s.nodes[0].save_state_if_changed(now + 2000).unwrap();
    assert!(s.nodes[0].save_state_if_changed(now + 3000).is_none());
    let mut again = s.nodes[0].fresh(Box::new(og_core::util::TestRng(1)));
    again.load_state(&d, now + 3000).unwrap();
    assert_eq!(again.stored(), 1);
}
