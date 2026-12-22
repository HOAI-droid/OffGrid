//! Inhaltstypen im verschluesselten Teil (PROTOKOLL.md, Abschnitt 5).
//! Erstes Byte = Typ, danach ein festes, kleines Format.

use crate::identity::{Logo, PublicId};
use crate::pack;
use crate::util::{put_short_str, put_varint, Reader};
use crate::{Error, Result};

/// Minuten-Epoche fuer Treffpunkte: 2025-01-01 00:00 UTC (24 bit reichen bis 2056).
pub const MEET_EPOCH_S: u64 = 1_735_689_600;

pub mod ty {
    pub const TEXT: u8 = 0x01;
    pub const STATUS: u8 = 0x02;
    pub const STICKER: u8 = 0x03;
    pub const POSITION: u8 = 0x04;
    pub const POS_DELTA: u8 = 0x05;
    pub const MEET: u8 = 0x06;
    pub const CONTACT: u8 = 0x07;
    pub const POLL: u8 = 0x08;
    pub const VOTE: u8 = 0x09;
    pub const SENSOR: u8 = 0x0A;
    pub const IMAGE: u8 = 0x0B;
    pub const VOICE: u8 = 0x0C;
    pub const SKETCH: u8 = 0x0D;
    pub const PROFILE: u8 = 0x0E;
    pub const REACTION: u8 = 0x0F;
    /// Einladung in eine Gruppe ([`crate::group::Invite`], enthaelt den Schluessel)
    pub const INVITE: u8 = 0x10;
    /// Huelle um einen anderen Inhalt: Antwort auf, loescht sich nach
    pub const WITH: u8 = 0x11;
    /// Standort fuer eine Weile teilen ([`super::Live`])
    pub const LIVE: u8 = 0x12;
}

/// Position, 11 B: lat/lon in 1e-7 Grad, Genauigkeit (log), Alter in Sekunden.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Position {
    pub lat_e7: i32,
    pub lon_e7: i32,
    /// Genauigkeit, logarithmisch: `meter = 10^(acc/63.75)` → 1 m .. 10 km.
    pub acc: u8,
    pub age_s: u16,
}

impl Position {
    pub fn from_degrees(lat: f64, lon: f64, accuracy_m: f64, age_s: u16) -> Self {
        Self {
            lat_e7: (lat * 1e7).round() as i32,
            lon_e7: (lon * 1e7).round() as i32,
            acc: Self::acc_code(accuracy_m),
            age_s,
        }
    }
    pub fn acc_code(m: f64) -> u8 {
        (m.max(1.0).log10() * 63.75).round().clamp(0.0, 255.0) as u8
    }
    pub fn accuracy_m(&self) -> f64 {
        10f64.powf(self.acc as f64 / 63.75)
    }
    pub fn lat(&self) -> f64 {
        self.lat_e7 as f64 / 1e7
    }
    pub fn lon(&self) -> f64 {
        self.lon_e7 as f64 / 1e7
    }
    /// Datenschutz-Option "grob": auf ~1 km runden.
    pub fn coarse(mut self) -> Self {
        self.lat_e7 = (self.lat_e7 / 100_000) * 100_000;
        self.lon_e7 = (self.lon_e7 / 100_000) * 100_000;
        self.acc = self.acc.max(Self::acc_code(1000.0));
        self
    }
    pub fn encode(&self, v: &mut Vec<u8>) {
        v.extend_from_slice(&self.lat_e7.to_be_bytes());
        v.extend_from_slice(&self.lon_e7.to_be_bytes());
        v.push(self.acc);
        v.extend_from_slice(&self.age_s.to_be_bytes());
    }
    pub fn decode(r: &mut Reader) -> Result<Self> {
        Self { lat_e7: r.i32()?, lon_e7: r.i32()?, acc: r.u8()?, age_s: r.u16()? }.checked()
    }
    fn checked(self) -> Result<Self> {
        if !(-900_000_000..=900_000_000).contains(&self.lat_e7)
            || !(-1_800_000_000..=1_800_000_000).contains(&self.lon_e7)
        {
            return Err(Error::Invalid("koordinate"));
        }
        Ok(self)
    }
    /// Entfernung in Metern (Haversine).
    pub fn distance_m(&self, o: &Position) -> f64 {
        let (la1, la2) = (self.lat().to_radians(), o.lat().to_radians());
        let dla = la2 - la1;
        let dlo = (o.lon() - self.lon()).to_radians();
        let a = (dla / 2.0).sin().powi(2) + la1.cos() * la2.cos() * (dlo / 2.0).sin().powi(2);
        2.0 * 6_371_000.0 * a.sqrt().asin()
    }
}

