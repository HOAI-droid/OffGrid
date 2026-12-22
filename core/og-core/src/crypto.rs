//! Ende-zu-Ende-Verschluesselung (PROTOKOLL.md, Abschnitt 4).
//!
//! * Schluessel pro Kontaktpaar: `X25519(mein_privat, dein_oeffentlich)`
//! * Tagesschluessel: `BLAKE2s(gemeinsam || "og/1" || tag)`; keine Vorwaertssicherheit, er laesst
//!   sich aus den dauerhaften Schluesseln jederzeit neu berechnen
//! * Nonce: `nachrichten-id (4) || tag (2) || richtung (1) || 0 (5)` – wird **nicht** gesendet
//! * Verschluesselt: `absender-hinweis (2) || ChaCha20-Poly1305(inhalt) (n + 16)`
//!
//! Zusammen mit dem Mesh-Kopf (10 B) ergibt das 28 B Grundaufwand pro Nachricht.

use crate::identity::{Identity, PublicId};
use crate::{Error, Result};
use blake2::{Blake2s256, Digest};
use chacha20poly1305::aead::{Aead, KeyInit, Payload};
use chacha20poly1305::{ChaCha20Poly1305, Key, Nonce};

/// Groesse des Poly1305-Tags.
pub const TAG_LEN: usize = 16;
/// Absender-Hinweis vor dem Geheimtext.
pub const HINT_LEN: usize = 2;
/// Krypto-Aufwand pro Nachricht (ohne Mesh-Kopf).
pub const OVERHEAD: usize = HINT_LEN + TAG_LEN;

/// Tag-Nummer seit 1970 (UTC) aus Millisekunden.
pub fn epoch_day(now_ms: u64) -> u16 {
    (now_ms / 86_400_000) as u16
}

fn blake(parts: &[&[u8]]) -> [u8; 32] {
    let mut h = Blake2s256::new();
    for p in parts {
        h.update(p);
    }
    h.finalize().into()
}

/// 2-Byte-Hinweis, damit der Empfaenger nicht alle Kontakte durchprobieren muss.
/// Aendert sich taeglich, damit Fremde Absender nicht wiedererkennen.
pub fn sender_hint(sender: &PublicId, day: u16) -> [u8; 2] {
    let h = blake(&[b"og/1/hint", &sender.0, &day.to_be_bytes()]);
    [h[0], h[1]]
}

/// Gemeinsamer Schluessel mit einem Kontakt (vor Tagesableitung).
pub fn shared_secret(me: &Identity, peer: &PublicId) -> Result<[u8; 32]> {
    let s = me.x25519_secret().diffie_hellman(&peer.x25519()?);
    if !s.was_contributory() {
        return Err(Error::Crypto);
    }
    Ok(*s.as_bytes())
}

fn day_key(shared: &[u8; 32], day: u16) -> [u8; 32] {
    blake(&[shared, b"og/1", &day.to_be_bytes()])
}

fn nonce(msg_id: [u8; 4], day: u16, dir: u8) -> [u8; 12] {
    let mut n = [0u8; 12];
    n[..4].copy_from_slice(&msg_id);
    n[4..6].copy_from_slice(&day.to_be_bytes());
    n[6] = dir;
    n
}

/// Richtung, damit beide Seiten fuer dieselbe ID nie denselben Nonce nutzen.
fn direction(from: &PublicId, to: &PublicId) -> u8 {
    (from.0 < to.0) as u8
}

fn cipher(key: &[u8; 32]) -> ChaCha20Poly1305 {
    ChaCha20Poly1305::new(Key::from_slice(key))
}

/// Verschluesselt `plain` fuer `peer`. `aad` ist der unveraenderliche Teil des Mesh-Kopfs.
pub fn seal(
    me: &Identity,
    peer: &PublicId,
    day: u16,
    msg_id: [u8; 4],
    aad: &[u8],
    plain: &[u8],
) -> Result<Vec<u8>> {
    let key = day_key(&shared_secret(me, peer)?, day);
    let n = nonce(msg_id, day, direction(&me.public(), peer));
    let ct = cipher(&key)
        .encrypt(Nonce::from_slice(&n), Payload { msg: plain, aad })
        .map_err(|_| Error::Crypto)?;
    let mut out = Vec::with_capacity(HINT_LEN + ct.len());
    out.extend_from_slice(&sender_hint(&me.public(), day));
    out.extend_from_slice(&ct);
    Ok(out)
}

