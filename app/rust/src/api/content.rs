//! Alle Inhaltsarten in einer flachen, Dart-freundlichen Form (`Payload`),
//! dazu Foto → ASCII und Sprachnachrichten (Codec2).
//!
//! Nicht jedes Feld ist bei jeder Art gesetzt; welche gelten, steht bei `PayloadKind`.

use flutter_rust_bridge::frb;
use og_core::content::{Content, Image, Live, Phrase, Position, Ref, Sensor, With, MEET_EPOCH_S};
use og_core::media;
use og_core::wire::{Prio, Safe, Seek, Sos};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PayloadKind {
    /// `text`
    Text,
    /// `num` = Sticker-Nr.
    Sticker,
    /// Notfallbausteine: `data` = Codes (0..=127), `nums` = Zahl je Baustein (-1 = keine)
    Status,
    /// `lat`, `lon`, `acc_m`, `num` = Alter in s
    Position,
    /// `lat`, `lon`, `time_s` (Unix), `text` = Bezeichnung
    Meet,
    /// `num` = Umfrage-ID, `text` = Frage, `options`
    Poll,
    /// `num` = Umfrage-ID, `choice`
    Vote,
    /// `battery`, `pressure_hpa`, `altitude_m`, `temp_c`, `humidity`
    Sensor,
    /// `width`, `height`, `levels`, `color`, `shades`, `colors`, `data` = gepackt,
    /// `mode` 1 = Punktbild (Breite/Hoehe in Pixeln, 2x2 je Zeichen)
    Image,
    /// `mode`, `data` = Codec2-Rahmen, `num` = Dauer in ms
    Voice,
    /// Notruf: `lat`, `lon`, `acc_m`, `num` = Code, `time_s`, `key` = Absender
    Sos,
    /// "Ich bin in Sicherheit": `text` = Name, `num` = Status, `choice` = Personen,
    /// `lat`, `lon`, `acc_m` (0 = ohne Position), `time_s`, `key` = Absender
    Safe,
    /// Personensuche: `text` = gesuchter Name, `time_s`
    Seek,
    /// unbekannt oder (noch) nicht dargestellt; `num` = Typ-Byte
    Other,
    /// Einladung in eine Gruppe: `text` = Gruppenname, `num` = Mitglieder,
    /// `key` = Gruppen-ID (Hex), `data` = Einladung (fuer [crate::api::radio::Radio::group_join])
    Invite,
    /// Selbstloeschen fuer den ganzen Chat umgestellt: `ttl` = Minuten, 0 = aus
    Timer,
    /// Vorstellung ueber einen Kontakt-Link: `text` = Name, `choice` = Logo-Stil,
    /// `num` = Logo-Variante
    Hello,
    /// Standort fuer eine Weile: `num` = ID, `choice` 0 Stand, 1 beendet, 2 verstanden;
    /// beim Stand `lat`, `lon`, `acc_m`, `time_s` = Ende (Unix, volle Minute),
    /// `nums[0]` = Sekunden zwischen Messung und Ende. Beim Senden sagt `mode`:
    /// 0 Anfang, 1 Zwischenstand ohne LoRa, 2 Zwischenstand auch ueber LoRa.
    Live,
}

/// Ein Zwischenstand (nicht der Anfang, nicht das Ende)?
pub(crate) fn live_update(p: &Payload) -> bool {
    p.kind == PayloadKind::Live && p.choice == 0 && p.mode > 0
}

/// LoRa-Module nehmen Hintergrund-Rahmen nicht mit.
pub(crate) fn live_prio(p: &Payload) -> Prio {
    if p.mode == 1 { Prio::BACKGROUND } else { Prio::STATUS }
}

