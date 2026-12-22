//! OffGrid Kern (`og-core`).
//!
//! Umsetzung des Protokoll-Entwurfs `docs/PROTOKOLL.md` (OGP v0.1):
//!
//! * [`identity`] – Schluessel, Node-ID, Handle, Profil-Logo
//! * [`card`]     – Kontakt-Karte fuer Link und QR-Code
//! * [`backup`]   – Sicherungsdatei mit Passwort
//! * [`crypto`]   – Ende-zu-Ende-Verschluesselung (X25519 + ChaCha20-Poly1305), Signaturen
//! * [`wire`]     – Mesh-Kopf (10 B), Rahmenarten, Fragmente
//! * [`content`]  – Inhaltstypen (Text, Status, Sticker, Position, ...)
//! * [`pack`]     – Text-Codec `og-pack` (Kontextmodell + arithmetische Codierung, nur Ganzzahlen)
//! * [`link`]     – BLE-Verbindungsschicht: Stuecke, HELLO
//! * [`mesh`]     – Knoten: Weiterleitung, Quittungen, Speichern und Weiterleiten, Trace, SOS
//! * [`sim`]      – Mesh-Simulator fuer Tests ohne Funk
//!
//! Der Kern ist transportunabhaengig: Die App (oder Firmware) liefert empfangene
//! Rahmen an [`mesh::Node::on_frame`] und fuehrt die zurueckgegebenen
//! [`mesh::Action`]s auf BLE, WLAN oder LoRa aus.

pub mod backup;
pub mod card;
pub mod content;
pub mod crypto;
pub mod group;
pub mod identity;
pub mod link;
pub mod media;
pub mod mesh;
pub mod pack;
pub mod sim;
pub(crate) mod store;
pub mod util;
pub mod wire;

/// Fehler beim Lesen oder Pruefen von Daten.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Error {
    /// Daten zu kurz oder Laengenangabe ungueltig.
    Truncated,
    /// Unbekannte Version, Art oder Typnummer.
    Unknown(u8),
    /// Wert ausserhalb des erlaubten Bereichs.
    Invalid(&'static str),
    /// Entschluesselung oder Signaturpruefung fehlgeschlagen.
    Crypto,
}

impl core::fmt::Display for Error {
    fn fmt(&self, f: &mut core::fmt::Formatter<'_>) -> core::fmt::Result {
        match self {
            Error::Truncated => write!(f, "daten zu kurz"),
            Error::Unknown(v) => write!(f, "unbekannter wert {v:#04x}"),
            Error::Invalid(w) => write!(f, "ungueltig: {w}"),
            Error::Crypto => write!(f, "krypto-pruefung fehlgeschlagen"),
        }
    }
}

impl std::error::Error for Error {}

pub type Result<T> = core::result::Result<T, Error>;
