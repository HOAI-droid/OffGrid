//! Sicherungsdatei mit Passwort (PROTOKOLL.md, Abschnitt 10).
//!
//! `"OGSICHER" || 1 || speicher_kib (4) || runden (4) || salz (16) || chiffrat + tag`.
//! Aus dem Passwort wird mit Argon2id ein Schluessel: das braucht viel Speicher und
//! Zeit, damit niemand die Datei mit Millionen Versuchen durchprobieren kann. Der
//! Kopf ist mitgesichert (AAD). Das Salz ist je Datei neu, der Schluessel gilt also
//! nur fuer genau eine Datei; darum genuegt eine feste Nonce.

use crate::{Error, Result};
use argon2::{Algorithm, Argon2, Params, Version};
use chacha20poly1305::aead::{Aead, KeyInit, Payload};
use chacha20poly1305::{ChaCha20Poly1305, Key, Nonce};

pub const MAGIC: &[u8; 8] = b"OGSICHER";
pub const VERSION: u8 = 1;
pub const SALT_LEN: usize = 16;
const HEAD: usize = 8 + 1 + 4 + 4 + SALT_LEN;
/// Kuerzere Passwoerter nimmt [`seal`] nicht an.
pub const MIN_PASSWORD: usize = 8;

/// Aufwand der Schluesselableitung.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Cost {
    pub mem_kib: u32,
    pub rounds: u32,
}

/// 64 MiB, 3 Runden (RFC 9106, zweite Empfehlung, eine Spur).
pub const COST: Cost = Cost {
    mem_kib: 64 * 1024,
    rounds: 3,
};
/// Mehr nimmt [`open`] nicht an: eine praeparierte Datei soll das Handy nicht lahmlegen.
const COST_MAX: Cost = Cost {
    mem_kib: 256 * 1024,
    rounds: 10,
};

/// Dasselbe Passwort, auch wenn vorn oder hinten ein Leerzeichen dazukam.
fn clean(password: &str) -> &str {
    password.trim()
}

pub fn good_password(password: &str) -> bool {
    clean(password).chars().count() >= MIN_PASSWORD
}

fn cipher(password: &str, salt: &[u8], c: Cost) -> Result<ChaCha20Poly1305> {
    let p = Params::new(c.mem_kib, c.rounds, 1, Some(32)).map_err(|_| Error::Invalid("argon2"))?;
    let mut key = [0u8; 32];
    Argon2::new(Algorithm::Argon2id, Version::V0x13, p)
        .hash_password_into(clean(password).as_bytes(), salt, &mut key)
        .map_err(|_| Error::Crypto)?;
    Ok(ChaCha20Poly1305::new(Key::from_slice(&key)))
}

pub fn seal(password: &str, salt: [u8; SALT_LEN], cost: Cost, plain: &[u8]) -> Result<Vec<u8>> {
    if !good_password(password) {
        return Err(Error::Invalid("passwort zu kurz"));
    }
    let mut out = MAGIC.to_vec();
    out.push(VERSION);
    out.extend_from_slice(&cost.mem_kib.to_be_bytes());
    out.extend_from_slice(&cost.rounds.to_be_bytes());
    out.extend_from_slice(&salt);
    let ct = cipher(password, &salt, cost)?
        .encrypt(
            &Nonce::default(),
            Payload {
                msg: plain,
                aad: &out,
            },
        )
        .map_err(|_| Error::Crypto)?;
    out.extend_from_slice(&ct);
    Ok(out)
}

/// Fehler: [`Error::Invalid`] keine Sicherung, [`Error::Unknown`] neuere Version,
/// [`Error::Crypto`] falsches Passwort oder beschaedigt.
pub fn open(password: &str, data: &[u8]) -> Result<Vec<u8>> {
    if !data.starts_with(MAGIC) {
        return Err(Error::Invalid("keine sicherung"));
    }
    let (head, ct) = data.split_at_checked(HEAD).ok_or(Error::Truncated)?;
    if head[8] != VERSION {
        return Err(Error::Unknown(head[8]));
    }
    let num = |i: usize| u32::from_be_bytes(head[i..i + 4].try_into().expect("4 byte"));
    let cost = Cost {
        mem_kib: num(9),
        rounds: num(13),
    };
    if cost.mem_kib > COST_MAX.mem_kib || cost.rounds > COST_MAX.rounds {
        return Err(Error::Invalid("aufwand"));
    }
    cipher(password, &head[17..], cost)?
        .decrypt(&Nonce::default(), Payload { msg: ct, aad: head })
        .map_err(|_| Error::Crypto)
}

#[cfg(test)]
mod tests {
    use super::*;

    const CHEAP: Cost = Cost {
        mem_kib: 64,
        rounds: 1,
    };

    #[test]
    fn opens_only_with_the_password() {
        let f = seal("richtig pferd", [1; 16], CHEAP, b"geheim").unwrap();
        assert_eq!(open("richtig pferd", &f).unwrap(), b"geheim");
        assert_eq!(open(" richtig pferd ", &f).unwrap(), b"geheim");
        assert_eq!(open("Richtig pferd", &f), Err(Error::Crypto));
        assert!(!f.windows(6).any(|w| w == b"geheim"));
        let g = seal("richtig pferd", [2; 16], CHEAP, b"geheim").unwrap();
        assert_ne!(f[HEAD..], g[HEAD..], "anderes salz, anderer inhalt");
    }

    #[test]
    fn short_passwords_and_broken_files() {
        assert!(seal("1234567", [1; 16], CHEAP, b"x").is_err());
        assert!(!good_password("   1234567   "));
        let f = seal("12345678", [1; 16], CHEAP, b"x").unwrap();
        for i in 0..f.len() {
            let mut b = f.clone();
            b[i] ^= 1;
            assert!(open("12345678", &b).is_err(), "byte {i}");
        }
        for n in 0..f.len() {
            assert!(open("12345678", &f[..n]).is_err(), "laenge {n}");
        }
        assert_eq!(
            open("12345678", b"%PDF-1.7 ..."),
            Err(Error::Invalid("keine sicherung"))
        );
        // absurder Aufwand wird gar nicht erst versucht
        let mut b = f.clone();
        b[9..13].copy_from_slice(&u32::MAX.to_be_bytes());
        assert_eq!(open("12345678", &b), Err(Error::Invalid("aufwand")));
    }

    #[test]
    fn the_real_cost_works() {
        let f = seal("ein langes passwort", [9; 16], COST, b"x").unwrap();
        assert_eq!(open("ein langes passwort", &f).unwrap(), b"x");
    }
}
