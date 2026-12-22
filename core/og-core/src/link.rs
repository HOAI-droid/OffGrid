//! Verbindungsschicht fuer BLE (PROTOKOLL.md, Abschnitt 6.1.1).
//!
//! BLE uebertraegt pro Schreibvorgang nur wenige Bytes (iOS ab 20 B, meist
//! 182-244 B). Diese Schicht zerlegt Pakete in Stuecke, setzt sie wieder
//! zusammen und kennt diese Paketarten:
//!
//! * `HELLO` – direkt nach dem Verbinden: oeffentlicher Schluessel, Logo, Name.
//!   So sieht man, wer in der Naehe ist, und kann ihn als Kontakt hinzufuegen.
//! * `FRAME` – ein Mesh-Rahmen (siehe [`crate::wire`]).
//! * `PROOF` – Unterschrift zum HELLO: beweist, dass der Schluessel echt ist.
//! * `NET-FRAME`, `NET-TAGS` – fuer Nachbarn mit Internet: Marken, unter denen
//!   eine Nachricht hinausgeht bzw. unter denen meine Post liegt.
//! * `STATUS` – nur vom LoRa-Modul ans Handy: Sendezeit dieser Stunde,
//!   Warteschlange, fuer das Handy aufgehobene Rahmen.
//!
//! Stueck: `[kopf 1 B][daten]`, Kopf = `ende(1 bit) | folge(7 bit)`.
//! Alle Stuecke eines Pakets tragen dieselbe Folgenummer; das letzte setzt `ende`.
//! Ein Stueck mit neuer Folgenummer verwirft ein halbes altes Paket.

use crate::identity::{Identity, Logo, PublicId};
use crate::util::{put_short_str, Reader};
use crate::{Error, Result};

/// Groesstes Paket (Mesh-Rahmen sind kleiner, HELLO ca. 60 B).
pub const MAX_PACKET: usize = 2048;
/// Kleinste nutzbare Stueckgroesse (BLE 4.0 ohne MTU-Aushandlung: 20 B).
pub const MIN_CHUNK: usize = 20;
/// Aufbau des HELLO. Bleibt 1: was neu dazukommt, steht hinten, und aeltere
/// Versionen lesen darueber hinweg. Was die Gegenseite kann, sagt `proto`.
pub const HELLO_VERSION: u8 = 1;
/// Funkformat dieser Version (siehe [`crate::wire::Kind::version`]).
pub const PROTO: u8 = 2;
/// Laenge einer Internet-Marke.
pub const TAG_LEN: usize = 8;
/// Hoechstens so viele Marken in einem NET-TAGS.
pub const NET_TAGS_MAX: usize = 200;

const END: u8 = 0x80;

pub mod ty {
    pub const HELLO: u8 = 0x01;
    pub const FRAME: u8 = 0x02;
    pub const STATUS: u8 = 0x03;
    pub const PROOF: u8 = 0x04;
    pub const NET_FRAME: u8 = 0x05;
    pub const NET_TAGS: u8 = 0x06;
}

/// Version des STATUS.
pub const STATUS_VERSION: u8 = 1;

/// Stand eines LoRa-Moduls (`[0x03][version][funkzeit %][wartend][aufgehoben]`).
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct ModuleStatus {
    /// Verbrauchte Sendezeit im laufenden Stunden-Eimer, 0..=100.
    pub airtime_pct: u8,
    /// Rahmen in der Sendewarteschlange.
    pub queued: u8,
    /// Fuer die Handys aufgehobene Rahmen.
    pub held: u8,
}

impl ModuleStatus {
    pub fn encode(&self) -> Vec<u8> {
        vec![ty::STATUS, STATUS_VERSION, self.airtime_pct.min(100), self.queued, self.held]
    }

    fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        if r.u8()? != STATUS_VERSION {
            return Err(Error::Invalid("status-version"));
        }
        // spaetere Versionen duerfen hinten mehr anhaengen
        Ok(Self { airtime_pct: r.u8()?.min(100), queued: r.u8()?, held: r.u8()? })
    }
}

/// Oeffentliches Profil eines Nachbarn.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Hello {
    pub key: PublicId,
    pub logo: Logo,
    pub profile_version: u8,
    pub name: String,
    /// Groesste Stueckgroesse, die die Gegenseite auf dieser Verbindung an uns
    /// schreiben darf (ausgehandelte BLE-Paketgroesse - 3). 0 = unbekannt, das
    /// Feld fehlt dann. Aeltere Versionen lesen darueber hinweg.
    pub max_write: u16,
    /// Funkformat ([`PROTO`]); aeltere Versionen schicken das Feld nicht: 1.
    pub proto: u8,
    /// Hat gerade Internet und gibt Nachrichten dorthin weiter.
    pub uplink: bool,
    /// Zufall je Verbindung, den die Gegenseite in ihrem PROOF unterschreibt.
    /// Fehlt bei LoRa-Modulen: sie weisen sich nicht aus.
    pub nonce: Option<[u8; 8]>,
}

const F_NONCE: u8 = 1;
const F_UPLINK: u8 = 2;

impl Hello {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = vec![ty::HELLO, HELLO_VERSION];
        v.extend_from_slice(&self.key.0);
        v.extend_from_slice(&self.logo.to_bytes());
        v.push(self.profile_version);
        put_short_str(&mut v, &self.name);
        if self.max_write > 0 || self.proto > 1 {
            v.extend_from_slice(&self.max_write.to_be_bytes());
        }
        if self.proto > 1 {
            v.push(self.proto);
            v.push(self.nonce.map_or(0, |_| F_NONCE) | if self.uplink { F_UPLINK } else { 0 });
            v.extend_from_slice(self.nonce.as_ref().map_or(&[][..], |n| n));
        }
        v
    }

    /// Spricht die Gegenseite ein aelteres Funkformat? Dann kommen Notrufe an,
    /// normale Nachrichten nicht.
    pub fn outdated(&self) -> bool {
        self.proto < PROTO
    }

    /// Was ein PROOF unterschreibt: mein Profil, fuer genau diese Gegenseite und
    /// diese Verbindung (eine Aufzeichnung laesst sich nicht wieder abspielen).
    fn signed(&self, nonce: &[u8; 8], to: &PublicId) -> Vec<u8> {
        let mut v = b"og/2/hello".to_vec();
        v.extend_from_slice(nonce);
        v.extend_from_slice(&to.0);
        v.extend_from_slice(&self.key.0);
        v.extend_from_slice(&self.logo.to_bytes());
        v.push(self.profile_version);
        v.push(self.proto);
        v.extend_from_slice(self.name.as_bytes());
        v
    }

    /// Alles gleich, was der PROOF unterschreibt?
    fn same_profile(&self, o: &Hello) -> bool {
        self.nonce == o.nonce && self.signed(&[0; 8], &self.key) == o.signed(&[0; 8], &self.key)
    }

    /// Mein PROOF fuer die Gegenseite `peer` (None: sie verlangt keinen).
    pub fn prove(&self, me: &Identity, peer: &Hello) -> Option<Packet> {
        let n = peer.nonce?;
        Some(Packet::Proof(me.sign(&self.signed(&n, &peer.key))))
    }

    /// Gehoert dieses HELLO wirklich dem, dessen Schluessel darin steht?
    /// `nonce` und `me` sind, was ich dieser Gegenseite geschickt habe.
    pub fn check(&self, sig: &[u8; 64], nonce: &[u8; 8], me: &PublicId) -> bool {
        self.key.verify(&self.signed(nonce, me), sig).is_ok()
    }

    fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        if r.u8()? != HELLO_VERSION {
            return Err(Error::Invalid("hello-version"));
        }
        let key = PublicId(r.array()?);
        key.verifying_key()?; // gueltiger Punkt?
        let logo = Logo::from_bytes(r.array()?);
        let profile_version = r.u8()?;
        let name = r.short_str()?;
        let max_write = if r.remaining() >= 2 { r.u16()? } else { 0 };
        let proto = if r.remaining() >= 2 { r.u8()?.max(1) } else { 1 };
        let flags = if proto > 1 { r.u8()? } else { 0 };
        let nonce = if flags & F_NONCE != 0 { Some(r.array()?) } else { None };
        // spaetere Versionen duerfen hinten mehr anhaengen
        Ok(Self { key, logo, profile_version, name, max_write, proto, uplink: flags & F_UPLINK != 0, nonce })
    }
}

