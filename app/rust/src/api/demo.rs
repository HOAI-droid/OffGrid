//! Bruecke zur App: ein Demo-Mesh im Speicher (og-core `Sim`), in dem "ich"
//! mit simulierten Kontakten schreibe. Echte Verschluesselung, echte
//! Weiterleitung, echte Quittungen – nur das Funkgeraet ist simuliert.
//!
//! Aufbau:  ich -- ben -- anna      (anna ist 2 Hops entfernt)
//!           \-- cara -- camp       (camp 2 Hops ueber cara)

use crate::api::bots::{self, Topic};
use crate::api::content::{self as ct, Payload};
use flutter_rust_bridge::frb;
use og_core::content::{Content, Position};
use og_core::identity::Logo;
use og_core::mesh::Event;
use og_core::sim::{LinkParams, Sim};

/// Ein Kontakt, wie ihn die App anzeigt.
#[derive(Clone, Debug)]
pub struct Peer {
    pub index: u32,
    pub name: String,
    /// z. B. "anna#9b6e"
    pub handle: String,
    pub fingerprint: String,
    pub logo_style: u8,
    pub logo_variant: u16,
    /// Hops ueber das Mesh, 0 = ich selbst
    pub hops: u8,
}

/// Art eines Mesh-Ereignisses.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum MeshEventKind {
    /// Nachricht an mich angekommen.
    Message,
    /// Meine Nachricht ist beim Empfaenger (verschluesselte Quittung).
    Delivered,
    /// Meine Nachricht wurde gelesen.
    Read,
    /// Gegenueber tippt (Bot denkt nach) - nur Demo.
    Typing,
    /// Notruf im Netz.
    Sos,
    /// Sicherheitsmeldung (`payload` = Safe).
    Safe,
    /// Personensuche (`payload` = Seek).
    Seek,
}

/// Was im Mesh passiert ist (fuer die Chat-Ansicht).
#[derive(Clone, Debug)]
pub struct MeshEvent {
    pub kind: MeshEventKind,
    pub peer: u32,
    pub msg_id: u32,
    pub text: String,
    pub hops: u8,
    /// Bei `Message` und `Sos`: der volle Inhalt.
    pub payload: Option<Payload>,
}

impl MeshEvent {
    fn new(kind: MeshEventKind, peer: u32, msg_id: u32) -> Self {
        Self {
            kind,
            peer,
            msg_id,
            text: String::new(),
            hops: 0,
            payload: None,
        }
    }
}

/// Groessen einer gesendeten Nachricht.
#[derive(Clone, Debug)]
pub struct SendInfo {
    pub msg_id: u32,
    pub text_bytes: u32,
    pub packed_bytes: u32,
    /// Bytes auf der Luft inkl. Kopf, Hinweis, Tag.
    pub wire_bytes: u32,
}

/// Funk-Statistik des Demo-Mesh.
#[derive(Clone, Debug)]
pub struct MeshStats {
    pub now_ms: u64,
    pub tx_frames: u64,
    pub tx_bytes: u64,
    pub stored: u32,
}

struct Bot {
    node: usize,
    /// (antwortzeitpunkt, inhalt)
    queue: Vec<(u64, Content)>,
    /// (lesezeitpunkt, msg_id)
    reads: Vec<(u64, [u8; 4])>,
    turn: usize,
}

const NAMES: [&str; 5] = ["ich", "ben", "anna", "cara", "camp"];
const LOGOS: [(u8, u16); 5] = [
    (0, 0x5a21),
    (8, 0xb31c),
    (6, 0x9b6e),
    (7, 0x2e77),
    (11, 0x5a21),
];

#[frb(opaque)]
pub struct DemoMesh {
    sim: Sim,
    bots: Vec<Bot>,
    pending: Vec<MeshEvent>,
    /// Sprache der Bot-Antworten (de, en, es, fr, pt, tr).
    lang: String,
}

fn id32(id: [u8; 4]) -> u32 {
    u32::from_be_bytes(id)
}

