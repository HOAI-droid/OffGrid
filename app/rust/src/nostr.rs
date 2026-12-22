//! Internet-Weg ueber oeffentliche Nostr-Relays (Punkt 14b).
//!
//! Die Rahmen des Mesh (schon Ende-zu-Ende verschluesselt bzw. signiert)
//! werden in Nostr-Ereignisse verpackt. Jedes Ereignis traegt einen
//! Wegwerf-Schluessel, eine Empfaenger-Marke `x` (taeglich wechselnd, aus der
//! Knoten-ID oder dem Gebiet) und die Marke `r` des Absenders fuer Antworten.
//! Das Relay sieht weder Inhalt noch Namen. Die Marken sind aber nicht anonym:
//! Die Knoten-ID hat nur 3 Byte, wer ausprobiert, rechnet sie zurueck und sieht,
//! welche Geraete einander schreiben (PROTOKOLL.md, Abschnitt 6.5).

use k256::schnorr::SigningKey;
use rand_core::{OsRng, RngCore};
use sha2::{Digest, Sha256};

/// Ereignis-Art fuer OffGrid-Rahmen (normaler, gespeicherter Bereich).
pub const KIND: u32 = 7368;
/// Relays halten ein Ereignis so lange (NIP-40), wie das Mesh eine Nachricht traegt.
pub const KEEP_S: u64 = 24 * 3600;
/// Kleine Rechenaufgabe gegen Spam (NIP-13): fuehrende Null-Bits der ID.
pub const POW_BITS: u32 = 8;
/// Hoechstens so viele Bytes Rahmen je Ereignis (Relays nehmen meist 64 KiB).
pub const MAX_CONTENT: usize = 12 * 1024;
/// Gebietsfeld: 0,2 Grad (etwa 22 km Nord-Sued).
pub const AREA_STEP: f64 = 0.2;

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

pub fn day_of(now_s: u64) -> u32 {
    (now_s / 86_400) as u32
}

/// Marke fuer einen Knoten an einem Tag (16 Hex-Zeichen).
pub fn node_tag(node: [u8; 3], day: u32) -> String {
    let mut h = Sha256::new();
    h.update(b"og-net-1");
    h.update(node);
    h.update(day.to_le_bytes());
    hex(&h.finalize()[..8])
}

/// Gebietsfeld zu einer Position.
pub fn area_cell(lat: f64, lon: f64) -> (i32, i32) {
    (
        (lat / AREA_STEP).floor() as i32,
        (lon / AREA_STEP).floor() as i32,
    )
}

/// Marke fuer ein Gebietsfeld an einem Tag.
pub fn area_tag(cell: (i32, i32), day: u32) -> String {
    let mut h = Sha256::new();
    h.update(b"og-area-1");
    h.update(cell.0.to_le_bytes());
    h.update(cell.1.to_le_bytes());
    h.update(day.to_le_bytes());
    hex(&h.finalize()[..8])
}

// ------------------------------------------------------------------ base64

const B64: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

pub fn b64(data: &[u8]) -> String {
    let mut s = String::with_capacity(data.len().div_ceil(3) * 4);
    for c in data.chunks(3) {
        let n = (c[0] as u32) << 16
            | (*c.get(1).unwrap_or(&0) as u32) << 8
            | *c.get(2).unwrap_or(&0) as u32;
        for i in 0..4 {
            if i <= c.len() {
                s.push(B64[(n >> (18 - 6 * i) & 63) as usize] as char);
            } else {
                s.push('=');
            }
        }
    }
    s
}

pub fn unb64(s: &str) -> Option<Vec<u8>> {
    let mut out = Vec::with_capacity(s.len() / 4 * 3);
    let (mut acc, mut bits) = (0u32, 0);
    for c in s.bytes() {
        if c == b'=' {
            break;
        }
        let v = B64.iter().position(|&x| x == c)? as u32;
        acc = acc << 6 | v;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((acc >> bits) as u8);
        }
    }
    Some(out)
}

// ------------------------------------------------------------------ rahmen

/// Rahmen hintereinander, je mit 2 Byte Laenge.
pub fn pack(frames: &[Vec<u8>]) -> Vec<u8> {
    let mut v = vec![];
    for f in frames {
        v.extend_from_slice(&(f.len() as u16).to_be_bytes());
        v.extend_from_slice(f);
    }
    v
}

pub fn unpack(mut b: &[u8]) -> Vec<Vec<u8>> {
    let mut out = vec![];
    while b.len() >= 2 {
        let n = u16::from_be_bytes([b[0], b[1]]) as usize;
        if b.len() < 2 + n {
            break;
        }
        out.push(b[2..2 + n].to_vec());
        b = &b[2 + n..];
    }
    out
}

/// Rahmen auf Ereignisse verteilen (je hoechstens [`MAX_CONTENT`]).
pub fn batches(frames: Vec<Vec<u8>>) -> Vec<Vec<Vec<u8>>> {
    let mut out: Vec<Vec<Vec<u8>>> = vec![];
    let mut size = 0;
    for f in frames {
        if out.is_empty() || size + f.len() + 2 > MAX_CONTENT {
            out.push(vec![]);
            size = 0;
        }
        size += f.len() + 2;
        out.last_mut().expect("da").push(f);
    }
    out
}

// ------------------------------------------------------------------ ereignis

fn leading_zero_bits(id: &[u8]) -> u32 {
    let mut n = 0;
    for b in id {
        if *b == 0 {
            n += 8;
        } else {
            return n + b.leading_zeros();
        }
    }
    n
}