#[derive(Clone, Debug)]
pub struct Payload {
    pub kind: PayloadKind,
    pub text: String,
    pub num: u32,
    pub choice: u8,
    pub options: Vec<String>,
    pub lat: f64,
    pub lon: f64,
    pub acc_m: f64,
    pub time_s: u64,
    pub battery: Option<u8>,
    pub pressure_hpa: Option<f64>,
    pub altitude_m: Option<i32>,
    pub temp_c: Option<f64>,
    pub humidity: Option<u8>,
    pub width: u32,
    pub height: u32,
    pub levels: u8,
    pub color: bool,
    pub shades: Vec<u8>,
    pub colors: Vec<u8>,
    pub mode: u8,
    pub data: Vec<u8>,
    pub nums: Vec<i32>,
    pub key: String,
    /// Antwort auf: 1:1 die Nachrichten-ID, in der Gruppe die laufende Nummer
    pub reply: Option<u32>,
    /// Gruppe: Verfasser der beantworteten Nachricht (8 Hex-Zeichen), sonst leer
    pub reply_key: String,
    /// loescht sich nach so vielen Minuten (None: bleibt)
    pub ttl: Option<u32>,
}

impl Payload {
    #[frb(sync)]
    pub fn empty(kind: PayloadKind) -> Payload {
        Payload {
            kind,
            text: String::new(),
            num: 0,
            choice: 0,
            options: vec![],
            lat: 0.0,
            lon: 0.0,
            acc_m: 0.0,
            time_s: 0,
            battery: None,
            pressure_hpa: None,
            altitude_m: None,
            temp_c: None,
            humidity: None,
            width: 0,
            height: 0,
            levels: 0,
            color: false,
            shades: vec![],
            colors: vec![],
            mode: 0,
            data: vec![],
            nums: vec![],
            key: String::new(),
            reply: None,
            reply_key: String::new(),
            ttl: None,
        }
    }

    #[frb(sync)]
    pub fn plain(text: String) -> Payload {
        Payload { text, ..Payload::empty(PayloadKind::Text) }
    }

    #[frb(sync)]
    pub fn sticker(n: u8) -> Payload {
        Payload { num: n as u32, ..Payload::empty(PayloadKind::Sticker) }
    }

    /// Notfallbausteine; `nums[i]` = -1 fuer "ohne Zahl".
    #[frb(sync)]
    pub fn phrases(codes: Vec<u8>, nums: Vec<i32>) -> Payload {
        Payload { data: codes, nums, ..Payload::empty(PayloadKind::Status) }
    }

    #[frb(sync)]
    pub fn position(lat: f64, lon: f64, acc_m: f64, age_s: u32) -> Payload {
        Payload { lat, lon, acc_m, num: age_s, ..Payload::empty(PayloadKind::Position) }
    }

    #[frb(sync)]
    pub fn meet(lat: f64, lon: f64, time_s: u64, label: String) -> Payload {
        Payload { lat, lon, time_s, text: label, ..Payload::empty(PayloadKind::Meet) }
    }

    #[frb(sync)]
    pub fn poll(id: u16, question: String, options: Vec<String>) -> Payload {
        Payload { num: id as u32, text: question, options, ..Payload::empty(PayloadKind::Poll) }
    }

    #[frb(sync)]
    pub fn vote(id: u16, choice: u8) -> Payload {
        Payload { num: id as u32, choice, ..Payload::empty(PayloadKind::Vote) }
    }

    #[frb(sync)]
    pub fn sensor(
        battery: Option<u8>,
        pressure_hpa: Option<f64>,
        altitude_m: Option<i32>,
        temp_c: Option<f64>,
        humidity: Option<u8>,
    ) -> Payload {
        Payload { battery, pressure_hpa, altitude_m, temp_c, humidity, ..Payload::empty(PayloadKind::Sensor) }
    }

    /// Bytes des Inhalts (ohne die 28 B Verwaltung).
    #[frb(sync)]
    pub fn content_bytes(&self) -> anyhow::Result<u32> {
        Ok(to_content(self)?.encode().len() as u32)
    }
}

fn clamp_i16(v: i32) -> i16 {
    v.clamp(i16::MIN as i32, i16::MAX as i32) as i16
}

fn author(key: &str) -> Option<[u8; 4]> {
    let v = u32::from_str_radix(key.get(..8)?, 16).ok()?;
    Some(v.to_be_bytes())
}

/// Payload → Inhalt fuer das Mesh, mit Huelle, wenn es eine Antwort ist oder
/// sich selbst loescht.
pub(crate) fn to_content(p: &Payload) -> anyhow::Result<Content> {
    if p.kind == PayloadKind::Timer {
        return Ok(Content::With(With { reply: None, ttl_min: Some(p.ttl.unwrap_or(0)), inner: None }));
    }
    let c = bare_content(p)?;
    if p.reply.is_none() && p.ttl.is_none() {
        return Ok(c);
    }
    Ok(Content::With(With {
        reply: p.reply.map(|id| Ref { id, author: author(&p.reply_key) }),
        ttl_min: p.ttl,
        inner: Some(Box::new(c)),
    }))
}

