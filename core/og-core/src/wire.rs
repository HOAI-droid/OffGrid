//! Mesh-Kopf und Rahmen (PROTOKOLL.md, Abschnitt 3).
//!
//! ```text
//! byte  bits   feld
//! 0     4|4    version (1 oder 2, je Art, siehe [`Kind::version`]) | art
//! 1     2|4|2  prio | hops (0-15) | reichweite (0, 7, 11, 15 spruenge)
//! 2-5   32     nachrichten-id
//! 6-8   24     ziel (node-id, kanal-id, ffffff = alle, 000000 = rueckweg)
//! 9     8      restlaufzeit in 6-min-schritten (240 = 24 h)
//! ```

use crate::crypto::{step, LOCK_LEN};
use crate::identity::{Identity, NodeId, PublicId};
use crate::util::Reader;
use crate::{Error, Result};

pub const HEADER_LEN: usize = 10;
/// 6 Minuten je Laufzeit-Einheit.
pub const TTL_UNIT_MS: u64 = 6 * 60 * 1000;
/// 24 h.
pub const TTL_MAX_UNITS: u8 = 240;
pub const DEFAULT_MAX_HOPS: u8 = 7;
/// Moegliche Reichweiten (2 Bit im Kopf). Erst 7 Spruenge; kommt keine Quittung,
/// wird die Wiederholung weiter gestreut (11, dann 15) – wie Ringe auf dem Wasser.
pub const REACH: [u8; 4] = [0, 7, 11, 15];

/// Kleinste Reichweite-Stufe, die `max` Spruenge erlaubt.
pub fn reach_code(max: u8) -> u8 {
    REACH.iter().position(|&r| r >= max).unwrap_or(3) as u8
}