/// Standort fuer eine Weile teilen (PROTOKOLL.md 5.18). `id` in [`Content::Live`]
/// haelt Anfang, neue Staende und Ende zusammen.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Live {
    /// Neuester Stand, auch der erste. Er ersetzt alle aelteren.
    At {
        /// Ende in Minuten seit [`MEET_EPOCH_S`]
        minute: u32,
        /// Zeit der Messung: so viele Sekunden vor dem Ende
        left_s: u16,
        lat_e7: i32,
        lon_e7: i32,
        /// wie [`Position::acc`]
        acc: u8,
    },
    /// Vorzeitig beendet.
    End,
    /// Antwort (nur 1:1): "ich verstehe das". Erst danach schickt der andere neue
    /// Staende, aeltere Versionen bekaemen sonst jede Minute eine leere Nachricht.
    Seen,
}

/// So lange tragen andere einen Stand hoechstens weiter; dann ist er ueberholt.
pub const LIVE_TTL_MS: u64 = 3_600_000;

/// Sensorwerte, 14 B.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub struct Sensor {
    pub battery_pct: u8,
    /// 0,1 °C
    pub temp_dc: i16,
    /// 0,1 hPa minus 8000 (also 800,0 .. 7353,5 hPa)
    pub pressure: u16,
    pub altitude_m: i16,
    pub sats: u8,
    /// relative Luftfeuchte in %
    pub humidity_pct: u8,
    /// Luftdruck-Trend der letzten 6 h: 8 Werte à 4 bit, relativ.
    pub trend: [u8; 4],
    /// Bitmaske gueltiger Felder: 1 akku, 2 temp, 4 druck, 8 hoehe, 16 sats, 32 trend, 64 feuchte.
    pub valid: u8,
}

impl Sensor {
    pub fn pressure_hpa(&self) -> f64 {
        (self.pressure as f64 + 8000.0) / 10.0
    }
    pub fn set_pressure_hpa(&mut self, hpa: f64) {
        self.pressure = ((hpa * 10.0) - 8000.0).round().clamp(0.0, 65535.0) as u16;
    }
}

/// ASCII-Foto (PROTOKOLL.md 5.11).
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Image {
    pub width: u8,
    pub height: u8,
    /// 4, 8 oder 16 Helligkeitsstufen.
    pub levels: u8,
    pub color: bool,
    /// Punktbild: Breite/Hoehe zaehlen Pixel (2x2 je Zeichen), der Empfaenger
    /// zeichnet Punkte statt Buchstaben.
    pub dots: bool,
    pub codec: u8,
    pub data: Vec<u8>,
}

/// Notfallbaustein (PROTOKOLL.md 5.2): Code aus dem festen Katalog der App,
/// wahlweise mit einer Zahl ("wir sind 4 personen"). Der Text kommt beim
/// Empfaenger aus seiner eigenen Sprache.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Phrase {
    /// 0..=127
    pub code: u8,
    pub num: Option<u16>,
}

impl Phrase {
    pub const MAX_CODE: u8 = 127;
    /// Hoechstens so viele Bausteine je Nachricht.
    pub const MAX: usize = 8;
    pub fn new(code: u8) -> Self {
        Self { code, num: None }
    }
    pub fn with(code: u8, num: u16) -> Self {
        Self { code, num: Some(num) }
    }
}

