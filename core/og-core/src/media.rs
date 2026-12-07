//! Foto als ASCII (PROTOKOLL.md 5.11).
//!
//! Uebertragen werden nur Helligkeitsstufen (8 oder 16) je Zeichen und optional
//! ein Farbton (3 bit) je 2x2-Zeichen-Block. Die Zeichen selbst waehlt der
//! Empfaenger aus seiner Rampe.
//!
//! Codec 1: Kontextmodell (linker und oberer Nachbar) + binaerer
//! arithmetischer Coder aus `pack`. Ein Foto mit 64 Zeichen Breite braucht
//! damit typisch 0,4–0,8 kB.

use crate::content::Image;
use crate::pack::{Decoder, Encoder};
use crate::{Error, Result};

pub const CODEC_CTX1: u8 = 1;
/// Breite eines Zeichens geteilt durch seine Hoehe (Monospace, Zeilenhoehe 1,0).
pub const CELL_ASPECT: f64 = 0.5;
/// Angebotene Breiten in Zeichen.
pub const WIDTHS: [u8; 4] = [48, 64, 80, 96];
pub const MAX_COLS: u8 = 128;
pub const MAX_ROWS: u8 = 96;

/// Farbtoene: 0 = neutral (grau), 1 rot, 2 orange, 3 gelb, 4 gruen, 5 tuerkis, 6 blau, 7 magenta.
pub const HUES: usize = 8;

/// Entpacktes ASCII-Bild.
#[derive(Clone, PartialEq, Eq, Debug)]
pub struct Cells {
    pub width: u8,
    pub height: u8,
    /// 4, 8 oder 16
    pub levels: u8,
    /// Punktbild: `width`/`height` sind Pixel, 2x2 je Zeichen.
    pub dots: bool,
    /// `width * height` Stufen, zeilenweise; 0 = dunkel.
    pub shades: Vec<u8>,
    /// `ceil(w/2) * ceil(h/2)` Farbtoene oder leer.
    pub colors: Vec<u8>,
}

impl Cells {
    pub fn color_cols(&self) -> usize {
        (self.width as usize).div_ceil(2)
    }
    /// Farbton der Zelle (x, y), 0 ohne Farbe.
    pub fn hue_at(&self, x: usize, y: usize) -> u8 {
        if self.colors.is_empty() {
            return 0;
        }
        self.colors[(y / 2) * self.color_cols() + x / 2]
    }
}

/// Anzahl Zeilen fuer ein Bild `w` x `h` Pixel bei `cols` Zeichen Breite.
pub fn rows_for(w: usize, h: usize, cols: u8) -> u8 {
    let r = (cols as f64 * h as f64 / w.max(1) as f64 * CELL_ASPECT).round();
    r.clamp(1.0, MAX_ROWS as f64) as u8
}

fn hue_of(r: f64, g: f64, b: f64) -> u8 {
    let max = r.max(g).max(b);
    let min = r.min(g).min(b);
    if max < 40.0 || (max - min) / max < 0.22 {
        return 0;
    }
    let d = max - min;
    let h = if max == r {
        60.0 * (((g - b) / d).rem_euclid(6.0))
    } else if max == g {
        60.0 * ((b - r) / d + 2.0)
    } else {
        60.0 * ((r - g) / d + 4.0)
    };
    match h {
        h if !(20.0..330.0).contains(&h) => 1,
        h if h < 45.0 => 2,
        h if h < 70.0 => 3,
        h if h < 160.0 => 4,
        h if h < 200.0 => 5,
        h if h < 260.0 => 6,
        _ => 7,
    }
}

/// RGBA-Pixel (z. B. aus Kamera oder Galerie) in ASCII-Zellen umrechnen:
/// Bildregler des Absenders. Wirkt nach dem automatischen Strecken.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Adjust {
    /// 1 = automatisch, mehr = haerter (0,25 .. 4)
    pub contrast: f64,
    /// -1 .. 1, 0 = unveraendert
    pub brightness: f64,
}

impl Default for Adjust {
    fn default() -> Self {
        Self { contrast: 1.0, brightness: 0.0 }
    }
}

