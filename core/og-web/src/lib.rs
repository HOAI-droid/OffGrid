//! OffGrid fuer Browser-Gaeste. Ein Handy mit der App liefert eine kleine
//! Notfall-Seite aus (siehe app/lib/net/share_server.dart); der Browser haengt
//! per WebSocket an diesem Handy und ist damit ein eigener Knoten im Mesh, mit
//! eigenem Schluessel. Nur das Wesentliche: Nachrichten, Notfallbausteine,
//! Notruf, "ich bin in sicherheit", Personensuche. Keine Fotos, keine Karte.
//!
//! Ohne Threads und ohne geteilten Speicher, damit es auch ueber `http://`
//! laeuft (der Hotspot eines Handys hat kein HTTPS).
//!
//! Ereignisse gehen als JSON an die Seite (siehe [`Guest::take_events`]).

use og_core::content::{Content, Phrase, Position};
use og_core::identity::{Identity, Logo, PublicId};
use og_core::link::{Hello, Intro, LinkCodec, Packet, Trust, PROTO};
use og_core::mesh::{Action, Config, Event, Node, RxInfo};
use rand_core::{OsRng, RngCore};
use wasm_bindgen::prelude::*;

/// Der Browser hat genau eine Verbindung: zum Handy, von dem die Seite kam.
const LINK: u32 = 1;

/// Ohne GPS (im Browser ueber http gibt es keins): "position unbekannt".
const NO_FIX_ACC: f64 = 10_000.0;

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

fn peer_key(s: &str) -> Result<PublicId, String> {
    if s.len() != 64 || !s.is_ascii() {
        return Err("schluessel ungueltig".into());
    }
    let mut o = [0u8; 32];
    for (i, b) in o.iter_mut().enumerate() {
        *b = u8::from_str_radix(&s[i * 2..i * 2 + 2], 16).map_err(|_| "schluessel ungueltig")?;
    }
    let k = PublicId(o);
    k.verifying_key().map_err(|_| "schluessel ungueltig")?;
    Ok(k)
}

/// Text fuer JSON (Anfuehrungszeichen, Steuerzeichen).
fn js(s: &str) -> String {
    let mut o = String::with_capacity(s.len() + 2);
    o.push('"');
    for c in s.chars() {
        match c {
            '"' => o.push_str("\\\""),
            '\\' => o.push_str("\\\\"),
            '\n' => o.push_str("\\n"),
            c if (c as u32) < 0x20 => o.push_str(&format!("\\u{:04x}", c as u32)),
            c => o.push(c),
        }
    }
    o.push('"');
    o
}