/// Fertiges `["EVENT", {...}]` fuer einen Relay: Wegwerf-Schluessel,
/// Empfaenger-Marke `to`, Antwort-Marke `reply`, Ablauf nach [`KEEP_S`].
pub fn event(to: &str, reply: &str, frames: &[Vec<u8>], now_s: u64) -> String {
    let key = SigningKey::random(&mut OsRng);
    let pubkey = hex(&key.verifying_key().to_bytes());
    let content = b64(&pack(frames));
    let exp = now_s + KEEP_S;
    let mut nonce = 0u64;
    let (id, tags) = loop {
        let tags = format!(
            r#"[["x","{to}"],["r","{reply}"],["expiration","{exp}"],["nonce","{nonce}","{POW_BITS}"]]"#
        );
        let ser = format!(r#"[0,"{pubkey}",{now_s},{KIND},{tags},"{content}"]"#);
        let id: [u8; 32] = Sha256::digest(ser.as_bytes()).into();
        if leading_zero_bits(&id) >= POW_BITS {
            break (id, tags);
        }
        nonce += 1;
    };
    let mut aux = [0u8; 32];
    OsRng.fill_bytes(&mut aux);
    let sig = key.sign_raw(&id, &aux).expect("signieren");
    format!(
        r#"["EVENT",{{"id":"{}","pubkey":"{pubkey}","created_at":{now_s},"kind":{KIND},"tags":{tags},"content":"{content}","sig":"{}"}}]"#,
        hex(&id),
        hex(&sig.to_bytes())
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use k256::schnorr::{Signature, VerifyingKey};

    fn field<'a>(ev: &'a str, name: &str) -> &'a str {
        let k = format!(r#""{name}":"#);
        let i = ev.find(&k).expect(name) + k.len();
        let rest = &ev[i..];
        if let Some(r) = rest.strip_prefix('"') {
            &r[..r.find('"').unwrap()]
        } else {
            &rest[..rest.find([',', '}']).unwrap()]
        }
    }

    fn unhex(s: &str) -> Vec<u8> {
        (0..s.len())
            .step_by(2)
            .map(|i| u8::from_str_radix(&s[i..i + 2], 16).unwrap())
            .collect()
    }

    #[test]
    fn base64_roundtrip() {
        for n in 0..40 {
            let d: Vec<u8> = (0..n).map(|i| (i * 37 + 11) as u8).collect();
            assert_eq!(unb64(&b64(&d)).unwrap(), d);
        }
        assert_eq!(b64(b"Man"), "TWFu");
        assert_eq!(b64(b"Ma"), "TWE=");
        assert!(unb64("Tü==").is_none());
    }

    #[test]
    fn frames_pack_and_batch() {
        let fs: Vec<Vec<u8>> = (0..50).map(|i| vec![i as u8; 600]).collect();
        assert_eq!(unpack(&pack(&fs)), fs);
        let b = batches(fs.clone());
        assert!(b.len() >= 3);
        assert!(b.iter().all(|x| pack(x).len() <= MAX_CONTENT));
        assert_eq!(b.concat(), fs);
        assert!(batches(vec![]).is_empty());
    }

    #[test]
    fn tags_change_daily_and_differ() {
        let a = node_tag([1, 2, 3], 100);
        assert_eq!(a.len(), 16);
        assert_eq!(a, node_tag([1, 2, 3], 100));
        assert_ne!(a, node_tag([1, 2, 3], 101));
        assert_ne!(a, node_tag([1, 2, 4], 100));
        assert_eq!(area_cell(50.11, 8.68), (250, 43));
        assert_eq!(area_cell(-0.1, -0.1), (-1, -1));
        assert_ne!(area_tag((250, 43), 1), area_tag((250, 44), 1));
    }

    #[test]
    fn event_is_valid_nostr() {
        let fs = vec![vec![9u8; 40], vec![7u8; 3]];
        let ev = event("aaaabbbbccccdddd", "1111222233334444", &fs, 1_796_647_200);
        assert!(ev.starts_with(r#"["EVENT",{"#));
        let id = unhex(field(&ev, "id"));
        let pk = unhex(field(&ev, "pubkey"));
        let sig = unhex(field(&ev, "sig"));
        assert_eq!(field(&ev, "kind"), "7368");
        // ID = sha256 der festgelegten Reihenfolge (NIP-01)
        let tags = &ev[ev.find(r#""tags":"#).unwrap() + 7..ev.find(r#","content""#).unwrap()];
        let content = field(&ev, "content");
        let ser = format!(
            r#"[0,"{}",{},{KIND},{tags},"{content}"]"#,
            field(&ev, "pubkey"),
            field(&ev, "created_at")
        );
        assert_eq!(Sha256::digest(ser.as_bytes()).to_vec(), id);
        assert!(leading_zero_bits(&id) >= POW_BITS);
        assert!(tags.contains(r#"["expiration","1796733600"]"#));
        // Schnorr-Signatur (BIP-340)
        let vk = VerifyingKey::from_bytes(&pk).unwrap();
        vk.verify_raw(&id, &Signature::try_from(sig.as_slice()).unwrap())
            .unwrap();
        assert_eq!(unpack(&unb64(content).unwrap()), fs);
        // jedes Ereignis ein neuer Schluessel
        let ev2 = event("aaaabbbbccccdddd", "1111222233334444", &fs, 1_796_647_200);
        assert_ne!(field(&ev2, "pubkey"), field(&ev, "pubkey"));
    }
}