/// Reichweite eines fertigen Rahmens aendern (bei Wiederholungen).
pub fn set_reach(frame: &mut [u8], max: u8) {
    frame[1] = (frame[1] & !3) | reach_code(max);
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
#[repr(u8)]
pub enum Kind {
    Data = 0,
    Ack = 1,
    Announce = 2,
    RouteReq = 3,
    RouteRep = 4,
    Trace = 5,
    Sos = 6,
    SyncOffer = 7,
    SyncReq = 8,
    Frag = 9,
    /// "ich bin in sicherheit", signiert, an alle
    Safe = 10,
    /// Personensuche: Name, an alle
    Seek = 11,
    /// Retter: "diese verschuettete Person ist gefunden", signiert, an alle
    Found = 12,
    /// Lagekarte: Punkt (Wasser, Gefahr, Sammelpunkt ...), an alle
    Mark = 13,
    /// Lagekarte: "stimmt" / "stimmt nicht mehr" zu einem Punkt
    Vote = 14,
    /// Hilfe zu einem Notruf: "gehoert" (Rueckweg) oder "ich komme" (signiert, an alle)
    SosHelp = 15,
}

impl Kind {
    pub fn from_u8(v: u8) -> Result<Self> {
        Ok(match v {
            0 => Kind::Data,
            1 => Kind::Ack,
            2 => Kind::Announce,
            3 => Kind::RouteReq,
            4 => Kind::RouteRep,
            5 => Kind::Trace,
            6 => Kind::Sos,
            7 => Kind::SyncOffer,
            8 => Kind::SyncReq,
            9 => Kind::Frag,
            10 => Kind::Safe,
            11 => Kind::Seek,
            12 => Kind::Found,
            13 => Kind::Mark,
            14 => Kind::Vote,
            15 => Kind::SosHelp,
            x => return Err(Error::Unknown(x)),
        })
    }

    /// Version des Rahmens. Nachrichten, Quittungen und Stimmen haben seit
    /// Version 2 einen anderen Aufbau; aeltere Apps und LoRa-Module verwerfen
    /// sie. Notrufe, Sicherheits- und Gefunden-Meldungen, Suche, Lagepunkte und
    /// der Abgleich sind gleich geblieben und gelten zwischen alt und neu.
    pub fn version(self) -> u8 {
        match self {
            Kind::Data | Kind::Frag | Kind::Ack | Kind::Vote => 2,
            _ => 1,
        }
    }

    /// Wird diese Art im Netz gespeichert und an spaeter auftauchende Nachbarn weitergegeben?
    pub fn store_and_forward(self) -> bool {
        matches!(
            self,
            Kind::Data
                | Kind::Sos
                | Kind::Frag
                | Kind::Safe
                | Kind::Seek
                | Kind::Found
                | Kind::Mark
                | Kind::Vote
                | Kind::SosHelp
        )
    }
}

/// Prioritaet 0 = SOS ... 3 = Hintergrund.
#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Debug)]
pub struct Prio(pub u8);

impl Prio {
    pub const SOS: Prio = Prio(0);
    pub const MESSAGE: Prio = Prio(1);
    pub const STATUS: Prio = Prio(2);
    pub const BACKGROUND: Prio = Prio(3);

    /// Den Vorrang im Kopf setzt der Absender, also darf ihm niemand blind
    /// glauben: "SOS" (umgeht Sendebremse und Sendezeit-Reserve) gilt nur fuer
    /// echte Notrufe, alles andere bekommt hoechstens Nachrichten-Vorrang.
    pub fn allowed(self, kind: Kind) -> Prio {
        match kind {
            Kind::Sos => Prio::SOS,
            _ => self.max(Prio::MESSAGE),
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Header {
    pub kind: Kind,
    pub prio: Prio,
    pub hops: u8,
    pub max_hops: u8,
    pub msg_id: [u8; 4],
    pub dst: NodeId,
    pub ttl_units: u8,
}

impl Header {
    pub fn new(kind: Kind, prio: Prio, msg_id: [u8; 4], dst: NodeId) -> Self {
        Self {
            kind,
            prio,
            hops: 0,
            max_hops: DEFAULT_MAX_HOPS,
            msg_id,
            dst,
            ttl_units: TTL_MAX_UNITS,
        }
    }

    pub fn encode(&self) -> [u8; HEADER_LEN] {
        let mut b = [0u8; HEADER_LEN];
        b[0] = (self.kind.version() << 4) | (self.kind as u8);
        b[1] = ((self.prio.0 & 3) << 6) | (self.hops.min(15) << 2) | reach_code(self.max_hops);
        b[2..6].copy_from_slice(&self.msg_id);
        b[6..9].copy_from_slice(&self.dst.0);
        b[9] = self.ttl_units;
        b
    }

    pub fn decode(buf: &[u8]) -> Result<(Header, &[u8])> {
        if buf.len() < HEADER_LEN {
            return Err(Error::Truncated);
        }
        let kind = Kind::from_u8(buf[0] & 0x0f)?;
        if buf[0] >> 4 != kind.version() {
            return Err(Error::Unknown(buf[0]));
        }
        let h = Header {
            kind,
            prio: Prio(buf[1] >> 6).allowed(kind),
            hops: (buf[1] >> 2) & 15,
            max_hops: REACH[(buf[1] & 3) as usize],
            msg_id: [buf[2], buf[3], buf[4], buf[5]],
            dst: NodeId([buf[6], buf[7], buf[8]]),
            ttl_units: buf[9],
        };
        if h.ttl_units > TTL_MAX_UNITS {
            return Err(Error::Invalid("laufzeit"));
        }
        Ok((h, &buf[HEADER_LEN..]))
    }

    /// Teil des Kopfs, der unterwegs gleich bleibt und deshalb mit authentifiziert wird
    /// (Version/Art, ID, Ziel). Hops und Restlaufzeit aendern sich pro Hop.
    pub fn aad(&self) -> [u8; 8] {
        let e = self.encode();
        [e[0], e[2], e[3], e[4], e[5], e[6], e[7], e[8]]
    }

    pub fn ttl_ms(&self) -> u64 {
        self.ttl_units as u64 * TTL_UNIT_MS
    }
}

pub fn frame(h: &Header, body: &[u8]) -> Vec<u8> {
    let mut v = Vec::with_capacity(HEADER_LEN + body.len());
    v.extend_from_slice(&h.encode());
    v.extend_from_slice(body);
    v
}

// ---------------------------------------------------------------- ACK

/// Was eine gueltige Quittung aussagt.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum AckState {
    /// Geraet hat die Nachricht erhalten.
    Delivered,
    /// Person hat sie geoeffnet.
    Read,
}

/// Eine Quittung: Bezug (untere 16 bit der Nachrichten-ID) und Nachweis
/// ([`crate::crypto::proofs`]), den nur der Empfaenger bilden kann.
pub type Ack = (u16, [u8; LOCK_LEN]);

/// Untere 16 bit der Nachrichten-ID, auf die sich eine Quittung bezieht.
pub fn ack_ref(msg_id: [u8; 4]) -> u16 {
    u16::from_be_bytes([msg_id[2], msg_id[3]])
}

/// Schloss einer Nachricht an einen Kontakt: die ersten 8 B des Rumpfs. Bei
/// Gruppen steht dort Geheimtext; dazu gibt es keinen Nachweis, also auch nie
/// eine gueltige Quittung.
pub fn lock_of(kind: Kind, body: &[u8]) -> Option<[u8; LOCK_LEN]> {
    if !matches!(kind, Kind::Data | Kind::Frag) {
        return None;
    }
    body.get(..LOCK_LEN)?.try_into().ok()
}

/// Passt der Nachweis zum Schloss dieser Nachricht?
pub fn check_ack(msg_id: [u8; 4], lock: [u8; LOCK_LEN], proof: [u8; LOCK_LEN]) -> Option<AckState> {
    let one = step(msg_id, proof);
    if one == lock {
        Some(AckState::Delivered)
    } else if step(msg_id, one) == lock {
        Some(AckState::Read)
    } else {
        None
    }
}

/// Bytes je Quittung und so viele passen in einen Rahmen.
pub const ACK_LEN: usize = 2 + LOCK_LEN;
pub const ACKS_MAX: usize = (MAX_FRAME - HEADER_LEN - 1) / ACK_LEN;

/// `[anzahl 1 B] + n x ([ref 2 B][nachweis 8 B])`, hoechstens [`ACKS_MAX`].
pub fn encode_acks(acks: &[Ack]) -> Vec<u8> {
    let n = acks.len().min(ACKS_MAX);
    let mut v = Vec::with_capacity(1 + ACK_LEN * n);
    v.push(n as u8);
    for (r, p) in &acks[..n] {
        v.extend_from_slice(&r.to_be_bytes());
        v.extend_from_slice(p);
    }
    v
}

pub fn decode_acks(body: &[u8]) -> Result<Vec<Ack>> {
    let mut r = Reader::new(body);
    let n = r.u8()? as usize;
    let mut out = Vec::with_capacity(n);
    for _ in 0..n {
        out.push((r.u16()?, r.array()?));
    }
    r.finish()?;
    Ok(out)
}

// ---------------------------------------------------------------- TRACE

/// Ein Hop im Traceroute (6 B).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct TraceHop {
    pub node: NodeId,
    /// Empfangsstaerke in -dBm (z. B. 48 = -48 dBm).
    pub rssi_neg: u8,
    /// Signal-Rausch-Abstand in 0,25 dB.
    pub snr_q: i8,
    /// Transport: 0 ble, 1 wlan, 2 lora, 3 funk, 4 internet.
    pub transport: u8,
}

/// Trace-Rumpf: `[art 1 B: 0 anfrage, 1 antwort][bezug 4 B][hops 6 B ...]`.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Trace {
    pub reply: bool,
    pub reference: [u8; 4],
    pub hops: Vec<TraceHop>,
}

impl Trace {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = vec![self.reply as u8];
        v.extend_from_slice(&self.reference);
        for h in &self.hops {
            v.extend_from_slice(&h.node.0);
            v.push(h.rssi_neg);
            v.push(h.snr_q as u8);
            v.push(h.transport);
        }
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let reply = match r.u8()? {
            0 => false,
            1 => true,
            x => return Err(Error::Unknown(x)),
        };
        let reference = r.array()?;
        if !r.remaining().is_multiple_of(6) {
            return Err(Error::Truncated);
        }
        let mut hops = vec![];
        while r.remaining() > 0 {
            hops.push(TraceHop {
                node: NodeId(r.array()?),
                rssi_neg: r.u8()?,
                snr_q: r.u8()? as i8,
                transport: r.u8()?,
            });
        }
        Ok(Self {
            reply,
            reference,
            hops,
        })
    }
}

// ---------------------------------------------------------------- SOS

