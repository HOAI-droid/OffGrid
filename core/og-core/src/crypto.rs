//! Ende-zu-Ende-Verschluesselung (PROTOKOLL.md, Abschnitt 4).
//!
//! * Schluessel pro Kontaktpaar: `X25519(mein_privat, dein_oeffentlich)`
//! * Tagesschluessel: `BLAKE2s(gemeinsam || "og/1" || tag)`; keine Vorwaertssicherheit, er laesst
//!   sich aus den dauerhaften Schluesseln jederzeit neu berechnen
//! * Nonce: `nachrichten-id (4) || tag (2) || richtung (1) || 0 (5)` – wird **nicht** gesendet
//! * Verschluesselt: `ChaCha20-Poly1305(inhalt) (n + 16)`
//! * Davor das Schloss (8 B, siehe [`proofs`]): daran erkennt der Empfaenger den Absender, und
//!   nur wer den passenden Nachweis kennt, kann die Nachricht quittieren
//!
//! Zusammen mit dem Mesh-Kopf (10 B) ergibt das 34 B Grundaufwand pro Nachricht.

use crate::identity::{Identity, PublicId};
use crate::{Error, Result};
use blake2::{Blake2s256, Digest};
use chacha20poly1305::aead::{Aead, KeyInit, Payload};
use chacha20poly1305::{ChaCha20Poly1305, Key, Nonce};

/// Groesse des Poly1305-Tags.
pub const TAG_LEN: usize = 16;
/// Schloss vor dem Geheimtext, zugleich Groesse eines Nachweises.
pub const LOCK_LEN: usize = 8;
/// Krypto-Aufwand pro Nachricht (ohne Mesh-Kopf).
pub const OVERHEAD: usize = LOCK_LEN + TAG_LEN;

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

fn first8(h: [u8; 32]) -> [u8; 8] {
    h[..8].try_into().expect("8 von 32")
}

// ------------------------------------------------------ nachweis fuer quittungen

/// Nachweis-Kette einer Nachricht an einen Kontakt:
/// `lock = step(got)`, `got = step(read)`. Das Schloss steht offen im Rahmen.
/// `got` in einer Quittung heisst "angekommen", `read` heisst "gelesen". Beides
/// kann nur bilden, wer den gemeinsamen Schluessel hat; pruefen kann es jeder.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Proofs {
    pub read: [u8; 8],
    pub got: [u8; 8],
    pub lock: [u8; 8],
}

/// Ein Schritt der Kette (nur in eine Richtung berechenbar). Die ID gehoert
/// dazu, damit ein Nachweis fuer keine andere Nachricht gilt.
pub fn step(msg_id: [u8; 4], x: [u8; 8]) -> [u8; 8] {
    first8(blake(&[b"og/2/step", &msg_id, &x]))
}

/// Schluessel fuer [`proofs`] mit einem Kontakt.
pub fn proof_key(shared: &[u8; 32]) -> [u8; 32] {
    blake(&[b"og/2/ack", shared])
}

/// Kette zu einem Rahmen: `aad` = fester Teil des Kopfs, `body` = alles hinter
/// dem Schloss. Das Schloss ist damit auch eine Pruefsumme: ein veraenderter
/// Rahmen passt nicht mehr und wird nicht quittiert.
pub fn proofs(key: &[u8; 32], msg_id: [u8; 4], aad: &[u8], body: &[u8]) -> Proofs {
    let read = first8(blake(&[b"og/2/read", key, aad, body]));
    let got = step(msg_id, read);
    Proofs {
        read,
        got,
        lock: step(msg_id, got),
    }
}

// ------------------------------------------------------ wechselnde namen und marken

/// Wechselnder Teil des Werbe-Namens fuer die Stunde `hour` (seit 1970). Das
/// oberste Bit bleibt 0: Namen mit `ff` vorn gehoeren LoRa-Modulen.
pub fn adv_id(me: &Identity, hour: u32) -> [u8; 3] {
    let h = blake(&[b"og/2/adv", &me.secret_bytes(), &hour.to_be_bytes()]);
    [h[0] & 0x7f, h[1], h[2]]
}

/// Internet-Marke fuer Nachrichten **an** `to` von dem Kontakt, mit dem `shared`
/// gilt. Nur die beiden koennen sie berechnen; sie wechselt taeglich.
pub fn pair_tag(shared: &[u8; 32], to: &PublicId, day: u32) -> [u8; 8] {
    first8(blake(&[b"og/2/net", shared, &to.0, &day.to_be_bytes()]))
}