impl DemoMesh {
    #[frb(sync)]
    pub fn new(seed: u64) -> DemoMesh {
        let mut sim = Sim::new(NAMES.len(), seed);
        sim.all_contacts();
        let ble = LinkParams {
            rssi: -70,
            latency_ms: 30,
            ms_per_byte: 0.05,
            loss_permille: 0,
        };
        let lora = LinkParams {
            rssi: -112,
            latency_ms: 40,
            ms_per_byte: 4.5,
            loss_permille: 20,
        };
        sim.connect(0, 1, ble);
        sim.connect(1, 2, lora);
        sim.connect(0, 3, ble);
        sim.connect(3, 4, lora);
        sim.run(500);
        // im demo-netz haben sich schon zwei gemeldet
        sim.send_safe(2, 0, 2, "anna");
        sim.send_safe(4, 2, 14, "camp nordtor");
        // Lagekarte: ein paar Punkte rund um Frankfurt
        {
            use og_core::wire::mark_kind as k;
            let w = sim.mark(2, k::WATER, 50.1150, 8.6950);
            sim.mark(4, k::FLOOD, 50.1040, 8.6720);
            sim.mark(3, k::MEETING, 50.1185, 8.6790);
            sim.run(3000);
            sim.vote(4, w, true);
        }
        let bots = (1..NAMES.len())
            .map(|node| Bot {
                node,
                queue: vec![],
                reads: vec![],
                turn: 0,
            })
            .collect();
        DemoMesh {
            sim,
            bots,
            pending: vec![],
            lang: "de".into(),
        }
    }

    /// Sprache der Antworten der Demo-Kontakte (de, en, es, fr, pt, tr; sonst englisch).
    #[frb(sync)]
    pub fn set_lang(&mut self, lang: String) {
        self.lang = lang;
    }

    #[frb(sync)]
    pub fn peers(&self) -> Vec<Peer> {
        const HOPS: [u8; 5] = [0, 1, 2, 1, 2];
        (0..NAMES.len())
            .map(|i| {
                let p = self.sim.nodes[i].public();
                let l = Logo::new(LOGOS[i].0, LOGOS[i].1 & 0x0fff).expect("logo");
                Peer {
                    index: i as u32,
                    name: NAMES[i].into(),
                    handle: p.handle(NAMES[i]),
                    fingerprint: p.fingerprint(),
                    logo_style: l.style,
                    logo_variant: l.variant,
                    hops: HOPS[i],
                }
            })
            .collect()
    }

    /// Text an Kontakt `peer` senden (komprimiert, verschluesselt, ins Mesh).
    #[frb(sync)]
    pub fn send_text(&mut self, peer: u32, text: String) -> SendInfo {
        let (raw, packed) = og_core::pack::sizes(&text);
        let c = Content::Text(text);
        let body = c.encode().len();
        let id = self.sim.send(0, peer as usize, &c);
        SendInfo {
            msg_id: id32(id),
            text_bytes: raw as u32,
            packed_bytes: packed as u32,
            // kopf 10 + hinweis 2 + tag 16 + inhalt
            wire_bytes: (28 + body) as u32,
        }
    }

    /// Beliebigen Inhalt senden (Umfrage, Position, Foto, Sprache ...).
    #[frb(sync)]
    pub fn send(&mut self, peer: u32, payload: Payload) -> anyhow::Result<SendInfo> {
        let c = ct::to_content(&payload)?;
        let body = c.encode().len();
        let id = self.sim.send(0, peer as usize, &c);
        let frames = (28 + body).div_ceil(og_core::wire::MAX_FRAME) as u32;
        Ok(SendInfo {
            msg_id: id32(id),
            text_bytes: 0,
            packed_bytes: body as u32,
            wire_bytes: (28 + body) as u32 + frames.saturating_sub(1) * 16,
        })
    }

    /// Notruf an alle.
    #[frb(sync)]
    pub fn send_sos(&mut self, lat: f64, lon: f64, acc_m: f64, code: u8) -> u32 {
        let now = self.sim.now;
        let id = self.sim.nodes[0].send_sos(Position::from_degrees(lat, lon, acc_m, 0), code, now);
        id32(id)
    }