/// Wie sicher ist, wer da am anderen Ende ist?
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Trust {
    /// hat mit seinem Schluessel unterschrieben
    Proved,
    /// weist sich nicht aus (LoRa-Modul)
    Unproved,
    /// aeltere Version ohne Nachweis
    Outdated,
}

/// Vorstellung auf einer Verbindung: jede Seite schickt HELLO mit einem
/// Zufallswert und auf das HELLO der anderen den PROOF dazu.
#[derive(Debug)]
pub struct Intro {
    nonce: [u8; 8],
    sent: Option<Hello>,
    peer: Option<Hello>,
    trust: Option<Trust>,
}

impl Intro {
    /// `nonce`: frischer Zufall, je Verbindung neu.
    pub fn new(nonce: [u8; 8]) -> Self {
        Self { nonce, sent: None, peer: None, trust: None }
    }

    /// Mein HELLO (neu) schicken: beim Verbinden, bei geaendertem Profil, neuer
    /// Stueckgroesse oder wenn das Internet kommt oder geht.
    pub fn hello(&mut self, me: &Identity, profile: &Hello) -> Vec<Packet> {
        let h = Hello { proto: PROTO, nonce: Some(self.nonce), ..profile.clone() };
        // geaendert, oder die Gegenseite hat sich noch nicht ausgewiesen: Nachweis dazu
        let changed = self.trust.is_none() || self.sent.as_ref().is_none_or(|o| !o.same_profile(&h));
        let mut out = vec![Packet::Hello(h.clone())];
        if changed {
            out.extend(self.peer.as_ref().and_then(|p| h.prove(me, p)));
        }
        self.sent = Some(h);
        out
    }

    /// HELLO der Gegenseite. Liefert, was zu antworten ist. Wer sie ist, sagt
    /// danach [`Intro::known`], bei neuen Versionen erst nach dem PROOF.
    pub fn on_hello(&mut self, me: &Identity, h: Hello) -> Option<Packet> {
        let same = self.peer.as_ref().is_some_and(|p| p.same_profile(&h));
        let asked = self.peer.as_ref().is_some_and(|p| p.nonce == h.nonce && p.key == h.key);
        if !same {
            self.trust = match (h.outdated(), h.nonce) {
                (true, _) => Some(Trust::Outdated),
                (_, None) => Some(Trust::Unproved),
                _ => None,
            };
        }
        let answer = if asked { None } else { self.sent.as_ref().and_then(|m| m.prove(me, &h)) };
        self.peer = Some(h);
        answer
    }

    /// PROOF noch einmal: die Gegenseite fragt, ob wohl etwas verloren ging.
    pub fn prove_again(&self, me: &Identity) -> Option<Packet> {
        self.sent.as_ref()?.prove(me, self.peer.as_ref()?)
    }

    /// PROOF der Gegenseite. `true`: ab jetzt ist sie bekannt.
    pub fn on_proof(&mut self, me: &PublicId, sig: &[u8; 64]) -> bool {
        let ok = self.trust.is_none() && self.peer.as_ref().is_some_and(|p| p.check(sig, &self.nonce, me));
        if ok {
            self.trust = Some(Trust::Proved);
        }
        ok
    }