/// Internet-Marke, ueber die Fremde jemanden erreichen, der gerade um Hilfe ruft
/// (sein Schluessel steht im Notruf).
pub fn open_tag(to: &PublicId, day: u32) -> [u8; 8] {
    first8(blake(&[b"og/2/net-open", &to.0, &day.to_be_bytes()]))
}

/// Antwort-Marke zu einer Ziel-Marke, die nur ich wiedererkenne.
pub fn reply_tag(me: &Identity, target: &[u8]) -> [u8; 8] {
    first8(blake(&[b"og/2/net-reply", &me.secret_bytes(), target]))
}

// ------------------------------------------------------ kontakt-karte

/// Pruefsumme einer Kontakt-Karte gegen Tippfehler und abgeschnittene Links.
pub fn card_sum(body: &[u8]) -> [u8; 4] {
    blake(&[b"og/3/card", body])[..4]
        .try_into()
        .expect("4 von 32")
}

/// Einladung in meinem Kontakt-Link. `gen` zaehlt hoch, wenn ich ihn erneuere;
/// die alten Links gelten dann nicht mehr.
pub fn invite(me: &Identity, gen: u32) -> [u8; 16] {
    blake(&[b"og/3/invite", &me.secret_bytes(), &gen.to_be_bytes()])[..16]
        .try_into()
        .expect("16 von 32")
}

/// Verdeckt den Schluessel, mit dem sich jemand per Einladung vorstellt: nur der
/// Aussteller des Links sieht, wer ihm da schreibt. Hebt sich beim zweiten Mal auf.
pub fn invite_mask(invite: &[u8; 16], msg_id: [u8; 4], key: &[u8; 32]) -> [u8; 32] {
    let mut m = blake(&[b"og/3/invite-key", invite, &msg_id]);
    m.iter_mut().zip(key).for_each(|(a, b)| *a ^= b);
    m
}

/// Internet-Marke, unter der sich jemand mit meiner Einladung vorstellt.
pub fn invite_tag(invite: &[u8; 16], day: u32) -> [u8; 8] {
    first8(blake(&[b"og/3/net-invite", invite, &day.to_be_bytes()]))
}

// ------------------------------------------------------ nachrichten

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

/// Verschluesselt `plain` mit dem gemeinsamen Schluessel ([`shared_secret`]).
/// `aad` ist der unveraenderliche Teil des Mesh-Kopfs.
pub fn seal(
    shared: &[u8; 32],
    from: &PublicId,
    to: &PublicId,
    day: u16,
    msg_id: [u8; 4],
    aad: &[u8],
    plain: &[u8],
) -> Result<Vec<u8>> {
    let n = nonce(msg_id, day, direction(from, to));
    cipher(&day_key(shared, day))
        .encrypt(Nonce::from_slice(&n), Payload { msg: plain, aad })
        .map_err(|_| Error::Crypto)
}