/// Notruf: unverschluesselt, signiert, Prioritaet 0 (PROTOKOLL.md 4.4).
///
/// `[schluessel 32][position 11][code 1][zeit 4][signatur 64]` = 112 B
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Sos {
    pub sender: crate::identity::PublicId,
    pub position: crate::content::Position,
    pub code: u8,
    /// Sekunden seit 1970.
    pub time_s: u32,
    /// Akku in Prozent (0-100), falls bekannt. Steht hinter der Zeit; ohne Akku
    /// ist der Notruf ein Byte kuerzer (aeltere Form, weiter gueltig).
    pub battery: Option<u8>,
    pub sig: [u8; 64],
}

impl Sos {
    fn signed_part(&self, msg_id: [u8; 4]) -> Vec<u8> {
        let mut v = Vec::with_capacity(53);
        v.extend_from_slice(b"og/1/sos");
        v.extend_from_slice(&msg_id);
        v.extend_from_slice(&self.sender.0);
        self.position.encode(&mut v);
        v.push(self.code);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        if let Some(b) = self.battery {
            v.push(b);
        }
        v
    }

    pub fn new(
        me: &crate::identity::Identity,
        msg_id: [u8; 4],
        position: crate::content::Position,
        code: u8,
        time_s: u32,
        battery: Option<u8>,
    ) -> Self {
        let mut s = Sos {
            sender: me.public(),
            position,
            code,
            time_s,
            battery: battery.map(|b| b.min(100)),
            sig: [0; 64],
        };
        s.sig = me.sign(&s.signed_part(msg_id));
        s
    }

    pub fn verify(&self, msg_id: [u8; 4]) -> Result<()> {
        self.sender.verify(&self.signed_part(msg_id), &self.sig)
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(113);
        v.extend_from_slice(&self.sender.0);
        self.position.encode(&mut v);
        v.push(self.code);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        if let Some(b) = self.battery {
            v.push(b);
        }
        v.extend_from_slice(&self.sig);
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let sender = crate::identity::PublicId(r.array()?);
        let position = crate::content::Position::decode(&mut r)?;
        let code = r.u8()?;
        let time_s = u32::from_be_bytes(r.array()?);
        // noch 65 Bytes: Akku + Signatur; noch 64: nur Signatur
        let battery = match r.remaining() {
            65 => Some(r.u8()?.min(100)),
            _ => None,
        };
        let s = Sos {
            sender,
            position,
            code,
            time_s,
            battery,
            sig: r.array()?,
        };
        r.finish()?;
        Ok(s)
    }
}

// ---------------------------------------------------------------- HILFE ZUM NOTRUF

/// Hilfe zu einem Notruf (Art 15, PROTOKOLL.md 4.8). Erstes Byte = Unterart.
#[derive(Clone, PartialEq, Eq, Debug)]
pub enum SosHelp {
    /// `[0][notruf-id 4][node-id 3]`: dieses Handy hat den Notruf angezeigt.
    /// Laeuft nur auf dem Rueckweg des Notrufs zum Absender (Ziel `000000`).
    Heard { sos: [u8; 4], by: NodeId },
    /// "Ich komme": signiert, an alle (auch andere Helfer sehen es).
    Coming(Coming),
}

impl SosHelp {
    pub fn encode(&self) -> Vec<u8> {
        match self {
            SosHelp::Heard { sos, by } => {
                let mut v = vec![0u8];
                v.extend_from_slice(sos);
                v.extend_from_slice(&by.0);
                v
            }
            SosHelp::Coming(c) => {
                let mut v = vec![1u8];
                v.extend_from_slice(&c.encode());
                v
            }
        }
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        match body.first() {
            Some(0) => {
                let mut r = Reader::new(&body[1..]);
                let sos = r.array()?;
                let by = NodeId(r.array()?);
                r.finish()?;
                Ok(SosHelp::Heard { sos, by })
            }
            Some(1) => Ok(SosHelp::Coming(Coming::decode(&body[1..])?)),
            Some(&x) => Err(Error::Unknown(x)),
            None => Err(Error::Truncated),
        }
    }
}

/// "Ich komme" zu einem Notruf.
///
/// `[notruf-absender 32][helfer 32][minuten 1][flags 1][position 11, wenn flags bit0][zeit 4][name][signatur 64]`
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Coming {
    pub sos_sender: crate::identity::PublicId,
    pub helper: crate::identity::PublicId,
    /// geschaetzte Ankunft in Minuten, 0 = ohne Angabe
    pub eta_min: u8,
    /// Standort des Helfers, nur wenn er es will
    pub position: Option<crate::content::Position>,
    /// Sekunden seit 1970.
    pub time_s: u32,
    pub name: String,
    pub sig: [u8; 64],
}

impl Coming {
    fn put_fields(&self, v: &mut Vec<u8>) {
        v.extend_from_slice(&self.sos_sender.0);
        v.extend_from_slice(&self.helper.0);
        v.push(self.eta_min);
        v.push(self.position.is_some() as u8);
        if let Some(p) = &self.position {
            p.encode(v);
        }
        v.extend_from_slice(&self.time_s.to_be_bytes());
        crate::util::put_short_str(v, &self.name);
    }

    fn signed_part(&self) -> Vec<u8> {
        let mut v = b"og/1/coming".to_vec();
        self.put_fields(&mut v);
        v
    }

    pub fn new(
        me: &crate::identity::Identity,
        sos_sender: crate::identity::PublicId,
        eta_min: u8,
        position: Option<crate::content::Position>,
        time_s: u32,
        name: &str,
    ) -> Self {
        let mut end = name.len().min(SAFE_NAME_MAX);
        while !name.is_char_boundary(end) {
            end -= 1;
        }
        let mut c = Coming {
            sos_sender,
            helper: me.public(),
            eta_min,
            position,
            time_s,
            name: name[..end].to_string(),
            sig: [0; 64],
        };
        c.sig = me.sign(&c.signed_part());
        c
    }