fn bare_content(p: &Payload) -> anyhow::Result<Content> {
    let deg = |lat: f64, lon: f64| -> anyhow::Result<(i32, i32)> {
        anyhow::ensure!((-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lon), "koordinate ungueltig");
        Ok(((lat * 1e7).round() as i32, (lon * 1e7).round() as i32))
    };
    Ok(match p.kind {
        PayloadKind::Text => Content::Text(p.text.clone()),
        PayloadKind::Sticker => Content::Sticker(p.num as u8),
        PayloadKind::Status => {
            anyhow::ensure!((1..=Phrase::MAX).contains(&p.data.len()), "1 bis 8 bausteine");
            let ps = p
                .data
                .iter()
                .enumerate()
                .map(|(i, &code)| {
                    anyhow::ensure!(code <= Phrase::MAX_CODE, "baustein-code zu gross");
                    let n = p.nums.get(i).copied().unwrap_or(-1);
                    Ok(Phrase { code, num: (n >= 0).then(|| n.min(u16::MAX as i32) as u16) })
                })
                .collect::<anyhow::Result<_>>()?;
            Content::Status(ps)
        }
        PayloadKind::Position => {
            deg(p.lat, p.lon)?;
            Content::Position(Position::from_degrees(p.lat, p.lon, p.acc_m, p.num.min(65535) as u16))
        }
        PayloadKind::Meet => {
            let (lat_e7, lon_e7) = deg(p.lat, p.lon)?;
            let minute = (p.time_s.saturating_sub(MEET_EPOCH_S) / 60).min(0xff_ffff) as u32;
            Content::Meet { lat_e7, lon_e7, minute, label: p.text.clone() }
        }
        PayloadKind::Poll => {
            anyhow::ensure!((2..=8).contains(&p.options.len()), "umfrage braucht 2 bis 8 antworten");
            Content::Poll { id: p.num as u16, question: p.text.clone(), options: p.options.clone() }
        }
        PayloadKind::Vote => Content::Vote { id: p.num as u16, choice: p.choice },
        PayloadKind::Sensor => {
            let mut s = Sensor::default();
            if let Some(b) = p.battery {
                s.battery_pct = b.min(100);
                s.valid |= 1;
            }
            if let Some(t) = p.temp_c {
                s.temp_dc = clamp_i16((t * 10.0).round() as i32);
                s.valid |= 2;
            }
            if let Some(h) = p.pressure_hpa {
                s.set_pressure_hpa(h);
                s.valid |= 4;
            }
            if let Some(a) = p.altitude_m {
                s.altitude_m = clamp_i16(a);
                s.valid |= 8;
            }
            if let Some(h) = p.humidity {
                s.humidity_pct = h.min(100);
                s.valid |= 64;
            }
            Content::Sensor(s)
        }
        PayloadKind::Image => Content::Image(Image {
            width: p.width as u8,
            height: p.height as u8,
            levels: p.levels,
            color: p.color,
            dots: p.mode == 1,
            codec: media::CODEC_CTX1,
            data: p.data.clone(),
        }),
        PayloadKind::Voice => {
            anyhow::ensure!(voice_mode(p.mode).is_some(), "sprach-modus unbekannt");
            Content::Voice { mode: p.mode, frames: p.data.clone() }
        }
        PayloadKind::Invite => Content::Invite(p.data.clone()),
        PayloadKind::Live => Content::Live {
            id: p.num as u16,
            state: match p.choice {
                0 => {
                    let (lat_e7, lon_e7) = deg(p.lat, p.lon)?;
                    Live::At {
                        minute: (p.time_s.saturating_sub(MEET_EPOCH_S) / 60).min(0xff_ffff) as u32,
                        left_s: p.nums.first().copied().unwrap_or(0).clamp(0, 65535) as u16,
                        lat_e7,
                        lon_e7,
                        acc: Position::acc_code(p.acc_m),
                    }
                }
                1 => Live::End,
                _ => Live::Seen,
            },
        },
        PayloadKind::Sos
        | PayloadKind::Safe
        | PayloadKind::Seek
        | PayloadKind::Other
        | PayloadKind::Timer
        | PayloadKind::Hello => {
            anyhow::bail!("kann so nicht gesendet werden")
        }
    })
}

