//! Kontakt-Link (Text und QR-Code) und Sicherungsdatei mit Passwort.

use flutter_rust_bridge::frb;
use og_core::{backup, card::Card, Error};
use rand_core::{OsRng, RngCore};

/// Was in einem Kontakt-Link steht.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct CardInfo {
    /// oeffentlicher Schluessel (Hex)
    pub key: String,
    pub name: String,
    pub handle: String,
    pub fingerprint: String,
    pub logo_style: u8,
    pub logo_variant: u16,
    /// die Karte selbst, fuer [crate::api::radio::Radio::link_contact]
    pub code: String,
}

/// Karte aus einem Link, einer ganzen Nachricht oder dem Inhalt eines QR-Codes
/// lesen. None, wenn keine gueltige darin steht.
#[frb(sync)]
pub fn read_card(text: String) -> Option<CardInfo> {
    let c = Card::find(&text).ok()?;
    Some(CardInfo {
        key: c.key.0.iter().map(|x| format!("{x:02x}")).collect(),
        handle: c.key.handle(&c.name),
        fingerprint: c.key.fingerprint(),
        logo_style: c.logo.style,
        logo_variant: c.logo.variant,
        code: c.encode(),
        name: c.name,
    })
}

/// Inhalt des ersten lesbaren QR-Codes in einem Bild (RGBA-Pixel).
pub fn read_qr(rgba: Vec<u8>, width: u32, height: u32) -> Option<String> {
    let (w, h) = (width as usize, height as usize);
    if w == 0 || h == 0 || rgba.len() != w * h * 4 {
        return None;
    }
    let grey = |x: usize, y: usize| {
        let p = &rgba[(y * w + x) * 4..][..3];
        ((p[0] as u32 * 299 + p[1] as u32 * 587 + p[2] as u32 * 114) / 1000) as u8
    };
    // erst wie er ist, dann hell auf dunkel (so zeigt ihn diese App)
    for invert in [false, true] {
        let mut img = rqrr::PreparedImage::prepare_from_greyscale(w, h, |x, y| {
            let g = grey(x, y);
            if invert { 255 - g } else { g }
        });
        if let Some(t) = img.detect_grids().iter().find_map(|g| g.decode().ok()) {
            return Some(t.1);
        }
    }
    None
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum BackupError {
    /// das ist keine Sicherung
    NotABackup,
    /// mit einer neueren Version der App gemacht
    TooNew,
    /// Passwort falsch oder Datei beschaedigt
    WrongPassword,
}

/// Lang genug fuer eine Sicherung?
#[frb(sync)]
pub fn backup_password_ok(password: String) -> bool {
    backup::good_password(&password)
}

/// Sicherung verschluesseln. Dauert mit Absicht (Argon2id mit 64 MiB).
pub fn backup_seal(password: String, plain: Vec<u8>) -> anyhow::Result<Vec<u8>> {
    let mut salt = [0u8; backup::SALT_LEN];
    OsRng.fill_bytes(&mut salt);
    backup::seal(&password, salt, backup::COST, &plain).map_err(|e| anyhow::anyhow!("{e:?}"))
}

pub fn backup_open(password: String, data: Vec<u8>) -> Result<Vec<u8>, BackupError> {
    backup::open(&password, &data).map_err(|e| match e {
        Error::Unknown(_) => BackupError::TooNew,
        Error::Crypto => BackupError::WrongPassword,
        _ => BackupError::NotABackup,
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn backup_errors_tell_what_to_do() {
        let f = backup_seal("langes passwort".into(), b"inhalt".to_vec()).unwrap();
        assert_eq!(backup_open("langes passwort".into(), f.clone()).unwrap(), b"inhalt");
        assert_eq!(backup_open("falsches passwort".into(), f.clone()), Err(BackupError::WrongPassword));
        assert_eq!(backup_open("x".into(), b"irgendwas".to_vec()), Err(BackupError::NotABackup));
        let mut newer = f;
        newer[8] = 9;
        assert_eq!(backup_open("langes passwort".into(), newer), Err(BackupError::TooNew));
        assert!(backup_seal("kurz".into(), vec![]).is_err());
    }

    #[test]
    fn qr_needs_a_code() {
        assert_eq!(read_qr(vec![255; 40 * 40 * 4], 40, 40), None);
        assert_eq!(read_qr(vec![255; 7], 40, 40), None);
        assert_eq!(read_qr(vec![], 0, 0), None);
    }
}