#[derive(Clone, PartialEq, Debug)]
pub enum Content {
    Text(String),
    /// 1 bis 8 Notfallbausteine; ein Baustein ohne Zahl = 1 B.
    Status(Vec<Phrase>),
    Sticker(u8),
    Position(Position),
    PosDelta { dlat_e5: i16, dlon_e5: i16, acc: u8, age_s: u8 },
    Meet { lat_e7: i32, lon_e7: i32, minute: u32, label: String },
    Contact { key: PublicId, logo: Logo, name: String, flags: u16 },
    Poll { id: u16, question: String, options: Vec<String> },
    Vote { id: u16, choice: u8 },
    Sensor(Sensor),
    Image(Image),
    Voice { mode: u8, frames: Vec<u8> },
    Sketch(Vec<u8>),
    Profile { name: String, logo: Logo, version: u8 },
    Reaction { reference: u16, code: u8 },
    /// Gruppen-Einladung, kodiert wie [`crate::group::Invite::encode`]
    Invite(Vec<u8>),
    /// Inhalt mit Zusatz (PROTOKOLL.md 5.17)
    With(With),
    /// Standort fuer eine Weile
    Live { id: u16, state: Live },
    /// Art, die erst eine neuere Version kennt: kommt an und wird quittiert, die
    /// App sagt, dass sie sie nicht anzeigen kann.
    Unknown(u8),
}

/// Worauf sich eine Antwort bezieht.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Ref {
    /// 1:1 die Nachrichten-ID, in der Gruppe die laufende Nummer des Verfassers
    pub id: u32,
    /// Gruppe: Verfasser (die ersten 4 Byte seines Schluessels)
    pub author: Option<[u8; 4]>,
}

/// Zusatz zu einem Inhalt.
#[derive(Clone, PartialEq, Debug, Default)]
pub struct With {
    pub reply: Option<Ref>,
    /// loescht sich nach so vielen Minuten; `Some(0)` = gar nicht. Ohne Inhalt
    /// heisst es: so gilt es ab jetzt fuer den ganzen Chat.
    pub ttl_min: Option<u32>,
    pub inner: Option<Box<Content>>,
}

/// Laengste Frist: ein Jahr.
pub const TTL_MAX_MIN: u32 = 366 * 24 * 60;

fn put_packed(v: &mut Vec<u8>, s: &str) {
    let p = pack::compress(s);
    put_varint(v, p.len() as u32);
    v.extend_from_slice(&p);
}

fn get_packed(r: &mut Reader) -> Result<String> {
    let n = r.varint()? as usize;
    pack::decompress(r.bytes(n)?)
}

impl Content {
    pub fn type_byte(&self) -> u8 {
        match self {
            Content::Text(_) => ty::TEXT,
            Content::Status(_) => ty::STATUS,
            Content::Sticker(_) => ty::STICKER,
            Content::Position(_) => ty::POSITION,
            Content::PosDelta { .. } => ty::POS_DELTA,
            Content::Meet { .. } => ty::MEET,
            Content::Contact { .. } => ty::CONTACT,
            Content::Poll { .. } => ty::POLL,
            Content::Vote { .. } => ty::VOTE,
            Content::Sensor(_) => ty::SENSOR,
            Content::Image(_) => ty::IMAGE,
            Content::Voice { .. } => ty::VOICE,
            Content::Sketch(_) => ty::SKETCH,
            Content::Profile { .. } => ty::PROFILE,
            Content::Reaction { .. } => ty::REACTION,
            Content::Invite(_) => ty::INVITE,
            Content::With(_) => ty::WITH,
            Content::Live { .. } => ty::LIVE,
            Content::Unknown(t) => *t,
        }
    }

    /// Der eigentliche Inhalt ohne Huelle (bei einer Huelle ohne Inhalt sie selbst).
    pub fn inner(&self) -> &Content {
        match self {
            Content::With(With { inner: Some(c), .. }) => c,
            c => c,
        }
    }