    /// "Ich bin in Sicherheit" an alle (ohne Position im Demo).
    #[frb(sync)]
    pub fn send_safe(&mut self, status: u8, people: u8, name: String) -> u32 {
        id32(self.sim.send_safe(0, status, people, &name))
    }

    /// Punkt auf die Lagekarte setzen.
    #[frb(sync)]
    pub fn send_mark(&mut self, kind: u8, lat: f64, lon: f64) -> anyhow::Result<u32> {
        let now = self.sim.now;
        let pos = og_core::content::Position::from_degrees(lat, lon, 30.0, 0);
        let id = self.sim.nodes[0].send_mark(kind, pos, now).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.sim.run(10);
        Ok(id32(id))
    }

    /// Stimme zu einem Punkt.
    #[frb(sync)]
    pub fn vote(&mut self, mark: u32, yes: bool) -> anyhow::Result<()> {
        let now = self.sim.now;
        self.sim.nodes[0].vote(mark.to_be_bytes(), yes, now).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.sim.run(10);
        Ok(())
    }

    /// Gueltige Punkte der Lagekarte.
    #[frb(sync)]
    pub fn marks(&self) -> Vec<crate::api::radio::MapMark> {
        self.sim.nodes[0].marks(self.sim.now).into_iter().map(crate::api::radio::map_mark).collect()
    }

    /// Personensuche.
    #[frb(sync)]
    pub fn send_seek(&mut self, query: String) -> anyhow::Result<u32> {
        let now = self.sim.now;
        let id = self.sim.nodes[0].send_seek(&query, now).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.sim.run(10);
        Ok(id32(id))
    }

    /// Alle bekannten Sicherheitsmeldungen, neueste zuerst.
    #[frb(sync)]
    pub fn safes(&self) -> Vec<Payload> {
        self.sim.nodes[0].safes().into_iter().map(ct::from_safe).collect()
    }

    /// Ich habe die Nachricht gelesen -> Lesequittung ins Mesh.
    #[frb(sync)]
    pub fn mark_read(&mut self, msg_id: u32) {
        self.sim.mark_read(0, msg_id.to_be_bytes());
    }

    /// Simulation `ms` Millisekunden weiterlaufen lassen; liefert neue Ereignisse fuer mich.
    #[frb(sync)]
    pub fn step(&mut self, ms: u64) -> Vec<MeshEvent> {
        let end = self.sim.now + ms;
        while self.sim.now < end {
            self.sim.run(50);
            self.bots_act();
            self.collect();
        }
        std::mem::take(&mut self.pending)
    }

    #[frb(sync)]
    pub fn stats(&self) -> MeshStats {
        MeshStats {
            now_ms: self.sim.now,
            tx_frames: self.sim.tx_frames,
            tx_bytes: self.sim.tx_bytes,
            stored: self.sim.nodes.iter().map(|n| n.stored() as u32).sum(),
        }
    }