    /// Letztes HELLO der Gegenseite, geprueft oder nicht.
    pub fn peer(&self) -> Option<&Hello> {
        self.peer.as_ref()
    }

    /// Gegenseite, sobald feststeht, wie weit man ihr glauben darf.
    pub fn known(&self) -> Option<(&Hello, Trust)> {
        Some((self.peer.as_ref()?, self.trust?))
    }
}

/// Ein ganzes Paket der Verbindungsschicht.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Packet {
    Hello(Hello),
    Frame(Vec<u8>),
    Status(ModuleStatus),
    /// Unterschrift zum letzten HELLO ([`Hello::prove`])
    Proof([u8; 64]),
    /// Mesh-Rahmen mit der Marke, unter der er ins Internet gehoert
    NetFrame([u8; TAG_LEN], Vec<u8>),
    /// Marken, unter denen im Internet Post fuer mich liegt
    NetTags(Vec<[u8; TAG_LEN]>),
}

impl Packet {
    pub fn encode(&self) -> Vec<u8> {
        match self {
            Packet::Hello(h) => h.encode(),
            Packet::Frame(f) => {
                let mut v = Vec::with_capacity(f.len() + 1);
                v.push(ty::FRAME);
                v.extend_from_slice(f);
                v
            }
            Packet::Status(st) => st.encode(),
            Packet::Proof(sig) => {
                let mut v = vec![ty::PROOF];
                v.extend_from_slice(sig);
                v
            }
            Packet::NetFrame(tag, f) => {
                let mut v = Vec::with_capacity(f.len() + 1 + TAG_LEN);
                v.push(ty::NET_FRAME);
                v.extend_from_slice(tag);
                v.extend_from_slice(f);
                v
            }
            Packet::NetTags(tags) => {
                let mut v = vec![ty::NET_TAGS];
                tags.iter().take(NET_TAGS_MAX).for_each(|t| v.extend_from_slice(t));
                v
            }
        }
    }

    pub fn decode(buf: &[u8]) -> Result<Self> {
        match buf.first() {
            Some(&ty::HELLO) => Ok(Packet::Hello(Hello::decode(&buf[1..])?)),
            Some(&ty::FRAME) => Ok(Packet::Frame(buf[1..].to_vec())),
            Some(&ty::STATUS) => Ok(Packet::Status(ModuleStatus::decode(&buf[1..])?)),
            Some(&ty::PROOF) => Ok(Packet::Proof(buf[1..].try_into().map_err(|_| Error::Truncated)?)),
            Some(&ty::NET_FRAME) => {
                let mut r = Reader::new(&buf[1..]);
                Ok(Packet::NetFrame(r.array()?, r.rest().to_vec()))
            }
            Some(&ty::NET_TAGS) => {
                let t = buf[1..].chunks_exact(TAG_LEN).take(NET_TAGS_MAX);
                Ok(Packet::NetTags(t.map(|c| c.try_into().expect("8 B")).collect()))
            }
            Some(&t) => Err(Error::Unknown(t)),
            None => Err(Error::Truncated),
        }
    }
}

/// Zerlegen und Zusammensetzen fuer eine Verbindung.
#[derive(Debug)]
pub struct LinkCodec {
    /// Nutzbare Bytes pro BLE-Schreibvorgang (inkl. unseres 1-B-Kopfs).
    chunk: usize,
    tx_seq: u8,
    rx_seq: Option<u8>,
    rx_buf: Vec<u8>,
}

impl LinkCodec {
    pub fn new(chunk: usize) -> Self {
        Self { chunk: chunk.clamp(MIN_CHUNK, 512), tx_seq: 0, rx_seq: None, rx_buf: vec![] }
    }

    pub fn set_chunk(&mut self, chunk: usize) {
        self.chunk = chunk.clamp(MIN_CHUNK, 512);
    }