impl Adjust {
    /// Helligkeit 0..1 → nach Kontrast und Helligkeit, wieder 0..1.
    pub fn apply(&self, v: f64) -> f64 {
        let c = self.contrast.clamp(0.25, 4.0);
        let b = self.brightness.clamp(-1.0, 1.0);
        ((v - 0.5) * c + 0.5 + b * 0.5).clamp(0.0, 1.0)
    }
}

/// Flaechenmittel je Zelle, Kontrast automatisch strecken, quantisieren.
pub fn cells_from_rgba(rgba: &[u8], w: usize, h: usize, cols: u8, levels: u8, color: bool) -> Result<Cells> {
    cells_from_rgba_adj(rgba, w, h, cols, levels, color, Adjust::default())
}

/// Wie [cells_from_rgba], mit Kontrast und Helligkeit.
pub fn cells_from_rgba_adj(
    rgba: &[u8],
    w: usize,
    h: usize,
    cols: u8,
    levels: u8,
    color: bool,
    adj: Adjust,
) -> Result<Cells> {
    if levels != 8 && levels != 16 {
        return Err(Error::Invalid("stufen"));
    }
    let cols = cols.clamp(8, MAX_COLS);
    let rows = rows_for(w, h, cols);
    sample(rgba, w, h, cols as usize, rows as usize, levels, color, adj, false)
}

/// Stufen eines Punktbilds.
pub const DOT_LEVELS: u8 = 4;
/// Hoechstens so viele Zeichen breit (2 Pixel je Zeichen, Breite passt in 1 Byte).
pub const MAX_DOT_COLS: u8 = 120;

/// Punktbild (PROTOKOLL.md 5.11): 2x2 Pixel je Zeichen, 4 Stufen. Der Empfaenger
/// zeichnet daraus 2x4 Punkte je Zeichen (geordnetes Dithering). Bei gleicher
/// Zeichenbreite meist kleiner als ASCII mit 16 Stufen und deutlich schaerfer.
pub fn dots_from_rgba(rgba: &[u8], w: usize, h: usize, cols: u8, color: bool, adj: Adjust) -> Result<Cells> {
    let cols = cols.clamp(8, MAX_DOT_COLS);
    let rows = rows_for(w, h, cols);
    sample(rgba, w, h, cols as usize * 2, rows as usize * 2, DOT_LEVELS, color, adj, true)
}

#[allow(clippy::too_many_arguments)]
fn sample(
    rgba: &[u8],
    w: usize,
    h: usize,
    cw: usize,
    ch: usize,
    levels: u8,
    color: bool,
    adj: Adjust,
    dots: bool,
) -> Result<Cells> {
    if w == 0 || h == 0 || rgba.len() < w * h * 4 {
        return Err(Error::Invalid("bildgroesse"));
    }
    let mut lum = vec![0f64; cw * ch];
    let mut rgb = vec![[0f64; 3]; cw * ch];
    for cy in 0..ch {
        let (y0, y1) = (cy * h / ch, ((cy + 1) * h / ch).max(cy * h / ch + 1));
        for cx in 0..cw {
            let (x0, x1) = (cx * w / cw, ((cx + 1) * w / cw).max(cx * w / cw + 1));
            let mut s = [0f64; 3];
            let mut n = 0f64;
            for y in y0..y1.min(h) {
                for x in x0..x1.min(w) {
                    let p = &rgba[(y * w + x) * 4..(y * w + x) * 4 + 4];
                    let a = p[3] as f64 / 255.0;
                    s[0] += p[0] as f64 * a;
                    s[1] += p[1] as f64 * a;
                    s[2] += p[2] as f64 * a;
                    n += 1.0;
                }
            }
            let c = [s[0] / n, s[1] / n, s[2] / n];
            lum[cy * cw + cx] = 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2];
            rgb[cy * cw + cx] = c;
        }
    }
    // Kontrast: 2 %- und 98 %-Perzentil auf volle Spanne
    let mut sorted = lum.clone();
    sorted.sort_by(|a, b| a.total_cmp(b));
    let lo = sorted[sorted.len() * 2 / 100];
    let hi = sorted[(sorted.len() * 98 / 100).min(sorted.len() - 1)];
    let span = (hi - lo).max(16.0);
    let top = (levels - 1) as f64;
    let shades = lum.iter().map(|&l| (adj.apply(((l - lo) / span).clamp(0.0, 1.0)) * top).round() as u8).collect();

    let colors = if color {
        let (bw, bh) = (cw.div_ceil(2), ch.div_ceil(2));
        let mut v = Vec::with_capacity(bw * bh);
        for by in 0..bh {
            for bx in 0..bw {
                let mut s = [0f64; 3];
                let mut n = 0.0;
                for y in by * 2..(by * 2 + 2).min(ch) {
                    for x in bx * 2..(bx * 2 + 2).min(cw) {
                        let c = rgb[y * cw + x];
                        s = [s[0] + c[0], s[1] + c[1], s[2] + c[2]];
                        n += 1.0;
                    }
                }
                v.push(hue_of(s[0] / n, s[1] / n, s[2] / n));
            }
        }
        v
    } else {
        vec![]
    };
    Ok(Cells { width: cw as u8, height: ch as u8, levels, dots, shades, colors })
}