    pub fn verify(&self) -> Result<()> {
        self.helper.verify(&self.signed_part(), &self.sig)
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(170);
        self.put_fields(&mut v);
        v.extend_from_slice(&self.sig);
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let sos_sender = crate::identity::PublicId(r.array()?);
        let helper = crate::identity::PublicId(r.array()?);
        let eta_min = r.u8()?;
        let flags = r.u8()?;
        let position = if flags & 1 != 0 {
            Some(crate::content::Position::decode(&mut r)?)
        } else {
            None
        };
        let time_s = u32::from_be_bytes(r.array()?);
        let name = r.short_str()?;
        if name.len() > SAFE_NAME_MAX {
            return Err(Error::Invalid("name"));
        }
        let sig = r.array()?;
        r.finish()?;
        Ok(Coming {
            sos_sender,
            helper,
            eta_min,
            position,
            time_s,
            name,
            sig,
        })
    }
}

// ---------------------------------------------------------------- SICHER / SUCHE

/// Laengster Name in einer Sicherheitsmeldung (Bytes).
pub const SAFE_NAME_MAX: usize = 24;

/// "Ich bin in Sicherheit" (PROTOKOLL.md 4.5): unverschluesselt, signiert, an alle.
///
/// `[schluessel 32][status 1][personen 1][flags 1][position 11, wenn flags bit0][zeit 4][name][signatur 64]`
///
/// Die Signatur haengt **nicht** an der Nachrichten-ID: jedes Handy, das die
/// Meldung kennt, darf sie auf eine Suche hin unter neuer ID wieder aussenden.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Safe {
    pub sender: crate::identity::PublicId,
    /// 0 sicher, 1 leicht verletzt, 2 in einer unterkunft, 3 verlasse das gebiet, 4 brauche hilfe (nicht dringend)
    pub status: u8,
    /// mit so vielen Personen (0 = allein / keine Angabe)
    pub people: u8,
    /// grob (~1 km), nur wenn der Absender es will
    pub position: Option<crate::content::Position>,
    /// Sekunden seit 1970.
    pub time_s: u32,
    pub name: String,
    pub sig: [u8; 64],
}

impl Safe {
    fn put_fields(&self, v: &mut Vec<u8>) {
        v.extend_from_slice(&self.sender.0);
        v.push(self.status);
        v.push(self.people);
        v.push(self.position.is_some() as u8);
        if let Some(p) = &self.position {
            p.encode(v);
        }
        v.extend_from_slice(&self.time_s.to_be_bytes());
        crate::util::put_short_str(v, &self.name);
    }

    fn signed_part(&self) -> Vec<u8> {
        let mut v = b"og/1/safe".to_vec();
        self.put_fields(&mut v);
        v
    }

    pub fn new(
        me: &crate::identity::Identity,
        status: u8,
        people: u8,
        position: Option<crate::content::Position>,
        time_s: u32,
        name: &str,
    ) -> Self {
        let mut end = name.len().min(SAFE_NAME_MAX);
        while !name.is_char_boundary(end) {
            end -= 1;
        }
        let mut s = Safe {
            sender: me.public(),
            status,
            people,
            position: position.map(|p| p.coarse()),
            time_s,
            name: name[..end].to_string(),
            sig: [0; 64],
        };
        s.sig = me.sign(&s.signed_part());
        s
    }

    pub fn verify(&self) -> Result<()> {
        self.sender.verify(&self.signed_part(), &self.sig)
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(128);
        self.put_fields(&mut v);
        v.extend_from_slice(&self.sig);
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let sender = crate::identity::PublicId(r.array()?);
        let status = r.u8()?;
        let people = r.u8()?;
        let flags = r.u8()?;
        let position = if flags & 1 != 0 {
            Some(crate::content::Position::decode(&mut r)?)
        } else {
            None
        };
        let time_s = u32::from_be_bytes(r.array()?);
        let name = r.short_str()?;
        if name.len() > SAFE_NAME_MAX {
            return Err(Error::Invalid("name"));
        }
        let s = Safe {
            sender,
            status,
            people,
            position,
            time_s,
            name,
            sig: r.array()?,
        };
        r.finish()?;
        Ok(s)
    }

    /// Passt der Name zur Suche? Gross/klein egal, Teilwort genuegt.
    pub fn matches(&self, query: &str) -> bool {
        let q = query.trim().to_lowercase();
        q.chars().count() >= 2 && self.name.to_lowercase().contains(&q)
    }
}

/// Personensuche: `[name][zeit 4]`. Wer passende Sicherheitsmeldungen kennt,
/// sendet sie erneut aus; wer selbst so heisst, bekommt einen Hinweis.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Seek {
    pub query: String,
    pub time_s: u32,
}

impl Seek {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(32);
        crate::util::put_short_str(&mut v, &self.query);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let query = r.short_str()?;
        if query.len() > SAFE_NAME_MAX || query.trim().chars().count() < 2 {
            return Err(Error::Invalid("suche"));
        }
        let s = Seek {
            query,
            time_s: u32::from_be_bytes(r.array()?),
        };
        r.finish()?;
        Ok(s)
    }
}

// ---------------------------------------------------------------- GEFUNDEN

/// Retter meldet eine verschuettete Person als gefunden (PROTOKOLL.md 4.6).
///
/// `[gefunden 32][finder 32][zeit 4][signatur 64]` = 132 B, signiert vom Finder.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Found {
    pub found: crate::identity::PublicId,
    pub finder: crate::identity::PublicId,
    pub time_s: u32,
    pub sig: [u8; 64],
}

impl Found {
    fn signed_part(&self) -> Vec<u8> {
        let mut v = b"og/1/found".to_vec();
        v.extend_from_slice(&self.found.0);
        v.extend_from_slice(&self.finder.0);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        v
    }

    pub fn new(
        me: &crate::identity::Identity,
        found: crate::identity::PublicId,
        time_s: u32,
    ) -> Self {
        let mut f = Found {
            found,
            finder: me.public(),
            time_s,
            sig: [0; 64],
        };
        f.sig = me.sign(&f.signed_part());
        f
    }

    pub fn verify(&self) -> Result<()> {
        self.finder.verify(&self.signed_part(), &self.sig)
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(132);
        v.extend_from_slice(&self.found.0);
        v.extend_from_slice(&self.finder.0);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        v.extend_from_slice(&self.sig);
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let f = Found {
            found: crate::identity::PublicId(r.array()?),
            finder: crate::identity::PublicId(r.array()?),
            time_s: u32::from_be_bytes(r.array()?),
            sig: r.array()?,
        };
        r.finish()?;
        Ok(f)
    }
}

// ---------------------------------------------------------------- LAGEKARTE