/// Versucht `data` zu entschluesseln. Probiert alle Kontakte, deren Hinweis passt,
/// fuer heute, gestern (Laufzeit bis 24 h ueber Mitternacht) und morgen (die
/// Uhr des Absenders geht vor).
/// Liefert (Index des Kontakts, Klartext).
pub fn open<'a, I>(
    me: &Identity,
    contacts: I,
    today: u16,
    msg_id: [u8; 4],
    aad: &[u8],
    data: &[u8],
) -> Option<(usize, Vec<u8>)>
where
    I: IntoIterator<Item = &'a PublicId>,
{
    if data.len() < OVERHEAD {
        return None;
    }
    let (hint, ct) = data.split_at(HINT_LEN);
    let mine = me.public();
    for (i, peer) in contacts.into_iter().enumerate() {
        for day in [today, today.wrapping_sub(1), today.wrapping_add(1)] {
            if sender_hint(peer, day) != hint {
                continue;
            }
            let Ok(shared) = shared_secret(me, peer) else {
                continue;
            };
            let n = nonce(msg_id, day, direction(peer, &mine));
            if let Ok(p) = cipher(&day_key(&shared, day))
                .decrypt(Nonce::from_slice(&n), Payload { msg: ct, aad })
            {
                return Some((i, p));
            }
        }
    }
    None
}

/// Passt der Absender-Hinweis am Anfang von `data` zu einem dieser Kontakte?
pub fn hint_matches<'a>(
    contacts: impl IntoIterator<Item = &'a PublicId>,
    today: u16,
    data: &[u8],
) -> bool {
    let Some(hint) = data.get(..HINT_LEN) else {
        return false;
    };
    let days = [today, today.wrapping_sub(1), today.wrapping_add(1)];
    contacts
        .into_iter()
        .any(|p| days.iter().any(|&d| sender_hint(p, d) == hint))
}

/// Kanal (Gruppe) mit gemeinsamem 32-B-Schluessel aus der QR-Einladung.
pub struct Channel {
    pub key: [u8; 32],
}

impl Channel {
    /// Kanal-ID im Mesh-Kopf (3 B).
    pub fn id(&self) -> crate::identity::NodeId {
        let h = blake(&[b"og/1/chan", &self.key]);
        let mut id = [h[0], h[1], h[2]];
        if id == [0xff; 3] || id == [0; 3] {
            id[2] ^= 1;
        }
        crate::identity::NodeId(id)
    }

    /// Klartext im Kanal beginnt mit der Node-ID des Absenders.
    /// Hinweis: Mitglieder koennten sich gegenseitig als Absender ausgeben;
    /// fuer echte Absender-Pruefung wird spaeter eine Signatur ergaenzt.
    pub fn seal(&self, day: u16, msg_id: [u8; 4], aad: &[u8], plain: &[u8]) -> Result<Vec<u8>> {
        let key = day_key(&self.key, day);
        let ct = cipher(&key)
            .encrypt(
                Nonce::from_slice(&nonce(msg_id, day, 2)),
                Payload { msg: plain, aad },
            )
            .map_err(|_| Error::Crypto)?;
        let h = blake(&[b"og/1/chint", &self.key, &day.to_be_bytes()]);
        let mut out = vec![h[0], h[1]];
        out.extend_from_slice(&ct);
        Ok(out)
    }

    pub fn open(&self, today: u16, msg_id: [u8; 4], aad: &[u8], data: &[u8]) -> Option<Vec<u8>> {
        if data.len() < OVERHEAD {
            return None;
        }
        for day in [today, today.wrapping_sub(1)] {
            if let Ok(p) = cipher(&day_key(&self.key, day)).decrypt(
                Nonce::from_slice(&nonce(msg_id, day, 2)),
                Payload {
                    msg: &data[HINT_LEN..],
                    aad,
                },
            ) {
                return Some(p);
            }
        }
        None
    }
}

/// Schluessel fuer das gespeicherte Abbild des eigenen Knotens. Haengt nur am
/// eigenen geheimen Schluessel (im Schluesselbund), nicht an Kontakten.
fn state_key(me: &Identity) -> [u8; 32] {
    blake(&[b"og/1/state", &me.secret_bytes()])
}

/// Abbild verschluesseln: `[nonce 12][chiffrat + tag 16]`.
pub fn seal_state(me: &Identity, nonce: [u8; 12], plain: &[u8]) -> Vec<u8> {
    let ct = cipher(&state_key(me))
        .encrypt(
            Nonce::from_slice(&nonce),
            Payload {
                msg: plain,
                aad: b"og/1/state",
            },
        )
        .expect("chacha20poly1305 verschluesselt immer");
    let mut out = nonce.to_vec();
    out.extend_from_slice(&ct);
    out
}

/// Abbild entschluesseln; Fehler bei fremdem Schluessel oder beschaedigter Datei.
pub fn open_state(me: &Identity, data: &[u8]) -> Result<Vec<u8>> {
    if data.len() < 12 + 16 {
        return Err(Error::Truncated);
    }
    cipher(&state_key(me))
        .decrypt(
            Nonce::from_slice(&data[..12]),
            Payload {
                msg: &data[12..],
                aad: b"og/1/state",
            },
        )
        .map_err(|_| Error::Crypto)
}

