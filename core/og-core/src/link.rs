//! Verbindungsschicht fuer BLE (PROTOKOLL.md, Abschnitt 6.1.1).
//!
//! BLE uebertraegt pro Schreibvorgang nur wenige Bytes (iOS ab 20 B, meist
//! 182-244 B). Diese Schicht zerlegt Pakete in Stuecke, setzt sie wieder
//! zusammen und kennt zwei Paketarten:
//!
//! * `HELLO` – direkt nach dem Verbinden: oeffentlicher Schluessel, Logo, Name.
//!   So sieht man, wer in der Naehe ist, und kann ihn als Kontakt hinzufuegen.
//! * `FRAME` – ein Mesh-Rahmen (siehe [`crate::wire`]).
//! * `STATUS` – nur vom LoRa-Modul ans Handy: Sendezeit dieser Stunde,
//!   Warteschlange, fuer das Handy aufgehobene Rahmen.
//!
//! Stueck: `[kopf 1 B][daten]`, Kopf = `ende(1 bit) | folge(7 bit)`.
//! Alle Stuecke eines Pakets tragen dieselbe Folgenummer; das letzte setzt `ende`.
//! Ein Stueck mit neuer Folgenummer verwirft ein halbes altes Paket.

use crate::identity::{Logo, PublicId};
use crate::util::{put_short_str, Reader};
use crate::{Error, Result};

/// Groesstes Paket (Mesh-Rahmen sind kleiner, HELLO ca. 60 B).
pub const MAX_PACKET: usize = 2048;
/// Kleinste nutzbare Stueckgroesse (BLE 4.0 ohne MTU-Aushandlung: 20 B).
pub const MIN_CHUNK: usize = 20;
/// Version des HELLO.
pub const HELLO_VERSION: u8 = 1;

const END: u8 = 0x80;

pub mod ty {
    pub const HELLO: u8 = 0x01;
    pub const FRAME: u8 = 0x02;
    pub const STATUS: u8 = 0x03;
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
}

impl Hello {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = vec![ty::HELLO, HELLO_VERSION];
        v.extend_from_slice(&self.key.0);
        v.extend_from_slice(&self.logo.to_bytes());
        v.push(self.profile_version);
        put_short_str(&mut v, &self.name);
        if self.max_write > 0 {
            v.extend_from_slice(&self.max_write.to_be_bytes());
        }
        v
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
        Ok(Self { key, logo, profile_version, name, max_write })
    }
}

/// Ein ganzes Paket der Verbindungsschicht.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Packet {
    Hello(Hello),
    Frame(Vec<u8>),
    Status(ModuleStatus),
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
        }
    }

    pub fn decode(buf: &[u8]) -> Result<Self> {
        match buf.first() {
            Some(&ty::HELLO) => Ok(Packet::Hello(Hello::decode(&buf[1..])?)),
            Some(&ty::FRAME) => Ok(Packet::Frame(buf[1..].to_vec())),
            Some(&ty::STATUS) => Ok(Packet::Status(ModuleStatus::decode(&buf[1..])?)),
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

/// Name in der BLE-Werbung: `og` + Node-ID als Hex (8 Zeichen, passt immer).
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
        }
    }

    #[test]
    fn hello_roundtrip_and_size() {
        let h = hello();
        let e = h.encode();
        assert!(e.len() <= 45, "{}", e.len());
        assert_eq!(Packet::decode(&e).unwrap(), Packet::Hello(h));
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