/// Arten von Kartenpunkten. Ueber die Luft geht nur die Nummer.
pub mod mark_kind {
    pub const WATER: u8 = 0;
    pub const FOOD: u8 = 1;
    pub const SHELTER: u8 = 2;
    pub const DOCTOR: u8 = 3;
    pub const POWER: u8 = 4;
    pub const NETWORK: u8 = 5;
    pub const MEETING: u8 = 6;
    pub const DANGER: u8 = 7;
    pub const BLOCKED: u8 = 8;
    pub const FIRE: u8 = 9;
    pub const FLOOD: u8 = 10;
    pub const COLLAPSE: u8 = 11;
    pub const COUNT: u8 = 12;
}

/// Wie lange ein Punkt gilt, je nach Art (6 h bis 3 Tage).
pub fn mark_life_ms(kind: u8) -> u64 {
    use mark_kind::*;
    let h = match kind {
        FIRE => 6,
        FOOD | POWER | NETWORK => 12,
        SHELTER | MEETING | COLLAPSE => 72,
        _ => 24,
    };
    h * 3_600_000
}

/// Lagekarten-Punkt (PROTOKOLL.md 4.7): `[art 1][position 11][zeit 4]` = 16 B,
/// unsigniert. Die ID sind die ersten 4 B eines Hashs ueber diese 16 B: jeder,
/// der den Punkt kennt, kann ihn unter neuer Nachrichten-ID weitergeben.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Mark {
    pub kind: u8,
    pub position: crate::content::Position,
    pub time_s: u32,
}

impl Mark {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(16);
        v.push(self.kind);
        self.position.encode(&mut v);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let m = Mark {
            kind: r.u8()?,
            position: crate::content::Position::decode(&mut r)?,
            time_s: u32::from_be_bytes(r.array()?),
        };
        r.finish()?;
        Ok(m)
    }

    pub fn id(&self) -> [u8; 4] {
        use blake2::{Blake2s256, Digest};
        let h: [u8; 32] = Blake2s256::new()
            .chain_update(b"og/1/mark")
            .chain_update(self.encode())
            .finalize()
            .into();
        [h[0], h[1], h[2], h[3]]
    }

    /// Ablauf in ms seit 1970.
    pub fn expires_ms(&self) -> u64 {
        self.time_s as u64 * 1000 + mark_life_ms(self.kind)
    }
}

/// Stimme zu einem Punkt, unterschrieben:
/// `[punkt 4][wert 1][waehler 32][zeit 4][signatur 64]` = 105 B. Jeder Schluessel
/// zaehlt je Punkt einmal. Wie viele Schluessel sich jemand anlegt, verhindert
/// das nicht; verlaesslich ist deshalb nur die Zahl der eigenen Kontakte.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Vote {
    pub mark: [u8; 4],
    /// true = stimmt, false = stimmt nicht mehr
    pub yes: bool,
    pub voter: PublicId,
    pub time_s: u32,
    pub sig: [u8; 64],
}

impl Vote {
    pub fn sign(me: &Identity, mark: [u8; 4], yes: bool, time_s: u32) -> Self {
        let mut v = Vote {
            mark,
            yes,
            voter: me.public(),
            time_s,
            sig: [0; 64],
        };
        v.sig = me.sign(&v.signed());
        v
    }

    fn signed(&self) -> Vec<u8> {
        let mut v = b"og/2/vote".to_vec();
        self.fields(&mut v);
        v
    }

    fn fields(&self, v: &mut Vec<u8>) {
        v.extend_from_slice(&self.mark);
        v.push(self.yes as u8);
        v.extend_from_slice(&self.voter.0);
        v.extend_from_slice(&self.time_s.to_be_bytes());
    }

    pub fn verify(&self) -> Result<()> {
        self.voter.verify(&self.signed(), &self.sig)
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(105);
        self.fields(&mut v);
        v.extend_from_slice(&self.sig);
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let mark = r.array()?;
        let yes = match r.u8()? {
            0 => false,
            1 => true,
            _ => return Err(Error::Invalid("stimme")),
        };
        let v = Vote {
            mark,
            yes,
            voter: PublicId(r.array()?),
            time_s: u32::from_be_bytes(r.array()?),
            sig: r.array()?,
        };
        r.finish()?;
        Ok(v)
    }
}

// ---------------------------------------------------------------- SYNC

/// Bloom-Filter (512 bit = 64 B) ueber gesehene Nachrichten-IDs, fuer
/// `SYNC-OFFER`: "das habe ich schon, schick mir den Rest".
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Bloom(pub [u8; 64]);

impl Default for Bloom {
    fn default() -> Self {
        Bloom([0; 64])
    }
}

impl Bloom {
    fn bits(id: [u8; 4]) -> [usize; 3] {
        let v = u32::from_be_bytes(id);
        let h = v.wrapping_mul(0x9E37_79B1);
        [
            (v & 511) as usize,
            ((v >> 9) & 511) as usize,
            ((h >> 20) & 511) as usize,
        ]
    }
    pub fn insert(&mut self, id: [u8; 4]) {
        for b in Self::bits(id) {
            self.0[b / 8] |= 1 << (b % 8);
        }
    }
    pub fn contains(&self, id: [u8; 4]) -> bool {
        Self::bits(id)
            .iter()
            .all(|&b| self.0[b / 8] & (1 << (b % 8)) != 0)
    }
}

// ---------------------------------------------------------------- SYNC-REQ

/// Version des Bereichsabgleichs (`SYNC-REQ`, PROTOKOLL 3.4.2).
pub const SYNC_VERSION: u8 = 1;

/// Ein Stueck einer Abgleich-Nachricht. Bereiche schliessen lueckenlos an:
/// der erste beginnt bei `lo` der Nachricht, jeder weitere bei `hi + 1`
/// des vorigen. `Want` beansprucht keinen Bereich.
#[derive(Clone, PartialEq, Eq, Debug)]
pub enum SyncPart {
    /// Bereich bis `hi` ist gleich, nichts zu tun.
    Skip { hi: u32 },
    /// Bereich bis `hi` in gleich breite Teile (`sync_children`), je Teil
    /// Anzahl und Pruefsumme meiner IDs.
    Split { hi: u32, kids: Vec<(u16, u32)> },
    /// Alle meine IDs bis `hi`.
    Ids { hi: u32, ids: Vec<u32> },
    /// "Diese fehlen mir, schick sie."
    Want { ids: Vec<u32> },
}

