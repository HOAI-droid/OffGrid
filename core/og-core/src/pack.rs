//! Text-Codec `og-pack` (PROTOKOLL.md, Abschnitt 7).
//!
//! Erstes Byte = Codec-ID:
//!
//! * `0` – UTF-8 roh (Rueckfallebene)
//! * `1` – **og-pack 1**: bitweises Kontextmodell (Ordnung 1, 2, 3 und Wort) mit
//!   lernendem Mischer und arithmetischer Codierung, vorgewaermt mit einem festen
//!   Text-Korpus (`data/pack1_corpus.txt`). Danach: Varint-Laenge + Code-Bytes.
//!
//! Alles rechnet **nur mit Ganzzahlen**, damit iOS, Android und ESP32 bit-genau
//! dasselbe Ergebnis liefern (Prinzip wie lpaq/paq).
//!
//! **Achtung:** Korpus, Tabellengroessen und Konstanten sind Teil des Formats.
//! Sobald Codec 1 veroeffentlicht ist, darf sich daran nichts mehr aendern –
//! Verbesserungen bekommen eine neue Codec-ID. Bis dahin ist alles Entwurf.
#![allow(clippy::needless_range_loop)]

use crate::util::{put_varint, Reader};
use crate::{Error, Result};
use std::sync::OnceLock;

pub const CODEC_RAW: u8 = 0;
pub const CODEC_PACK1: u8 = 1;

const CORPUS: &str = include_str!("../data/pack1_corpus.txt");

const TABLE_BITS: u32 = 16;
const MASK: u32 = (1 << TABLE_BITS) - 1;
const N_IN: usize = 6;

// ------------------------------------------------------------ squash / stretch

/// Logistische Funktion als Ganzzahl-Tabelle: d in [-2047, 2047] → p in [0, 4095].
fn squash(d: i32) -> i32 {
    const T: [i32; 33] = [
        1, 2, 3, 6, 10, 16, 27, 45, 73, 120, 194, 310, 488, 747, 1101, 1546, 2047, 2549, 2994,
        3348, 3607, 3785, 3901, 3975, 4022, 4050, 4068, 4079, 4085, 4089, 4092, 4093, 4094,
    ];
    if d > 2047 {
        return 4095;
    }
    if d < -2047 {
        return 0;
    }
    let w = d & 127;
    let i = ((d >> 7) + 16) as usize;
    (T[i] * (128 - w) + T[i + 1] * w + 64) >> 7
}

fn stretch_table() -> &'static [i16; 4096] {
    static T: OnceLock<[i16; 4096]> = OnceLock::new();
    T.get_or_init(|| {
        let mut t = [0i16; 4096];
        let mut pi = 0usize;
        for x in -2047..=2047 {
            let v = squash(x) as usize;
            for j in pi..=v {
                t[j] = x as i16;
            }
            pi = v + 1;
        }
        for j in pi..4096 {
            t[j] = 2047;
        }
        t
    })
}

// ------------------------------------------------------------ modell

#[derive(Clone)]
struct Model {
    /// Wahrscheinlichkeiten (16 bit) je Eingang und Kontext.
    t: Vec<u16>,
    /// Zaehler je Eintrag: lernt anfangs schnell, spaeter stabil.
    n: Vec<u8>,
    /// Mischer-Gewichte, ein Satz pro Bitposition.
    w: [[i32; N_IN]; 8],
    h: [u32; N_IN],
    idx: [usize; N_IN],
    st: [i32; N_IN],
    c0: u32,
    bitpos: usize,
    hist: u32,
    /// die 4 bytes davor (fuer ordnung 6)
    hist2: u32,
    word: u32,
    pr: i32,
}

fn mix32(mut x: u32) -> u32 {
    x ^= x >> 16;
    x = x.wrapping_mul(0x7feb_352d);
    x ^= x >> 15;
    x = x.wrapping_mul(0x846c_a68b);
    x ^ (x >> 16)
}