    pub fn chunk(&self) -> usize {
        self.chunk
    }

    /// Paket in Stuecke zerlegen.
    pub fn split(&mut self, p: &Packet) -> Vec<Vec<u8>> {
        let data = p.encode();
        let seq = self.tx_seq;
        self.tx_seq = (self.tx_seq + 1) & 0x7f;
        let n = self.chunk - 1;
        let parts: Vec<&[u8]> = data.chunks(n).collect();
        let last = parts.len() - 1;
        parts
            .iter()
            .enumerate()
            .map(|(i, c)| {
                let mut v = Vec::with_capacity(c.len() + 1);
                v.push(seq | if i == last { END } else { 0 });
                v.extend_from_slice(c);
                v
            })
            .collect()
    }

    /// Ein Stueck aufnehmen; liefert ein Paket, sobald es vollstaendig ist.
    pub fn push(&mut self, chunk: &[u8]) -> Option<Result<Packet>> {
        let (&h, data) = chunk.split_first()?;
        let seq = h & 0x7f;
        if self.rx_seq != Some(seq) {
            self.rx_buf.clear();
            self.rx_seq = Some(seq);
        }
        if self.rx_buf.len() + data.len() > MAX_PACKET {
            self.rx_buf.clear();
            self.rx_seq = None;
            return Some(Err(Error::Invalid("paket zu gross")));
        }
        self.rx_buf.extend_from_slice(data);
        if h & END == 0 {
            return None;
        }
        self.rx_seq = None;
        let buf = std::mem::take(&mut self.rx_buf);
        Some(Packet::decode(&buf))
    }
}

/// Wer baut die Verbindung auf? Damit zwei Handys, die sich gegenseitig sehen,
/// nur *eine* Verbindung aufbauen: der mit der kleineren Node-ID verbindet sich
/// (als Central), der andere wartet (als Peripheral).
pub fn should_connect(my_node_id: [u8; 3], peer_node_id: [u8; 3]) -> bool {
    my_node_id < peer_node_id
}

/// Name in der BLE-Werbung: `og` + 6 Hex-Zeichen (passt immer). Handys nehmen
/// stuendlich andere ([`crate::crypto::adv_id`]), im Verschuettet-Modus fest die
/// Node-ID. `ff` vorn ist ein LoRa-Modul.
pub fn adv_name(node_id: [u8; 3]) -> String {
    format!("og{:02x}{:02x}{:02x}", node_id[0], node_id[1], node_id[2])
}

/// Werbe-Name im Verschuettet-Modus: derselbe Name in Grossbuchstaben
/// (`OG9B6E01`). Gleich lang, passt also weiterhin in die Werbung; Retter
/// erkennen den Notfall schon beim Suchen, ohne Verbindung.
pub fn adv_name_buried(node_id: [u8; 3]) -> String {
    adv_name(node_id).to_ascii_uppercase()
}

/// Node-ID aus dem Werbe-Namen lesen (beide Schreibweisen).
pub fn parse_adv_name(name: &str) -> Option<[u8; 3]> {
    let h = name.strip_prefix("og").or_else(|| name.strip_prefix("OG"))?;
    if h.len() != 6 || !h.bytes().all(|c| c.is_ascii_hexdigit()) {
        return None;
    }
    let b = |i: usize| u8::from_str_radix(&h[i..i + 2], 16).ok();
    Some([b(0)?, b(2)?, b(4)?])
}

/// Wirbt das Geraet im Verschuettet-Modus?
pub fn adv_is_buried(name: &str) -> bool {
    name.starts_with("OG") && parse_adv_name(name).is_some()
}