    pub fn encode(&self) -> Vec<u8> {
        let mut v = vec![self.type_byte()];
        match self {
            Content::Text(s) => v.extend_from_slice(&pack::compress(s)),
            Content::Status(ps) => {
                for p in ps {
                    match p.num {
                        None => v.push(p.code & 0x7f),
                        Some(n) => {
                            v.push(p.code | 0x80);
                            put_varint(&mut v, n as u32);
                        }
                    }
                }
            }
            Content::Sticker(c) => v.push(*c),
            Content::Position(p) => p.encode(&mut v),
            Content::PosDelta { dlat_e5, dlon_e5, acc, age_s } => {
                v.extend_from_slice(&dlat_e5.to_be_bytes());
                v.extend_from_slice(&dlon_e5.to_be_bytes());
                v.push(*acc);
                v.push(*age_s);
            }
            Content::Meet { lat_e7, lon_e7, minute, label } => {
                v.extend_from_slice(&lat_e7.to_be_bytes());
                v.extend_from_slice(&lon_e7.to_be_bytes());
                v.extend_from_slice(&minute.to_be_bytes()[1..]);
                v.extend_from_slice(&pack::compress(label));
            }
            Content::Contact { key, logo, name, flags } => {
                v.extend_from_slice(&key.0);
                v.extend_from_slice(&logo.to_bytes());
                v.extend_from_slice(&flags.to_be_bytes());
                put_short_str(&mut v, name);
            }
            Content::Poll { id, question, options } => {
                v.extend_from_slice(&id.to_be_bytes());
                v.push(options.len().min(8) as u8);
                put_packed(&mut v, question);
                for o in options.iter().take(8) {
                    put_packed(&mut v, o);
                }
            }
            Content::Vote { id, choice } => {
                v.extend_from_slice(&id.to_be_bytes());
                v.push(*choice);
            }
            Content::Sensor(s) => {
                v.push(s.battery_pct);
                v.extend_from_slice(&s.temp_dc.to_be_bytes());
                v.extend_from_slice(&s.pressure.to_be_bytes());
                v.extend_from_slice(&s.altitude_m.to_be_bytes());
                v.push(s.sats);
                v.push(s.humidity_pct);
                v.extend_from_slice(&s.trend);
                v.push(s.valid);
            }
            Content::Image(i) => {
                v.push(i.width);
                v.push(i.height);
                // bit0 16 stufen, bit1 farbe, bit2 punktbild, bit3 4 stufen
                v.push(
                    ((i.levels == 16) as u8) | ((i.color as u8) << 1) | ((i.dots as u8) << 2) | (((i.levels == 4) as u8) << 3),
                );
                v.push(i.codec);
                v.extend_from_slice(&i.data);
            }
            Content::Voice { mode, frames } => {
                v.push(*mode);
                v.extend_from_slice(frames);
            }
            Content::Sketch(d) => v.extend_from_slice(d),
            Content::Profile { name, logo, version } => {
                v.extend_from_slice(&logo.to_bytes());
                v.push(*version);
                put_short_str(&mut v, name);
            }
            Content::Reaction { reference, code } => {
                v.extend_from_slice(&reference.to_be_bytes());
                v.push(*code);
            }
            Content::Invite(b) => v.extend_from_slice(b),
            Content::With(w) => {
                let author = w.reply.and_then(|r| r.author);
                v.push((w.reply.is_some() as u8) | (author.is_some() as u8) << 1 | (w.ttl_min.is_some() as u8) << 2);
                if let Some(r) = w.reply {
                    v.extend_from_slice(&r.id.to_be_bytes());
                }
                v.extend_from_slice(author.as_ref().map_or(&[][..], |a| a));
                if let Some(t) = w.ttl_min {
                    put_varint(&mut v, t.min(TTL_MAX_MIN));
                }
                if let Some(c) = &w.inner {
                    v.extend_from_slice(&c.encode());
                }
            }
            Content::Live { id, state } => {
                v.extend_from_slice(&id.to_be_bytes());
                match state {
                    Live::At { minute, left_s, lat_e7, lon_e7, acc } => {
                        v.push(0);
                        v.extend_from_slice(&minute.to_be_bytes()[1..]);
                        v.extend_from_slice(&left_s.to_be_bytes());
                        v.extend_from_slice(&lat_e7.to_be_bytes());
                        v.extend_from_slice(&lon_e7.to_be_bytes());
                        v.push(*acc);
                    }
                    Live::End => v.push(1),
                    Live::Seen => v.push(2),
                }
            }
            Content::Unknown(_) => {}
        }
        v
    }