impl Model {
    fn new() -> Self {
        let mut m = Model {
            t: vec![32768; N_IN << TABLE_BITS],
            n: vec![0; N_IN << TABLE_BITS],
            w: [[(1 << 16) / N_IN as i32 * 2; N_IN]; 8],
            h: [0; N_IN],
            idx: [0; N_IN],
            st: [0; N_IN],
            c0: 1,
            bitpos: 0,
            hist: 0,
            hist2: 0,
            word: 0,
            pr: 2048,
        };
        m.set_contexts();
        m.predict();
        m
    }

    fn set_contexts(&mut self) {
        let c1 = self.hist & 0xff;
        let c2 = self.hist & 0xffff;
        let c3 = self.hist & 0xff_ffff;
        self.h = [
            mix32(c1 | 0x0100_0000),
            mix32(c2 | 0x0200_0000),
            mix32(c3 ^ 0x0300_0000u32.wrapping_mul(7)),
            mix32(self.word ^ 0x5bd1_e995),
            mix32(self.hist ^ 0x0400_0000u32.wrapping_mul(13)),
            mix32(self.hist2.wrapping_mul(0x2f0b_3c4d) ^ self.hist),
        ];
    }

    fn predict(&mut self) {
        let stretch = stretch_table();
        let mut dot: i64 = 0;
        let w = &self.w[self.bitpos];
        for i in 0..N_IN {
            let k = (self.h[i].wrapping_add(self.c0.wrapping_mul(0x9E37_79B1)) >> 7) & MASK;
            let idx = (i << TABLE_BITS) | k as usize;
            self.idx[i] = idx;
            let s = stretch[(self.t[idx] >> 4) as usize] as i32;
            self.st[i] = s;
            dot += w[i] as i64 * s as i64;
        }
        let d = (dot >> 16).clamp(-2047, 2047) as i32;
        self.pr = squash(d).clamp(1, 4095);
    }

    /// P(bit = 1) in 12 bit.
    fn p(&self) -> u32 {
        self.pr as u32
    }

    fn update(&mut self, bit: u32) {
        // mischer lernen
        let err = (((bit as i32) << 12) - self.pr) * 7;
        let w = &mut self.w[self.bitpos];
        for i in 0..N_IN {
            w[i] += (self.st[i] * err + 0x8000) >> 16;
        }
        // tabellen lernen
        // lernrate 1/(n+1.5), n bis LIMIT: ganzzahlige kehrwert-tabelle
        const LIMIT: u8 = 60;
        for i in 0..N_IN {
            let j = self.idx[i];
            let p = self.t[j] as i32;
            let target = if bit == 1 { 65535 } else { 0 };
            let n = self.n[j];
            let k = 131_072 / (2 * n as i32 + 3); // 65536 / (n + 1.5)
            self.t[j] = (p + (((target - p) * k) >> 16)).clamp(32, 65503) as u16;
            if n < LIMIT {
                self.n[j] = n + 1;
            }
        }
        // naechstes bit
        self.c0 = (self.c0 << 1) | bit;
        self.bitpos += 1;
        if self.bitpos == 8 {
            let c = (self.c0 & 0xff) as u8;
            self.hist2 = (self.hist2 << 8) | (self.hist >> 24);
            self.hist = (self.hist << 8) | c as u32;
            let letter = c.is_ascii_alphanumeric() || c >= 0x80;
            self.word = if letter {
                mix32(self.word ^ (c.to_ascii_lowercase() as u32)).wrapping_add(1)
            } else {
                0
            };
            self.c0 = 1;
            self.bitpos = 0;
            self.set_contexts();
        }
        self.predict();
    }

    fn learn(&mut self, bytes: &[u8]) {
        for &b in bytes {
            for i in (0..8).rev() {
                self.update(((b >> i) & 1) as u32);
            }
        }
    }
}

