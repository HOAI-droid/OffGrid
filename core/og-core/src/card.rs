//! Kontakt-Karte: was in einem Kontakt-Link oder QR-Code steht (PROTOKOLL.md, 4.9).
//!
//! `[1][schluessel 32][einladung 16][logo 2][name][pruefsumme 4]`, base64url ohne
//! Fuellzeichen. Die Einladung ist geheim: nur wer die Karte hat, kann sich mir
//! damit vorstellen, ohne dass wir uns je begegnet sind.

use crate::crypto;
use crate::identity::{Logo, PublicId};
use crate::util::{put_short_str, Reader};
use crate::{Error, Result};

pub const VERSION: u8 = 1;
/// Laenge der Einladung in einer Karte.
pub const INVITE_LEN: usize = 16;
pub type Invite = [u8; INVITE_LEN];
const SUM_LEN: usize = 4;
/// Kuerzeste moegliche Karte (ohne Namen) als Text.
const MIN_TEXT: usize = 74;
const ABC: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_";

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Card {
    pub key: PublicId,
    pub invite: Invite,
    pub logo: Logo,
    pub name: String,
}

impl Card {
    pub fn encode(&self) -> String {
        let mut v = vec![VERSION];
        v.extend_from_slice(&self.key.0);
        v.extend_from_slice(&self.invite);
        v.extend_from_slice(&self.logo.to_bytes());
        put_short_str(&mut v, &self.name);
        let sum = crypto::card_sum(&v);
        v.extend_from_slice(&sum);
        b64(&v)
    }

    /// Karte aus beliebigem Text lesen (Link, ganze Nachricht mit Link darin,
    /// QR-Inhalt): das erste Stueck, dessen Pruefsumme stimmt.
    pub fn find(text: &str) -> Result<Card> {
        text.split(|c: char| !(c.is_ascii_alphanumeric() || c == '-' || c == '_'))
            .filter(|s| s.len() >= MIN_TEXT)
            .find_map(|s| Card::decode(s).ok())
            .ok_or(Error::Invalid("keine karte"))
    }

    fn decode(s: &str) -> Result<Card> {
        let b = unb64(s)?;
        let (body, sum) = b
            .split_at_checked(b.len().saturating_sub(SUM_LEN))
            .ok_or(Error::Truncated)?;
        if crypto::card_sum(body) != sum {
            return Err(Error::Invalid("pruefsumme"));
        }
        let mut r = Reader::new(body);
        let ver = r.u8()?;
        if ver != VERSION {
            return Err(Error::Unknown(ver));
        }
        let key = PublicId(r.array()?);
        key.verifying_key()?; // gueltiger Punkt?
        let invite = r.array()?;
        let logo = Logo::from_bytes(r.array()?);
        let name = r.short_str()?;
        r.finish()?;
        Ok(Card {
            key,
            invite,
            logo,
            name,
        })
    }
}

fn b64(data: &[u8]) -> String {
    let mut out = String::with_capacity(data.len().div_ceil(3) * 4);
    for c in data.chunks(3) {
        let n = (c[0] as u32) << 16
            | (*c.get(1).unwrap_or(&0) as u32) << 8
            | *c.get(2).unwrap_or(&0) as u32;
        for i in 0..=c.len() {
            out.push(ABC[(n >> (18 - 6 * i) & 63) as usize] as char);
        }
    }
    out
}

fn unb64(s: &str) -> Result<Vec<u8>> {
    let mut out = Vec::with_capacity(s.len() * 3 / 4);
    let (mut acc, mut bits) = (0u32, 0u32);
    for ch in s.bytes() {
        let x = ABC
            .iter()
            .position(|&a| a == ch)
            .ok_or(Error::Invalid("base64"))?;
        acc = acc << 6 | x as u32;
        bits += 6;
        if bits >= 8 {
            bits -= 8;
            out.push((acc >> bits) as u8);
            acc &= (1 << bits) - 1;
        }
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::identity::Identity;

    fn card(name: &str) -> Card {
        Card {
            key: Identity::from_secret([7; 32]).public(),
            invite: [0xf3; 16],
            logo: Logo::new(3, 0x2a5).unwrap(),
            name: name.into(),
        }
    }

    #[test]
    fn roundtrip_also_inside_a_message() {
        for name in ["", "a", "ab", "abc", "Jörg-Özlem 🌲"] {
            let c = card(name);
            let t = c.encode();
            assert!(t.len() >= MIN_TEXT, "{}", t.len());
            assert_eq!(Card::find(&t).unwrap(), c);
            for msg in [
                format!("https://example.org/OffGrid/k/#{t}"),
                format!("offgrid://k/{t}"),
                format!("Hallo! Mein Kontakt:\nhttps://example.org/k/#{t}\nbis bald."),
            ] {
                assert_eq!(Card::find(&msg).unwrap(), c, "{msg}");
            }
        }
    }

    #[test]
    fn typos_and_other_texts_are_refused() {
        let t = card("anna").encode();
        for i in 0..t.len() {
            let mut b = t.clone().into_bytes();
            b[i] = if b[i] == b'A' { b'B' } else { b'A' };
            // das letzte Zeichen traegt ungenutzte Bits: dann bleibt die Karte dieselbe
            if let Ok(c) = Card::find(std::str::from_utf8(&b).unwrap()) {
                assert_eq!((i, c), (t.len() - 1, card("anna")));
            }
        }
        assert!(Card::find(&t[1..]).is_err());
        assert!(Card::find(&t[..t.len() - 2]).is_err());
        assert!(Card::find("").is_err());
        assert!(Card::find(&"A".repeat(200)).is_err());
    }
}
