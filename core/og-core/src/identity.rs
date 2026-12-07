//! Identitaet: ein Ed25519-Schluesselpaar. Daraus abgeleitet: X25519-Schluessel,
//! Node-ID (3 B), Handle-Tag (`name#7f3a`) und Pruefbild (Randomart).

use crate::{Error, Result};
use blake2::{Blake2s256, Digest};
use ed25519_dalek::{Signature, Signer, SigningKey, Verifier, VerifyingKey};
use rand_core::{CryptoRng, RngCore};

/// Node-ID im Mesh-Kopf: die ersten 3 Byte von BLAKE2s(oeffentlicher Schluessel).
#[derive(Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord, Debug)]
pub struct NodeId(pub [u8; 3]);

impl NodeId {
    /// Ziel "alle" (Rundsendung).
    pub const BROADCAST: NodeId = NodeId([0xff; 3]);
    /// Ziel "ueber den Rueckweg" (Quittungen, Trace-Antworten).
    pub const REVERSE: NodeId = NodeId([0x00; 3]);
}

impl core::fmt::Display for NodeId {
    fn fmt(&self, f: &mut core::fmt::Formatter<'_>) -> core::fmt::Result {
        write!(f, "{:02x}{:02x}{:02x}", self.0[0], self.0[1], self.0[2])
    }
}

/// Oeffentliche Identitaet eines Kontakts.
#[derive(Clone, Copy, PartialEq, Eq, Hash, PartialOrd, Ord, Debug)]
pub struct PublicId(pub [u8; 32]);

impl PublicId {
    fn hash(&self) -> [u8; 32] {
        Blake2s256::digest(self.0).into()
    }

    pub fn node_id(&self) -> NodeId {
        let h = self.hash();
        let mut id = [h[0], h[1], h[2]];
        // die beiden reservierten werte nie vergeben
        if id == NodeId::BROADCAST.0 || id == NodeId::REVERSE.0 {
            id[2] ^= 0x01;
        }
        NodeId(id)
    }

    /// Kurzes Tag fuer den Namen: `anna#9b6e`.
    pub fn tag(&self) -> u16 {
        let h = self.hash();
        u16::from_be_bytes([h[3], h[4]])
    }

    pub fn handle(&self, name: &str) -> String {
        format!("{name}#{:04x}", self.tag())
    }

    /// Fingerprint zum Vorlesen/Vergleichen: 8 Gruppen à 4 Hex-Zeichen.
    pub fn fingerprint(&self) -> String {
        let h = self.hash();
        h[..16]
            .chunks(2)
            .map(|c| format!("{:02x}{:02x}", c[0], c[1]))
            .collect::<Vec<_>>()
            .join(" ")
    }

    pub fn verifying_key(&self) -> Result<VerifyingKey> {
        VerifyingKey::from_bytes(&self.0).map_err(|_| Error::Invalid("schluessel"))
    }

    /// X25519-Gegenstueck fuer den Schluesseltausch.
    pub fn x25519(&self) -> Result<x25519_dalek::PublicKey> {
        Ok(x25519_dalek::PublicKey::from(
            self.verifying_key()?.to_montgomery().to_bytes(),
        ))
    }

    pub fn verify(&self, msg: &[u8], sig: &[u8; 64]) -> Result<()> {
        self.verifying_key()?
            .verify(msg, &Signature::from_bytes(sig))
            .map_err(|_| Error::Crypto)
    }

    /// SSH-artiges Pruefbild (Drunken Bishop, 17x9), identisch zur App.
    pub fn randomart(&self, title: &str, foot: &str) -> String {
        randomart(&self.hash()[..16], title, foot)
    }
}

/// Eigene Identitaet (geheimer Schluessel bleibt auf dem Geraet).
pub struct Identity {
    signing: SigningKey,
}

impl Identity {
    pub fn generate<R: RngCore + CryptoRng>(rng: &mut R) -> Self {
        Self { signing: SigningKey::generate(rng) }
    }

    pub fn from_secret(secret: [u8; 32]) -> Self {
        Self { signing: SigningKey::from_bytes(&secret) }
    }

    /// Geheimer Schluessel zum sicheren Speichern (Keychain / Keystore).
    pub fn secret_bytes(&self) -> [u8; 32] {
        self.signing.to_bytes()
    }

    pub fn public(&self) -> PublicId {
        PublicId(self.signing.verifying_key().to_bytes())
    }

    pub fn sign(&self, msg: &[u8]) -> [u8; 64] {
        self.signing.sign(msg).to_bytes()
    }