/// Abgleich-Nachricht: `[version 1][flags 1][lo 4][token 4, wenn eroeffnend][stuecke …]`.
/// flags bit 0: eroeffnende Nachricht. Eroeffnen beide Seiten gleichzeitig,
/// antwortet nur, wer das groessere Token hat (ein Abgleich statt zwei).
/// Stuecke: `[0][hi 4]` · `[1][hi 4][n 1][(anzahl 2, pruefsumme 4) · n]` ·
/// `[2][hi 4][n 1][ids 4·n]` · `[3][n 1][ids 4·n]`.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct SyncMsg {
    pub lo: u32,
    /// nur in eroeffnenden Nachrichten
    pub open: Option<u32>,
    pub parts: Vec<SyncPart>,
}

impl SyncPart {
    fn len(&self) -> usize {
        match self {
            SyncPart::Skip { .. } => 5,
            SyncPart::Split { kids, .. } => 6 + 6 * kids.len(),
            SyncPart::Ids { ids, .. } => 6 + 4 * ids.len(),
            SyncPart::Want { ids } => 2 + 4 * ids.len(),
        }
    }
    /// Ende des Bereichs (`None` bei `Want`).
    pub fn hi(&self) -> Option<u32> {
        match self {
            SyncPart::Skip { hi } | SyncPart::Split { hi, .. } | SyncPart::Ids { hi, .. } => {
                Some(*hi)
            }
            SyncPart::Want { .. } => None,
        }
    }
}

impl SyncMsg {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = vec![SYNC_VERSION, self.open.is_some() as u8];
        v.extend_from_slice(&self.lo.to_be_bytes());
        if let Some(t) = self.open {
            v.extend_from_slice(&t.to_be_bytes());
        }
        for p in &self.parts {
            match p {
                SyncPart::Skip { hi } => {
                    v.push(0);
                    v.extend_from_slice(&hi.to_be_bytes());
                }
                SyncPart::Split { hi, kids } => {
                    v.push(1);
                    v.extend_from_slice(&hi.to_be_bytes());
                    v.push(kids.len() as u8);
                    for (count, fp) in kids {
                        v.extend_from_slice(&count.to_be_bytes());
                        v.extend_from_slice(&fp.to_be_bytes());
                    }
                }
                SyncPart::Ids { hi, ids } => {
                    v.push(2);
                    v.extend_from_slice(&hi.to_be_bytes());
                    v.push(ids.len() as u8);
                    for id in ids {
                        v.extend_from_slice(&id.to_be_bytes());
                    }
                }
                SyncPart::Want { ids } => {
                    v.push(3);
                    v.push(ids.len() as u8);
                    for id in ids {
                        v.extend_from_slice(&id.to_be_bytes());
                    }
                }
            }
        }
        v
    }

    pub fn decode(b: &[u8]) -> Result<Self> {
        let mut r = Reader::new(b);
        if r.u8()? != SYNC_VERSION {
            return Err(Error::Invalid("abgleich-version"));
        }
        let flags = r.u8()?;
        let lo = r.u32()?;
        let open = if flags & 1 != 0 { Some(r.u32()?) } else { None };
        let mut parts = Vec::new();
        while r.remaining() > 0 {
            let p = match r.u8()? {
                0 => SyncPart::Skip { hi: r.u32()? },
                1 => {
                    let hi = r.u32()?;
                    let n = r.u8()? as usize;
                    let kids = (0..n)
                        .map(|_| Ok((r.u16()?, r.u32()?)))
                        .collect::<Result<_>>()?;
                    SyncPart::Split { hi, kids }
                }
                2 => {
                    let hi = r.u32()?;
                    let n = r.u8()? as usize;
                    let ids = (0..n).map(|_| r.u32()).collect::<Result<_>>()?;
                    SyncPart::Ids { hi, ids }
                }
                3 => {
                    let n = r.u8()? as usize;
                    let ids = (0..n).map(|_| r.u32()).collect::<Result<_>>()?;
                    SyncPart::Want { ids }
                }
                _ => return Err(Error::Invalid("abgleich-stueck")),
            };
            parts.push(p);
        }
        Ok(SyncMsg { lo, open, parts })
    }

    /// Stuecke ab `lo` auf Nachrichten mit hoechstens `room` Byte verteilen.
    /// Lange `Want`-Listen werden geteilt.
    pub fn pack(lo: u32, open: Option<u32>, parts: Vec<SyncPart>, room: usize) -> Vec<SyncMsg> {
        const WANT_MAX: usize = 40;
        let mut out = Vec::new();
        let head = 6 + if open.is_some() { 4 } else { 0 };
        let mut cur = SyncMsg {
            lo,
            open,
            parts: vec![],
        };
        let mut size = head;
        let mut next_lo = lo;
        let mut flat = Vec::new();
        for p in parts {
            match p {
                SyncPart::Want { ids } if ids.len() > WANT_MAX => {
                    for c in ids.chunks(WANT_MAX) {
                        flat.push(SyncPart::Want { ids: c.to_vec() });
                    }
                }
                p => flat.push(p),
            }
        }
        for p in flat {
            if size + p.len() > room && !cur.parts.is_empty() {
                out.push(std::mem::replace(
                    &mut cur,
                    SyncMsg {
                        lo: next_lo,
                        open,
                        parts: vec![],
                    },
                ));
                size = head;
            }
            if let Some(hi) = p.hi() {
                next_lo = hi.wrapping_add(1);
            }
            size += p.len();
            cur.parts.push(p);
        }
        if !cur.parts.is_empty() {
            out.push(cur);
        }
        out
    }
}

/// Teile eines Bereichs `lo..=hi` fuer `SyncPart::Split`: bis zu 16 gleich
/// breite Bereiche (`(lo, hi)`), auf beiden Seiten gleich berechnet.
pub fn sync_children(lo: u32, hi: u32) -> Vec<(u32, u32)> {
    let span = hi as u64 - lo as u64 + 1;
    let step = span.div_ceil(16);
    let mut out = Vec::with_capacity(16);
    let mut a = lo as u64;
    while a <= hi as u64 {
        let b = (a + step - 1).min(hi as u64);
        out.push((a as u32, b as u32));
        a = b + 1;
    }
    out
}