fn pos_json(p: &Option<Position>) -> String {
    match p {
        Some(p) if p.accuracy_m() < NO_FIX_ACC * 0.9 => {
            format!(r#","lat":{:.5},"lon":{:.5},"acc":{:.0}"#, p.lat(), p.lon(), p.accuracy_m())
        }
        _ => String::new(),
    }
}

fn safe_json(s: &og_core::wire::Safe) -> String {
    format!(
        r#"{{"k":"safe","key":"{}","name":{},"status":{},"people":{},"t":{}{}}}"#,
        hex(&s.sender.0),
        js(&s.name),
        s.status,
        s.people,
        s.time_s,
        pos_json(&s.position)
    )
}

#[wasm_bindgen]
pub struct Guest {
    node: Node,
    hello: Hello,
    codec: Option<(LinkCodec, Intro)>,
    /// zuletzt gemeldete Gegenseite
    told: String,
    out: Vec<Vec<u8>>,
    events: Vec<String>,
}

/// Neuer geheimer Schluessel (32 B), zum Speichern im Browser.
#[wasm_bindgen]
pub fn new_secret() -> Vec<u8> {
    let mut s = vec![0u8; 32];
    OsRng.fill_bytes(&mut s);
    s
}

#[wasm_bindgen]
impl Guest {
    #[wasm_bindgen(constructor)]
    pub fn new(secret: &[u8], name: &str) -> Result<Guest, String> {
        let s: [u8; 32] = secret.try_into().map_err(|_| "schluessel muss 32 B haben")?;
        let id = Identity::from_secret(s);
        // Logo aus dem Schluessel, wie in der App ohne eigenes Profil
        let k = id.public().0;
        let logo = Logo::new(k[0] % 12, (u16::from(k[1]) << 4 | u16::from(k[2] >> 4)) & 0x0fff).map_err(|e| format!("{e:?}"))?;
        let hello = Hello { key: id.public(), logo, profile_version: 1, name: name.chars().take(24).collect(), max_write: 0, proto: PROTO, uplink: false, nonce: None };
        Ok(Guest { node: Node::new(id, Box::new(OsRng), Config::default()), hello, codec: None, told: String::new(), out: vec![], events: vec![] })
    }

    pub fn key(&self) -> String {
        hex(&self.hello.key.0)
    }

    pub fn handle(&self) -> String {
        self.hello.key.handle(&self.hello.name)
    }

    pub fn fingerprint(&self) -> String {
        self.hello.key.fingerprint()
    }

    /// Verbindung zum Handy steht. `chunk` = Bytes je WebSocket-Nachricht.
    pub fn link_up(&mut self, chunk: u32, now: f64) {
        let mut codec = LinkCodec::new(chunk as usize);
        let mut nonce = [0u8; 8];
        OsRng.fill_bytes(&mut nonce);
        let mut intro = Intro::new(nonce);
        for p in intro.hello(self.node.identity(), &self.hello) {
            self.out.extend(codec.split(&p));
        }
        self.codec = Some((codec, intro));
        self.node.link_up(LINK, now as u64);
        self.pump();
    }

    pub fn link_down(&mut self) {
        self.told.clear();
        if self.codec.take().is_some() {
            self.node.link_down(LINK);
            self.events.push(r#"{"k":"gone"}"#.into());
        }
    }

    /// Eine Nachricht vom WebSocket.
    pub fn on_chunk(&mut self, data: &[u8], now: f64) {
        let Some((c, intro)) = self.codec.as_mut() else { return };
        match c.push(data) {
            Some(Ok(Packet::Hello(h))) => {
                if let Some(p) = intro.on_hello(self.node.identity(), h) {
                    self.out.extend(c.split(&p));
                }
                self.met();
            }
            Some(Ok(Packet::Proof(sig))) if intro.on_proof(&self.hello.key, &sig) => self.met(),
            // (die Internet-Marke dazu braucht nur, wer selbst Internet hat)
            Some(Ok(Packet::Frame(f) | Packet::NetFrame(_, f))) => {
                let rx = RxInfo { rssi: -40, snr_q: 20, transport: 2 };
                let _ = self.node.on_frame(LINK, &f, rx, now as u64);
                self.pump();
            }
            _ => {}
        }
    }

    /// Alle ~100 ms: Wiederholungen, Quittungen, gebremste Antworten.
    pub fn tick(&mut self, now: f64) {
        self.node.tick(now as u64);
        self.pump();
    }

    /// Naechstes Stueck fuer den WebSocket (oder `undefined`).
    pub fn take_chunk(&mut self) -> Option<Vec<u8>> {
        if self.out.is_empty() {
            None
        } else {
            Some(self.out.remove(0))
        }
    }

    /// Neue Ereignisse als JSON-Liste.
    pub fn take_events(&mut self) -> String {
        format!("[{}]", std::mem::take(&mut self.events).join(","))
    }

    pub fn add_contact(&mut self, key: &str) -> Result<(), String> {
        self.node.add_contact(peer_key(key)?);
        Ok(())
    }

    pub fn send_text(&mut self, to: &str, text: &str, now: f64) -> Result<u32, String> {
        self.send(to, &Content::Text(text.into()), now)
    }

    /// Notfallbausteine: Codes, dazu je eine Zahl (-1 = ohne).
    pub fn send_phrases(&mut self, to: &str, codes: &[u8], nums: &[i32], now: f64) -> Result<u32, String> {
        let ps = codes
            .iter()
            .enumerate()
            .map(|(i, &c)| match nums.get(i) {
                Some(&n) if (0..=u16::MAX as i32).contains(&n) => Phrase::with(c, n as u16),
                _ => Phrase::new(c),
            })
            .collect();
        self.send(to, &Content::Status(ps), now)
    }

    /// Notruf an alle (ohne Position: im Browser ueber http gibt es kein GPS).
    pub fn send_sos(&mut self, code: u8, now: f64) -> u32 {
        let id = self.node.send_sos(Position::from_degrees(0.0, 0.0, NO_FIX_ACC, 0), code, None, now as u64);
        self.pump();
        u32::from_be_bytes(id)
    }

    pub fn send_safe(&mut self, status: u8, people: u8, name: &str, now: f64) -> u32 {
        let id = self.node.send_safe(status, people, None, name, now as u64);
        self.pump();
        u32::from_be_bytes(id)
    }

    pub fn send_seek(&mut self, query: &str, now: f64) -> Result<u32, String> {
        let id = self.node.send_seek(query, now as u64).map_err(|e| format!("{e:?}"))?;
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Bekannte Sicherheitsmeldungen (neueste zuerst) als JSON-Liste.
    pub fn safes(&self) -> String {
        format!("[{}]", self.node.safes().into_iter().map(safe_json).collect::<Vec<_>>().join(","))
    }

    pub fn mark_read(&mut self, msg_id: u32, now: f64) {
        self.node.mark_read(msg_id.to_be_bytes(), now as u64);
        self.pump();
    }
}

impl Guest {
    fn send(&mut self, to: &str, c: &Content, now: f64) -> Result<u32, String> {
        let k = peer_key(to)?;
        self.node.add_contact(k);
        let id = self.node.send(&k, c, now as u64).map_err(|e| format!("{e:?}"))?;
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Gegenseite steht fest: das Handy, ueber das wir verbunden sind, gleich als
    /// Kontakt (nur, wenn es sich ausgewiesen hat; ein LoRa-Modul tut das nicht).
    fn met(&mut self) {
        let Some((h, trust)) = self.codec.as_ref().and_then(|(_, i)| i.known()) else { return };
        let e = format!(
            r#"{{"k":"hello","key":"{}","name":{},"handle":{}}}"#,
            hex(&h.key.0),
            js(&h.name),
            js(&h.key.handle(&h.name))
        );
        if self.told == e {
            return;
        }
        if trust == Trust::Proved {
            self.node.add_contact(h.key);
        }
        self.events.push(e.clone());
        self.told = e;
    }

    fn pump(&mut self) {
        for a in self.node.take_actions() {
            let frame = match a {
                Action::Send { frame, .. } => frame,
                Action::Broadcast { frame, except } if except != Some(LINK) => frame,
                Action::Broadcast { .. } => continue,
            };
            if let Some((c, _)) = self.codec.as_mut() {
                self.out.extend(c.split(&Packet::Frame(frame)));
            }
        }
        for ev in self.node.take_events() {
            let e = match ev {
                Event::Message { from, msg_id, content, hops } => {
                    let body = match content {
                        Content::Text(t) => format!(r#""text":{}"#, js(&t)),
                        Content::Status(ps) => format!(
                            r#""codes":[{}],"nums":[{}]"#,
                            ps.iter().map(|p| p.code.to_string()).collect::<Vec<_>>().join(","),
                            ps.iter().map(|p| p.num.map_or(-1, i32::from).to_string()).collect::<Vec<_>>().join(",")
                        ),
                        Content::Sticker(_) => r#""other":"sticker""#.into(),
                        Content::Position(p) => format!(r#""other":"position"{}"#, pos_json(&Some(p))),
                        Content::Image(_) => r#""other":"foto""#.into(),
                        Content::Voice { .. } => r#""other":"sprache""#.into(),
                        _ => r#""other":"inhalt""#.into(),
                    };
                    format!(
                        r#"{{"k":"msg","from":"{}","id":{},"hops":{},{}}}"#,
                        hex(&from.0),
                        u32::from_be_bytes(msg_id),
                        hops,
                        body
                    )
                }
                Event::Sos { sos, hops, .. } => format!(
                    r#"{{"k":"sos","key":"{}","code":{},"hops":{},"t":{}{}}}"#,
                    hex(&sos.sender.0),
                    sos.code,
                    hops,
                    sos.time_s,
                    pos_json(&Some(sos.position))
                ),
                Event::Safe { safe, .. } => safe_json(&safe),
                Event::Seek { seek, hops, .. } => format!(r#"{{"k":"seek","q":{},"hops":{}}}"#, js(&seek.query), hops),
                Event::Delivered { msg_id } => format!(r#"{{"k":"delivered","id":{}}}"#, u32::from_be_bytes(msg_id)),
                Event::Read { msg_id } => format!(r#"{{"k":"read","id":{}}}"#, u32::from_be_bytes(msg_id)),
                _ => continue,
            };
            self.events.push(e);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// Zwei Gaeste direkt verbunden (wie Gast - Handy, nur ohne App dazwischen).
    fn pair() -> (Guest, Guest) {
        let mut a = Guest::new(&[1; 32], "anna").unwrap();
        let mut b = Guest::new(&[2; 32], "ben").unwrap();
        a.link_up(512, 0.0);
        b.link_up(512, 0.0);
        pass(&mut a, &mut b, 0.0);
        (a, b)
    }

    fn pass(a: &mut Guest, b: &mut Guest, now: f64) {
        for i in 0..40 {
            let now = now + f64::from(i) * 100.0;
            a.tick(now);
            b.tick(now);
            while let Some(c) = a.take_chunk() {
                b.on_chunk(&c, now);
            }
            while let Some(c) = b.take_chunk() {
                a.on_chunk(&c, now);
            }
        }
    }

    #[test]
    fn hello_makes_the_peer_a_contact_and_messages_flow() {
        let (mut a, mut b) = pair();
        let ea = a.take_events();
        assert!(ea.contains(r#""k":"hello""#) && ea.contains(r#""name":"ben""#), "{ea}");
        b.take_events();
        let id = a.send_text(&b.key(), "wir sind am \"rathaus\"", 10.0).unwrap();
        pass(&mut a, &mut b, 20.0);
        let eb = b.take_events();
        assert!(eb.contains(r#""text":"wir sind am \"rathaus\"""#), "{eb}");
        assert!(eb.contains(&a.key()));
        pass(&mut a, &mut b, 30.0);
        assert!(a.take_events().contains(&format!(r#""k":"delivered","id":{id}"#)));
    }

    #[test]
    fn phrases_sos_safe_and_seek() {
        let (mut a, mut b) = pair();
        a.take_events();
        b.take_events();
        a.send_phrases(&b.key(), &[2, 20], &[4, -1], 10.0).unwrap();
        a.send_sos(1, 10.0);
        a.send_safe(2, 3, "anna weber", 10.0);
        pass(&mut a, &mut b, 20.0);
        let eb = b.take_events();
        assert!(eb.contains(r#""codes":[2,20],"nums":[4,-1]"#), "{eb}");
        assert!(eb.contains(r#""k":"sos""#) && eb.contains(r#""code":1"#), "{eb}");
        assert!(!eb.contains(r#""lat""#), "ohne gps keine position: {eb}");
        assert!(eb.contains(r#""k":"safe""#) && eb.contains(r#""name":"anna weber""#), "{eb}");
        assert!(b.safes().contains("anna weber"));
        b.send_seek("weber", 30.0).unwrap();
        pass(&mut a, &mut b, 40.0);
        assert!(a.take_events().contains(r#""k":"seek","q":"weber""#));
        assert!(b.send_seek("w", 50.0).is_err());
    }

    #[test]
    fn a_lora_module_is_shown_but_no_contact_and_tagged_frames_are_read() {
        let (mut a, mut b) = pair();
        a.take_events();
        b.take_events();
        a.link_down();
        a.link_up(512, 0.0);
        let key = Identity::from_secret([9; 32]).public();
        let h = Hello { key, name: "lora-ab12".into(), nonce: None, ..b.hello.clone() };
        for c in LinkCodec::new(200).split(&Packet::Hello(h)) {
            a.on_chunk(&c, 1.0);
        }
        assert!(a.take_events().contains(r#""name":"lora-ab12""#));
        assert!(a.node.net_tag(key.node_id(), 1).is_none(), "kein Kontakt");
        // ein Handy ohne Internet gibt die Marke mit: der Inhalt kommt trotzdem an
        b.send_text(&a.key(), "mit marke", 10.0).unwrap();
        b.tick(20.0);
        let mut c = LinkCodec::new(512);
        while let Some(d) = b.take_chunk() {
            if let Some(Ok(Packet::Frame(f))) = c.push(&d) {
                for x in LinkCodec::new(200).split(&Packet::NetFrame([7; 8], f)) {
                    a.on_chunk(&x, 30.0);
                }
            }
        }
        assert!(a.take_events().contains("mit marke"));
        // neu verbunden: wieder melden
        a.link_down();
        b.link_down();
        a.link_up(512, 40.0);
        b.link_up(512, 40.0);
        pass(&mut a, &mut b, 40.0);
        assert!(a.take_events().contains(r#""name":"ben""#));
        assert!(b.take_events().contains(r#""name":"anna""#));
    }

    #[test]
    fn link_down_reports_once() {
        let (mut a, _) = pair();
        a.take_events();
        a.link_down();
        a.link_down();
        assert_eq!(a.take_events(), r#"[{"k":"gone"}]"#);
        assert!(Guest::new(&[1; 3], "x").is_err());
    }
}