fn primed() -> &'static Model {
    static M: OnceLock<Model> = OnceLock::new();
    M.get_or_init(|| {
        let mut m = Model::new();
        m.learn(CORPUS.as_bytes());
        m
    })
}

// ------------------------------------------------------------ arithmetik

/// Binaerer arithmetischer Coder (auch fuer Bilder, siehe `media`).
pub(crate) struct Encoder {
    x1: u32,
    x2: u32,
    out: Vec<u8>,
}

impl Encoder {
    pub(crate) fn new() -> Self {
        Encoder { x1: 0, x2: 0xffff_ffff, out: vec![] }
    }
    fn bit(&mut self, m: &mut Model, bit: u32) {
        self.encode(m.p(), bit);
        m.update(bit);
    }
    /// `p` = Wahrscheinlichkeit fuer eine 1, 12 bit (1..4095).
    pub(crate) fn encode(&mut self, p: u32, bit: u32) {
        let r = self.x2 - self.x1;
        let xmid = self.x1 + (r >> 12) * p + (((r & 0xfff) * p) >> 12);
        if bit == 1 {
            self.x2 = xmid;
        } else {
            self.x1 = xmid + 1;
        }
        while (self.x1 ^ self.x2) & 0xff00_0000 == 0 {
            self.out.push((self.x2 >> 24) as u8);
            self.x1 <<= 8;
            self.x2 = (self.x2 << 8) | 255;
        }
    }
    pub(crate) fn finish(mut self) -> Vec<u8> {
        self.out.push((self.x1 >> 24) as u8);
        // abschliessende 0xff-bytes sind beim dekodieren implizit
        while self.out.last() == Some(&0xff) {
            self.out.pop();
        }
        self.out
    }
}

pub(crate) struct Decoder<'a> {
    x1: u32,
    x2: u32,
    x: u32,
    data: &'a [u8],
    pos: usize,
}

impl<'a> Decoder<'a> {
    fn next_byte(&mut self) -> u32 {
        let b = self.data.get(self.pos).copied().unwrap_or(0xff);
        self.pos += 1;
        b as u32
    }
    pub(crate) fn new(data: &'a [u8]) -> Self {
        let mut d = Decoder { x1: 0, x2: 0xffff_ffff, x: 0, data, pos: 0 };
        for _ in 0..4 {
            d.x = (d.x << 8) | d.next_byte();
        }
        d
    }
    fn bit(&mut self, m: &mut Model) -> u32 {
        let bit = self.decode(m.p());
        m.update(bit);
        bit
    }
    pub(crate) fn decode(&mut self, p: u32) -> u32 {
        let r = self.x2 - self.x1;
        let xmid = self.x1 + (r >> 12) * p + (((r & 0xfff) * p) >> 12);
        let bit = (self.x <= xmid) as u32;
        if bit == 1 {
            self.x2 = xmid;
        } else {
            self.x1 = xmid + 1;
        }
        while (self.x1 ^ self.x2) & 0xff00_0000 == 0 {
            self.x1 <<= 8;
            self.x2 = (self.x2 << 8) | 255;
            self.x = (self.x << 8) | self.next_byte();
        }
        bit
    }
}

fn pack1(text: &str) -> Vec<u8> {
    let mut m = primed().clone();
    let mut e = Encoder::new();
    for &b in text.as_bytes() {
        for i in (0..8).rev() {
            e.bit(&mut m, ((b >> i) & 1) as u32);
        }
    }
    let code = e.finish();
    let mut out = vec![CODEC_PACK1];
    put_varint(&mut out, text.len() as u32);
    out.extend_from_slice(&code);
    out
}