/// Inhalt aus dem Mesh → Payload fuer die App.
pub(crate) fn from_content(c: Content) -> Payload {
    match c {
        Content::Text(text) => Payload::plain(text),
        Content::Sticker(n) => Payload::sticker(n),
        Content::Status(ps) => Payload::phrases(
            ps.iter().map(|p| p.code).collect(),
            ps.iter().map(|p| p.num.map_or(-1, |n| n as i32)).collect(),
        ),
        Content::Position(p) => Payload::position(p.lat(), p.lon(), p.accuracy_m(), p.age_s as u32),
        Content::Meet { lat_e7, lon_e7, minute, label } => Payload::meet(
            lat_e7 as f64 / 1e7,
            lon_e7 as f64 / 1e7,
            MEET_EPOCH_S + minute as u64 * 60,
            label,
        ),
        Content::Poll { id, question, options } => Payload::poll(id, question, options),
        Content::Live { id, state } => {
            let mut p = Payload { num: id as u32, ..Payload::empty(PayloadKind::Live) };
            match state {
                Live::At { minute, left_s, lat_e7, lon_e7, acc } => {
                    let at = Position { lat_e7, lon_e7, acc, age_s: 0 };
                    (p.lat, p.lon, p.acc_m) = (at.lat(), at.lon(), at.accuracy_m());
                    p.time_s = MEET_EPOCH_S + minute as u64 * 60;
                    p.nums = vec![left_s as i32];
                }
                Live::End => p.choice = 1,
                Live::Seen => p.choice = 2,
            }
            p
        }
        Content::Vote { id, choice } => Payload::vote(id, choice),
        Content::Sensor(s) => {
            let has = |b: u8| s.valid & b != 0;
            Payload::sensor(
                has(1).then_some(s.battery_pct),
                has(4).then(|| s.pressure_hpa()),
                has(8).then_some(s.altitude_m as i32),
                has(2).then(|| s.temp_dc as f64 / 10.0),
                has(64).then_some(s.humidity_pct),
            )
        }
        Content::Image(img) => match media::decode(&img) {
            Ok(c) => Payload {
                width: c.width as u32,
                height: c.height as u32,
                levels: c.levels,
                color: !c.colors.is_empty(),
                mode: c.dots as u8,
                shades: c.shades,
                colors: c.colors,
                data: img.data,
                ..Payload::empty(PayloadKind::Image)
            },
            Err(_) => Payload { num: og_core::content::ty::IMAGE as u32, ..Payload::empty(PayloadKind::Other) },
        },
        Content::Voice { mode, frames } => match voice_mode(mode) {
            Some(m) => Payload {
                num: (frames.len() / m.bytes * m.ms) as u32,
                mode,
                data: frames,
                ..Payload::empty(PayloadKind::Voice)
            },
            None => Payload { num: og_core::content::ty::VOICE as u32, ..Payload::empty(PayloadKind::Other) },
        },
        Content::Invite(b) => match og_core::group::Invite::decode(&b) {
            Ok(inv) => Payload {
                text: inv.name,
                num: inv.members.len() as u32,
                key: inv.id.iter().map(|x| format!("{x:02x}")).collect(),
                data: b,
                ..Payload::empty(PayloadKind::Invite)
            },
            Err(_) => Payload { num: og_core::content::ty::INVITE as u32, ..Payload::empty(PayloadKind::Other) },
        },
        Content::With(With { reply: None, ttl_min, inner: None }) => {
            Payload { ttl: Some(ttl_min.unwrap_or(0)), ..Payload::empty(PayloadKind::Timer) }
        }
        Content::With(With { reply, ttl_min, inner: Some(c) }) => Payload {
            reply: reply.map(|r| r.id),
            reply_key: reply.and_then(|r| r.author).map_or(String::new(), |a| format!("{:08x}", u32::from_be_bytes(a))),
            ttl: ttl_min.filter(|&t| t > 0),
            ..from_content(*c)
        },
        Content::Contact { logo, name, .. } => Payload {
            text: name,
            choice: logo.style,
            num: logo.variant as u32,
            ..Payload::empty(PayloadKind::Hello)
        },
        other => Payload { num: other.type_byte() as u32, ..Payload::empty(PayloadKind::Other) },
    }
}