    fn collect(&mut self) {
        let now = self.sim.now;
        // was bei den bots ankam -> lesen und antworten planen
        for b in &mut self.bots {
            for e in std::mem::take(&mut self.sim.events[b.node]) {
                let Event::Message {
                    msg_id, content, ..
                } = e
                else {
                    continue;
                };
                b.reads.push((now + 1500, msg_id));
                let r = match content {
                    Content::Text(t) => {
                        Content::Text(bots::reply_text(NAMES[b.node], b.turn, &t, &self.lang))
                    }
                    Content::Poll { id, options, .. } => Content::Vote {
                        id,
                        choice: ((b.node + b.turn) % options.len().max(1)) as u8,
                    },
                    Content::Vote { .. } => continue,
                    Content::Meet { .. } => {
                        Content::Text(bots::reply_topic(Topic::Meet, &self.lang))
                    }
                    Content::Position(_) => {
                        Content::Text(bots::reply_topic(Topic::Position, &self.lang))
                    }
                    Content::Image(_) => Content::Text(bots::reply_topic(Topic::Photo, &self.lang)),
                    Content::Voice { .. } => {
                        Content::Text(bots::reply_topic(Topic::Voice, &self.lang))
                    }
                    Content::Sensor(_) => {
                        Content::Text(bots::reply_topic(Topic::Sensor, &self.lang))
                    }
                    Content::Sticker(n) => Content::Sticker(n),
                    Content::Status(ps) => match bots::reply_phrases(&ps, &self.lang) {
                        Some(r) => r,
                        None => continue,
                    },
                    _ => continue,
                };
                b.turn += 1;
                let delay = if let Content::Text(t) = &r {
                    40 * t.len() as u64
                } else {
                    400
                };
                b.queue.push((now + 2500 + delay, r));
                self.pending
                    .push(MeshEvent::new(MeshEventKind::Typing, b.node as u32, 0));
            }
        }
        let pubs: Vec<_> = self.sim.nodes.iter().map(|n| n.public()).collect();
        for e in std::mem::take(&mut self.sim.events[0]) {
            match e {
                Event::Message {
                    from,
                    msg_id,
                    content,
                    hops,
                } => {
                    let peer = pubs.iter().position(|p| *p == from).unwrap_or(0) as u32;
                    let p = ct::from_content(content);
                    let text = ct::payload_summary(&p);
                    self.pending.push(MeshEvent {
                        kind: MeshEventKind::Message,
                        peer,
                        msg_id: id32(msg_id),
                        text,
                        hops,
                        payload: Some(p),
                    });
                }
                Event::Sos { msg_id, sos, hops } => {
                    let peer = pubs.iter().position(|p| *p == sos.sender).unwrap_or(0) as u32;
                    let p = ct::from_sos(&sos);
                    self.pending.push(MeshEvent {
                        kind: MeshEventKind::Sos,
                        peer,
                        msg_id: id32(msg_id),
                        text: ct::payload_summary(&p),
                        hops,
                        payload: Some(p),
                    });
                }
                Event::Safe { msg_id, safe, hops } => {
                    let peer = pubs.iter().position(|p| *p == safe.sender).unwrap_or(0) as u32;
                    let p = ct::from_safe(&safe);
                    self.pending.push(MeshEvent {
                        kind: MeshEventKind::Safe,
                        peer,
                        msg_id: id32(msg_id),
                        text: ct::payload_summary(&p),
                        hops,
                        payload: Some(p),
                    });
                }
                Event::Seek { msg_id, seek, hops } => {
                    let p = ct::from_seek(&seek);
                    self.pending.push(MeshEvent {
                        kind: MeshEventKind::Seek,
                        peer: 0,
                        msg_id: id32(msg_id),
                        text: ct::payload_summary(&p),
                        hops,
                        payload: Some(p),
                    });
                }
                Event::Delivered { msg_id } => {
                    self.pending
                        .push(MeshEvent::new(MeshEventKind::Delivered, 0, id32(msg_id)))
                }
                Event::Read { msg_id } => {
                    self.pending
                        .push(MeshEvent::new(MeshEventKind::Read, 0, id32(msg_id)))
                }
                _ => {}
            }
        }
    }

    fn bots_act(&mut self) {
        let now = self.sim.now;
        let mut sends = vec![];
        let mut reads = vec![];
        for b in &mut self.bots {
            b.reads.retain(|&(t, id)| {
                if t <= now {
                    reads.push((b.node, id));
                    false
                } else {
                    true
                }
            });
            b.queue.retain(|(t, c)| {
                if *t <= now {
                    sends.push((b.node, c.clone()));
                    false
                } else {
                    true
                }
            });
        }
        for (n, id) in reads {
            self.sim.mark_read(n, id);
        }
        for (n, c) in sends {
            self.sim.send(n, 0, &c);
        }
    }
}

/// Bytes nach og-pack (fuer die Anzeige beim Tippen).
#[frb(sync)]
pub fn packed_size(text: String) -> u32 {
    og_core::pack::sizes(&text).1 as u32
}