/// Wer baut die Verbindung auf, mit Blick auf den Verschuettet-Modus?
/// Ein verschuettetes Handy baut nie selbst auf (spart Strom), zu ihm
/// verbindet sich jedes andere sofort. Sonst gilt [should_connect].
pub fn should_connect_to(my_node_id: [u8; 3], i_am_buried: bool, peer_adv_name: &str) -> bool {
    let Some(p) = parse_adv_name(peer_adv_name) else { return false };
    match (i_am_buried, adv_is_buried(peer_adv_name)) {
        (true, _) => false,
        (false, true) => true,
        (false, false) => should_connect(my_node_id, p),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::identity::Identity;

    fn hello() -> Hello {
        Hello {
            key: Identity::from_secret([7; 32]).public(),
            logo: Logo::new(6, 0xb6e).unwrap(),
            profile_version: 1,
            name: "anna".into(),
            max_write: 0,
            proto: 1,
            uplink: false,
            nonce: None,
        }
    }

    #[test]
    fn hello_roundtrip_and_size() {
        let h = hello();
        let e = h.encode();
        assert!(e.len() <= 45, "{}", e.len());
        assert_eq!(Packet::decode(&e).unwrap(), Packet::Hello(h));
        // neues Format: Zufall und Internet hinten dran, der Anfang bleibt gleich
        let n = Hello { proto: PROTO, uplink: true, nonce: Some([9; 8]), ..hello() };
        let f = n.encode();
        assert_eq!(f[..e.len()], e[..]);
        assert_eq!(f.len(), e.len() + 12);
        assert!(!n.outdated() && hello().outdated());
        assert_eq!(Packet::decode(&f).unwrap(), Packet::Hello(n));
        // LoRa-Modul: neues Format ohne Zufall (firmware/src/link.h encodeHello)
        let m = Hello { proto: PROTO, ..hello() };
        assert_eq!(m.encode()[e.len()..], [0, 0, 2, 0]);
        assert_eq!(Packet::decode(&m.encode()).unwrap(), Packet::Hello(m));
    }

    #[test]
    fn proof_binds_profile_key_and_connection() {
        let (a, b) = (Identity::from_secret([7; 32]), Identity::from_secret([8; 32]));
        let ha = Hello { proto: PROTO, nonce: Some([1; 8]), ..hello() };
        let hb = Hello { key: b.public(), nonce: Some([2; 8]), ..ha.clone() };
        let p = ha.prove(&a, &hb).unwrap();
        assert_eq!(Packet::decode(&p.encode()).unwrap(), p);
        let Packet::Proof(sig) = p else { panic!() };
        assert!(ha.check(&sig, &[2; 8], &b.public()));
        // max_write und Internet aendern sich im Betrieb: Nachweis bleibt gueltig
        assert!(Hello { max_write: 244, uplink: true, ..ha.clone() }.check(&sig, &[2; 8], &b.public()));
        // andere Verbindung, anderer Empfaenger, anderer Name, fremder Schluessel
        assert!(!ha.check(&sig, &[3; 8], &b.public()));
        assert!(!ha.check(&sig, &[2; 8], &a.public()));
        assert!(!Hello { name: "eva".into(), ..ha.clone() }.check(&sig, &[2; 8], &b.public()));
        assert!(!Hello { key: b.public(), ..ha.clone() }.check(&sig, &[2; 8], &b.public()));
        // Module verlangen keinen Nachweis
        assert!(ha.prove(&a, &Hello { nonce: None, ..hb }).is_none());
    }

    #[test]
    fn both_sides_know_each_other_after_the_introduction() {
        let (a, b) = (Identity::from_secret([7; 32]), Identity::from_secret([8; 32]));
        let pa = hello();
        let pb = Hello { key: b.public(), name: "ben".into(), ..hello() };
        let (mut ia, mut ib) = (Intro::new([1; 8]), Intro::new([2; 8]));
        let one = |mut v: Vec<Packet>| {
            assert_eq!(v.len(), 1);
            match v.remove(0) {
                Packet::Hello(h) => h,
                p => panic!("{p:?}"),
            }
        };
        let sig = |p: Option<Packet>| match p {
            Some(Packet::Proof(s)) => s,
            p => panic!("{p:?}"),
        };
        let (ha, hb) = (one(ia.hello(&a, &pa)), one(ib.hello(&b, &pb)));
        let sa = sig(ia.on_hello(&a, hb.clone()));
        let sb = sig(ib.on_hello(&b, ha.clone()));
        assert!(ia.known().is_none(), "ohne Nachweis noch niemand");
        assert!(ia.on_proof(&a.public(), &sb) && ib.on_proof(&b.public(), &sa));
        assert_eq!(ia.known().unwrap(), (&hb, Trust::Proved));
        // groessere Stuecke: kein neuer Nachweis noetig, in beide Richtungen
        let h2 = one(ia.hello(&a, &Hello { max_write: 244, ..pa.clone() }));
        assert!(ib.on_hello(&b, h2).is_none());
        assert_eq!(ib.known().unwrap().1, Trust::Proved);
        // neuer Name: HELLO mit neuem Nachweis, vorher gilt er nicht
        let mut v = ia.hello(&a, &Hello { name: "anna w".into(), ..pa.clone() });
        let s2 = sig(v.pop());
        assert!(ib.on_hello(&b, one(v)).is_none());
        assert!(ib.known().is_none());
        assert!(!ib.on_proof(&b.public(), &sa), "der alte Nachweis passt nicht");
        assert!(ib.on_proof(&b.public(), &s2));
        // Betrueger: fremder Schluessel ohne passende Unterschrift
        let mut eve = Intro::new([3; 8]);
        eve.hello(&a, &pa);
        eve.on_hello(&a, Hello { nonce: Some([4; 8]), ..hb.clone() });
        assert!(!eve.on_proof(&a.public(), &sb) && eve.known().is_none());
        // aeltere Version und Modul: sofort bekannt, aber nicht ausgewiesen
        let mut o = Intro::new([5; 8]);
        o.hello(&a, &pa);
        assert!(o.on_hello(&a, pb.clone()).is_none());
        assert_eq!(o.known().unwrap().1, Trust::Outdated);
        o.on_hello(&a, Hello { proto: PROTO, ..pb });
        assert_eq!(o.known().unwrap().1, Trust::Unproved);
    }

    #[test]
    fn net_packets_roundtrip() {
        for p in [
            Packet::NetFrame([1; 8], vec![5; 40]),
            Packet::NetTags(vec![[1; 8], [2; 8]]),
            Packet::NetTags(vec![]),
        ] {
            assert_eq!(Packet::decode(&p.encode()).unwrap(), p);
        }
        assert!(Packet::decode(&[ty::NET_FRAME, 1, 2]).is_err());
        assert!(Packet::decode(&[ty::PROOF, 1, 2]).is_err());
        // passt auch voll in ein Paket
        assert!(Packet::NetTags(vec![[0; 8]; 500]).encode().len() <= MAX_PACKET);
    }

    #[test]
    fn hello_tells_how_big_we_may_write() {
        let h = Hello { max_write: 244, ..hello() };
        let e = h.encode();
        assert_eq!(e.len(), hello().encode().len() + 2);
        assert_eq!(Packet::decode(&e).unwrap(), Packet::Hello(h));
        // alte Gegenseite ohne Feld: unbekannt
        assert_eq!(Packet::decode(&hello().encode()).unwrap(), Packet::Hello(hello()));
    }

    #[test]
    fn split_and_join_all_sizes() {
        for chunk in [20, 23, 100, 182, 244, 512] {
            let mut a = LinkCodec::new(chunk);
            let mut b = LinkCodec::new(chunk);
            for len in [0, 1, 18, 19, 20, 250, 1000] {
                let p = Packet::Frame((0..len).map(|i| i as u8).collect());
                let parts = a.split(&p);
                assert!(parts.iter().all(|c| c.len() <= chunk));
                let mut got = None;
                for (i, c) in parts.iter().enumerate() {
                    let r = b.push(c);
                    if i + 1 < parts.len() {
                        assert!(r.is_none());
                    } else {
                        got = r;
                    }
                }
                assert_eq!(got.unwrap().unwrap(), p, "chunk {chunk} len {len}");
            }
        }
    }

    #[test]
    fn lost_chunk_drops_only_that_packet() {
        let mut a = LinkCodec::new(20);
        let mut b = LinkCodec::new(20);
        let p1 = Packet::Frame(vec![1; 60]);
        let p2 = Packet::Frame(vec![2; 60]);
        let c1 = a.split(&p1);
        let c2 = a.split(&p2);
        // vom ersten Paket fehlt das letzte Stueck
        for c in &c1[..c1.len() - 1] {
            assert!(b.push(c).is_none());
        }
        let mut last = None;
        for c in &c2 {
            last = b.push(c);
        }
        assert_eq!(last.unwrap().unwrap(), p2);
    }

    #[test]
    fn garbage_is_rejected() {
        let mut b = LinkCodec::new(20);
        assert!(b.push(&[]).is_none());
        assert!(b.push(&[END, 0x77]).unwrap().is_err());
        assert!(b.push(&[END, ty::HELLO, 9]).unwrap().is_err());
        // zu gross
        let mut r = None;
        for _ in 0..200 {
            r = b.push(&[5; 20]);
            if r.is_some() {
                break;
            }
        }
        assert!(r.unwrap().is_err());
    }

    #[test]
    fn one_connection_per_pair() {
        let (x, y) = ([1, 2, 3], [1, 2, 4]);
        assert!(should_connect(x, y) ^ should_connect(y, x));
        assert_eq!(parse_adv_name(&adv_name([0x9b, 0x6e, 0x01])), Some([0x9b, 0x6e, 0x01]));
        assert_eq!(parse_adv_name("anna"), None);
    }

    #[test]
    fn buried_adv_name() {
        let id = [0x9b, 0x6e, 0x01];
        assert_eq!(adv_name_buried(id), "OG9B6E01");
        assert_eq!(parse_adv_name("OG9B6E01"), Some(id));
        assert_eq!(parse_adv_name(&adv_name(id)), Some(id));
        assert!(adv_is_buried("OG9B6E01"));
        assert!(!adv_is_buried("og9b6e01"));
        assert!(!adv_is_buried("OGXYZ123"));
        assert_eq!(parse_adv_name("og+12345"), None);
        // retter verbindet sich immer zum verschuetteten, der nie selbst
        let (lo, hi) = ([1, 2, 3], [9, 9, 9]);
        assert!(!should_connect_to(hi, false, &adv_name(lo)));
        assert!(should_connect_to(hi, false, &adv_name_buried(lo)));
        assert!(!should_connect_to(lo, true, &adv_name(hi)));
        assert!(should_connect_to(lo, false, &adv_name(hi)));
        assert!(!should_connect_to(lo, false, "xyz"));
    }

    #[test]
    fn module_status_roundtrip() {
        let st = ModuleStatus { airtime_pct: 23, queued: 2, held: 5 };
        let e = st.encode();
        assert_eq!(e, vec![0x03, 1, 23, 2, 5]);
        assert_eq!(Packet::decode(&e).unwrap(), Packet::Status(st));
        // wie die Firmware es baut (firmware/src/link.h encodeStatus), mit Anhang
        let p = Packet::decode(&[0x03, 1, 140, 0, 255, 9, 9]).unwrap();
        assert_eq!(p, Packet::Status(ModuleStatus { airtime_pct: 100, queued: 0, held: 255 }));
        assert!(Packet::decode(&[0x03, 2, 1, 1, 1]).is_err());
        assert!(Packet::decode(&[0x03, 1, 1]).is_err());
    }
}