pub(crate) fn from_sos(s: &Sos) -> Payload {
    Payload {
        lat: s.position.lat(),
        lon: s.position.lon(),
        acc_m: s.position.accuracy_m(),
        num: s.code as u32,
        time_s: s.time_s as u64,
        battery: s.battery,
        key: s.sender.0.iter().map(|x| format!("{x:02x}")).collect(),
        ..Payload::empty(PayloadKind::Sos)
    }
}

pub(crate) fn from_safe(s: &Safe) -> Payload {
    let (lat, lon, acc_m) = s.position.map_or((0.0, 0.0, 0.0), |p| (p.lat(), p.lon(), p.accuracy_m()));
    Payload {
        text: s.name.clone(),
        num: s.status as u32,
        choice: s.people,
        lat,
        lon,
        acc_m,
        time_s: s.time_s as u64,
        key: s.sender.0.iter().map(|x| format!("{x:02x}")).collect(),
        ..Payload::empty(PayloadKind::Safe)
    }
}

pub(crate) fn from_seek(s: &Seek) -> Payload {
    Payload { text: s.query.clone(), time_s: s.time_s as u64, ..Payload::empty(PayloadKind::Seek) }
}

/// Kurzer Text fuer Chatliste und Benachrichtigung.
#[frb(sync)]
pub fn payload_summary(p: &Payload) -> String {
    match p.kind {
        PayloadKind::Text => p.text.clone(),
        PayloadKind::Sticker => format!("[sticker:{}]", p.num),
        PayloadKind::Status => format!("[bausteine {}]", p.data.len()),
        PayloadKind::Position => "[position]".into(),
        PayloadKind::Meet => format!("[treffpunkt] {}", p.text),
        PayloadKind::Poll => format!("[umfrage] {}", p.text),
        PayloadKind::Vote => "[stimme]".into(),
        PayloadKind::Sensor => "[sensoren]".into(),
        PayloadKind::Image => format!("[foto {}x{}]", p.width, p.height),
        PayloadKind::Voice => format!("[sprache {} s]", p.num.div_ceil(1000)),
        PayloadKind::Sos => "[!sos]".into(),
        PayloadKind::Safe => format!("[sicher] {}", p.text),
        PayloadKind::Seek => format!("[suche] {}", p.text),
        PayloadKind::Other => format!("[inhalt 0x{:02x}]", p.num),
        PayloadKind::Invite => format!("[gruppe] {}", p.text),
        PayloadKind::Timer => format!("[loescht sich nach {} min]", p.ttl.unwrap_or(0)),
        PayloadKind::Hello => format!("[kontakt] {}", p.text),
        PayloadKind::Live => "[standort laeuft]".into(),
    }
}

// ------------------------------------------------------------------ foto

/// Foto (RGBA-Pixel) → ASCII-Payload. `cols` = Breite in Zeichen (48/64/80/96),
/// `levels` 8 oder 16. Ergebnis enthaelt die Zellen zur Vorschau und die gepackten Bytes.
#[frb(sync)]
/// `contrast` 1 = automatisch (0,25..4), `brightness` -1..1. `dots`: Punktbild
/// (2x2 Pixel je Zeichen, 4 Stufen; `levels` wird dann nicht beachtet).
#[allow(clippy::too_many_arguments)]
pub fn image_from_rgba(
    rgba: Vec<u8>,
    width: u32,
    height: u32,
    cols: u8,
    levels: u8,
    color: bool,
    contrast: f64,
    brightness: f64,
    dots: bool,
) -> anyhow::Result<Payload> {
    let adj = media::Adjust { contrast, brightness };
    let (w, h) = (width as usize, height as usize);
    let c = if dots {
        media::dots_from_rgba(&rgba, w, h, cols, color, adj)
    } else {
        media::cells_from_rgba_adj(&rgba, w, h, cols, levels, color, adj)
    }
        .map_err(|e| anyhow::anyhow!("{e:?}"))?;
    let img = media::encode(&c).map_err(|e| anyhow::anyhow!("{e:?}"))?;
    Ok(from_content(Content::Image(img)))
}