#[frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::content::PayloadKind;

    #[test]
    fn chat_with_anna_over_two_hops() {
        let mut m = DemoMesh::new(7);
        let info = m.send_text(2, "hallo anna, bist du schon am treffpunkt?".into());
        assert!(info.packed_bytes < info.text_bytes);
        let ev = m.step(30_000);
        let has = |k| ev.iter().any(|e| e.kind == k && e.msg_id == info.msg_id);
        let (delivered, read) = (has(MeshEventKind::Delivered), has(MeshEventKind::Read));
        let reply = ev
            .iter()
            .find(|e| e.kind == MeshEventKind::Message && e.peer == 2)
            .map(|e| (e.hops, e.text.clone(), e.msg_id));
        assert!(delivered && read, "{ev:?}");
        let (hops, text, id) = reply.expect("antwort");
        assert_eq!(hops, 2);
        assert!(!text.is_empty());
        m.mark_read(id);
        m.step(10_000);
    }

    #[test]
    fn emergency_phrases_cross_the_mesh_and_get_an_answer() {
        let mut m = DemoMesh::new(5);
        // "wir sind 4 personen, brauchen wasser" an anna (2 spruenge)
        let s = m.send(2, Payload::phrases(vec![2, 20], vec![4, -1])).unwrap();
        assert_eq!(s.wire_bytes, 28 + 1 + 2 + 1, "33 b auf dem funk");
        let ev = m.step(30_000);
        let back = ev
            .iter()
            .filter_map(|e| e.payload.as_ref().filter(|p| e.peer == 2 && p.kind == PayloadKind::Status))
            .next()
            .expect("antwort mit bausteinen");
        // verstanden, hilfe kommt, in 15 minuten da
        assert_eq!((back.data.as_slice(), back.nums.as_slice()), (&[82u8, 83, 84][..], &[-1, -1, 15][..]));
    }

    #[test]
    fn demo_has_safe_reports_and_mine_goes_out() {
        let mut m = DemoMesh::new(9);
        let ev = m.step(20_000);
        let names: Vec<_> = ev
            .iter()
            .filter(|e| e.kind == MeshEventKind::Safe)
            .map(|e| e.payload.as_ref().unwrap().text.clone())
            .collect();
        assert!(names.contains(&"anna".to_string()) && names.contains(&"camp nordtor".to_string()), "{names:?}");
        let anna = ev.iter().find(|e| e.kind == MeshEventKind::Safe && e.peer == 2).expect("anna ist kontakt 2");
        assert_eq!(anna.payload.as_ref().unwrap().choice, 2);
        m.send_safe(0, 1, "ich".into());
        m.step(20_000);
        assert_eq!(m.safes().len(), 3);
        assert_eq!(m.safes()[0].text, "ich", "neueste zuerst");
        assert!(m.send_seek("anna".into()).is_ok());
        assert!(m.send_seek("a".into()).is_err());
    }

    #[test]
    fn poll_gets_votes_and_photo_arrives() {
        let mut m = DemoMesh::new(3);
        let opts = vec!["ja".into(), "nein".into()];
        let a = m
            .send(2, Payload::poll(5, "grillen?".into(), opts.clone()))
            .unwrap();
        let b = m
            .send(3, Payload::poll(5, "grillen?".into(), opts))
            .unwrap();
        let rgba: Vec<u8> = (0..200 * 200)
            .flat_map(|i| [(i % 200) as u8, 40, 200, 255])
            .collect();
        let f = m
            .send(
                1,
                ct::image_from_rgba(rgba, 200, 200, 64, 16, true, 1.0, 0.0, false).unwrap(),
            )
            .unwrap();
        let ev = m.step(40_000);
        let votes: Vec<_> = ev
            .iter()
            .filter_map(|e| {
                e.payload
                    .as_ref()
                    .filter(|p| p.kind == PayloadKind::Vote)
                    .map(|p| (e.peer, p.num))
            })
            .collect();
        assert_eq!(votes.len(), 2, "{ev:?}");
        assert!(votes.iter().all(|&(_, id)| id == 5));
        for id in [a.msg_id, b.msg_id, f.msg_id] {
            assert!(ev
                .iter()
                .any(|e| e.kind == MeshEventKind::Delivered && e.msg_id == id));
        }
        assert!(ev.iter().any(|e| e.peer == 1 && e.text == "schickes foto!"));
        m.send_sos(50.0, 8.0, 10.0, 0);
        m.step(1000);
    }
}