/// Eigene Dateien (Chats, Kontakte, Profil) mit dem eigenen Schluessel
/// verschluesseln. `name` ist mit eingeschlossen: eine Datei laesst sich nicht
/// unbemerkt gegen eine andere tauschen. Ausgabe: `nonce (12) || chiffrat + tag`.
pub fn seal_file(me: &Identity, name: &str, nonce: [u8; 12], plain: &[u8]) -> Vec<u8> {
    let ct = cipher(&blake(&[b"og/1/file", &me.secret_bytes()]))
        .encrypt(
            Nonce::from_slice(&nonce),
            Payload {
                msg: plain,
                aad: name.as_bytes(),
            },
        )
        .expect("chacha20poly1305 verschluesselt immer");
    let mut out = nonce.to_vec();
    out.extend_from_slice(&ct);
    out
}

/// Gegenstueck zu [`seal_file`].
pub fn open_file(me: &Identity, name: &str, data: &[u8]) -> Result<Vec<u8>> {
    if data.len() < 12 + TAG_LEN {
        return Err(Error::Truncated);
    }
    cipher(&blake(&[b"og/1/file", &me.secret_bytes()]))
        .decrypt(
            Nonce::from_slice(&data[..12]),
            Payload {
                msg: &data[12..],
                aad: name.as_bytes(),
            },
        )
        .map_err(|_| Error::Crypto)
}

/// Dateiname, der nicht verraet, zu wem ein Chat gehoert.
pub fn file_tag(me: &Identity, name: &str) -> [u8; 8] {
    let h = blake(&[b"og/1/name", &me.secret_bytes(), name.as_bytes()]);
    h[..8].try_into().expect("8 byte")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn files_open_only_with_key_and_name() {
        let (a, b, _) = ids();
        let f = seal_file(&a, "chats", [7; 12], b"hallo");
        assert_eq!(open_file(&a, "chats", &f).unwrap(), b"hallo");
        assert!(open_file(&a, "contacts", &f).is_err());
        assert!(open_file(&b, "chats", &f).is_err());
        assert!(open_file(&a, "chats", &f[..20]).is_err());
        assert_eq!(file_tag(&a, "x"), file_tag(&a, "x"));
        assert_ne!(file_tag(&a, "x"), file_tag(&a, "y"));
        assert_ne!(file_tag(&a, "x"), file_tag(&b, "x"));
    }

    fn ids() -> (Identity, Identity, Identity) {
        (
            Identity::from_secret([1; 32]),
            Identity::from_secret([2; 32]),
            Identity::from_secret([3; 32]),
        )
    }

    #[test]
    fn seal_open_roundtrip() {
        let (a, b, c) = ids();
        let aad = [9u8; 6];
        let sealed = seal(&a, &b.public(), 20000, [1, 2, 3, 4], &aad, b"hallo anna").unwrap();
        assert_eq!(sealed.len(), 10 + OVERHEAD);
        let contacts = [c.public(), a.public()];
        let (idx, plain) = open(&b, &contacts, 20000, [1, 2, 3, 4], &aad, &sealed).unwrap();
        assert_eq!(idx, 1);
        assert_eq!(plain, b"hallo anna");
        // falscher empfaenger, falsche id, veraenderter kopf
        assert!(open(&c, &[a.public()], 20000, [1, 2, 3, 4], &aad, &sealed).is_none());
        assert!(open(&b, &[a.public()], 20000, [1, 2, 3, 5], &aad, &sealed).is_none());
        assert!(open(&b, &[a.public()], 20000, [1, 2, 3, 4], &[0; 6], &sealed).is_none());
    }

    #[test]
    fn opens_message_from_yesterday_and_fast_clocks_but_not_older() {
        let (a, b, _) = ids();
        let s = seal(&a, &b.public(), 100, [7; 4], &[], b"x").unwrap();
        // Uhr des Absenders geht vor: bei ihm ist schon morgen
        assert!(open(&b, &[a.public()], 99, [7; 4], &[], &s).is_some());
        assert!(open(&b, &[a.public()], 98, [7; 4], &[], &s).is_none());
        assert!(open(&b, &[a.public()], 101, [7; 4], &[], &s).is_some());
        assert!(open(&b, &[a.public()], 102, [7; 4], &[], &s).is_none());
    }

    #[test]
    fn both_directions_use_distinct_nonces() {
        let (a, b, _) = ids();
        let ab = seal(&a, &b.public(), 1, [5; 4], &[], b"same").unwrap();
        let ba = seal(&b, &a.public(), 1, [5; 4], &[], b"same").unwrap();
        assert_ne!(ab[2..], ba[2..]);
    }

    #[test]
    fn channel_roundtrip() {
        let ch = Channel { key: [42; 32] };
        let s = ch.seal(5, [1; 4], b"k", b"camp nord").unwrap();
        assert_eq!(ch.open(5, [1; 4], b"k", &s).unwrap(), b"camp nord");
        assert!(Channel { key: [43; 32] }
            .open(5, [1; 4], b"k", &s)
            .is_none());
    }
}

// ------------------------------------------------------------ abbild auf der platte
