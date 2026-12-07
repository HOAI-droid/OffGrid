//! Mesh-Kopf und Rahmen (PROTOKOLL.md, Abschnitt 3).
//!
//! ```text
//! byte  bits   feld
//! 0     4|4    version (=1) | art
//! 1     2|3|3  prio | hops | max-hops
//! 2-5   32     nachrichten-id
//! 6-8   24     ziel (node-id, kanal-id, ffffff = alle, 000000 = rueckweg)
//! 9     8      restlaufzeit in 6-min-schritten (240 = 24 h)
//! ```

use crate::identity::NodeId;
use crate::util::Reader;
use crate::{Error, Result};

pub const VERSION: u8 = 1;
pub const HEADER_LEN: usize = 10;
/// 6 Minuten je Laufzeit-Einheit.
pub const TTL_UNIT_MS: u64 = 6 * 60 * 1000;
/// 24 h.
pub const TTL_MAX_UNITS: u8 = 240;
pub const DEFAULT_MAX_HOPS: u8 = 7;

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
            x => return Err(Error::Unknown(x)),
        })
    }

    /// Wird diese Art im Netz gespeichert und an spaeter auftauchende Nachbarn weitergegeben?
    pub fn store_and_forward(self) -> bool {
        matches!(self, Kind::Data | Kind::Sos | Kind::Frag)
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
        Self { kind, prio, hops: 0, max_hops: DEFAULT_MAX_HOPS, msg_id, dst, ttl_units: TTL_MAX_UNITS }
    }

    pub fn encode(&self) -> [u8; HEADER_LEN] {
        let mut b = [0u8; HEADER_LEN];
        b[0] = (VERSION << 4) | (self.kind as u8);
        b[1] = ((self.prio.0 & 3) << 6) | ((self.hops & 7) << 3) | (self.max_hops & 7);
        b[2..6].copy_from_slice(&self.msg_id);
        b[6..9].copy_from_slice(&self.dst.0);
        b[9] = self.ttl_units;
        b
    }

    pub fn decode(buf: &[u8]) -> Result<(Header, &[u8])> {
        if buf.len() < HEADER_LEN {
            return Err(Error::Truncated);
        }
        if buf[0] >> 4 != VERSION {
            return Err(Error::Unknown(buf[0]));
        }
        let h = Header {
            kind: Kind::from_u8(buf[0] & 0x0f)?,
            prio: Prio(buf[1] >> 6),
            hops: (buf[1] >> 3) & 7,
            max_hops: buf[1] & 7,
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

/// Zustand in einer Quittung.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
#[repr(u8)]
pub enum AckState {
    /// Geraet hat die Nachricht erhalten.
    Delivered = 1,
    /// Person hat sie geoeffnet.
    Read = 2,
    /// Empfaenger kennt den Absender nicht.
    Rejected = 3,
}

impl AckState {
    pub fn from_u8(v: u8) -> Result<Self> {
        Ok(match v {
            1 => AckState::Delivered,
            2 => AckState::Read,
            3 => AckState::Rejected,
            x => return Err(Error::Unknown(x)),
        })
    }
}

/// Untere 16 bit der Nachrichten-ID, auf die sich eine Quittung bezieht.
pub fn ack_ref(msg_id: [u8; 4]) -> u16 {
    u16::from_be_bytes([msg_id[2], msg_id[3]])
}

/// `[anzahl 1 B] + n x ([ref 2 B][zustand 1 B])` – 3 B pro Quittung.
pub fn encode_acks(acks: &[(u16, AckState)]) -> Vec<u8> {
    let n = acks.len().min(255);
    let mut v = Vec::with_capacity(1 + 3 * n);
    v.push(n as u8);
    for (r, s) in &acks[..n] {
        v.extend_from_slice(&r.to_be_bytes());
        v.push(*s as u8);
    }
    v
}

pub fn decode_acks(body: &[u8]) -> Result<Vec<(u16, AckState)>> {
    let mut r = Reader::new(body);
    let n = r.u8()? as usize;
    let mut out = Vec::with_capacity(n);
    for _ in 0..n {
        out.push((r.u16()?, AckState::from_u8(r.u8()?)?));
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
        Ok(Self { reply, reference, hops })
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
    pub sig: [u8; 64],
}

impl Sos {
    fn signed_part(&self, msg_id: [u8; 4]) -> Vec<u8> {
        let mut v = Vec::with_capacity(52);
        v.extend_from_slice(b"og/1/sos");
        v.extend_from_slice(&msg_id);
        v.extend_from_slice(&self.sender.0);
        self.position.encode(&mut v);
        v.push(self.code);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        v
    }

    pub fn new(
        me: &crate::identity::Identity,
        msg_id: [u8; 4],
        position: crate::content::Position,
        code: u8,
        time_s: u32,
    ) -> Self {
        let mut s = Sos { sender: me.public(), position, code, time_s, sig: [0; 64] };
        s.sig = me.sign(&s.signed_part(msg_id));
        s
    }

    pub fn verify(&self, msg_id: [u8; 4]) -> Result<()> {
        self.sender.verify(&self.signed_part(msg_id), &self.sig)
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = Vec::with_capacity(112);
        v.extend_from_slice(&self.sender.0);
        self.position.encode(&mut v);
        v.push(self.code);
        v.extend_from_slice(&self.time_s.to_be_bytes());
        v.extend_from_slice(&self.sig);
        v
    }

    pub fn decode(body: &[u8]) -> Result<Self> {
        let mut r = Reader::new(body);
        let s = Sos {
            sender: crate::identity::PublicId(r.array()?),
            position: crate::content::Position::decode(&mut r)?,
            code: r.u8()?,
            time_s: u32::from_be_bytes(r.array()?),
            sig: r.array()?,
        };
        r.finish()?;
        Ok(s)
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
        [(v & 511) as usize, ((v >> 9) & 511) as usize, ((h >> 20) & 511) as usize]
    }
    pub fn insert(&mut self, id: [u8; 4]) {
        for b in Self::bits(id) {
            self.0[b / 8] |= 1 << (b % 8);
        }
    }
    pub fn contains(&self, id: [u8; 4]) -> bool {
        Self::bits(id).iter().all(|&b| self.0[b / 8] & (1 << (b % 8)) != 0)
    }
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

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct FragHead {
    pub group: [u8; 4],
    pub index: u8,
    pub count: u8,
}

impl FragHead {
    pub fn decode(body: &[u8]) -> Result<(Self, &[u8])> {
        let mut r = Reader::new(body);
        let h = FragHead { group: r.array()?, index: r.u8()?, count: r.u8()? };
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
    fn header_is_ten_bytes_and_roundtrips() {
        let mut h = Header::new(Kind::Data, Prio::MESSAGE, [1, 2, 3, 4], NodeId([9, 8, 7]));
        h.hops = 3;
        h.ttl_units = 17;
        let e = h.encode();
        assert_eq!(e.len(), 10);
        let (d, rest) = Header::decode(&e).unwrap();
        assert_eq!(d, h);
        assert!(rest.is_empty());
    }

    #[test]
    fn rejects_foreign_frames() {
        // ein meshtastic-paket beginnt nicht mit version 1 in den oberen 4 bit
        assert!(Header::decode(&[0xff; 12]).is_err());
        assert!(Header::decode(&[0x10; 5]).is_err());
    }

    #[test]
    fn acks_three_bytes_each() {
        let a = vec![(0x1234, AckState::Delivered), (0xbeef, AckState::Read)];
        let e = encode_acks(&a);
        assert_eq!(e.len(), 1 + 6);
        assert_eq!(decode_acks(&e).unwrap(), a);
    }

    #[test]
    fn trace_roundtrip() {
        let t = Trace {
            reply: true,
            reference: [1, 2, 3, 4],
            hops: vec![TraceHop { node: NodeId([1, 1, 1]), rssi_neg: 48, snr_q: -12, transport: 2 }],
        };
        assert_eq!(Trace::decode(&t.encode()).unwrap(), t);
    }

    #[test]
    fn bloom_has_no_false_negatives() {
        let mut b = Bloom::default();
        let ids: Vec<[u8; 4]> = (0..50u32).map(|i| i.wrapping_mul(2654435761).to_be_bytes()).collect();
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