fn unpack1(data: &[u8]) -> Result<String> {
    let mut r = Reader::new(data);
    let n = r.varint()? as usize;
    if n > 64 * 1024 {
        return Err(Error::Invalid("textlaenge"));
    }
    let mut m = primed().clone();
    let mut d = Decoder::new(r.rest());
    let mut bytes = Vec::with_capacity(n);
    for _ in 0..n {
        let mut c = 0u8;
        for _ in 0..8 {
            c = (c << 1) | d.bit(&mut m) as u8;
        }
        bytes.push(c);
    }
    String::from_utf8(bytes).map_err(|_| Error::Invalid("utf8"))
}

/// Packt Text mit dem besten Codec (Codec-ID + Daten).
pub fn compress(text: &str) -> Vec<u8> {
    let p = pack1(text);
    if p.len() < 1 + text.len() {
        p
    } else {
        let mut v = vec![CODEC_RAW];
        v.extend_from_slice(text.as_bytes());
        v
    }
}

/// Entpackt Codec-ID + Daten.
pub fn decompress(data: &[u8]) -> Result<String> {
    match data.first() {
        None => Err(Error::Truncated),
        Some(&CODEC_RAW) => {
            String::from_utf8(data[1..].to_vec()).map_err(|_| Error::Invalid("utf8"))
        }
        Some(&CODEC_PACK1) => unpack1(&data[1..]),
        Some(&x) => Err(Error::Unknown(x)),
    }
}

/// Fuer die Anzeige im Eingabefeld: (roh, gepackt) in Bytes.
pub fn sizes(text: &str) -> (usize, usize) {
    (text.len(), compress(text).len())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn squash_stretch_are_inverse_enough() {
        let st = stretch_table();
        for d in (-1500..1500).step_by(50) {
            let back = st[squash(d) as usize] as i32;
            assert!((back - d).abs() <= 64, "{d} -> {back}");
        }
    }

    #[test]
    fn roundtrip_many() {
        let samples = [
            "",
            "a",
            "ok",
            "bin am treffpunkt am nordtor. wo bist du?",
            "Brauche Wasser! Akku 12 %. Bin hinter der Kirche.",
            "ÄÖÜ äöü ß – emoji 😀 und 中文",
            "where are you? on my way, 10 min.",
            "xqzjv kpfwlr 93847 ##@@!! völlig unbekannter text 1234567890",
        ];
        for s in samples {
            let c = compress(s);
            assert_eq!(decompress(&c).unwrap(), s, "{s}");
        }
    }

    #[test]
    fn roundtrip_pseudo_random_bytes() {
        let mut x = 12345u32;
        for len in [1usize, 2, 3, 10, 50, 200, 1000] {
            let s: String = (0..len)
                .map(|_| {
                    x = x.wrapping_mul(1_103_515_245).wrapping_add(12345);
                    char::from_u32(32 + (x >> 16) % 95).unwrap()
                })
                .collect();
            assert_eq!(decompress(&compress(&s)).unwrap(), s);
        }
    }

    #[test]
    fn compresses_typical_messages() {
        let msgs = [
            "bin gleich am treffpunkt, bringe wasser mit",
            "alles ok bei uns, strom ist weg",
            "wo seid ihr? wir warten am nordtor",
            "hast du noch akku fuer die xiao?",
            "treffen morgen um 8 uhr an der bruecke?",
            "on my way, see you at the bridge",
        ];
        let (mut raw, mut packed) = (0, 0);
        for m in msgs {
            let (r, p) = sizes(m);
            raw += r;
            packed += p;
            assert!(p < r, "{m}: {r} -> {p}");
        }
        let bits_per_char = packed as f64 * 8.0 / raw as f64;
        assert!(bits_per_char < 4.5, "{bits_per_char:.2} bit/zeichen");
    }

    #[test]
    fn deterministic() {
        let a = compress("gleiche eingabe, gleiche bytes");
        let b = compress("gleiche eingabe, gleiche bytes");
        assert_eq!(a, b);
    }

    #[test]
    fn raw_fallback_for_tiny_or_random() {
        assert_eq!(compress(""), vec![CODEC_RAW]);
        assert!(decompress(&[9, 1, 2]).is_err());
    }
}