/// Pruefsumme einer ID-Menge: Summe gemischter IDs (reihenfolgefrei).
pub fn sync_fp(ids: &[u32]) -> u32 {
    ids.iter().fold(0u32, |a, &id| {
        let mut z = (id as u64).wrapping_add(0x9E37_79B9_7F4A_7C15);
        z = (z ^ (z >> 30)).wrapping_mul(0xBF58_476D_1CE4_E5B9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94D0_49BB_1331_11EB);
        a.wrapping_add((z ^ (z >> 31)) as u32)
    })
}

// ---------------------------------------------------------------- FRAG

/// Groesster Mesh-Rahmen (passt in ein LoRa-Paket mit Reserve). Groessere
/// Nachrichten werden in Fragmente geteilt.
pub const MAX_FRAME: usize = 200;

/// Fragment-Kopf im Rumpf eines `Frag`-Rahmens: `[gruppe 4][index 1][anzahl 1]`.
/// `gruppe` ist die Nachrichten-ID des Ganzen.
pub const FRAG_OVERHEAD: usize = 6;

/// Nutzdaten pro Fragment.
pub const FRAG_ROOM: usize = MAX_FRAME - HEADER_LEN - FRAG_OVERHEAD;
/// Dasselbe bei Nachrichten an einen Kontakt: jedes Stueck traegt sein Schloss.
pub const FRAG_ROOM_LOCKED: usize = FRAG_ROOM - LOCK_LEN;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct FragHead {
    pub group: [u8; 4],
    pub index: u8,
    pub count: u8,
}

impl FragHead {
    pub fn decode(body: &[u8]) -> Result<(Self, &[u8])> {
        let mut r = Reader::new(body);
        let h = FragHead {
            group: r.array()?,
            index: r.u8()?,
            count: r.u8()?,
        };
        if h.count == 0 || h.index >= h.count {
            return Err(Error::Invalid("fragment"));
        }
        Ok((h, r.rest()))
    }
}

/// Teilt `payload` in Fragment-Rumpfe zu hoechstens `room` Nutzbytes.
pub fn fragment(group: [u8; 4], payload: &[u8], room: usize) -> Result<Vec<Vec<u8>>> {
    if room == 0 {
        return Err(Error::Invalid("room"));
    }
    let chunks: Vec<&[u8]> = payload.chunks(room).collect();
    if chunks.is_empty() || chunks.len() > 255 {
        return Err(Error::Invalid("zu gross"));
    }
    let n = chunks.len() as u8;
    Ok(chunks
        .iter()
        .enumerate()
        .map(|(i, c)| {
            let mut v = Vec::with_capacity(FRAG_OVERHEAD + c.len());
            v.extend_from_slice(&group);
            v.push(i as u8);
            v.push(n);
            v.extend_from_slice(c);
            v
        })
        .collect())
}

/// Sammelt Fragmente einer Gruppe wieder zusammen.
#[derive(Default, Debug)]
pub struct Reassembly {
    parts: Vec<Option<Vec<u8>>>,
}

impl Reassembly {
    /// Gibt den vollstaendigen Inhalt zurueck, sobald alle Teile da sind.
    pub fn add(&mut self, frag: &[u8]) -> Result<Option<Vec<u8>>> {
        let (h, data) = FragHead::decode(frag)?;
        let n = h.count as usize;
        if !self.parts.is_empty() && self.parts.len() != n {
            return Err(Error::Invalid("fragment"));
        }
        if self.parts.is_empty() {
            self.parts = vec![None; n];
        }
        self.parts[h.index as usize] = Some(data.to_vec());
        Ok(if self.parts.iter().all(Option::is_some) {
            Some(self.parts.iter().flatten().flatten().copied().collect())
        } else {
            None
        })
    }

    /// Bytes bisher.
    pub fn bytes(&self) -> usize {
        self.parts.iter().flatten().map(Vec::len).sum()
    }