    pub fn decode(buf: &[u8]) -> Result<Self> {
        let mut r = Reader::new(buf);
        let t = r.u8()?;
        let c = match t {
            ty::TEXT => Content::Text(pack::decompress(r.rest())?),
            ty::STATUS => {
                let mut ps = vec![];
                while r.remaining() > 0 {
                    let b = r.u8()?;
                    let num = if b & 0x80 != 0 {
                        let n = r.varint()?;
                        Some(u16::try_from(n).map_err(|_| Error::Invalid("baustein-zahl"))?)
                    } else {
                        None
                    };
                    ps.push(Phrase { code: b & 0x7f, num });
                }
                if ps.is_empty() || ps.len() > Phrase::MAX {
                    return Err(Error::Invalid("bausteine"));
                }
                Content::Status(ps)
            }
            ty::STICKER => Content::Sticker(r.u8()?),
            ty::POSITION => Content::Position(Position::decode(&mut r)?),
            ty::POS_DELTA => Content::PosDelta {
                dlat_e5: r.i16()?,
                dlon_e5: r.i16()?,
                acc: r.u8()?,
                age_s: r.u8()?,
            },
            ty::MEET => Content::Meet {
                lat_e7: r.i32()?,
                lon_e7: r.i32()?,
                minute: r.u24()?,
                label: pack::decompress(r.rest())?,
            },
            ty::CONTACT => Content::Contact {
                key: PublicId(r.array()?),
                logo: Logo::from_bytes(r.array()?),
                flags: r.u16()?,
                name: r.short_str()?,
            },
            ty::POLL => {
                let id = r.u16()?;
                let n = r.u8()?;
                if n > 8 {
                    return Err(Error::Invalid("umfrage"));
                }
                let question = get_packed(&mut r)?;
                let options = (0..n).map(|_| get_packed(&mut r)).collect::<Result<_>>()?;
                Content::Poll { id, question, options }
            }
            ty::LIVE => {
                let id = r.u16()?;
                let state = match r.u8()? {
                    0 => {
                        let (minute, left_s) = (r.u24()?, r.u16()?);
                        let p = Position { lat_e7: r.i32()?, lon_e7: r.i32()?, acc: r.u8()?, age_s: 0 }.checked()?;
                        Live::At { minute, left_s, lat_e7: p.lat_e7, lon_e7: p.lon_e7, acc: p.acc }
                    }
                    1 => Live::End,
                    2 => Live::Seen,
                    _ => return Err(Error::Invalid("standort")),
                };
                Content::Live { id, state }
            }
            ty::VOTE => Content::Vote { id: r.u16()?, choice: r.u8()? },
            ty::SENSOR => Content::Sensor(Sensor {
                battery_pct: r.u8()?,
                temp_dc: r.i16()?,
                pressure: r.u16()?,
                altitude_m: r.i16()?,
                sats: r.u8()?,
                humidity_pct: r.u8()?,
                trend: r.array()?,
                valid: r.u8()?,
            }),
            ty::IMAGE => {
                let width = r.u8()?;
                let height = r.u8()?;
                let f = r.u8()?;
                Content::Image(Image {
                    width,
                    height,
                    levels: if f & 8 != 0 {
                        4
                    } else if f & 1 != 0 {
                        16
                    } else {
                        8
                    },
                    color: f & 2 != 0,
                    dots: f & 4 != 0,
                    codec: r.u8()?,
                    data: r.rest().to_vec(),
                })
            }
            ty::VOICE => Content::Voice { mode: r.u8()?, frames: r.rest().to_vec() },
            ty::SKETCH => Content::Sketch(r.rest().to_vec()),
            ty::PROFILE => Content::Profile {
                logo: Logo::from_bytes(r.array()?),
                version: r.u8()?,
                name: r.short_str()?,
            },
            ty::REACTION => Content::Reaction { reference: r.u16()?, code: r.u8()? },
            ty::INVITE => Content::Invite(r.rest().to_vec()),
            ty::WITH => {
                let flags = r.u8()?;
                let id = if flags & 1 != 0 { Some(r.array()?) } else { None };
                let author = if flags & 2 != 0 { Some(r.array()?) } else { None };
                let ttl_min = if flags & 4 != 0 { Some(r.varint()?.min(TTL_MAX_MIN)) } else { None };
                let rest = r.rest();
                let inner = match rest.first() {
                    None => None,
                    Some(&ty::WITH) => return Err(Error::Invalid("huelle in huelle")),
                    Some(_) => Some(Box::new(Content::decode(rest)?)),
                };
                Content::With(With { reply: id.map(|id| Ref { id: u32::from_be_bytes(id), author }), ttl_min, inner })
            }
            0 => return Err(Error::Unknown(0)),
            x => {
                r.rest();
                Content::Unknown(x)
            }
        };
        r.finish()?;
        Ok(c)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rt(c: Content) -> usize {
        let e = c.encode();
        assert_eq!(Content::decode(&e).unwrap(), c, "roundtrip {c:?}");
        e.len()
    }

    #[test]
    fn with_reply_and_timer() {
        let text = || Some(Box::new(Content::Text("ja".into())));
        let plain = rt(Content::Text("ja".into()));
        let r = Ref { id: 0xdead_beef, author: None };
        assert_eq!(rt(Content::With(With { reply: Some(r), ttl_min: None, inner: text() })), plain + 6);
        let g = Ref { id: 7, author: Some([1, 2, 3, 4]) };
        assert_eq!(rt(Content::With(With { reply: Some(g), ttl_min: Some(60), inner: text() })), plain + 11);
        // nur die Einstellung
        assert_eq!(rt(Content::With(With { reply: None, ttl_min: Some(0), inner: None })), 3);
        let c = Content::With(With { reply: Some(r), ttl_min: None, inner: text() });
        assert_eq!(c.inner(), &Content::Text("ja".into()));
        // Huelle in Huelle, abgeschnitten
        let mut twice = vec![ty::WITH, 0];
        twice.extend(c.encode());
        assert!(Content::decode(&twice).is_err());
        for n in 1..6 {
            assert!(Content::decode(&c.encode()[..n]).is_err(), "{n}");
        }
        // absurde Frist wird begrenzt
        let mut long = vec![ty::WITH, 4];
        put_varint(&mut long, u32::MAX);
        assert_eq!(
            Content::decode(&long).unwrap(),
            Content::With(With { reply: None, ttl_min: Some(TTL_MAX_MIN), inner: None })
        );
    }

    #[test]
    fn newer_kinds_do_not_get_lost() {
        assert_eq!(Content::decode(&[0x55, 1, 2, 3]).unwrap(), Content::Unknown(0x55));
        assert!(Content::decode(&[]).is_err());
        assert!(Content::decode(&[0]).is_err());
    }

    #[test]
    fn sizes_match_spec() {
        // groessen inkl. 1 B typ
        assert_eq!(rt(Content::Status(vec![Phrase::new(1)])), 2);
        // "wir sind 4 personen, 1 verletzt, brauchen wasser"
        assert_eq!(rt(Content::Status(vec![Phrase::with(2, 4), Phrase::with(3, 1), Phrase::new(20)])), 1 + 2 + 2 + 1);
        assert_eq!(rt(Content::Status(vec![Phrase::with(84, 300)])), 1 + 1 + 2);
        assert_eq!(rt(Content::Sticker(35)), 2);
        let p = Position::from_degrees(52.5163, 13.3777, 8.0, 12);
        assert_eq!(rt(Content::Position(p)), 1 + 11);
        assert_eq!(rt(Content::PosDelta { dlat_e5: -120, dlon_e5: 300, acc: 40, age_s: 3 }), 1 + 6);
        assert_eq!(rt(Content::Vote { id: 7, choice: 2 }), 1 + 3);
        assert_eq!(rt(Content::Reaction { reference: 0xbeef, code: 1 }), 1 + 3);
        assert_eq!(rt(Content::Sensor(Sensor::default())), 1 + 14);
        let at = Live::At { minute: 1_000_000, left_s: 3_600, lat_e7: 498_731_000, lon_e7: -86_521_000, acc: 40 };
        assert_eq!(rt(Content::Live { id: 0xbeef, state: at }), 1 + 17);
        assert_eq!(rt(Content::Live { id: 1, state: Live::End }), 1 + 3);
        assert_eq!(rt(Content::Live { id: 1, state: Live::Seen }), 1 + 3);
        assert!(Content::decode(&[ty::LIVE, 0, 1, 9]).is_err());
        let ben = crate::identity::Identity::from_secret([5; 32]).public();
        let n = rt(Content::Contact { key: ben, logo: Logo::new(8, 0xb31).unwrap(), name: "ben".into(), flags: 1 });
        assert_eq!(n, 1 + 32 + 2 + 2 + 1 + 3);
        assert!(rt(Content::Profile { name: "nomad".into(), logo: Logo::new(0, 1).unwrap(), version: 3 }) <= 12);
    }

    #[test]
    fn rich_types_roundtrip() {
        rt(Content::Text("bin am treffpunkt am nordtor. wo bist du?".into()));
        rt(Content::Text(String::new()));
        rt(Content::Meet { lat_e7: 525_163_000, lon_e7: 133_777_000, minute: 1_000_000, label: "nordtor".into() });
        rt(Content::Poll {
            id: 9,
            question: "abmarsch morgen?".into(),
            options: vec!["7:00 uhr".into(), "8:00 uhr".into(), "9:00 uhr".into()],
        });
        rt(Content::Image(Image { width: 64, height: 22, levels: 16, color: true, dots: false, codec: 1, data: vec![1, 2, 3] }));
        rt(Content::Image(Image { width: 128, height: 44, levels: 4, color: true, dots: true, codec: 1, data: vec![1, 2, 3] }));
        rt(Content::Image(Image { width: 128, height: 44, levels: 8, color: false, dots: true, codec: 1, data: vec![4] }));
        rt(Content::Voice { mode: 7, frames: vec![0; 87] });
        rt(Content::Sketch(vec![4, 5, 6]));
    }

    #[test]
    fn position_math() {
        let brandenburger_tor = Position::from_degrees(52.5163, 13.3777, 5.0, 0);
        let anna = Position::from_degrees(52.5136, 13.3926, 5.0, 0);
        let d = brandenburger_tor.distance_m(&anna);
        assert!((1000.0..1100.0).contains(&d), "{d}");
        assert!((brandenburger_tor.accuracy_m() - 5.0).abs() < 0.3);
        let c = anna.coarse();
        assert!(c.accuracy_m() >= 990.0);
    }

    #[test]
    fn rejects_garbage() {
        assert!(Content::decode(&[0]).is_err());
        assert!(Content::decode(&[ty::STATUS]).is_err());
        assert!(Content::decode(&[ty::STATUS, 0x81]).is_err(), "zahl fehlt");
        assert!(Content::decode(&[ty::STATUS, 1, 2, 3, 4, 5, 6, 7, 8, 9]).is_err(), "mehr als 8");
        assert!(Content::decode(&[ty::STICKER, 1, 2]).is_err());
    }
}