/// Adaptive Bit-Wahrscheinlichkeiten, 12 bit.
struct Probs(Vec<u16>);

impl Probs {
    fn new(n: usize) -> Self {
        Probs(vec![2048; n])
    }
    fn p(&self, i: usize) -> u32 {
        self.0[i] as u32
    }
    fn update(&mut self, i: usize, bit: u32) {
        let p = self.0[i] as i32;
        let t = if bit == 1 { 4095 } else { 1 };
        self.0[i] = (p + (t - p) / 16).clamp(32, 4063) as u16;
    }
}

/// Wert mit `bits` Bit ueber einen Bit-Baum im Kontext `ctx` codieren.
fn put(e: &mut Encoder, pr: &mut Probs, ctx: usize, bits: u32, v: u8) {
    let mut node = 1usize;
    for i in (0..bits).rev() {
        let b = ((v >> i) & 1) as u32;
        let k = (ctx << bits) | node;
        e.encode(pr.p(k), b);
        pr.update(k, b);
        node = (node << 1) | b as usize;
    }
}

fn get(d: &mut Decoder, pr: &mut Probs, ctx: usize, bits: u32) -> u8 {
    let mut node = 1usize;
    for _ in 0..bits {
        let k = (ctx << bits) | node;
        let b = d.decode(pr.p(k));
        pr.update(k, b);
        node = (node << 1) | b as usize;
    }
    (node - (1 << bits)) as u8
}

fn neighbors(v: &[u8], w: usize, i: usize) -> (usize, usize) {
    let left = if !i.is_multiple_of(w) { v[i - 1] } else if i >= w { v[i - w] } else { 0 };
    let up = if i >= w { v[i - w] } else { left };
    (left as usize, up as usize)
}

fn bits_of(levels: u8) -> Option<u32> {
    match levels {
        4 => Some(2),
        8 => Some(3),
        16 => Some(4),
        _ => None,
    }
}

/// Zellen fuer die Uebertragung packen.
pub fn encode(c: &Cells) -> Result<Image> {
    let (w, h) = (c.width as usize, c.height as usize);
    if w == 0 || h == 0 || c.shades.len() != w * h || bits_of(c.levels).is_none() {
        return Err(Error::Invalid("bild"));
    }
    let bits = bits_of(c.levels).unwrap_or(4);
    let mut e = Encoder::new();
    let mut pr = Probs::new((c.levels as usize).pow(2) << bits);
    for i in 0..w * h {
        let (l, u) = neighbors(&c.shades, w, i);
        put(&mut e, &mut pr, l * c.levels as usize + u, bits, c.shades[i].min(c.levels - 1));
    }
    let color = !c.colors.is_empty();
    if color {
        let bw = c.color_cols();
        if c.colors.len() != bw * h.div_ceil(2) {
            return Err(Error::Invalid("farben"));
        }
        let mut pc = Probs::new((HUES * HUES) << 3);
        for i in 0..c.colors.len() {
            let (l, u) = neighbors(&c.colors, bw, i);
            put(&mut e, &mut pc, l * HUES + u, 3, c.colors[i] & 7);
        }
    }
    Ok(Image {
        width: c.width,
        height: c.height,
        levels: c.levels,
        color,
        dots: c.dots,
        codec: CODEC_CTX1,
        data: e.finish(),
    })
}