    pub(crate) fn x25519_secret(&self) -> x25519_dalek::StaticSecret {
        x25519_dalek::StaticSecret::from(self.signing.to_scalar_bytes())
    }
}

/// Profil-Logo: 4 bit Stil + 12 bit Variante = 2 Byte. Alle Apps kennen die
/// Generatoren und erzeugen daraus dasselbe animierte Bild.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub struct Logo {
    pub style: u8,
    pub variant: u16,
}

impl Logo {
    /// Namen der Stile in Katalog v1 (Reihenfolge = Nummer).
    pub const STYLES_V1: [&'static str; 12] = [
        "orb", "puls", "kristall", "bluete", "spirale", "moire", "planet", "auge", "flamme",
        "stern", "welle", "waben",
    ];

    pub fn new(style: u8, variant: u16) -> Result<Self> {
        if style > 15 || variant > 0x0fff {
            return Err(Error::Invalid("logo"));
        }
        Ok(Self { style, variant })
    }

    pub fn to_bytes(self) -> [u8; 2] {
        (((self.style as u16) << 12) | self.variant).to_be_bytes()
    }

    pub fn from_bytes(b: [u8; 2]) -> Self {
        let v = u16::from_be_bytes(b);
        Self { style: (v >> 12) as u8, variant: v & 0x0fff }
    }

    pub fn style_name(self) -> &'static str {
        Self::STYLES_V1.get(self.style as usize).copied().unwrap_or("unbekannt")
    }
}

/// Drunken-Bishop-Randomart, wie im Prototyp (`randomart()` in OgChat/OgMe).
pub fn randomart(bytes: &[u8], title: &str, foot: &str) -> String {
    const W: i32 = 17;
    const H: i32 = 9;
    const SYM: &[u8] = b" .o+=*BOX@%&#/^";
    let mut field = [0u8; (W * H) as usize];
    let (mut x, mut y) = (8i32, 4i32);
    for b in bytes {
        for s in 0..4 {
            let p = (b >> (s * 2)) & 3;
            x = (x + if p & 1 != 0 { 1 } else { -1 }).clamp(0, W - 1);
            y = (y + if p & 2 != 0 { 1 } else { -1 }).clamp(0, H - 1);
            let i = (y * W + x) as usize;
            field[i] = field[i].saturating_add(1);
        }
    }
    let edge = |t: &str| {
        let s = format!("[{t}]");
        let l = ((W as usize).saturating_sub(s.len())) / 2;
        let r = (W as usize).saturating_sub(l + s.len());
        format!("+{}{}{}+", "-".repeat(l), s, "-".repeat(r))
    };
    let mut rows = vec![edge(title)];
    for r in 0..H {
        let mut line = String::from("|");
        for c in 0..W {
            let ch = if c == 8 && r == 4 {
                'S'
            } else if c == x && r == y {
                'E'
            } else {
                SYM[field[(r * W + c) as usize].min(14) as usize] as char
            };
            line.push(ch);
        }
        line.push('|');
        rows.push(line);
    }
    rows.push(edge(foot));
    rows.join("\n")
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::util::TestRng;

    #[test]
    fn ids_are_stable_and_distinct() {
        let a = Identity::from_secret([1; 32]).public();
        let b = Identity::from_secret([2; 32]).public();
        assert_eq!(a.node_id(), Identity::from_secret([1; 32]).public().node_id());
        assert_ne!(a.node_id(), b.node_id());
        assert!(a.handle("anna").starts_with("anna#"));
        assert_eq!(a.fingerprint().len(), 8 * 4 + 7);
    }

    #[test]
    fn sign_and_verify() {
        let me = Identity::generate(&mut TestRng(7));
        let sig = me.sign(b"hallo");
        me.public().verify(b"hallo", &sig).unwrap();
        assert_eq!(me.public().verify(b"hallx", &sig), Err(Error::Crypto));
    }

    #[test]
    fn logo_is_two_bytes() {
        let l = Logo::new(6, 0x9b6).unwrap();
        assert_eq!(Logo::from_bytes(l.to_bytes()), l);
        assert_eq!(l.style_name(), "planet");
        assert!(Logo::new(16, 0).is_err());
    }

    #[test]
    fn randomart_shape() {
        let a = Identity::from_secret([3; 32]).public().randomart("X25519", "anna");
        let lines: Vec<_> = a.lines().collect();
        assert_eq!(lines.len(), 11);
        assert!(lines.iter().all(|l| l.len() == 19));
    }
}