// --------------------------------------------------------------- sprache

/// Sprach-Modi (Inhalt SPRACHE, erstes Byte).
pub const VOICE_1200: u8 = 1;
pub const VOICE_1600: u8 = 2;
pub const VOICE_3200: u8 = 3;
/// Laengste Sprachnachricht.
pub const VOICE_MAX_MS: u32 = 30_000;

struct VoiceMode {
    mode: codec2::Codec2Mode,
    /// Bytes und Millisekunden je Rahmen
    bytes: usize,
    ms: usize,
}

fn voice_mode(m: u8) -> Option<VoiceMode> {
    use codec2::Codec2Mode::*;
    match m {
        VOICE_1200 => Some(VoiceMode { mode: MODE_1200, bytes: 6, ms: 40 }),
        VOICE_1600 => Some(VoiceMode { mode: MODE_1600, bytes: 8, ms: 40 }),
        VOICE_3200 => Some(VoiceMode { mode: MODE_3200, bytes: 8, ms: 20 }),
        _ => None,
    }
}

/// Auf 8 kHz bringen (Mittelwert je Ausgabeprobe) und auf -3 dBFS normalisieren.
fn to_8k(pcm: &[i16], rate: u32) -> Vec<i16> {
    let rate = rate.max(8000) as usize;
    let n = pcm.len() * 8000 / rate;
    let mut out: Vec<f32> = (0..n)
        .map(|i| {
            let (a, b) = (i * rate / 8000, ((i + 1) * rate / 8000).min(pcm.len()));
            let s: f32 = pcm[a..b.max(a + 1).min(pcm.len())].iter().map(|&x| x as f32).sum();
            s / (b.max(a + 1) - a) as f32
        })
        .collect();
    let peak = out.iter().fold(1.0f32, |m, x| m.max(x.abs()));
    let g = (23_000.0 / peak).min(8.0);
    for x in &mut out {
        *x *= g;
    }
    out.into_iter().map(|x| x.round().clamp(-32768.0, 32767.0) as i16).collect()
}

/// Aufnahme (16 bit mono, beliebige Abtastrate ≥ 8 kHz) → Sprach-Payload mit Codec2.
/// Laenger als 30 s wird abgeschnitten.
#[frb(sync)]
pub fn voice_encode(pcm: Vec<i16>, sample_rate: u32, mode: u8) -> anyhow::Result<Payload> {
    let m = voice_mode(mode).ok_or_else(|| anyhow::anyhow!("sprach-modus unbekannt"))?;
    let mut s = to_8k(&pcm, sample_rate);
    s.truncate(VOICE_MAX_MS as usize * 8);
    let mut c2 = codec2::Codec2::new(m.mode);
    let spf = c2.samples_per_frame();
    let frames = s.len().div_ceil(spf).max(1);
    s.resize(frames * spf, 0);
    let mut data = vec![0u8; frames * m.bytes];
    for (i, chunk) in s.chunks(spf).enumerate() {
        c2.encode(&mut data[i * m.bytes..(i + 1) * m.bytes], chunk);
    }
    Ok(from_content(Content::Voice { mode, frames: data }))
}

/// Sprach-Payload → 8-kHz-Samples.
#[frb(sync)]
pub fn voice_decode(p: &Payload) -> anyhow::Result<Vec<i16>> {
    let m = voice_mode(p.mode).ok_or_else(|| anyhow::anyhow!("sprach-modus unbekannt"))?;
    let mut c2 = codec2::Codec2::new(m.mode);
    let spf = c2.samples_per_frame();
    let mut out = vec![0i16; p.data.len() / m.bytes * spf];
    for (i, f) in p.data.chunks_exact(m.bytes).enumerate() {
        c2.decode(&mut out[i * spf..(i + 1) * spf], f);
    }
    Ok(out)
}