/// Empfangenes Bild entpacken.
pub fn decode(img: &Image) -> Result<Cells> {
    if img.codec != CODEC_CTX1 {
        return Err(Error::Unknown(img.codec));
    }
    let (w, h) = (img.width as usize, img.height as usize);
    let (mw, mh) = if img.dots { (MAX_DOT_COLS * 2, MAX_ROWS as usize * 2) } else { (MAX_COLS, MAX_ROWS as usize) };
    if w == 0 || h == 0 || img.width > mw || h > mh {
        return Err(Error::Invalid("bildgroesse"));
    }
    let Some(bits) = bits_of(img.levels) else {
        return Err(Error::Invalid("stufen"));
    };
    let mut d = Decoder::new(&img.data);
    let mut pr = Probs::new((img.levels as usize).pow(2) << bits);
    let mut shades = vec![0u8; w * h];
    for i in 0..w * h {
        let (l, u) = neighbors(&shades, w, i);
        shades[i] = get(&mut d, &mut pr, l * img.levels as usize + u, bits);
    }
    let mut colors = vec![];
    if img.color {
        let bw = w.div_ceil(2);
        colors = vec![0u8; bw * h.div_ceil(2)];
        let mut pc = Probs::new((HUES * HUES) << 3);
        for i in 0..colors.len() {
            let (l, u) = neighbors(&colors, bw, i);
            colors[i] = get(&mut d, &mut pc, l * HUES + u, 3);
        }
    }
    Ok(Cells { width: img.width, height: img.height, levels: img.levels, dots: img.dots, shades, colors })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::content::Content;

    /// Kuenstliches "Foto": Himmelsverlauf, Sonne, gruene Wiese.
    fn photo(w: usize, h: usize) -> Vec<u8> {
        let mut v = Vec::with_capacity(w * h * 4);
        for y in 0..h {
            for x in 0..w {
                let (fx, fy) = (x as f64 / w as f64, y as f64 / h as f64);
                let sun = ((fx - 0.7).powi(2) + (fy - 0.25).powi(2)).sqrt() < 0.08;
                let px = if sun {
                    [255, 220, 60]
                } else if fy > 0.6 + 0.05 * (fx * 9.0).sin() {
                    let t = ((x * 7 + y * 13) % 17) as f64 / 17.0;
                    [30, (90.0 + 60.0 * t) as u8, 40]
                } else {
                    [(60.0 + 80.0 * fy) as u8, (110.0 + 80.0 * fy) as u8, 230]
                };
                v.extend_from_slice(&[px[0], px[1], px[2], 255]);
            }
        }
        v
    }

    #[test]
    fn dot_pictures() {
        let px = photo(640, 480);
        for &cols in &WIDTHS {
            for color in [false, true] {
                let d = dots_from_rgba(&px, 640, 480, cols, color, Adjust::default()).unwrap();
                assert!(d.dots && d.levels == 4);
                assert_eq!((d.width, d.height), (cols * 2, rows_for(640, 480, cols) * 2));
                assert!(d.shades.iter().all(|&s| s < 4));
                let img = encode(&d).unwrap();
                assert!(img.dots);
                let wire = Content::Image(img.clone()).encode();
                let Content::Image(back) = Content::decode(&wire).unwrap() else { panic!() };
                assert_eq!(decode(&back).unwrap(), d, "{cols} {color}");
                // 4x so viele pixel, trotzdem nicht groesser als ascii mit 16 stufen
                let ascii = encode(&cells_from_rgba(&px, 640, 480, cols, 16, color).unwrap()).unwrap();
                assert!(img.data.len() <= ascii.data.len() * 5 / 4, "{cols}: {} vs {}", img.data.len(), ascii.data.len());
            }
        }
        // groesste breite passt in ein byte, zu grosse bilder werden abgelehnt
        let d = dots_from_rgba(&px, 640, 480, 200, false, Adjust::default()).unwrap();
        assert_eq!(d.width, MAX_DOT_COLS * 2);
        let big = Image { width: 250, height: 9, levels: 4, color: false, dots: true, codec: 1, data: vec![0; 9] };
        assert!(decode(&big).is_err());
        assert!(decode(&Image { levels: 5, ..big }).is_err());
    }

    #[test]
    fn contrast_and_brightness() {
        let px = photo(320, 240);
        let spread = |a: Adjust| {
            let c = cells_from_rgba_adj(&px, 320, 240, 48, 16, false, a).unwrap();
            let mean = c.shades.iter().map(|&s| s as f64).sum::<f64>() / c.shades.len() as f64;
            let var = c.shades.iter().map(|&s| (s as f64 - mean).powi(2)).sum::<f64>() / c.shades.len() as f64;
            (mean, var.sqrt())
        };
        let (m0, s0) = spread(Adjust::default());
        let (_, s_hart) = spread(Adjust { contrast: 2.0, brightness: 0.0 });
        let (_, s_weich) = spread(Adjust { contrast: 0.5, brightness: 0.0 });
        let (m_hell, _) = spread(Adjust { contrast: 1.0, brightness: 0.4 });
        let (m_dunkel, _) = spread(Adjust { contrast: 1.0, brightness: -0.4 });
        assert!(s_hart > s0 && s0 > s_weich, "{s_weich} {s0} {s_hart}");
        assert!(m_hell > m0 && m0 > m_dunkel, "{m_dunkel} {m0} {m_hell}");
        // standard = wie vorher
        assert_eq!(
            cells_from_rgba(&px, 320, 240, 48, 16, true).unwrap(),
            cells_from_rgba_adj(&px, 320, 240, 48, 16, true, Adjust::default()).unwrap()
        );
        // ausserhalb der grenzen wird begrenzt, nichts laeuft ueber
        let c = cells_from_rgba_adj(&px, 320, 240, 48, 16, false, Adjust { contrast: 99.0, brightness: 5.0 }).unwrap();
        assert!(c.shades.iter().all(|&s| s < 16));
    }

    #[test]
    fn rows_follow_aspect() {
        assert_eq!(rows_for(400, 300, 64), 24);
        assert_eq!(rows_for(300, 400, 64), 43);
        assert_eq!(rows_for(10, 10_000, 96), MAX_ROWS);
    }

    #[test]
    fn roundtrip_all_sizes() {
        let px = photo(640, 480);
        for &cols in &WIDTHS {
            for &(levels, color) in &[(8, false), (16, false), (16, true)] {
                let c = cells_from_rgba(&px, 640, 480, cols, levels, color).unwrap();
                assert!(c.shades.iter().all(|&s| s < levels));
                let img = encode(&c).unwrap();
                let back = decode(&img).unwrap();
                assert_eq!(back, c, "{cols} {levels} {color}");
                // durch das Inhaltsformat
                let wire = Content::Image(img.clone()).encode();
                assert_eq!(Content::decode(&wire).unwrap(), Content::Image(img.clone()));
                let raw = c.shades.len() * if levels == 16 { 4 } else { 3 } / 8;
                assert!(img.data.len() < raw, "{cols}: {} >= {raw}", img.data.len());
            }
        }
    }

    #[test]
    fn sizes_are_small() {
        let px = photo(800, 600);
        let c = cells_from_rgba(&px, 800, 600, 64, 16, true).unwrap();
        let n = encode(&c).unwrap().data.len();
        assert!(n < 700, "64 zeichen: {n} B");
        // Sonne gelb, Wiese gruen, Himmel blau
        assert_eq!(c.hue_at(44, 6), 3);
        assert_eq!(c.hue_at(10, c.height as usize - 2), 4);
        assert_eq!(c.hue_at(5, 2), 6);
    }

    #[test]
    fn noise_does_not_panic() {
        let img = Image { width: 30, height: 9, levels: 8, color: true, dots: false, codec: 1, data: vec![0x5a; 7] };
        let c = decode(&img).unwrap();
        assert_eq!(c.shades.len(), 270);
        assert!(decode(&Image { codec: 9, ..img.clone() }).is_err());
        assert!(decode(&Image { width: 0, ..img }).is_err());
        assert!(cells_from_rgba(&[0; 8], 4, 4, 48, 8, false).is_err());
    }
}