/// Gegenstueck zu [`seal`]. Probiert heute, gestern (Laufzeit bis 24 h ueber
/// Mitternacht) und morgen (die Uhr des Absenders geht vor).
pub fn open(
    shared: &[u8; 32],
    from: &PublicId,
    to: &PublicId,
    today: u16,
    msg_id: [u8; 4],
    aad: &[u8],
    data: &[u8],
) -> Option<Vec<u8>> {
    [today, today.wrapping_sub(1), today.wrapping_add(1)]
        .into_iter()
        .find_map(|day| {
            let n = nonce(msg_id, day, direction(from, to));
            cipher(&day_key(shared, day))
                .decrypt(Nonce::from_slice(&n), Payload { msg: data, aad })
                .ok()
        })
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

    /// a schreibt an b: gemeinsamer Schluessel und beide Adressen.
    fn pair(a: &Identity, b: &Identity) -> ([u8; 32], PublicId, PublicId) {
        let s = shared_secret(a, &b.public()).unwrap();
        assert_eq!(s, shared_secret(b, &a.public()).unwrap());
        (s, a.public(), b.public())
    }

    #[test]
    fn seal_open_roundtrip() {
        let (a, b, c) = ids();
        let aad = [9u8; 6];
        let id = [1, 2, 3, 4];
        let (k, pa, pb) = pair(&a, &b);
        let sealed = seal(&k, &pa, &pb, 20000, id, &aad, b"hallo anna").unwrap();
        assert_eq!(sealed.len(), 10 + TAG_LEN);
        let plain = open(&k, &pa, &pb, 20000, id, &aad, &sealed).unwrap();
        assert_eq!(plain, b"hallo anna");
        // falscher schluessel, falsche id, veraenderter kopf
        let (kc, ..) = pair(&a, &c);
        assert!(open(&kc, &pa, &pb, 20000, id, &aad, &sealed).is_none());
        assert!(open(&k, &pa, &pb, 20000, [1, 2, 3, 5], &aad, &sealed).is_none());
        assert!(open(&k, &pa, &pb, 20000, id, &[0; 6], &sealed).is_none());
    }

    #[test]
    fn opens_message_from_yesterday_and_fast_clocks_but_not_older() {
        let (a, b, _) = ids();
        let (k, pa, pb) = pair(&a, &b);
        let s = seal(&k, &pa, &pb, 100, [7; 4], &[], b"x").unwrap();
        let on = |day| open(&k, &pa, &pb, day, [7; 4], &[], &s).is_some();
        // Uhr des Absenders geht vor: bei ihm ist schon morgen
        assert!(on(99) && on(100) && on(101));
        assert!(!on(98) && !on(102));
    }

    #[test]
    fn both_directions_use_distinct_nonces() {
        let (a, b, _) = ids();
        let (k, pa, pb) = pair(&a, &b);
        let ab = seal(&k, &pa, &pb, 1, [5; 4], &[], b"same").unwrap();
        let ba = seal(&k, &pb, &pa, 1, [5; 4], &[], b"same").unwrap();
        assert_ne!(ab, ba);
    }

    #[test]
    fn proof_chain_only_for_the_pair_and_only_this_frame() {
        let (a, b, c) = ids();
        let key = proof_key(&pair(&a, &b).0);
        let p = proofs(&key, [1, 2, 3, 4], b"kopf", b"rumpf");
        // pruefen kann jeder: ein Schritt = angekommen, zwei = gelesen
        assert_eq!(step([1, 2, 3, 4], p.got), p.lock);
        assert_eq!(step([1, 2, 3, 4], step([1, 2, 3, 4], p.read)), p.lock);
        // aus "angekommen" laesst sich "gelesen" nicht machen, und fuer eine
        // andere Nachricht gilt der Nachweis nicht
        assert_ne!(p.got, p.read);
        assert_ne!(step([1, 2, 3, 5], p.got), p.lock);
        // anderer Schluessel, Kopf oder Rumpf: anderes Schloss
        let other = proof_key(&pair(&a, &c).0);
        assert_ne!(proofs(&other, [1, 2, 3, 4], b"kopf", b"rumpf").lock, p.lock);
        assert_ne!(proofs(&key, [1, 2, 3, 4], b"kopg", b"rumpf").lock, p.lock);
        assert_ne!(proofs(&key, [1, 2, 3, 4], b"kopf", b"rumpg").lock, p.lock);
    }

    #[test]
    fn step_matches_the_firmware() {
        // derselbe Wert steht in firmware/test/host_test.cpp
        let x = step([1, 2, 3, 4], [8, 7, 6, 5, 4, 3, 2, 1]);
        assert_eq!(x, [14, 204, 18, 227, 70, 17, 72, 142]);
    }

    #[test]
    fn names_and_tags_change_and_stay_private() {
        let (a, b, c) = ids();
        assert_eq!(adv_id(&a, 5), adv_id(&a, 5));
        assert_ne!(adv_id(&a, 5), adv_id(&a, 6));
        assert_ne!(adv_id(&a, 5), adv_id(&b, 5));
        assert!((0..500).all(|h| adv_id(&a, h)[0] < 0x80));
        let (k, pa, pb) = pair(&a, &b);
        let t = pair_tag(&k, &pb, 9);
        assert_ne!(t, pair_tag(&k, &pb, 10));
        assert_ne!(t, pair_tag(&k, &pa, 9), "je Richtung eine");
        assert_ne!(t, pair_tag(&pair(&c, &b).0, &pb, 9), "je Absender eine");
        assert_ne!(open_tag(&pa, 9), open_tag(&pa, 10));
        assert_eq!(reply_tag(&a, &t), reply_tag(&a, &t));
        assert_ne!(reply_tag(&a, &t), reply_tag(&b, &t));
    }
}

// ------------------------------------------------------------ abbild auf der platte
