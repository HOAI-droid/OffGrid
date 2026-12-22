//! Gruppen (Punkt 10, PROTOKOLL 4.3).
//!
//! * Jede Gruppe hat eine zufaellige ID (16 B) und einen gemeinsamen Schluessel
//!   (32 B, je "Epoche"). Wer den Schluessel hat, ist Mitglied.
//! * Transport: ein Kanal im Mesh ([`crate::mesh::Node::send_channel`]); die
//!   Kanal-Adresse (3 B) wechselt taeglich und haengt nur an der Gruppen-ID.
//! * Jeder Eintrag ist mit dem Gruppenschluessel verschluesselt und vom
//!   Absender signiert: Mitglieder koennen sich nicht gegenseitig ausgeben.
//! * Laufende Nummer je Absender. Der "Stand" (wer hat wovon wie viel, wer hat
//!   was gelesen) dient als Zustellstatus und zum Nachholen: wer sieht, dass
//!   einem anderen etwas fehlt, schickt es aus seinem Verlauf (7 Tage) nach.
//! * Entfernen (nur Admins) macht einen neuen Schluessel, einzeln fuer jedes
//!   verbleibende Mitglied verschluesselt (X25519 wie bei 1:1-Nachrichten).
//!
//! ```text
//! eintrag   = epoche (1) | nonce (12) | ChaCha20-Poly1305(klartext, aad = gruppen-id)
//! klartext  = absender (32) | nummer (4) | zeit_s (4) | art (1) | daten | signatur (64)
//! signiert  = "og/g1/sig" | gruppen-id | absender | nummer | zeit_s | art | daten
//! ```

use crate::crypto;
use crate::identity::{Identity, NodeId, PublicId};
use crate::util::{put_short_str, put_varint, Reader};
use crate::wire::Prio;
use crate::{Error, Result};
use blake2::{Blake2s256, Digest};
use chacha20poly1305::aead::{Aead, KeyInit, Payload};
use chacha20poly1305::{ChaCha20Poly1305, Key, Nonce};
use rand_core::RngCore;
use std::collections::{BTreeMap, BTreeSet};

/// Hoechstens so viele Mitglieder.
pub const MAX_MEMBERS: usize = 16;
/// So lange halten Mitglieder Eintraege zum Nachreichen.
pub const HISTORY_MS: u64 = 7 * DAY_MS;
/// Hoechstens so viele Eintraege auf einen Stand hin nachreichen.
pub const RESEND_MAX: usize = 30;
/// Verlauf je Gruppe hoechstens so gross (aelteste zuerst weg).
pub const HISTORY_BYTES: usize = 4 << 20;
/// Groessere Eintraege (Foto, Sprache) gehen beim Nachreichen mit niedrigem Vorrang.
const BIG_RECORD: usize = 400;
const DAY_MS: u64 = 86_400_000;
/// Stand: frühestens so lange nach dem letzten, hoechstens so lange ohne.
const STAND_GAP_MS: u64 = 10_000;
const STAND_EVERY_MS: u64 = 30 * 60_000;
/// Nach einer Aenderung kurz sammeln, dann den Stand senden.
const STAND_DEBOUNCE_MS: u64 = 3_000;
/// Neuer Nachbar / Internet da: hoechstens so oft einen Stand ausloesen.
const NUDGE_GAP_MS: u64 = 60_000;
const LEAVE_JUMP: u32 = 1_000_000;
const SIG_LEN: usize = 64;
const PLAIN_HEAD: usize = 32 + 4 + 4 + 1;
/// 2: dazu, was nach einem Umzug noch auf seine Nummer wartet.
const STATE_VERSION: u8 = 2;

pub type GroupId = [u8; 16];

/// Arten von Eintraegen.
pub mod kind {
    /// Inhalt fuer den Chat (Text, Foto ... wie 1:1, als Bytes).
    pub const CHAT: u8 = 0;
    /// Beigetreten: Name, Logo.
    pub const JOIN: u8 = 1;
    /// Ausgetreten.
    pub const LEAVE: u8 = 2;
    /// Stand (ohne Nummer, wird nicht nachgereicht).
    pub const STAND: u8 = 3;
    /// Mitglied wird Admin.
    pub const ADMIN: u8 = 4;
    /// Mitglied entfernt, mit neuem Schluessel fuer die anderen.
    pub const REMOVE: u8 = 5;
    /// Neuer Stand eines geteilten Standorts: ohne Nummer, also weder im Verlauf
    /// noch nachgereicht. Aeltere Versionen uebergehen ihn.
    pub const LIVE: u8 = 6;
}

fn blake(parts: &[&[u8]]) -> [u8; 32] {
    let mut h = Blake2s256::new();
    for p in parts {
        h.update(p);
    }
    h.finalize().into()
}

fn cipher(key: &[u8; 32]) -> ChaCha20Poly1305 {
    ChaCha20Poly1305::new(Key::from_slice(key))
}

/// Kurzzeichen eines Mitglieds im Stand und beim Schluesselwechsel.
pub fn tag(k: &PublicId) -> [u8; 4] {
    [k.0[0], k.0[1], k.0[2], k.0[3]]
}

/// Kanal-Adresse einer Gruppe an einem Tag.
pub fn channel(id: &GroupId, day: u16) -> NodeId {
    let h = blake(&[b"og/g1/ch", id, &day.to_be_bytes()]);
    let mut c = [h[0], h[1], h[2]];
    if c == [0xff; 3] || c == [0; 3] {
        c[2] ^= 1;
    }
    NodeId(c)
}

/// Internet-Marke einer Gruppe an einem Tag. Nur wer die Gruppen-ID kennt
/// (Mitglieder), kann sie berechnen.
pub fn net_tag(id: &GroupId, day: u16) -> [u8; 8] {
    let h = blake(&[b"og/2/net-group", id, &day.to_be_bytes()]);
    h[..8].try_into().expect("8 von 32")
}