    /// Bitmaske der fehlenden Teile (1 bit pro Fragment) fuer gezielte Wiederholung.
    pub fn missing_mask(&self) -> Vec<u8> {
        let mut m = vec![0u8; self.parts.len().div_ceil(8)];
        for (i, p) in self.parts.iter().enumerate() {
            if p.is_none() {
                m[i / 8] |= 1 << (i % 8);
            }
        }
        m
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn found_mark_vote_roundtrip() {
        use crate::identity::Identity;
        let me = Identity::from_secret([3; 32]);
        let other = Identity::from_secret([4; 32]).public();
        let f = Found::new(&me, other, 1000);
        let b = f.encode();
        assert_eq!(b.len(), 132);
        let d = Found::decode(&b).unwrap();
        assert!(d.verify().is_ok());
        let mut bad = d.clone();
        bad.found = me.public();
        assert!(bad.verify().is_err());

        let m = Mark {
            kind: mark_kind::FIRE,
            position: crate::content::Position::from_degrees(50.0, 8.0, 10.0, 0),
            time_s: 7,
        };
        let b = m.encode();
        assert_eq!(b.len(), 16);
        assert_eq!(Mark::decode(&b).unwrap(), m);
        assert_eq!(Mark::decode(&b).unwrap().id(), m.id());
        assert_eq!(m.expires_ms(), 7000 + 6 * 3_600_000);

        let v = Vote::sign(&me, m.id(), false, 9);
        let b = v.encode();
        assert_eq!(b.len(), 105);
        let d = Vote::decode(&b).unwrap();
        assert_eq!(d, v);
        assert!(d.verify().is_ok());
        // fremder Name oder umgedrehte Stimme: Unterschrift passt nicht
        assert!(Vote {
            voter: other,
            ..v.clone()
        }
        .verify()
        .is_err());
        assert!(Vote {
            yes: true,
            ..v.clone()
        }
        .verify()
        .is_err());
        let mut b2 = b.clone();
        b2[4] = 7;
        assert!(Vote::decode(&b2).is_err());
    }

    #[test]
    fn safe_and_seek_roundtrip_small_and_signed() {
        use crate::content::Position;
        use crate::identity::Identity;
        let me = Identity::from_secret([3; 32]);
        let pos = Position::from_degrees(50.11234, 8.68321, 5.0, 0);
        let s = Safe::new(&me, 2, 4, Some(pos), 1_800_000_000, "maria lópez");
        // position nur grob
        assert!(s.position.unwrap().accuracy_m() >= 990.0);
        let b = s.encode();
        assert_eq!(b.len(), 32 + 3 + 11 + 4 + 1 + "maria lópez".len() + 64);
        let back = Safe::decode(&b).unwrap();
        assert_eq!(back, s);
        assert!(back.verify().is_ok());
        let ohne = Safe::new(&me, 0, 0, None, 1, "ben");
        assert_eq!(
            ohne.encode().len(),
            32 + 3 + 4 + 1 + 3 + 64,
            "108 b ohne position"
        );
        // jede aenderung bricht die signatur
        let mut f = back.clone();
        f.status = 0;
        assert!(f.verify().is_err());
        let mut f = back.clone();
        f.time_s += 1;
        assert!(f.verify().is_err());
        // langer name wird gekuerzt (an zeichengrenze)
        let lang = Safe::new(&me, 0, 0, None, 1, "äääääääääääääääääääääääääää");
        assert!(lang.name.len() <= SAFE_NAME_MAX && lang.verify().is_ok());
        // suche: teilwort, gross/klein egal
        assert!(s.matches("LÓPEZ") && s.matches("mar") && !s.matches("m") && !s.matches("ben"));
        let q = Seek {
            query: "maria".into(),
            time_s: 7,
        };
        assert_eq!(Seek::decode(&q.encode()).unwrap(), q);
        assert!(Seek::decode(
            &Seek {
                query: "m".into(),
                time_s: 7
            }
            .encode()
        )
        .is_err());
        assert!(
            Kind::from_u8(10).unwrap() == Kind::Safe && Kind::from_u8(11).unwrap() == Kind::Seek
        );
    }

    #[test]
    fn header_is_ten_bytes_and_roundtrips() {
        let mut h = Header::new(Kind::Data, Prio::MESSAGE, [1, 2, 3, 4], NodeId([9, 8, 7]));
        h.hops = 3;
        h.ttl_units = 17;
        let e = h.encode();
        assert_eq!(e.len(), 10);
        let (d, rest) = Header::decode(&e).unwrap();
        assert_eq!(d, h);
        assert!(rest.is_empty());
        // reichweite in stufen, hops bis 15
        for (max, want) in [(0, 0), (7, 7), (9, 11), (15, 15)] {
            h.max_hops = max;
            h.hops = 15;
            let (d, _) = Header::decode(&h.encode()).unwrap();
            assert_eq!((d.max_hops, d.hops), (want, 15));
        }
        let mut f = frame(&h, &[]);
        set_reach(&mut f, 11);
        assert_eq!(Header::decode(&f).unwrap().0.max_hops, 11);
    }

    #[test]
    fn rejects_foreign_frames() {
        // ein meshtastic-paket beginnt nicht mit version 1 in den oberen 4 bit
        assert!(Header::decode(&[0xff; 12]).is_err());
        assert!(Header::decode(&[0x10; 5]).is_err());
    }

    #[test]
    fn acks_carry_their_proof() {
        let id = [1, 2, 3, 4];
        let p = crate::crypto::proofs(&[5; 32], id, b"kopf", b"rumpf");
        let a = vec![(ack_ref(id), p.got), (0xbeef, p.read)];
        let e = encode_acks(&a);
        assert_eq!(e.len(), 1 + 20);
        assert_eq!(decode_acks(&e).unwrap(), a);
        assert_eq!(check_ack(id, p.lock, p.got), Some(AckState::Delivered));
        assert_eq!(check_ack(id, p.lock, p.read), Some(AckState::Read));
        assert_eq!(check_ack(id, p.lock, [0; 8]), None);
        assert_eq!(check_ack(id, p.lock, p.lock), None);
        assert_eq!(check_ack([1, 2, 3, 5], p.lock, p.got), None);
        // ein voller Rahmen passt noch ueber LoRa
        assert!(HEADER_LEN + encode_acks(&vec![a[0]; 99]).len() <= MAX_FRAME);
    }

    #[test]
    fn versions_split_old_and_new() {
        let h = |k| Header::new(k, Prio::MESSAGE, [1; 4], NodeId([1, 2, 3])).encode();
        // gleich geblieben: alte und neue Apps verstehen sich
        for k in [
            Kind::Sos,
            Kind::Safe,
            Kind::Seek,
            Kind::Found,
            Kind::Mark,
            Kind::SosHelp,
        ] {
            assert_eq!(h(k)[0] >> 4, 1);
        }
        for k in [Kind::Data, Kind::Frag, Kind::Ack, Kind::Vote] {
            let mut b = h(k);
            assert_eq!(b[0] >> 4, 2);
            assert!(Header::decode(&b).is_ok());
            b[0] = 0x10 | k as u8;
            assert!(Header::decode(&b).is_err(), "altes Format gilt nicht mehr");
        }
    }

    #[test]
    fn trace_roundtrip() {
        let t = Trace {
            reply: true,
            reference: [1, 2, 3, 4],
            hops: vec![TraceHop {
                node: NodeId([1, 1, 1]),
                rssi_neg: 48,
                snr_q: -12,
                transport: 2,
            }],
        };
        assert_eq!(Trace::decode(&t.encode()).unwrap(), t);
    }

    #[test]
    fn bloom_has_no_false_negatives() {
        let mut b = Bloom::default();
        let ids: Vec<[u8; 4]> = (0..50u32)
            .map(|i| i.wrapping_mul(2654435761).to_be_bytes())
            .collect();
        ids.iter().for_each(|&i| b.insert(i));
        assert!(ids.iter().all(|&i| b.contains(i)));
    }

    #[test]
    fn fragments_reassemble_in_any_order() {
        let data: Vec<u8> = (0..1000u32).map(|i| (i * 7) as u8).collect();
        let mut fr = fragment([0, 0, 0, 77], &data, FRAG_ROOM).unwrap();
        assert_eq!(fr.len(), 6);
        assert!(fr.iter().all(|f| HEADER_LEN + f.len() <= MAX_FRAME));
        fr.reverse();
        let mut r = Reassembly::default();
        let mut out = None;
        for (i, f) in fr.iter().enumerate() {
            out = r.add(f).unwrap();
            if i < fr.len() - 1 {
                assert!(out.is_none());
                assert_ne!(r.missing_mask(), vec![0]);
            }
        }
        assert_eq!(out.unwrap(), data);
    }
}