/// Sprach-Payload → WAV-Datei (8 kHz, 16 bit, mono) zum Abspielen.
#[frb(sync)]
pub fn voice_wav(p: &Payload) -> anyhow::Result<Vec<u8>> {
    let s = voice_decode(p)?;
    let n = (s.len() * 2) as u32;
    let mut v = Vec::with_capacity(44 + n as usize);
    v.extend_from_slice(b"RIFF");
    v.extend_from_slice(&(36 + n).to_le_bytes());
    v.extend_from_slice(b"WAVEfmt ");
    v.extend_from_slice(&16u32.to_le_bytes());
    v.extend_from_slice(&1u16.to_le_bytes());
    v.extend_from_slice(&1u16.to_le_bytes());
    v.extend_from_slice(&8000u32.to_le_bytes());
    v.extend_from_slice(&16000u32.to_le_bytes());
    v.extend_from_slice(&2u16.to_le_bytes());
    v.extend_from_slice(&16u16.to_le_bytes());
    v.extend_from_slice(b"data");
    v.extend_from_slice(&n.to_le_bytes());
    for x in s {
        v.extend_from_slice(&x.to_le_bytes());
    }
    Ok(v)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn roundtrip(p: Payload) -> Payload {
        let c = to_content(&p).unwrap();
        from_content(Content::decode(&c.encode()).unwrap())
    }

    #[test]
    fn all_kinds_roundtrip() {
        assert_eq!(roundtrip(Payload::plain("hallo".into())).text, "hallo");
        assert_eq!(roundtrip(Payload::sticker(7)).num, 7);
        let l = roundtrip(Payload {
            num: 7,
            lat: 49.8731,
            lon: 8.6521,
            acc_m: 12.0,
            time_s: 1_796_000_040,
            nums: vec![3_590],
            ..Payload::empty(PayloadKind::Live)
        });
        assert_eq!((l.kind, l.num, l.choice, l.time_s, l.nums), (PayloadKind::Live, 7, 0, 1_796_000_040, vec![3_590]));
        assert!((l.lat - 49.8731).abs() < 1e-6 && (l.lon - 8.6521).abs() < 1e-6);
        let e = roundtrip(Payload { num: 7, choice: 1, ..Payload::empty(PayloadKind::Live) });
        assert_eq!((e.num, e.choice, e.lat), (7, 1, 0.0));
        let p = roundtrip(Payload::position(50.1109, 8.6821, 12.0, 30));
        assert!((p.lat - 50.1109).abs() < 1e-6 && (p.lon - 8.6821).abs() < 1e-6);
        assert!((p.acc_m - 12.0).abs() < 1.0);
        let t = MEET_EPOCH_S + 600_000 * 60;
        let m = roundtrip(Payload::meet(50.0, 8.0, t + 59, "nordtor".into()));
        assert_eq!((m.time_s, m.text.as_str()), (t, "nordtor"));
        let q = roundtrip(Payload::poll(42, "wann los?".into(), vec!["jetzt".into(), "in 1 h".into(), "morgen".into()]));
        assert_eq!((q.num, q.options.len(), q.text.as_str()), (42, 3, "wann los?"));
        let v = roundtrip(Payload::vote(42, 2));
        assert_eq!((v.kind, v.num, v.choice), (PayloadKind::Vote, 42, 2));
        let s = roundtrip(Payload::sensor(Some(81), Some(1013.2), Some(312), None, None));
        assert_eq!((s.battery, s.altitude_m, s.temp_c), (Some(81), Some(312), None));
        assert!((s.pressure_hpa.unwrap() - 1013.2).abs() < 0.05);
        assert!(to_content(&Payload::poll(1, "?".into(), vec!["nur eine".into()])).is_err());
        assert!(to_content(&Payload::position(91.0, 0.0, 1.0, 0)).is_err());
        assert_eq!(Payload::vote(1, 0).content_bytes().unwrap(), 4);
        // notfallbausteine: "wir sind 4 personen, wasser"
        let b = roundtrip(Payload::phrases(vec![2, 20], vec![4, -1]));
        assert_eq!((b.kind, b.data.as_slice(), b.nums.as_slice()), (PayloadKind::Status, &[2u8, 20][..], &[4, -1][..]));
        assert_eq!(Payload::phrases(vec![2, 20], vec![4, -1]).content_bytes().unwrap(), 1 + 2 + 1);
        assert_eq!(Payload::phrases(vec![1], vec![]).content_bytes().unwrap(), 2, "ohne zahlen");
        assert!(to_content(&Payload::phrases(vec![], vec![])).is_err());
        assert!(to_content(&Payload::phrases(vec![200], vec![-1])).is_err());
        assert!(to_content(&Payload::phrases(vec![1; 9], vec![])).is_err());
    }

    #[test]
    fn image_and_summary() {
        let (w, h) = (320, 240);
        let rgba: Vec<u8> = (0..w * h).flat_map(|i| [(i % w) as u8, (i / w) as u8, 128, 255]).collect();
        let p = image_from_rgba(rgba.clone(), w as u32, h as u32, 48, 16, true, 1.0, 0.0, false).unwrap();
        assert_eq!((p.width, p.height), (48, 18));
        assert_eq!(p.shades.len(), 48 * 18);
        let back = roundtrip(p.clone());
        assert_eq!(back.shades, p.shades);
        assert_eq!(back.colors, p.colors);
        assert_eq!(payload_summary(&p), "[foto 48x18]");
        // punktbild: doppelte aufloesung, 4 stufen, kommt als punktbild an
        let d = image_from_rgba(rgba, w as u32, h as u32, 48, 16, true, 1.0, 0.0, true).unwrap();
        assert_eq!((d.width, d.height, d.levels, d.mode), (96, 36, 4, 1));
        let back = roundtrip(d.clone());
        assert_eq!((back.mode, back.levels, back.shades.len()), (1, 4, 96 * 36));
        assert_eq!(back.shades, d.shades);
    }

    #[test]
    fn reply_and_timer_around_any_content() {
        let p = Payload {
            reply: Some(0xfeed_0001),
            reply_key: "0a0b0c0d".into(),
            ttl: Some(60),
            ..Payload::plain("ja genau".into())
        };
        let b = roundtrip(p.clone());
        assert_eq!((b.kind, b.text.as_str()), (PayloadKind::Text, "ja genau"));
        assert_eq!((b.reply, b.reply_key, b.ttl), (p.reply, p.reply_key, p.ttl));
        let s = roundtrip(Payload { reply: Some(5), ..Payload::sticker(3) });
        assert_eq!((s.kind, s.num, s.reply, s.reply_key.as_str(), s.ttl), (PayloadKind::Sticker, 3, Some(5), "", None));
        // ohne Zusatz bleibt alles wie bisher
        assert!(!matches!(to_content(&Payload::plain("x".into())).unwrap(), Content::With(_)));
        for ttl in [None, Some(0), Some(1440)] {
            let t = roundtrip(Payload { ttl, ..Payload::empty(PayloadKind::Timer) });
            assert_eq!((t.kind, t.ttl), (PayloadKind::Timer, Some(ttl.unwrap_or(0))));
        }
    }

    #[test]
    fn voice_encode_decode() {
        // 1 s Vokal-artiger Klang bei 16 kHz
        let pcm: Vec<i16> = (0..16_000)
            .map(|i| {
                let t = i as f32 / 16_000.0;
                let f0 = (2.0 * std::f32::consts::PI * 140.0 * t).sin();
                let f1 = (2.0 * std::f32::consts::PI * 700.0 * t).sin() * 0.5;
                ((f0 + f1) * 8000.0) as i16
            })
            .collect();
        let p = voice_encode(pcm, 16_000, VOICE_1200).unwrap();
        assert_eq!(p.kind, PayloadKind::Voice);
        assert_eq!(p.data.len(), 25 * 6, "150 B pro sekunde");
        assert_eq!(p.num, 1000);
        let back = roundtrip(p.clone());
        assert_eq!(back.data, p.data);
        let s = voice_decode(&back).unwrap();
        assert_eq!(s.len(), 8000);
        let energy: f64 = s.iter().map(|&x| (x as f64).powi(2)).sum::<f64>() / s.len() as f64;
        assert!(energy.sqrt() > 500.0, "es kommt etwas heraus: {}", energy.sqrt());
        let wav = voice_wav(&back).unwrap();
        assert_eq!(&wav[..4], b"RIFF");
        assert_eq!(wav.len(), 44 + 16_000);
        // zu lang wird gekuerzt
        let long = voice_encode(vec![100; 8000 * 40], 8000, VOICE_1200).unwrap();
        assert_eq!(long.num, VOICE_MAX_MS);
    }
}