fn day_of(now: u64) -> u16 {
    crypto::epoch_day(now)
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Member {
    pub key: PublicId,
    pub name: String,
    /// Logo (Stil, Variante) wie [`crate::identity::Logo::to_bytes`]
    pub logo: [u8; 2],
    pub admin: bool,
}

#[derive(Clone, Debug, Default, PartialEq, Eq)]
struct Stand {
    have: BTreeMap<[u8; 4], u32>,
    read: BTreeMap<[u8; 4], u32>,
    time_s: u32,
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct Hist {
    at: u64,
    record: Vec<u8>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct GroupKey {
    epoch: u8,
    key: [u8; 32],
    /// seit wann nicht mehr aktuell (0 = aktuell)
    retired: u64,
}

/// Eine Gruppe aus Sicht dieses Handys.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Group {
    pub id: GroupId,
    pub name: String,
    pub founder: PublicId,
    pub members: Vec<Member>,
    keys: Vec<GroupKey>,
    next_seq: u32,
    /// je Absender: hoechste Nummer ohne Luecke
    have: BTreeMap<PublicId, u32>,
    /// je Absender: schon da, aber hinter einer Luecke
    gaps: BTreeMap<PublicId, BTreeSet<u32>>,
    /// je Absender: bis hierhin gelesen (von mir)
    read: BTreeMap<PublicId, u32>,
    /// Stand der anderen
    stands: BTreeMap<PublicId, Stand>,
    history: BTreeMap<(PublicId, u32), Hist>,
    /// entfernte Mitglieder: bis zu dieser Nummer gilt noch, was sie schrieben
    removed: BTreeMap<PublicId, u32>,
    stand_due: u64,
    stand_sent: u64,
    nudged: u64,
    resend: BTreeMap<(PublicId, u32), u64>,
    /// Nach dem Umzug auf ein neues Handy: Das alte kann nach der Sicherung noch
    /// geschrieben haben, und eine zweimal vergebene Nummer verwerfen die anderen.
    /// Darum wartet alles hier, bis ein Mitglied sagt, bis wohin es meine kennt.
    hold: Option<Vec<Held>>,
}

/// Wartender Eintrag; seine vorlaeufige Nummer ist `next_seq` + Platz in der Liste.
#[derive(Clone, Debug, PartialEq, Eq)]
struct Held {
    kind: u8,
    prio: Prio,
    data: Vec<u8>,
}

impl Group {
    fn current(&self) -> &GroupKey {
        self.keys
            .iter()
            .filter(|k| k.retired == 0)
            .max_by(|a, b| a.epoch.cmp(&b.epoch).then(b.key.cmp(&a.key)))
            .or_else(|| self.keys.last())
            .expect("schluessel")
    }

    pub fn epoch(&self) -> u8 {
        self.current().epoch
    }

    pub fn member(&self, k: &PublicId) -> Option<&Member> {
        self.members.iter().find(|m| m.key == *k)
    }

    pub fn is_admin(&self, k: &PublicId) -> bool {
        self.member(k).is_some_and(|m| m.admin)
    }

    fn have_of(&self, k: &PublicId) -> u32 {
        self.have.get(k).copied().unwrap_or(0)
    }

    /// Ein neuer Schluessel fuer `epoch` (Entfernen). Bei zwei verschiedenen
    /// Schluesseln fuer dieselbe Epoche gewinnt ueberall derselbe (der kleinere).
    fn install(&mut self, epoch: u8, key: [u8; 32], now: u64) {
        if self.keys.iter().any(|k| k.key == key) {
            return;
        }
        self.keys.push(GroupKey {
            epoch,
            key,
            retired: 0,
        });
        let cur = self.current().key;
        for k in &mut self.keys {
            if k.key != cur && k.retired == 0 {
                k.retired = now.max(1);
            }
        }
    }

    /// Ohne Admin (der letzte ist gegangen): das erste Mitglied wird Admin.
    fn ensure_admin(&mut self) {
        if !self.members.iter().any(|m| m.admin) {
            if let Some(m) = self.members.first_mut() {
                m.admin = true;
            }
        }
    }

    fn got(&mut self, from: PublicId, seq: u32) -> bool {
        let h = self.have_of(&from);
        if seq <= h || self.gaps.get(&from).is_some_and(|g| g.contains(&seq)) {
            return false;
        }
        if seq == h + 1 {
            let mut n = seq;
            let gaps = self.gaps.entry(from).or_default();
            while gaps.remove(&(n + 1)) {
                n += 1;
            }
            if gaps.is_empty() {
                self.gaps.remove(&from);
            }
            self.have.insert(from, n);
        } else {
            self.gaps.entry(from).or_default().insert(seq);
        }
        true
    }

    fn others(&self, me: &PublicId) -> usize {
        self.members.iter().filter(|m| m.key != *me).count()
    }

    fn trim_history(&mut self, now: u64) {
        self.history.retain(|_, h| now < h.at + HISTORY_MS);
        let mut total: usize = self.history.values().map(|h| h.record.len()).sum();
        while total > HISTORY_BYTES {
            let Some(k) = self
                .history
                .iter()
                .min_by_key(|(_, h)| h.at)
                .map(|(k, _)| *k)
            else {
                break;
            };
            total -= self.history.remove(&k).map(|h| h.record.len()).unwrap_or(0);
        }
        self.keys
            .retain(|k| k.retired == 0 || now < k.retired + HISTORY_MS);
    }
}

/// Zustellstatus einer eigenen Nachricht bei einem Mitglied.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Receipt {
    pub member: PublicId,
    pub delivered: bool,
    pub read: bool,
}

/// Einladung (geht als 1:1-Nachricht).
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Invite {
    pub id: GroupId,
    pub name: String,
    pub founder: PublicId,
    pub epoch: u8,
    pub key: [u8; 32],
    pub members: Vec<Member>,
    /// Stand des Einladenden: ab hier liest der Neue mit
    pub have: Vec<(PublicId, u32)>,
}

const INVITE_VERSION: u8 = 1;

fn put_member(v: &mut Vec<u8>, m: &Member) {
    v.extend_from_slice(&m.key.0);
    put_short_str(v, &m.name);
    v.extend_from_slice(&m.logo);
    v.push(m.admin as u8);
}

fn get_member(r: &mut Reader) -> Result<Member> {
    Ok(Member {
        key: PublicId(r.array()?),
        name: r.short_str()?,
        logo: r.array()?,
        admin: r.u8()? != 0,
    })
}

impl Invite {
    pub fn encode(&self) -> Vec<u8> {
        let mut v = vec![INVITE_VERSION];
        v.extend_from_slice(&self.id);
        put_short_str(&mut v, &self.name);
        v.extend_from_slice(&self.founder.0);
        v.push(self.epoch);
        v.extend_from_slice(&self.key);
        v.push(self.members.len() as u8);
        for m in &self.members {
            put_member(&mut v, m);
        }
        v.push(self.have.len() as u8);
        for (k, n) in &self.have {
            v.extend_from_slice(&k.0);
            v.extend_from_slice(&n.to_be_bytes());
        }
        v
    }

    pub fn decode(b: &[u8]) -> Result<Self> {
        let mut r = Reader::new(b);
        let ver = r.u8()?;
        if ver != INVITE_VERSION {
            return Err(Error::Unknown(ver));
        }
        let id = r.array()?;
        let name = r.short_str()?;
        let founder = PublicId(r.array()?);
        let epoch = r.u8()?;
        let key = r.array()?;
        let n = r.u8()? as usize;
        if n > MAX_MEMBERS {
            return Err(Error::Invalid("mitglieder"));
        }
        let members = (0..n)
            .map(|_| get_member(&mut r))
            .collect::<Result<Vec<_>>>()?;
        let n = r.u8()? as usize;
        let have = (0..n)
            .map(|_| Ok((PublicId(r.array()?), r.u32()?)))
            .collect::<Result<Vec<_>>>()?;
        r.finish()?;
        Ok(Self {
            id,
            name,
            founder,
            epoch,
            key,
            members,
            have,
        })
    }
}

/// Was die Gruppenschicht zu senden hat (an [`crate::mesh::Node::send_channel`]).
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Outgoing {
    pub ch: NodeId,
    pub body: Vec<u8>,
    pub prio: Prio,
    /// so lange tragen es andere weiter (None: wie eine Nachricht)
    pub ttl_ms: Option<u64>,
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum GroupEvent {
    /// Neuer Chat-Eintrag (auch nachgereicht; `time_s` ist die Absendezeit).
    /// `seq` 0: neuer Stand eines geteilten Standorts.
    Message {
        group: GroupId,
        from: PublicId,
        seq: u32,
        time_s: u32,
        data: Vec<u8>,
        hops: u8,
    },
    /// Mitglieder, Admins oder Zustellstatus haben sich geaendert.
    Changed { group: GroupId },
    /// Meine wartende Nachricht `old` hat jetzt die Nummer `new` (nach einem Umzug).
    Renumbered { group: GroupId, old: u32, new: u32 },
    /// Ich wurde entfernt (die Gruppe ist hier weg).
    Removed { group: GroupId, by: PublicId },
}

/// Entschluesselter, gepruefter Eintrag.
struct Record {
    sender: PublicId,
    seq: u32,
    time_s: u32,
    kind: u8,
    data: Vec<u8>,
}

/// Alle Gruppen dieses Handys.
pub struct GroupBook {
    me: Identity,
    public: PublicId,
    rng: Box<dyn RngCore + Send + Sync>,
    groups: BTreeMap<GroupId, Group>,
    out: Vec<Outgoing>,
    events: Vec<GroupEvent>,
}

impl GroupBook {
    pub fn new(me: Identity, rng: Box<dyn RngCore + Send + Sync>) -> Self {
        let public = me.public();
        Self {
            me,
            public,
            rng,
            groups: BTreeMap::new(),
            out: vec![],
            events: vec![],
        }
    }

    pub fn groups(&self) -> impl Iterator<Item = &Group> {
        self.groups.values()
    }

    pub fn get(&self, id: &GroupId) -> Option<&Group> {
        self.groups.get(id)
    }

    pub fn take_out(&mut self) -> Vec<Outgoing> {
        std::mem::take(&mut self.out)
    }

    pub fn take_events(&mut self) -> Vec<GroupEvent> {
        std::mem::take(&mut self.events)
    }

    /// Marken, unter denen im Internet Post fuer meine Gruppen liegt (heute und
    /// gestern).
    pub fn net_inbox(&self, now: u64) -> Vec<[u8; 8]> {
        let d = day_of(now);
        self.groups()
            .flat_map(|g| [d, d.wrapping_sub(1)].map(|x| net_tag(&g.id, x)))
            .collect()
    }

    /// Marke zu einer Kanal-Adresse, wenn sie zu einer meiner Gruppen gehoert.
    pub fn net_tag_of(&self, ch: NodeId, now: u64) -> Option<[u8; 8]> {
        let d = day_of(now);
        self.groups().find_map(|g| {
            let days = [d, d.wrapping_sub(1), d.wrapping_add(1)];
            let x = days.into_iter().find(|&x| channel(&g.id, x) == ch)?;
            Some(net_tag(&g.id, x))
        })
    }

    /// Kanal-Adressen aller Gruppen fuer gestern, heute, morgen (Uhren gehen
    /// nicht ueberall gleich).
    pub fn channels(&self, now: u64) -> Vec<NodeId> {
        let d = day_of(now);
        let mut v: Vec<NodeId> = self
            .groups
            .keys()
            .flat_map(|id| [d.wrapping_sub(1), d, d.wrapping_add(1)].map(|x| channel(id, x)))
            .collect();
        v.sort();
        v.dedup();
        v
    }

    fn rand<const N: usize>(&mut self) -> [u8; N] {
        let mut b = [0u8; N];
        self.rng.fill_bytes(&mut b);
        b
    }

    fn jitter(&mut self, lo: u64, span: u64) -> u64 {
        lo + self.rng.next_u32() as u64 % span.max(1)
    }

    /// Neue Gruppe, ich bin Gruender und Admin.
    pub fn create(&mut self, name: &str, my_name: &str, logo: [u8; 2], now: u64) -> GroupId {
        let id: GroupId = self.rand();
        let key: [u8; 32] = self.rand();
        let g = Group {
            id,
            name: name.into(),
            founder: self.public,
            members: vec![Member {
                key: self.public,
                name: my_name.into(),
                logo,
                admin: true,
            }],
            keys: vec![GroupKey {
                epoch: 0,
                key,
                retired: 0,
            }],
            next_seq: 1,
            have: BTreeMap::new(),
            gaps: BTreeMap::new(),
            read: BTreeMap::new(),
            stands: BTreeMap::new(),
            history: BTreeMap::new(),
            removed: BTreeMap::new(),
            stand_due: 0,
            stand_sent: now,
            nudged: 0,
            resend: BTreeMap::new(),
            hold: None,
        };
        self.groups.insert(id, g);
        self.events.push(GroupEvent::Changed { group: id });
        id
    }

    /// Einladung fuer jemanden (jedes Mitglied darf einladen).
    pub fn invite(&self, id: &GroupId) -> Result<Invite> {
        let g = self.groups.get(id).ok_or(Error::Invalid("gruppe"))?;
        if g.members.len() >= MAX_MEMBERS {
            return Err(Error::Invalid("voll"));
        }
        let cur = g.current();
        let mut have: Vec<(PublicId, u32)> = g.have.iter().map(|(k, n)| (*k, *n)).collect();
        have.retain(|(k, _)| *k != self.public);
        have.push((self.public, g.next_seq - 1));
        Ok(Invite {
            id: g.id,
            name: g.name.clone(),
            founder: g.founder,
            epoch: cur.epoch,
            key: cur.key,
            members: g.members.clone(),
            have,
        })
    }

    /// Einladung annehmen: Gruppe anlegen und "beigetreten" an alle.
    pub fn join(
        &mut self,
        inv: &Invite,
        my_name: &str,
        logo: [u8; 2],
        now: u64,
    ) -> Result<GroupId> {
        if let Some(g) = self.groups.get(&inv.id) {
            if g.member(&self.public).is_some() {
                return Ok(inv.id);
            }
        }
        let mut members: Vec<Member> = inv
            .members
            .iter()
            .filter(|m| m.key != self.public)
            .cloned()
            .collect();
        if members.len() >= MAX_MEMBERS {
            return Err(Error::Invalid("voll"));
        }
        members.push(Member {
            key: self.public,
            name: my_name.into(),
            logo,
            admin: false,
        });
        let mut have: BTreeMap<PublicId, u32> = inv.have.iter().copied().collect();
        // wer schon einmal dabei war: eigene Nummern weiterzaehlen
        let mine = have.remove(&self.public).unwrap_or(0);
        let g = Group {
            id: inv.id,
            name: inv.name.clone(),
            founder: inv.founder,
            members,
            keys: vec![GroupKey {
                epoch: inv.epoch,
                key: inv.key,
                retired: 0,
            }],
            next_seq: mine + 1,
            have,
            gaps: BTreeMap::new(),
            read: BTreeMap::new(),
            stands: BTreeMap::new(),
            history: BTreeMap::new(),
            removed: BTreeMap::new(),
            stand_due: 0,
            stand_sent: 0,
            nudged: 0,
            resend: BTreeMap::new(),
            hold: None,
        };
        self.groups.insert(inv.id, g);
        let mut data = vec![];
        put_short_str(&mut data, my_name);
        data.extend_from_slice(&logo);
        self.post(&inv.id, kind::JOIN, &data, Prio::MESSAGE, now)?;
        self.events.push(GroupEvent::Changed { group: inv.id });
        Ok(inv.id)
    }

    /// Chat-Inhalt an die Gruppe. Liefert die eigene laufende Nummer.
    pub fn send(&mut self, id: &GroupId, data: &[u8], prio: Prio, now: u64) -> Result<u32> {
        self.post(id, kind::CHAT, data, prio, now)
    }

    /// Neuer Stand eines geteilten Standorts ([`kind::LIVE`]).
    pub fn send_live(&mut self, id: &GroupId, data: &[u8], prio: Prio, now: u64) -> Result<()> {
        self.post(id, kind::LIVE, data, prio, now).map(|_| ())
    }

    /// Austreten: "ausgetreten" an alle, dann ist die Gruppe hier weg.
    pub fn leave(&mut self, id: &GroupId, now: u64) -> Result<()> {
        if let Some(g) = self.groups.get_mut(id).filter(|g| g.hold.is_some()) {
            // nach einem Umzug nicht warten: eine Nummer, die das alte Handy
            // sicher nie vergeben hat (danach schreibe ich hier nichts mehr)
            g.hold = None;
            g.next_seq = g.next_seq.saturating_add(LEAVE_JUMP);
        }
        self.post(id, kind::LEAVE, &[], Prio::MESSAGE, now)?;
        self.groups.remove(id);
        Ok(())
    }

    /// Ein Mitglied zum Admin machen (nur Admins).
    pub fn make_admin(&mut self, id: &GroupId, target: &PublicId, now: u64) -> Result<()> {
        let g = self.groups.get(id).ok_or(Error::Invalid("gruppe"))?;
        if !g.is_admin(&self.public) {
            return Err(Error::Invalid("kein admin"));
        }
        if g.member(target).is_none() {
            return Err(Error::Invalid("mitglied"));
        }
        self.post(id, kind::ADMIN, &target.0, Prio::MESSAGE, now)?;
        let g = self.groups.get_mut(id).expect("da");
        if let Some(m) = g.members.iter_mut().find(|m| m.key == *target) {
            m.admin = true;
        }
        self.events.push(GroupEvent::Changed { group: *id });
        Ok(())
    }

    /// Mitglied entfernen (nur Admins): neuer Schluessel fuer alle anderen.
    pub fn remove(&mut self, id: &GroupId, target: &PublicId, now: u64) -> Result<()> {
        let new_key: [u8; 32] = self.rand();
        let g = self.groups.get(id).ok_or(Error::Invalid("gruppe"))?;
        if !g.is_admin(&self.public) {
            return Err(Error::Invalid("kein admin"));
        }
        if *target == self.public || g.member(target).is_none() {
            return Err(Error::Invalid("mitglied"));
        }
        let epoch = g
            .keys
            .iter()
            .map(|k| k.epoch)
            .max()
            .unwrap_or(0)
            .wrapping_add(1);
        let mut data = target.0.to_vec();
        data.push(epoch);
        let rest: Vec<PublicId> = g
            .members
            .iter()
            .map(|m| m.key)
            .filter(|k| k != target && *k != self.public)
            .collect();
        data.push(rest.len() as u8);
        for k in &rest {
            data.extend_from_slice(&tag(k));
            data.extend_from_slice(&seal_key(&self.me, k, id, epoch, &new_key)?);
        }
        // noch mit dem alten Schluessel: die anderen muessen es lesen koennen
        self.post(id, kind::REMOVE, &data, Prio::MESSAGE, now)?;
        let g = self.groups.get_mut(id).expect("da");
        let h = g.have_of(target);
        g.members.retain(|m| m.key != *target);
        g.removed.insert(*target, h);
        g.stands.remove(target);
        g.install(epoch, new_key, now);
        self.events.push(GroupEvent::Changed { group: *id });
        Ok(())
    }

    /// Bis `seq` von `from` gelesen.
    pub fn mark_read(&mut self, id: &GroupId, from: &PublicId, seq: u32, now: u64) {
        let Some(g) = self.groups.get_mut(id) else {
            return;
        };
        let r = g.read.entry(*from).or_insert(0);
        if seq > *r {
            *r = seq;
            if g.stand_due == 0 {
                g.stand_due = now + STAND_DEBOUNCE_MS;
            }
        }
    }

    /// Neuer Nachbar oder Internet: bald den Stand senden (damit Fehlendes kommt).
    pub fn nudge(&mut self, now: u64) {
        let ids: Vec<GroupId> = self.groups.keys().copied().collect();
        for id in ids {
            let j = self.jitter(500, 3_000);
            let me = self.public;
            let g = self.groups.get_mut(&id).expect("da");
            if g.others(&me) > 0 && now >= g.nudged + NUDGE_GAP_MS {
                g.nudged = now;
                let due = now + j;
                if g.stand_due == 0 || g.stand_due > due {
                    g.stand_due = due;
                }
            }
        }
    }

    /// Zustellstatus meiner Nachricht `seq` bei den anderen Mitgliedern.
    pub fn receipts(&self, id: &GroupId, seq: u32) -> Vec<Receipt> {
        let Some(g) = self.groups.get(id) else {
            return vec![];
        };
        let t = tag(&self.public);
        g.members
            .iter()
            .filter(|m| m.key != self.public)
            .map(|m| {
                let st = g.stands.get(&m.key);
                Receipt {
                    member: m.key,
                    delivered: st.is_some_and(|s| s.have.get(&t).is_some_and(|&n| n >= seq)),
                    read: st.is_some_and(|s| s.read.get(&t).is_some_and(|&n| n >= seq)),
                }
            })
            .collect()
    }

    /// Eintrag verschluesseln, signieren, merken und senden.
    fn post(&mut self, id: &GroupId, k: u8, data: &[u8], prio: Prio, now: u64) -> Result<u32> {
        let nonce: [u8; 12] = self.rand();
        let me = self.public;
        let g = self.groups.get_mut(id).ok_or(Error::Invalid("gruppe"))?;
        if g.member(&me).is_none() {
            return Err(Error::Invalid("kein mitglied"));
        }
        let seq = if matches!(k, kind::STAND | kind::LIVE) { 0 } else { g.next_seq };
        if let Some(h) = g.hold.as_mut().filter(|_| seq > 0) {
            h.push(Held {
                kind: k,
                prio,
                data: data.to_vec(),
            });
            return Ok(seq + h.len() as u32 - 1);
        }
        let time_s = (now / 1000) as u32;
        let rec = seal_record(&self.me, g, &nonce, seq, time_s, k, data)?;
        if seq > 0 {
            g.next_seq += 1;
            g.have.insert(me, seq);
            g.history.insert(
                (me, seq),
                Hist {
                    at: now,
                    record: rec.clone(),
                },
            );
            g.trim_history(now);
        }
        self.out.push(Outgoing {
            ch: channel(id, day_of(now)),
            body: rec,
            prio,
            ttl_ms: (k == kind::LIVE).then_some(crate::content::LIVE_TTL_MS),
        });
        Ok(seq)
    }

    fn send_stand(&mut self, id: &GroupId, now: u64) {
        let Some(g) = self.groups.get_mut(id) else {
            return;
        };
        let mut have: BTreeMap<[u8; 4], (u32, u32)> = BTreeMap::new();
        for (k, n) in &g.have {
            have.entry(tag(k)).or_default().0 = *n;
        }
        for (k, n) in &g.read {
            have.entry(tag(k)).or_default().1 = *n;
        }
        if g.hold.is_some() {
            // "sagt mir, wie weit ich war"
            have.remove(&tag(&self.public));
        }
        let mut data = vec![have.len().min(255) as u8];
        for (t, (h, r)) in have.iter().take(255) {
            data.extend_from_slice(t);
            data.extend_from_slice(&h.to_be_bytes());
            data.extend_from_slice(&r.to_be_bytes());
        }
        g.stand_due = 0;
        g.stand_sent = now;
        let _ = self.post(id, kind::STAND, &data, Prio::STATUS, now);
    }

    /// Faellige Staende und Nachlieferungen.
    pub fn tick(&mut self, now: u64) {
        let ids: Vec<GroupId> = self.groups.keys().copied().collect();
        let me = self.public;
        for id in ids {
            let g = self.groups.get_mut(&id).expect("da");
            g.trim_history(now);
            let due: Vec<(PublicId, u32)> = g
                .resend
                .iter()
                .filter(|(_, &t)| t <= now)
                .map(|(k, _)| *k)
                .collect();
            let ch = channel(&id, day_of(now));
            for k in due {
                g.resend.remove(&k);
                if let Some(h) = g.history.get(&k) {
                    let prio = if h.record.len() > BIG_RECORD {
                        Prio::BACKGROUND
                    } else {
                        Prio::MESSAGE
                    };
                    self.out.push(Outgoing {
                        ch,
                        body: h.record.clone(),
                        prio,
                        ttl_ms: None,
                    });
                }
            }
            let others = g.others(&me) > 0;
            let ready = now >= g.stand_sent + STAND_GAP_MS;
            let asked = g.stand_due != 0 && now >= g.stand_due;
            let periodic = now >= g.stand_sent + STAND_EVERY_MS;
            if others && ready && (asked || periodic) {
                self.send_stand(&id, now);
            } else if !others {
                g.stand_due = 0;
            }
        }
    }

    /// Wann [`Self::tick`] wieder etwas zu tun hat.
    pub fn next_due(&self) -> u64 {
        let mut t = u64::MAX;
        for g in self.groups.values() {
            if let Some(&r) = g.resend.values().min() {
                t = t.min(r);
            }
            if g.others(&self.public) > 0 {
                if g.stand_due != 0 {
                    t = t.min(g.stand_due.max(g.stand_sent + STAND_GAP_MS));
                }
                t = t.min(g.stand_sent + STAND_EVERY_MS);
            }
        }
        t
    }

    /// Rumpf aus einem abonnierten Kanal.
    pub fn on_channel(&mut self, ch: NodeId, body: &[u8], hops: u8, now: u64) {
        let d = day_of(now);
        let days = [d.wrapping_sub(2), d.wrapping_sub(1), d, d.wrapping_add(1)];
        let ids: Vec<GroupId> = self
            .groups
            .keys()
            .filter(|id| days.iter().any(|&x| channel(id, x) == ch))
            .copied()
            .collect();
        for id in ids {
            let g = self.groups.get(&id).expect("da");
            if let Some(rec) = open_record(g, body) {
                self.on_record(&id, rec, body, hops, now);
                return;
            }
        }
    }

    fn on_record(&mut self, id: &GroupId, rec: Record, raw: &[u8], hops: u8, now: u64) {
        let me = self.public;
        if rec.sender == me {
            return;
        }
        if rec.kind == kind::STAND {
            self.on_stand(id, &rec, now);
            return;
        }
        if rec.kind == kind::LIVE {
            // nur von Mitgliedern; die App nimmt nur, was neuer ist als ihr Stand
            if self.groups[id].member(&rec.sender).is_some() {
                self.events.push(GroupEvent::Message {
                    group: *id,
                    from: rec.sender,
                    seq: 0,
                    time_s: rec.time_s,
                    data: rec.data,
                    hops,
                });
            }
            return;
        }
        if rec.seq == 0 {
            return;
        }
        let g = self.groups.get_mut(id).expect("da");
        if g.removed.get(&rec.sender).is_some_and(|&n| rec.seq > n) {
            return;
        }
        // schon da (auch nachgereicht von einem anderen): nicht noch einmal nachreichen
        g.resend.remove(&(rec.sender, rec.seq));
        if !g.got(rec.sender, rec.seq) {
            return;
        }
        g.history.insert(
            (rec.sender, rec.seq),
            Hist {
                at: now,
                record: raw.to_vec(),
            },
        );
        if g.stand_due == 0 {
            g.stand_due = now + STAND_DEBOUNCE_MS;
        }
        let known = g.member(&rec.sender).is_some();
        let room = g.members.len() < MAX_MEMBERS;
        let sender_admin = g.is_admin(&rec.sender) || g.founder == rec.sender;
        match rec.kind {
            kind::CHAT => {
                if !known && room && !g.removed.contains_key(&rec.sender) {
                    // Beitritt verpasst: Mitglied ohne Namen, bis "beigetreten" nachkommt
                    g.members.push(Member {
                        key: rec.sender,
                        name: String::new(),
                        logo: [0, 0],
                        admin: false,
                    });
                    self.events.push(GroupEvent::Changed { group: *id });
                }
                self.events.push(GroupEvent::Message {
                    group: *id,
                    from: rec.sender,
                    seq: rec.seq,
                    time_s: rec.time_s,
                    data: rec.data,
                    hops,
                });
            }
            kind::JOIN => {
                let mut r = Reader::new(&rec.data);
                let (Ok(name), Ok(logo)) = (r.short_str(), r.array::<2>()) else {
                    return;
                };
                if let Some(m) = g.members.iter_mut().find(|m| m.key == rec.sender) {
                    m.name = name;
                    m.logo = logo;
                } else if room {
                    g.removed.remove(&rec.sender);
                    g.members.push(Member {
                        key: rec.sender,
                        name,
                        logo,
                        admin: false,
                    });
                }
                self.events.push(GroupEvent::Changed { group: *id });
            }
            kind::LEAVE => {
                g.members.retain(|m| m.key != rec.sender);
                g.stands.remove(&rec.sender);
                g.ensure_admin();
                self.events.push(GroupEvent::Changed { group: *id });
            }
            kind::ADMIN if sender_admin => {
                let Ok(t) = <[u8; 32]>::try_from(rec.data.as_slice()) else {
                    return;
                };
                if let Some(m) = g.members.iter_mut().find(|m| m.key.0 == t) {
                    m.admin = true;
                }
                self.events.push(GroupEvent::Changed { group: *id });
            }
            kind::REMOVE if sender_admin => {
                let mut r = Reader::new(&rec.data);
                let (Ok(t), Ok(epoch), Ok(n)) = (r.array::<32>(), r.u8(), r.u8()) else {
                    return;
                };
                let target = PublicId(t);
                if target == me {
                    self.groups.remove(id);
                    self.events.push(GroupEvent::Removed {
                        group: *id,
                        by: rec.sender,
                    });
                    return;
                }
                let h = g.have_of(&target);
                g.members.retain(|m| m.key != target);
                g.removed.insert(target, h);
                g.stands.remove(&target);
                let mt = tag(&me);
                for _ in 0..n {
                    let (Ok(tg), Ok(sealed)) = (r.array::<4>(), r.array::<48>()) else {
                        break;
                    };
                    if tg == mt {
                        if let Ok(k) = open_key(&self.me, &rec.sender, id, epoch, &sealed) {
                            g.install(epoch, k, now);
                        }
                    }
                }
                self.events.push(GroupEvent::Changed { group: *id });
            }
            _ => {}
        }
    }

    fn on_stand(&mut self, id: &GroupId, rec: &Record, now: u64) {
        let mut r = Reader::new(&rec.data);
        let Ok(n) = r.u8() else { return };
        let mut st = Stand {
            time_s: rec.time_s,
            ..Default::default()
        };
        for _ in 0..n {
            let (Ok(t), Ok(h), Ok(rd)) = (r.array::<4>(), r.u32(), r.u32()) else {
                return;
            };
            st.have.insert(t, h);
            st.read.insert(t, rd);
        }
        let spread = self.jitter(1_000, 5_000);
        let me = self.public;
        let g = self.groups.get_mut(id).expect("da");
        if g.member(&rec.sender).is_none() {
            return;
        }
        if g.stands
            .get(&rec.sender)
            .is_some_and(|old| old.time_s > st.time_s)
        {
            return;
        }
        // so viele Nachrichten von mir kennt er. Mehr, als ich weiss (Umzug mit
        // einer aelteren Sicherung): dort weitermachen, sonst gingen neue verloren
        let mine = st.have.get(&tag(&me)).copied().unwrap_or(0);
        if mine >= g.next_seq {
            let first = g.next_seq;
            g.next_seq = mine.saturating_add(1);
            g.have.insert(me, mine);
            for i in 0..g.hold.as_ref().map_or(0, |h| h.len()) as u32 {
                self.events.push(GroupEvent::Renumbered {
                    group: *id,
                    old: first + i,
                    new: g.next_seq + i,
                });
            }
        }
        let held = g.hold.take().unwrap_or_default();
        // was dem anderen fehlt und ich habe: nach kurzer, zufaelliger Pause nachreichen
        let mut planned = 0;
        let mut behind = false;
        let senders: Vec<(PublicId, u32)> = g.have.iter().map(|(k, n)| (*k, *n)).collect();
        for (s, mine) in senders {
            if s == rec.sender {
                // er weiss weniger ueber sich als ich: umgezogen, mein Stand hilft ihm
                behind |= mine > 0 && !st.have.contains_key(&tag(&s));
                continue;
            }
            let theirs = st.have.get(&tag(&s)).copied().unwrap_or(0);
            if theirs > mine {
                behind = true;
            }
            for seq in theirs.saturating_add(1)..=mine {
                if planned >= RESEND_MAX {
                    break;
                }
                if g.history.contains_key(&(s, seq)) {
                    g.resend.entry((s, seq)).or_insert(now + spread);
                    planned += 1;
                }
            }
        }
        // er kennt Absender, die ich nicht kenne (oder hat mehr): meinen Stand senden
        let known: BTreeSet<[u8; 4]> = g.have.keys().map(tag).collect();
        if st.have.keys().any(|t| !known.contains(t) && *t != tag(&me)) {
            behind = true;
        }
        if behind && g.stand_due == 0 {
            g.stand_due = now + STAND_DEBOUNCE_MS;
        }
        let changed = g.stands.get(&rec.sender) != Some(&st);
        g.stands.insert(rec.sender, st);
        if changed {
            self.events.push(GroupEvent::Changed { group: *id });
        }
        for h in held {
            let _ = self.post(id, h.kind, &h.data, h.prio, now);
        }
    }

    // -------------------------------------------------------------- abbild

    /// Abbild fuer die Sicherungsdatei: Dort, wo es geladen wird, fragt es erst
    /// die anderen, bis zu welcher Nummer sie meine Nachrichten kennen.
    pub fn encode_moved(&self) -> Vec<u8> {
        self.write(true)
    }

    pub fn encode(&self) -> Vec<u8> {
        self.write(false)
    }

    fn write(&self, moved: bool) -> Vec<u8> {
        let mut v = vec![STATE_VERSION];
        put_varint(&mut v, self.groups.len() as u32);
        for g in self.groups.values() {
            v.extend_from_slice(&g.id);
            put_short_str(&mut v, &g.name);
            v.extend_from_slice(&g.founder.0);
            v.push(g.members.len() as u8);
            for m in &g.members {
                put_member(&mut v, m);
            }
            v.push(g.keys.len() as u8);
            for k in &g.keys {
                v.push(k.epoch);
                v.extend_from_slice(&k.key);
                v.extend_from_slice(&k.retired.to_be_bytes());
            }
            v.extend_from_slice(&g.next_seq.to_be_bytes());
            put_counts(&mut v, &g.have);
            put_varint(&mut v, g.gaps.len() as u32);
            for (k, s) in &g.gaps {
                v.extend_from_slice(&k.0);
                put_varint(&mut v, s.len() as u32);
                for n in s {
                    v.extend_from_slice(&n.to_be_bytes());
                }
            }
            put_counts(&mut v, &g.read);
            put_varint(&mut v, g.stands.len() as u32);
            for (k, s) in &g.stands {
                v.extend_from_slice(&k.0);
                v.extend_from_slice(&s.time_s.to_be_bytes());
                put_varint(&mut v, s.have.len() as u32);
                for (t, n) in &s.have {
                    v.extend_from_slice(t);
                    v.extend_from_slice(&n.to_be_bytes());
                    v.extend_from_slice(&s.read.get(t).copied().unwrap_or(0).to_be_bytes());
                }
            }
            put_varint(&mut v, g.history.len() as u32);
            for ((k, n), h) in &g.history {
                v.extend_from_slice(&k.0);
                v.extend_from_slice(&n.to_be_bytes());
                v.extend_from_slice(&h.at.to_be_bytes());
                put_varint(&mut v, h.record.len() as u32);
                v.extend_from_slice(&h.record);
            }
            put_counts(&mut v, &g.removed);
            v.extend_from_slice(&g.stand_sent.to_be_bytes());
            let ask = moved && g.others(&self.public) > 0;
            let none = vec![];
            match g.hold.as_ref().or(ask.then_some(&none)) {
                Some(h) => {
                    v.push(1);
                    put_varint(&mut v, h.len() as u32);
                    for e in h {
                        v.push(e.kind);
                        v.push(e.prio.0);
                        put_varint(&mut v, e.data.len() as u32);
                        v.extend_from_slice(&e.data);
                    }
                }
                None => v.push(0),
            }
        }
        v
    }

    /// Abbild laden; ersetzt die Gruppen. Fehler: unveraendert.
    pub fn decode(&mut self, b: &[u8], now: u64) -> Result<()> {
        if b.is_empty() {
            return Ok(());
        }
        let mut r = Reader::new(b);
        let ver = r.u8()?;
        if ver == 0 || ver > STATE_VERSION {
            return Err(Error::Unknown(ver));
        }
        let n = r.varint()?;
        let mut groups = BTreeMap::new();
        for _ in 0..n {
            let id: GroupId = r.array()?;
            let name = r.short_str()?;
            let founder = PublicId(r.array()?);
            let nm = r.u8()?;
            let members = (0..nm)
                .map(|_| get_member(&mut r))
                .collect::<Result<Vec<_>>>()?;
            let nk = r.u8()?;
            let keys = (0..nk)
                .map(|_| {
                    Ok(GroupKey {
                        epoch: r.u8()?,
                        key: r.array()?,
                        retired: u64::from_be_bytes(r.array()?),
                    })
                })
                .collect::<Result<Vec<_>>>()?;
            if keys.is_empty() {
                return Err(Error::Invalid("schluessel"));
            }
            let next_seq = r.u32()?;
            let have = get_counts(&mut r)?;
            let mut gaps = BTreeMap::new();
            for _ in 0..r.varint()? {
                let k = PublicId(r.array()?);
                let c = r.varint()?;
                let s = (0..c).map(|_| r.u32()).collect::<Result<BTreeSet<_>>>()?;
                gaps.insert(k, s);
            }
            let read = get_counts(&mut r)?;
            let mut stands = BTreeMap::new();
            for _ in 0..r.varint()? {
                let k = PublicId(r.array()?);
                let mut s = Stand {
                    time_s: r.u32()?,
                    ..Default::default()
                };
                for _ in 0..r.varint()? {
                    let t = r.array::<4>()?;
                    s.have.insert(t, r.u32()?);
                    s.read.insert(t, r.u32()?);
                }
                stands.insert(k, s);
            }
            let mut history = BTreeMap::new();
            for _ in 0..r.varint()? {
                let k = PublicId(r.array()?);
                let seq = r.u32()?;
                let at = u64::from_be_bytes(r.array()?);
                let len = r.varint()? as usize;
                let record = r.bytes(len)?.to_vec();
                history.insert((k, seq), Hist { at, record });
            }
            let removed = get_counts(&mut r)?;
            let stand_sent = u64::from_be_bytes(r.array()?);
            let hold = if ver >= 2 && r.u8()? == 1 {
                let n = r.varint()?;
                let one = |r: &mut Reader| {
                    let (kind, prio) = (r.u8()?, Prio(r.u8()?));
                    let len = r.varint()? as usize;
                    let data = r.bytes(len)?.to_vec();
                    Ok(Held { kind, prio, data })
                };
                Some((0..n).map(|_| one(&mut r)).collect::<Result<Vec<_>>>()?)
            } else {
                None
            };
            let mut g = Group {
                id,
                name,
                founder,
                members,
                keys,
                next_seq,
                have,
                gaps,
                read,
                stands,
                history,
                removed,
                stand_due: 0,
                stand_sent,
                nudged: 0,
                resend: BTreeMap::new(),
                hold,
            };
            g.trim_history(now);
            groups.insert(id, g);
        }
        r.finish()?;
        self.groups = groups;
        Ok(())
    }
}

fn put_counts(v: &mut Vec<u8>, m: &BTreeMap<PublicId, u32>) {
    put_varint(v, m.len() as u32);
    for (k, n) in m {
        v.extend_from_slice(&k.0);
        v.extend_from_slice(&n.to_be_bytes());
    }
}

fn get_counts(r: &mut Reader) -> Result<BTreeMap<PublicId, u32>> {
    let n = r.varint()?;
    (0..n)
        .map(|_| Ok((PublicId(r.array()?), r.u32()?)))
        .collect()
}

fn sig_input(
    id: &GroupId,
    sender: &PublicId,
    seq: u32,
    time_s: u32,
    k: u8,
    data: &[u8],
) -> Vec<u8> {
    let mut m = b"og/g1/sig".to_vec();
    m.extend_from_slice(id);
    m.extend_from_slice(&sender.0);
    m.extend_from_slice(&seq.to_be_bytes());
    m.extend_from_slice(&time_s.to_be_bytes());
    m.push(k);
    m.extend_from_slice(data);
    m
}

fn seal_record(
    me: &Identity,
    g: &Group,
    nonce: &[u8; 12],
    seq: u32,
    time_s: u32,
    k: u8,
    data: &[u8],
) -> Result<Vec<u8>> {
    let sender = me.public();
    let mut plain = Vec::with_capacity(PLAIN_HEAD + data.len() + SIG_LEN);
    plain.extend_from_slice(&sender.0);
    plain.extend_from_slice(&seq.to_be_bytes());
    plain.extend_from_slice(&time_s.to_be_bytes());
    plain.push(k);
    plain.extend_from_slice(data);
    plain.extend_from_slice(&me.sign(&sig_input(&g.id, &sender, seq, time_s, k, data)));
    let cur = g.current();
    let ct = cipher(&cur.key)
        .encrypt(
            Nonce::from_slice(nonce),
            Payload {
                msg: &plain,
                aad: &g.id,
            },
        )
        .map_err(|_| Error::Crypto)?;
    let mut out = Vec::with_capacity(13 + ct.len());
    out.push(cur.epoch);
    out.extend_from_slice(nonce);
    out.extend_from_slice(&ct);
    Ok(out)
}

fn open_record(g: &Group, body: &[u8]) -> Option<Record> {
    if body.len() < 13 + crypto::TAG_LEN + PLAIN_HEAD + SIG_LEN {
        return None;
    }
    let epoch = body[0];
    let nonce = Nonce::from_slice(&body[1..13]);
    let plain = g.keys.iter().filter(|k| k.epoch == epoch).find_map(|k| {
        cipher(&k.key)
            .decrypt(
                nonce,
                Payload {
                    msg: &body[13..],
                    aad: &g.id,
                },
            )
            .ok()
    })?;
    if plain.len() < PLAIN_HEAD + SIG_LEN {
        return None;
    }
    let sender = PublicId(plain[..32].try_into().ok()?);
    let seq = u32::from_be_bytes(plain[32..36].try_into().ok()?);
    let time_s = u32::from_be_bytes(plain[36..40].try_into().ok()?);
    let k = plain[40];
    let (data, sig) = plain[PLAIN_HEAD..].split_at(plain.len() - PLAIN_HEAD - SIG_LEN);
    let sig: [u8; 64] = sig.try_into().ok()?;
    sender
        .verify(&sig_input(&g.id, &sender, seq, time_s, k, data), &sig)
        .ok()?;
    Some(Record {
        sender,
        seq,
        time_s,
        kind: k,
        data: data.to_vec(),
    })
}

/// Neuen Gruppenschluessel fuer ein Mitglied verschluesseln (48 B).
fn rekey_key(me: &Identity, peer: &PublicId, id: &GroupId, epoch: u8) -> Result<[u8; 32]> {
    let s = crypto::shared_secret(me, peer)?;
    Ok(blake(&[b"og/g1/rekey", &s, id, &[epoch]]))
}

fn seal_key(
    me: &Identity,
    peer: &PublicId,
    id: &GroupId,
    epoch: u8,
    key: &[u8; 32],
) -> Result<[u8; 48]> {
    let k = rekey_key(me, peer, id, epoch)?;
    // Schluessel je (Paar, Gruppe, Epoche) nur einmal benutzt: fester Nonce genuegt
    let ct = cipher(&k)
        .encrypt(Nonce::from_slice(&[0u8; 12]), key.as_slice())
        .map_err(|_| Error::Crypto)?;
    ct.try_into().map_err(|_| Error::Crypto)
}

fn open_key(
    me: &Identity,
    admin: &PublicId,
    id: &GroupId,
    epoch: u8,
    sealed: &[u8; 48],
) -> Result<[u8; 32]> {
    let k = rekey_key(me, admin, id, epoch)?;
    let p = cipher(&k)
        .decrypt(Nonce::from_slice(&[0u8; 12]), sealed.as_slice())
        .map_err(|_| Error::Crypto)?;
    p.try_into().map_err(|_| Error::Crypto)
}

#[cfg(test)]
mod tests {
    use super::*;

    struct Rng(u64);
    impl RngCore for Rng {
        fn next_u32(&mut self) -> u32 {
            self.next_u64() as u32
        }
        fn next_u64(&mut self) -> u64 {
            self.0 = self
                .0
                .wrapping_mul(6364136223846793005)
                .wrapping_add(1442695040888963407);
            self.0 >> 11
        }
        fn fill_bytes(&mut self, d: &mut [u8]) {
            for b in d {
                *b = self.next_u64() as u8;
            }
        }
        fn try_fill_bytes(&mut self, d: &mut [u8]) -> core::result::Result<(), rand_core::Error> {
            self.fill_bytes(d);
            Ok(())
        }
    }

    const T0: u64 = 1_796_000_000_000;

    fn book(i: u8) -> GroupBook {
        GroupBook::new(
            Identity::from_secret([i + 1; 32]),
            Box::new(Rng(i as u64 * 977 + 1)),
        )
    }

    /// Ein Netz, in dem alle (online) alles sofort bekommen.
    struct Net {
        b: Vec<GroupBook>,
        online: Vec<bool>,
        now: u64,
        ev: Vec<Vec<GroupEvent>>,
        sent: usize,
    }

    impl Net {
        fn new(n: u8) -> Self {
            Self {
                b: (0..n).map(book).collect(),
                online: vec![true; n as usize],
                now: T0,
                ev: vec![vec![]; n as usize],
                sent: 0,
            }
        }
        fn flush(&mut self) {
            loop {
                let mut any = false;
                for i in 0..self.b.len() {
                    self.ev[i].extend(self.b[i].take_events());
                    let out = self.b[i].take_out();
                    if !self.online[i] {
                        continue;
                    }
                    for o in out {
                        any = true;
                        self.sent += 1;
                        for j in 0..self.b.len() {
                            if j != i
                                && self.online[j]
                                && self.b[j].channels(self.now).contains(&o.ch)
                            {
                                self.b[j].on_channel(o.ch, &o.body, 1, self.now);
                            }
                        }
                    }
                }
                if !any {
                    break;
                }
            }
            for i in 0..self.b.len() {
                self.ev[i].extend(self.b[i].take_events());
            }
        }
        fn run(&mut self, ms: u64) {
            let end = self.now + ms;
            while self.now < end {
                self.now += 500;
                for i in 0..self.b.len() {
                    if self.online[i] {
                        self.b[i].tick(self.now);
                    }
                }
                self.flush();
            }
        }
        fn msgs(&self, i: usize) -> Vec<(PublicId, u32, Vec<u8>)> {
            self.ev[i]
                .iter()
                .filter_map(|e| match e {
                    GroupEvent::Message {
                        from, seq, data, ..
                    } => Some((*from, *seq, data.clone())),
                    _ => None,
                })
                .collect()
        }
        fn pk(&self, i: usize) -> PublicId {
            self.b[i].public
        }
        /// i lädt j ein, j tritt bei.
        fn add(&mut self, id: &GroupId, i: usize, j: usize, name: &str) {
            let inv = self.b[i].invite(id).unwrap();
            let inv = Invite::decode(&inv.encode()).unwrap();
            let now = self.now;
            self.b[j].join(&inv, name, [1, 2], now).unwrap();
            self.flush();
        }
    }

    fn group3() -> (Net, GroupId) {
        let mut n = Net::new(3);
        let id = n.b[0].create("familie", "anna", [0, 1], n.now);
        n.add(&id, 0, 1, "ben");
        n.add(&id, 1, 2, "cara"); // jedes Mitglied darf einladen
        (n, id)
    }

    #[test]
    fn moving_to_a_new_phone_with_an_old_backup_loses_nothing() {
        let (mut n, id) = group3();
        let say = |n: &mut Net, i: usize, t: &[u8]| {
            let now = n.now;
            let s = n.b[i].send(&id, t, Prio::MESSAGE, now).unwrap();
            n.flush();
            s
        };
        say(&mut n, 1, b"eins");
        n.run(20_000);
        // ben sichert, schreibt auf dem alten Handy weiter, dann geht es verloren
        let file = n.b[1].encode_moved();
        say(&mut n, 1, b"zwei");
        let last = say(&mut n, 1, b"drei");
        n.run(20_000);
        n.online[1] = false;
        n.b[1] = book(1);
        n.b[1].decode(&file, n.now).unwrap();
        // auf dem neuen schreibt er, bevor er jemanden trifft
        let a = say(&mut n, 1, b"vier");
        let b = say(&mut n, 1, b"fuenf");
        assert_eq!((a, b), (last - 1, last), "vorlaeufig: schon vergeben");
        // auch ein Neustart dazwischen vergisst nichts
        let again = n.b[1].encode();
        n.b[1] = book(1);
        n.b[1].decode(&again, n.now).unwrap();
        n.online[1] = true;
        n.ev[1].clear();
        let now = n.now;
        n.b[1].nudge(now);
        n.run(60_000);
        let got = |n: &Net, i: usize| -> Vec<Vec<u8>> {
            n.msgs(i).into_iter().map(|(_, _, d)| d).collect()
        };
        let want: [&[u8]; 5] = [b"eins", b"zwei", b"drei", b"vier", b"fuenf"];
        assert_eq!(got(&n, 0), want);
        assert_eq!(got(&n, 2), want);
        let new: Vec<(u32, u32)> = n.ev[1]
            .iter()
            .filter_map(|e| match e {
                GroupEvent::Renumbered { old, new, .. } => Some((*old, *new)),
                _ => None,
            })
            .collect();
        assert_eq!(new, [(a, last + 1), (b, last + 2)]);
        n.run(20_000);
        let r = n.b[1].receipts(&id, last + 2);
        assert!(r.iter().all(|r| r.delivered), "{r:?}");
        // danach laeuft alles normal
        assert_eq!(say(&mut n, 1, b"sechs"), last + 3);
        say(&mut n, 0, b"hallo ben");
        assert_eq!(got(&n, 1), [b"hallo ben"]);
        assert_eq!(got(&n, 2).len(), 7);
    }

    #[test]
    fn moving_with_a_fresh_backup_and_leaving_right_away() {
        let (mut n, id) = group3();
        n.run(20_000);
        let file = n.b[1].encode_moved();
        n.b[1] = book(1);
        n.b[1].decode(&file, n.now).unwrap();
        let now = n.now;
        n.b[1].send(&id, b"neu", Prio::MESSAGE, now).unwrap();
        n.b[1].nudge(now);
        n.run(60_000);
        assert!(!n.ev[1]
            .iter()
            .any(|e| matches!(e, GroupEvent::Renumbered { .. })));
        assert_eq!(n.msgs(0).last().unwrap().2, b"neu");
        // cara zieht um und tritt sofort aus
        let file = n.b[2].encode_moved();
        n.b[2] = book(2);
        n.b[2].decode(&file, n.now).unwrap();
        let now = n.now;
        n.b[2].leave(&id, now).unwrap();
        n.flush();
        assert_eq!(n.b[0].get(&id).unwrap().members.len(), 2);
    }

    #[test]
    fn state_from_the_previous_version_still_loads() {
        let (n, _) = group3();
        // Version 1 endet je Gruppe vor dem letzten Byte (0 = nichts wartet)
        let mut old = n.b[0].encode();
        old[0] = 1;
        assert_eq!(old.pop(), Some(0));
        let mut b = book(0);
        b.decode(&old, n.now).unwrap();
        assert_eq!(b.encode(), n.b[0].encode());
    }

    #[test]
    fn create_invite_join_and_chat() {
        let (mut n, id) = group3();
        for i in 0..3 {
            let g = n.b[i].get(&id).unwrap();
            assert_eq!(g.members.len(), 3, "handy {i}");
            assert_eq!(g.name, "familie");
            assert!(g.is_admin(&n.pk(0)));
            assert!(!g.is_admin(&n.pk(1)));
        }
        assert_eq!(
            n.b[0].get(&id).unwrap().member(&n.pk(2)).unwrap().name,
            "cara"
        );
        let now = n.now;
        let seq = n.b[1]
            .send(&id, b"treffen am nordtor", Prio::MESSAGE, now)
            .unwrap();
        n.flush();
        for i in [0, 2] {
            assert_eq!(
                n.msgs(i),
                vec![(n.pk(1), seq, b"treffen am nordtor".to_vec())]
            );
        }
        assert!(n.msgs(1).is_empty());
        // ein Fremder mit derselben Kanal-Adresse kann nichts lesen
        let mut stranger = book(9);
        let inv = n.b[0].invite(&id).unwrap();
        let mut fake = inv.clone();
        fake.key = [7; 32];
        stranger.join(&fake, "x", [0, 0], now).unwrap();
        stranger.take_events();
        let now = n.now;
        n.b[0].send(&id, b"geheim", Prio::MESSAGE, now).unwrap();
        for o in n.b[0].take_out() {
            stranger.on_channel(o.ch, &o.body, 1, now);
        }
        assert!(stranger.take_events().is_empty());
    }

    #[test]
    fn forged_sender_is_rejected() {
        let (mut n, id) = group3();
        let now = n.now;
        n.b[1].send(&id, b"echt", Prio::MESSAGE, now).unwrap();
        let o = n.b[1].take_out().pop().unwrap();
        // Klartext austauschen ist ohne Schluessel unmoeglich; mit Schluessel
        // (ein Mitglied) faelscht es die Signatur nicht: ein Bit kippen
        let g = n.b[2].get(&id).unwrap().clone();
        let mut rec = open_record(&g, &o.body).unwrap();
        rec.data = b"gefaelscht".to_vec();
        let mut plain = rec.sender.0.to_vec();
        plain.extend_from_slice(&rec.seq.to_be_bytes());
        plain.extend_from_slice(&rec.time_s.to_be_bytes());
        plain.push(rec.kind);
        plain.extend_from_slice(&rec.data);
        plain.extend_from_slice(&[0u8; 64]);
        let key = g.current().key;
        let ct = cipher(&key)
            .encrypt(
                Nonce::from_slice(&[3; 12]),
                Payload {
                    msg: &plain,
                    aad: &id,
                },
            )
            .unwrap();
        let mut body = vec![g.epoch()];
        body.extend_from_slice(&[3; 12]);
        body.extend_from_slice(&ct);
        n.b[0].on_channel(o.ch, &body, 1, now);
        n.flush();
        assert!(n.msgs(0).is_empty());
    }

    #[test]
    fn receipts_count_delivered_and_read() {
        let (mut n, id) = group3();
        let now = n.now;
        let seq = n.b[0]
            .send(&id, b"wer kommt mit?", Prio::MESSAGE, now)
            .unwrap();
        n.run(20_000);
        let r = n.b[0].receipts(&id, seq);
        assert_eq!(r.len(), 2);
        assert!(r.iter().all(|x| x.delivered && !x.read), "{r:?}");
        let now = n.now;
        let me = n.pk(0);
        n.b[2].mark_read(&id, &me, seq, now);
        n.run(20_000);
        let r = n.b[0].receipts(&id, seq);
        assert_eq!(r.iter().filter(|x| x.read).count(), 1);
        assert!(r.iter().find(|x| x.member == n.pk(2)).unwrap().read);
    }

    #[test]
    fn missed_messages_are_resent_by_any_member() {
        let (mut n, id) = group3();
        n.run(15_000);
        // cara ist eine Woche weg (fast), anna schreibt viel, ben auch
        n.online[2] = false;
        for k in 0..5 {
            let now = n.now;
            n.b[0]
                .send(&id, format!("anna {k}").as_bytes(), Prio::MESSAGE, now)
                .unwrap();
            n.b[1]
                .send(&id, format!("ben {k}").as_bytes(), Prio::MESSAGE, now)
                .unwrap();
            n.run(3_600_000);
        }
        n.now += 5 * DAY_MS;
        // anna ist jetzt weg, nur ben ist da: er reicht auch annas Nachrichten nach
        n.online[0] = false;
        n.online[2] = true;
        let now = n.now;
        n.b[2].nudge(now);
        n.run(30_000);
        let got = n.msgs(2);
        let annas = got.iter().filter(|(f, _, _)| *f == n.pk(0)).count();
        let bens = got.iter().filter(|(f, _, _)| *f == n.pk(1)).count();
        assert_eq!((annas, bens), (5, 5), "{got:?}");
        // keine doppelt
        let mut seen = BTreeSet::new();
        assert!(got.iter().all(|(f, s, _)| seen.insert((*f, *s))));
    }

    #[test]
    fn older_than_seven_days_is_gone() {
        let (mut n, id) = group3();
        n.run(15_000);
        n.online[2] = false;
        let now = n.now;
        n.b[0].send(&id, b"alt", Prio::MESSAGE, now).unwrap();
        n.run(1_000);
        n.now += 8 * DAY_MS;
        let now = n.now;
        n.b[0].send(&id, b"neu", Prio::MESSAGE, now).unwrap();
        n.flush();
        n.online[2] = true;
        let now = n.now;
        n.b[2].nudge(now);
        n.run(30_000);
        let got: Vec<Vec<u8>> = n.msgs(2).into_iter().map(|(_, _, d)| d).collect();
        assert_eq!(got, vec![b"neu".to_vec()]);
    }

    #[test]
    fn only_admins_remove_and_removed_cannot_read() {
        let (mut n, id) = group3();
        let now = n.now;
        // ben ist kein Admin
        let cara = n.pk(2);
        assert!(n.b[1].remove(&id, &cara, now).is_err());
        // anna macht ben zum Admin, ben entfernt cara
        let ben = n.pk(1);
        n.b[0].make_admin(&id, &ben, now).unwrap();
        n.flush();
        assert!(n.b[1].get(&id).unwrap().is_admin(&ben));
        let now = n.now;
        n.b[1].remove(&id, &cara, now).unwrap();
        n.flush();
        assert!(n.b[2].get(&id).is_none(), "cara ist raus");
        assert!(n.ev[2]
            .iter()
            .any(|e| matches!(e, GroupEvent::Removed { by, .. } if *by == ben)));
        for i in [0, 1] {
            let g = n.b[i].get(&id).unwrap();
            assert_eq!(g.members.len(), 2);
            assert_eq!(g.epoch(), 1);
        }
        // cara hoert mit dem alten Schluessel weiter mit: liest nichts Neues
        let mut old = book(2);
        let inv = n.b[0].invite(&id).unwrap();
        let mut stale = inv.clone();
        stale.epoch = 0;
        stale.key = n.b[0]
            .get(&id)
            .unwrap()
            .keys
            .iter()
            .find(|k| k.epoch == 0)
            .unwrap()
            .key;
        stale.members.push(Member {
            key: cara,
            name: "cara".into(),
            logo: [0, 0],
            admin: false,
        });
        old.join(&stale, "cara", [0, 0], now).unwrap();
        old.take_events();
        let now = n.now;
        n.b[0].send(&id, b"ohne cara", Prio::MESSAGE, now).unwrap();
        let outs = n.b[0].take_out();
        for o in &outs {
            old.on_channel(o.ch, &o.body, 1, now);
            n.b[1].on_channel(o.ch, &o.body, 1, now);
        }
        assert!(!old
            .take_events()
            .iter()
            .any(|e| matches!(e, GroupEvent::Message { .. })));
        n.flush();
        assert!(n.msgs(1).iter().any(|(_, _, d)| d == b"ohne cara"));
    }

    #[test]
    fn leave_and_last_admin_hands_over() {
        let (mut n, id) = group3();
        let now = n.now;
        n.b[0].leave(&id, now).unwrap();
        n.flush();
        assert!(n.b[0].get(&id).is_none());
        for i in [1, 2] {
            let g = n.b[i].get(&id).unwrap();
            assert_eq!(g.members.len(), 2);
            assert!(
                g.members.iter().filter(|m| m.admin).count() == 1,
                "neuer admin"
            );
        }
        assert!(n.b[1].get(&id).unwrap().is_admin(&n.pk(1)));
    }

    #[test]
    fn at_most_sixteen_members() {
        let mut n = Net::new(17);
        let id = n.b[0].create("gross", "a", [0, 0], n.now);
        for j in 1..16 {
            n.add(&id, 0, j, &format!("m{j}"));
        }
        assert_eq!(n.b[0].get(&id).unwrap().members.len(), 16);
        assert!(n.b[0].invite(&id).is_err(), "voll");
    }

    #[test]
    fn state_roundtrip() {
        let (mut n, id) = group3();
        let now = n.now;
        n.b[0].send(&id, b"bleibt", Prio::MESSAGE, now).unwrap();
        n.run(20_000);
        let blob = n.b[1].encode();
        let mut again = book(1);
        again.decode(&blob, n.now).unwrap();
        let (a, b) = (n.b[1].get(&id).unwrap(), again.get(&id).unwrap());
        assert_eq!(a.members, b.members);
        assert_eq!(a.history, b.history);
        assert_eq!(a.have, b.have);
        assert_eq!(a.stands, b.stands);
        assert_eq!(a.next_seq, b.next_seq);
        assert!(again.decode(&[9, 9], n.now).is_err());
        assert!(again.get(&id).is_some(), "bei fehler unveraendert");
    }

    #[test]
    fn channel_changes_daily_and_is_listened_around_today() {
        let id = [5u8; 16];
        assert_ne!(channel(&id, 100), channel(&id, 101));
        let mut b = book(0);
        let g = b.create("x", "a", [0, 0], T0);
        let chs = b.channels(T0);
        assert_eq!(chs.len(), 3);
        assert!(chs.contains(&channel(&g, day_of(T0))));
        let _ = id;
    }
}
