//! Echter Knoten fuer echte Verbindungen (BLE). Die App liefert Bytes von der
//! nativen BLE-Schicht hierher und schreibt die zurueckgegebenen Stuecke raus.
//!
//! Ablauf pro Verbindung:
//!   link_up(link, stueckgroesse)  -> HELLO + Mesh-Abgleich gehen raus
//!   on_chunk(link, bytes)         -> Pakete zusammensetzen, ans Mesh geben
//!   tick(now) alle ~50 ms         -> Wiederholungen, Weiterleitung, Quittungen
//!   take_chunks() / take_events() -> rausschreiben / anzeigen

use crate::api::content::{self as ct, Payload};
use flutter_rust_bridge::frb;
use og_core::content::{Content, Position};
use og_core::crypto;
use og_core::identity::{Identity, Logo, PublicId};
use og_core::link::{self, Hello, LinkCodec, Packet};
use og_core::mesh::{Action, Config, Event, LinkId, Node, RxInfo};
use rand_core::{OsRng, RngCore};
use og_core::group::{GroupBook, GroupEvent, GroupId, Invite};
use og_core::identity::NodeId;
use og_core::wire::{Header, Kind, Prio};
use crate::nostr;
use std::collections::{BTreeMap, VecDeque};

/// Ein Stueck fuer die BLE-Schicht.
#[derive(Clone, Debug)]
pub struct Chunk {
    pub link: u32,
    pub data: Vec<u8>,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum RadioEventKind {
    /// Nachbar hat sich vorgestellt (HELLO).
    Neighbor,
    /// Verbindung weg.
    NeighborGone,
    Message,
    Delivered,
    Read,
    /// Notruf von irgendwem im Netz (signiert geprueft), `payload` mit Position.
    Sos,
    /// Neue Sicherheitsmeldung (signiert geprueft), `payload` = Safe.
    Safe,
    /// Jemand sucht nach einem Namen, `payload` = Seek.
    Seek,
    /// Ein Retter hat jemanden gefunden: `key` = gefunden, `text` = Finder (Hex).
    Found,
    /// Lagekarte geaendert (neuer Punkt oder Stimme): [Radio::marks] neu lesen.
    Map,
    /// Hilfe zu einem Notruf ("gehoert" oder "ich komme"): [Radio::sos_list] neu lesen.
    /// Bei "ich komme": `key` = Notruf-Absender, `name` = Helfer.
    SosHelp,
    /// Ein Unbekannter hat auf meinen Notruf geantwortet: `key`, jetzt vorlaeufiger
    /// Kontakt. Die Nachricht folgt als `Message`.
    SosContact,
    /// Empfangsrate einer Verbindung nach einer groesseren Uebertragung:
    /// `link`, `msg_id` = Bytes pro Sekunde.
    LinkRate,
    /// Stand eines LoRa-Moduls (alle 30 s): `link`, `msg_id` = Sendezeit dieser
    /// Stunde in % | wartend << 8 | aufgehoben << 16.
    LoraStatus,
    /// Eigene Nachricht `msg_id` erstmals an Verbindung `link` uebergeben.
    Handed,
    /// Gruppen-Nachricht: `group`, `key` = Absender, `msg_id` = seine laufende
    /// Nummer, `time_s` = Absendezeit, `payload`, `hops`.
    GroupMessage,
    /// Gruppe geaendert (Mitglieder, Admins, Zustellstatus): [Radio::groups] neu lesen.
    GroupChanged,
    /// Ich wurde aus `group` entfernt, `key` = von wem.
    GroupRemoved,
}

/// Mitglied einer Gruppe fuer die App.
#[derive(Clone, Debug)]
pub struct GroupMember {
    pub key: String,
    pub name: String,
    pub handle: String,
    pub logo_style: u8,
    pub logo_variant: u16,
    pub admin: bool,
}

/// Gruppe fuer die App.
#[derive(Clone, Debug)]
pub struct GroupInfo {
    /// Gruppen-ID (32 Hex-Zeichen)
    pub id: String,
    pub name: String,
    pub founder: String,
    pub members: Vec<GroupMember>,
    /// ich bin Admin
    pub admin: bool,
}

/// Zustellstatus einer eigenen Gruppen-Nachricht bei einem Mitglied.
#[derive(Clone, Debug)]
pub struct GroupReceipt {
    pub key: String,
    pub delivered: bool,
    pub read: bool,
}

/// "Ich komme" fuer die App.
#[derive(Clone, Debug)]
pub struct ComingInfo {
    /// Helfer (Hex)
    pub helper: String,
    pub name: String,
    /// Minuten bis zur Ankunft, 0 = ohne Angabe
    pub eta_min: u8,
    pub time_s: u32,
    /// Standort des Helfers, falls mitgeschickt
    pub lat: Option<f64>,
    pub lon: Option<f64>,
}

/// Notruf mit Rueckkanal fuer die App (eigener oder fremder).
#[derive(Clone, Debug)]
pub struct SosEntry {
    /// Absender (Hex)
    pub key: String,
    pub msg_id: u32,
    pub mine: bool,
    pub lat: f64,
    pub lon: f64,
    pub acc_m: f64,
    pub code: u8,
    pub battery: Option<u8>,
    /// neueste Fassung / erste der Reihe (Sekunden seit 1970)
    pub time_s: u32,
    pub first_s: u32,
    pub count: u32,
    pub hops: u8,
    /// eigener Notruf: so viele Handys haben ihn angezeigt
    pub heard: u32,
    /// Entwarnung (Sekunden seit 1970), falls gesendet
    pub ended_s: Option<u32>,
    pub coming: Vec<ComingInfo>,
}

/// Kurzname (`name#abcd`) zu einem Schluessel (Hex).
#[frb(sync)]
pub fn key_handle(key: String, name: String) -> String {
    unhex32(&key).map_or_else(|| format!("{name}#????"), |k| PublicId(k).handle(&name))
}

/// Fingerprint zu einem Schluessel (Hex).
#[frb(sync)]
pub fn key_fingerprint(key: String) -> String {
    unhex32(&key).map(|k| PublicId(k).fingerprint()).unwrap_or_default()
}

/// Punkt der Lagekarte fuer die App.
#[derive(Clone, Debug)]
pub struct MapMark {
    pub id: u32,
    pub kind: u8,
    pub lat: f64,
    pub lon: f64,
    pub time_s: u32,
    pub yes: u32,
    pub no: u32,
    /// meine Stimme: -1 keine, 0 stimmt nicht mehr, 1 stimmt
    pub mine: i8,
    pub last_yes_s: u32,
}

/// Gefunden-Meldung fuer die App (Schluessel als Hex).
#[derive(Clone, Debug)]
pub struct FoundInfo {
    pub found: String,
    pub finder: String,
    pub time_s: u32,
}

/// Werbe-Name, mit dem das Handy mit diesem Schluessel im Verschuettet-Modus
/// wirbt (`OG` + Node-ID). Damit ordnet der Suchmodus Notrufe und Signale zu.
#[frb(sync)]
pub fn buried_adv_name(key: String) -> Option<String> {
    unhex32(&key).map(|k| link::adv_name_buried(PublicId(k).node_id().0))
}

/// Ereignis fuer die App. Nicht jedes Feld ist bei jeder Art gesetzt.
#[derive(Clone, Debug)]
pub struct RadioEvent {
    pub kind: RadioEventKind,
    pub link: u32,
    /// oeffentlicher Schluessel als Hex (64 Zeichen)
    pub key: String,
    pub name: String,
    pub handle: String,
    pub fingerprint: String,
    pub logo_style: u8,
    pub logo_variant: u16,
    pub msg_id: u32,
    /// Bei `Message`: Kurzfassung (Text bzw. `[foto 64x24]` ...).
    pub text: String,
    pub hops: u8,
    /// Bei `Message` und `Sos`: der volle Inhalt.
    pub payload: Option<Payload>,
    /// Bei Gruppen-Ereignissen: Gruppen-ID (Hex).
    pub group: String,
    /// Bei `GroupMessage`: Absendezeit (s).
    pub time_s: u64,
}

impl RadioEvent {
    fn new(kind: RadioEventKind) -> Self {
        Self {
            kind,
            link: 0,
            key: String::new(),
            name: String::new(),
            handle: String::new(),
            fingerprint: String::new(),
            logo_style: 0,
            logo_variant: 0,
            msg_id: 0,
            text: String::new(),
            hops: 0,
            payload: None,
            group: String::new(),
            time_s: 0,
        }
    }
}

struct LinkState {
    codec: LinkCodec,
    peer: Option<Hello>,
    rssi: i16,
    /// laufender Empfangsschub: Beginn, letztes Stueck, Bytes
    rx_start: u64,
    rx_last: u64,
    rx_bytes: u64,
}

/// Ab so vielen Bytes am Stueck wird die Rate gemeldet.
const RATE_MIN_BYTES: u64 = 4096;
/// So lange Pause beendet einen Empfangsschub.
const RATE_GAP_MS: u64 = 1000;

impl LinkState {
    fn new(codec: LinkCodec) -> Self {
        Self { codec, peer: None, rssi: -70, rx_start: 0, rx_last: 0, rx_bytes: 0 }
    }
}

/// Was die Gegenseite an uns schreiben darf: nur, wenn der Transport die
/// ausgehandelte Groesse kennt (mehr als das Minimum von 20 B).
fn max_write(chunk: u32) -> u16 {
    if chunk as usize > link::MIN_CHUNK {
        chunk.min(512) as u16
    } else {
        0
    }
}

#[frb(opaque)]
pub struct Radio {
    node: Node,
    hello: Hello,
    links: BTreeMap<LinkId, LinkState>,
    /// Ausgehende Stuecke mit Prioritaet (0 = Notruf/Verwaltung ... 3 = Hintergrund)
    out: Vec<(u8, Chunk)>,
    events: Vec<RadioEvent>,
    buried: bool,
    /// Schutzmodus: 0 normal, 1 leise, 2 unsichtbar
    protect: u8,
    /// eigener Name (im HELLO fehlt er, wenn unsichtbar)
    name: String,
    /// Internet-Weg ueber Relays (Punkt 14b)
    net: Net,
    /// Gruppen (Punkt 10)
    groups: GroupBook,
    /// Zeit des letzten Aufrufs mit Zeitangabe (fuer Gruppen-Rahmen aus dem Kern)
    now: u64,
    /// Kanal-Adressen beim Kern angemeldet fuer diesen Tag
    chan_day: u16,
}

/// Verbindungen ab hier sind der Internet-Weg (keine BLE-Stuecke).
const NET_BASE: LinkId = 0xF000_0000;
/// So viele Gegenstellen im Internet merkt sich der Kern gleichzeitig.
const NET_PEERS_MAX: usize = 64;

/// Wohin ein Rahmen im Internet geht.
#[frb(ignore)]
#[derive(Clone, PartialEq, Eq)]
enum NetDest {
    /// an einen Knoten (eigene Nachricht oder Bruecke fuer andere)
    Node([u8; 3]),
    /// an alle im Gebiet (Notruf, in Sicherheit, Suche)
    Area,
    /// Antwort an die Marke, von der etwas kam
    Reply(String),
}

#[frb(ignore)]
struct Net {
    up: bool,
    /// Fotos und Sprache auch uebers Internet
    bulk: bool,
    area: Option<(i32, i32)>,
    /// virtuelle Verbindungen: Antwort-Marke der Gegenstelle, zuletzt benutzt
    peers: BTreeMap<LinkId, (String, u64)>,
    next: LinkId,
    out: Vec<(NetDest, Vec<u8>)>,
    /// schon hinausgegeben (Ziel, Art, ID): Wiederholungen liegen ohnehin auf dem Relay
    sent: VecDeque<(String, u8, [u8; 4])>,
}

impl Default for Net {
    fn default() -> Self {
        Net {
            up: false,
            bulk: true,
            area: None,
            peers: BTreeMap::new(),
            next: NET_BASE + 1,
            out: vec![],
            sent: VecDeque::new(),
        }
    }
}

pub(crate) fn map_mark(m: og_core::mesh::MarkInfo) -> MapMark {
    MapMark {
        id: u32::from_be_bytes(m.id),
        kind: m.mark.kind,
        lat: m.mark.position.lat(),
        lon: m.mark.position.lon(),
        time_s: m.mark.time_s,
        yes: m.yes,
        no: m.no,
        mine: m.mine.map_or(-1, |y| y as i8),
        last_yes_s: m.last_yes_s,
    }
}

fn hex(b: &[u8]) -> String {
    b.iter().map(|x| format!("{x:02x}")).collect()
}

fn unhex32(s: &str) -> Option<[u8; 32]> {
    if s.len() != 64 || !s.is_ascii() {
        return None;
    }
    let mut o = [0u8; 32];
    for (i, b) in o.iter_mut().enumerate() {
        *b = u8::from_str_radix(&s[i * 2..i * 2 + 2], 16).ok()?;
    }
    Some(o)
}

fn group_id(s: &str) -> anyhow::Result<GroupId> {
    if s.len() != 32 || !s.is_ascii() {
        anyhow::bail!("gruppe ungueltig");
    }
    let mut o = [0u8; 16];
    for (i, b) in o.iter_mut().enumerate() {
        *b = u8::from_str_radix(&s[i * 2..i * 2 + 2], 16)?;
    }
    Ok(o)
}

fn peer_key(s: &str) -> anyhow::Result<PublicId> {
    let k = PublicId(unhex32(s).ok_or_else(|| anyhow::anyhow!("schluessel ungueltig"))?);
    k.verifying_key().map_err(|e| anyhow::anyhow!("schluessel ungueltig: {e:?}"))?;
    Ok(k)
}

/// Neuer geheimer Schluessel (32 B) aus dem Zufallsgenerator des Systems.
#[frb(sync)]
pub fn new_secret() -> Vec<u8> {
    let mut s = vec![0u8; 32];
    OsRng.fill_bytes(&mut s);
    s
}

impl Radio {
    #[frb(sync)]
    pub fn new(secret: Vec<u8>, name: String, logo_style: u8, logo_variant: u16) -> anyhow::Result<Radio> {
        let s: [u8; 32] = secret.try_into().map_err(|_| anyhow::anyhow!("schluessel muss 32 B haben"))?;
        let id = Identity::from_secret(s);
        let logo = Logo::new(logo_style, logo_variant & 0x0fff).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        let hello_name = name.clone();
        let hello = Hello { key: id.public(), logo, profile_version: 1, name, max_write: 0 };
        let groups = GroupBook::new(Identity::from_secret(s), Box::new(OsRng));
        Ok(Radio {
            node: Node::new(id, Box::new(OsRng), Config::default()),
            hello,
            links: BTreeMap::new(),
            out: vec![],
            events: vec![],
            buried: false,
            protect: 0,
            name: hello_name,
            net: Net::default(),
            groups,
            now: 0,
            chan_day: 0,
        })
    }

    #[frb(sync)]
    pub fn key(&self) -> String {
        hex(&self.hello.key.0)
    }

    #[frb(sync)]
    pub fn handle(&self) -> String {
        self.hello.key.handle(&self.hello.name)
    }

    #[frb(sync)]
    pub fn fingerprint(&self) -> String {
        self.hello.key.fingerprint()
    }

    /// Name fuer die BLE-Werbung, z. B. `og9b6e01`; im Verschuettet-Modus
    /// in Grossbuchstaben (`OG9B6E01`).
    #[frb(sync)]
    pub fn adv_name(&self) -> String {
        let id = self.node.node_id().0;
        if self.buried { link::adv_name_buried(id) } else { link::adv_name(id) }
    }

    /// Verschuettet-Modus an/aus (aendert [Self::adv_name] und wer verbindet).
    #[frb(sync)]
    pub fn set_buried(&mut self, buried: bool) {
        self.buried = buried;
    }

    /// Schutzmodus: 0 normal, 1 leise (wirbt nicht, sendet nichts von selbst,
    /// leitet weiter), 2 unsichtbar (wirbt nicht, nur empfangen, Name verborgen).
    #[frb(sync)]
    pub fn set_protect(&mut self, mode: u8) {
        use og_core::mesh::Protect;
        self.protect = mode.min(2);
        self.node.cfg.set_protect(match self.protect {
            0 => Protect::Normal,
            1 => Protect::Quiet,
            _ => Protect::Hidden,
        });
        self.hello.name = if self.protect >= 2 { String::new() } else { self.name.clone() };
        // leise und unsichtbar: kein Internet
        if self.protect > 0 {
            self.net_down();
        }
    }

    // ------------------------------------------------------------ internet (14b)

    /// Mindestens ein Relay ist verbunden. Im Schutzmodus nicht.
    #[frb(sync)]
    pub fn net_up(&mut self, now_ms: u64) {
        if self.net.up || self.protect > 0 {
            return;
        }
        self.net.up = true;
        self.now = now_ms;
        self.node.link_up(NET_BASE, now_ms);
        self.groups.nudge(now_ms);
        self.pump();
    }

    /// Kein Relay mehr verbunden (oder Internet ausgeschaltet).
    #[frb(sync)]
    pub fn net_down(&mut self) {
        if !self.net.up {
            return;
        }
        self.net.up = false;
        self.node.link_down(NET_BASE);
        for l in std::mem::take(&mut self.net.peers).into_keys() {
            self.node.link_down(l);
        }
        self.net.out.clear();
    }

    #[frb(sync)]
    pub fn net_is_up(&self) -> bool {
        self.net.up
    }

    /// Fotos, Sprache, Skizzen uebers Internet (aus: nur Text und Notfall).
    #[frb(sync)]
    pub fn net_bulk(&mut self, on: bool) {
        self.net.bulk = on;
    }

    /// Eigene Position: Gebiet fuer Notrufe, Sicherheitsmeldungen, Suche.
    #[frb(sync)]
    pub fn net_area(&mut self, lat: f64, lon: f64) {
        self.net.area = Some(nostr::area_cell(lat, lon));
    }

    /// Marken, die ich bei den Relays abonniere: meine, die meiner Nachbarn
    /// (Bruecke) und die Gebietsfelder um mich herum; heute und gestern.
    #[frb(sync)]
    pub fn net_tags(&self, now_s: u64) -> Vec<String> {
        let day = nostr::day_of(now_s);
        let mut nodes = vec![self.node.node_id().0];
        // Gruppen: ihre Kanal-Adressen wie eigene
        nodes.extend(self.node.channels().map(|c| c.0));
        for l in self.links.values() {
            if let Some(h) = &l.peer {
                nodes.push(h.key.node_id().0);
            }
        }
        let mut tags = vec![];
        for d in [day, day.saturating_sub(1)] {
            for n in &nodes {
                tags.push(nostr::node_tag(*n, d));
            }
            if let Some((y, x)) = self.net.area {
                for dy in -1..=1 {
                    for dx in -1..=1 {
                        tags.push(nostr::area_tag((y + dy, x + dx), d));
                    }
                }
            }
        }
        tags.sort();
        tags.dedup();
        tags
    }

    /// Fertige Ereignisse fuer die Relays (`["EVENT", ...]`).
    #[frb(sync)]
    pub fn net_take(&mut self, now_s: u64) -> Vec<String> {
        let day = nostr::day_of(now_s);
        let me = nostr::node_tag(self.node.node_id().0, day);
        let mut by: Vec<(String, Vec<Vec<u8>>)> = vec![];
        for (dest, frame) in std::mem::take(&mut self.net.out) {
            let tag = match dest {
                NetDest::Node(n) => nostr::node_tag(n, day),
                NetDest::Area => match self.net.area {
                    Some(c) => nostr::area_tag(c, day),
                    None => continue,
                },
                NetDest::Reply(t) => t,
            };
            match by.iter_mut().find(|(t, _)| *t == tag) {
                Some((_, v)) => v.push(frame),
                None => by.push((tag, vec![frame])),
            }
        }
        let mut out = vec![];
        for (tag, frames) in by {
            for b in nostr::batches(frames) {
                out.push(nostr::event(&tag, &me, &b, now_s));
            }
        }
        out
    }

    /// Ereignis von einem Relay: `content` (base64) und Antwort-Marke `reply`.
    #[frb(sync)]
    pub fn net_receive(&mut self, content: String, reply: String, now_ms: u64) {
        if !self.net.up {
            return;
        }
        self.now = now_ms;
        let Some(raw) = nostr::unb64(&content) else { return };
        let link = self.net_peer(reply, now_ms);
        let rx = RxInfo { rssi: 0, snr_q: 20, transport: 4 };
        for f in nostr::unpack(&raw) {
            let _ = self.node.on_frame(link, &f, rx, now_ms);
        }
        self.pump();
    }

    /// Virtuelle Verbindung zu einer Gegenstelle im Internet (je Antwort-Marke).
    fn net_peer(&mut self, reply: String, now_ms: u64) -> LinkId {
        if reply.len() != 16 || !reply.bytes().all(|b| b.is_ascii_hexdigit()) {
            return NET_BASE;
        }
        if let Some((&l, p)) = self.net.peers.iter_mut().find(|(_, p)| p.0 == reply) {
            p.1 = now_ms;
            return l;
        }
        if self.net.peers.len() >= NET_PEERS_MAX {
            let old = self.net.peers.iter().min_by_key(|(_, p)| p.1).map(|(&l, _)| l).expect("da");
            self.net.peers.remove(&old);
            self.node.link_down(old);
        }
        let l = self.net.next;
        self.net.next = if l == LinkId::MAX { NET_BASE + 1 } else { l + 1 };
        self.net.peers.insert(l, (reply, now_ms));
        self.node.link_up(l, now_ms);
        l
    }

    /// Rahmen fuer den Internet-Weg vormerken (nur was dort hingehoert).
    fn net_emit(&mut self, link: LinkId, frame: &[u8]) {
        if !self.net.up {
            return;
        }
        let Ok((h, _)) = Header::decode(frame) else { return };
        let area = matches!(h.kind, Kind::Sos | Kind::Safe | Kind::Seek | Kind::Found | Kind::SosHelp);
        if !(area || matches!(h.kind, Kind::Data | Kind::Frag | Kind::Ack)) {
            return;
        }
        if !self.net.bulk && h.prio == Prio::BACKGROUND {
            return;
        }
        let dest = if h.dst == NodeId::BROADCAST {
            if !area {
                return;
            }
            NetDest::Area
        } else if h.dst == NodeId::REVERSE {
            match self.net.peers.get(&link) {
                Some((t, _)) => NetDest::Reply(t.clone()),
                None => return,
            }
        } else {
            NetDest::Node(h.dst.0)
        };
        let key = match &dest {
            NetDest::Node(n) => hex(n),
            NetDest::Area => "area".into(),
            NetDest::Reply(t) => t.clone(),
        };
        let k = (key, h.kind as u8, h.msg_id);
        if self.net.sent.contains(&k) {
            return;
        }
        if self.net.sent.len() >= 4096 {
            self.net.sent.pop_front();
        }
        self.net.sent.push_back(k);
        self.net.out.push((dest, frame.to_vec()));
    }

    /// Soll Bluetooth werben? Im Schutzmodus nicht – ausser verschuettet,
    /// dann muss man gefunden werden.
    #[frb(sync)]
    pub fn advertises(&self) -> bool {
        self.buried || self.protect == 0
    }

    /// Soll ich mich mit dem Geraet mit diesem Werbe-Namen verbinden?
    /// (Nur einer von beiden baut die Verbindung auf; zu Verschuetteten
    /// verbindet sich jeder, sie selbst verbinden nie.)
    #[frb(sync)]
    pub fn should_connect(&self, peer_adv_name: String) -> bool {
        // wer nicht wirbt, wird nicht gefunden: dann baue ich selbst auf
        if !self.advertises() {
            return link::parse_adv_name(&peer_adv_name).is_some();
        }
        link::should_connect_to(self.node.node_id().0, self.buried, &peer_adv_name)
    }

    /// Profil aendern (Name/Logo). Neue Verbindungen sehen es sofort.
    #[frb(sync)]
    pub fn set_profile(&mut self, name: String, logo_style: u8, logo_variant: u16) {
        if let Ok(l) = Logo::new(logo_style, logo_variant & 0x0fff) {
            self.hello.logo = l;
        }
        self.hello.name = if self.protect >= 2 { String::new() } else { name.clone() };
        self.name = name;
        self.hello.profile_version = self.hello.profile_version.wrapping_add(1);
        let p = Packet::Hello(self.hello.clone());
        for (&id, l) in &mut self.links {
            for data in l.codec.split(&p) {
                self.out.push((0, Chunk { link: id, data }));
            }
        }
    }

    #[frb(sync)]
    pub fn add_contact(&mut self, key: String) -> anyhow::Result<()> {
        let k = peer_key(&key)?;
        self.node.add_contact(k);
        Ok(())
    }

    /// Kontakt entfernen: seine privaten Nachrichten kommen nicht mehr an.
    #[frb(sync)]
    pub fn remove_contact(&mut self, key: String) -> anyhow::Result<()> {
        self.node.remove_contact(&peer_key(&key)?);
        self.pump();
        Ok(())
    }

    /// Kontakt blockieren oder wieder zulassen (Notrufe kommen immer an).
    #[frb(sync)]
    pub fn set_blocked(&mut self, key: String, on: bool) -> anyhow::Result<()> {
        self.node.set_blocked(peer_key(&key)?, on);
        Ok(())
    }

    /// Eigene Datei verschluesseln; `name` gehoert dazu (Verwechslung faellt auf).
    #[frb(sync)]
    pub fn seal_file(&self, name: String, data: String) -> Vec<u8> {
        let mut nonce = [0u8; 12];
        OsRng.fill_bytes(&mut nonce);
        crypto::seal_file(self.node.identity(), &name, nonce, data.as_bytes())
    }

    /// Gegenstueck zu [seal_file]; None bei beschaedigter oder fremder Datei.
    #[frb(sync)]
    pub fn open_file(&self, name: String, data: Vec<u8>) -> Option<String> {
        let p = crypto::open_file(self.node.identity(), &name, &data).ok()?;
        String::from_utf8(p).ok()
    }

    /// Dateiname (Hex), der nicht verraet, zu wem ein Chat gehoert.
    #[frb(sync)]
    pub fn file_tag(&self, name: String) -> String {
        hex(&crypto::file_tag(self.node.identity(), &name))
    }

    /// Neue Verbindung. `chunk` = nutzbare Bytes pro BLE-Schreibvorgang.
    #[frb(sync)]
    pub fn link_up(&mut self, link: u32, chunk: u32, now_ms: u64) {
        let mut codec = LinkCodec::new(chunk as usize);
        let hello = Hello { max_write: max_write(chunk), ..self.hello.clone() };
        for data in codec.split(&Packet::Hello(hello)) {
            self.out.push((0, Chunk { link, data }));
        }
        self.links.insert(link, LinkState::new(codec));
        self.now = now_ms;
        self.node.link_up(link, now_ms);
        // neuer Nachbar: Gruppen-Stand bald senden (Fehlendes kommt so nach)
        self.groups.nudge(now_ms);
        self.pump();
    }

    #[frb(sync)]
    pub fn set_chunk(&mut self, link: u32, chunk: u32) {
        if let Some(l) = self.links.get_mut(&link) {
            let grew = chunk as usize > l.codec.chunk();
            l.codec.set_chunk(chunk as usize);
            // groessere Pakete ausgehandelt: der Gegenseite sagen (HELLO neu)
            if grew && max_write(chunk) > 0 {
                let hello = Hello { max_write: max_write(chunk), ..self.hello.clone() };
                for data in l.codec.split(&Packet::Hello(hello)) {
                    self.out.push((0, Chunk { link, data }));
                }
            }
        }
    }

    #[frb(sync)]
    pub fn set_rssi(&mut self, link: u32, rssi: i16) {
        if let Some(l) = self.links.get_mut(&link) {
            l.rssi = rssi;
        }
    }

    #[frb(sync)]
    pub fn link_down(&mut self, link: u32) {
        if let Some(l) = self.links.remove(&link) {
            self.node.link_down(link);
            let mut e = RadioEvent::new(RadioEventKind::NeighborGone);
            e.link = link;
            if let Some(h) = l.peer {
                e.key = hex(&h.key.0);
                e.name = h.name;
            }
            self.events.push(e);
        }
    }

    /// Bytes von der BLE-Schicht.
    #[frb(sync)]
    pub fn on_chunk(&mut self, link: u32, data: Vec<u8>, now_ms: u64) {
        self.now = now_ms;
        let Some(l) = self.links.get_mut(&link) else { return };
        let rssi = l.rssi;
        if now_ms.saturating_sub(l.rx_last) > RATE_GAP_MS {
            l.rx_start = now_ms;
            l.rx_bytes = 0;
        }
        l.rx_last = now_ms;
        l.rx_bytes += data.len() as u64;
        match l.codec.push(&data) {
            Some(Ok(Packet::Hello(h))) => {
                // die Gegenseite kennt die ausgehandelte Groesse: groessere Stuecke
                // schreiben (z. B. der Browser, der sie selbst nicht erfaehrt)
                if h.max_write as usize > l.codec.chunk() {
                    l.codec.set_chunk(h.max_write as usize);
                }
                let mut e = RadioEvent::new(RadioEventKind::Neighbor);
                e.link = link;
                e.key = hex(&h.key.0);
                e.handle = h.key.handle(&h.name);
                e.fingerprint = h.key.fingerprint();
                e.logo_style = h.logo.style;
                e.logo_variant = h.logo.variant;
                e.name = h.name.clone();
                l.peer = Some(h);
                self.events.push(e);
            }
            Some(Ok(Packet::Frame(f))) => {
                let rx = RxInfo { rssi, snr_q: 20, transport: 0 };
                let _ = self.node.on_frame(link, &f, rx, now_ms);
                self.pump();
            }
            Some(Ok(Packet::Status(st))) => {
                let mut e = RadioEvent::new(RadioEventKind::LoraStatus);
                e.link = link;
                e.msg_id = st.airtime_pct as u32 | (st.queued as u32) << 8 | (st.held as u32) << 16;
                self.events.push(e);
            }
            _ => {}
        }
    }

    /// Wann [`Radio::tick`] das naechste Mal etwas zu tun hat (ms). Bis dahin
    /// darf die App schlafen, solange keine Daten kommen.
    #[frb(sync)]
    pub fn next_due(&self, now_ms: u64) -> u64 {
        let mut due = self.node.next_due(now_ms).min(self.groups.next_due());
        // Empfangsrate melden, sobald der Schub vorbei ist
        for l in self.links.values() {
            if l.rx_bytes >= RATE_MIN_BYTES {
                due = due.min(l.rx_last + RATE_GAP_MS + 1);
            }
        }
        // hoechstens eine Stunde voraus (die App wacht ohnehin frueher auf)
        due.clamp(now_ms, now_ms + 3_600_000)
    }

    #[frb(sync)]
    pub fn tick(&mut self, now_ms: u64) {
        for (&link, l) in self.links.iter_mut() {
            if l.rx_bytes >= RATE_MIN_BYTES && now_ms.saturating_sub(l.rx_last) > RATE_GAP_MS {
                let ms = l.rx_last.saturating_sub(l.rx_start).max(1);
                let mut e = RadioEvent::new(RadioEventKind::LinkRate);
                e.link = link;
                e.msg_id = (l.rx_bytes * 1000 / ms).min(u32::MAX as u64) as u32;
                self.events.push(e);
                l.rx_bytes = 0;
            }
        }
        self.now = now_ms;
        self.node.tick(now_ms);
        // unsichtbar: kein Stand (er waere eine Lesebestaetigung), kein Nachreichen
        if self.protect < 2 {
            self.groups.tick(now_ms);
        }
        self.sync_channels(false);
        self.pump();
    }

    #[frb(sync)]
    pub fn send_text(&mut self, to: String, text: String, now_ms: u64) -> anyhow::Result<SendInfo> {
        let k = peer_key(&to)?;
        let (raw, packed) = og_core::pack::sizes(&text);
        let c = Content::Text(text);
        let body = c.encode().len();
        let id = self.node.send(&k, &c, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(SendInfo {
            msg_id: u32::from_be_bytes(id),
            text_bytes: raw as u32,
            packed_bytes: packed as u32,
            wire_bytes: (28 + body) as u32,
        })
    }

    /// Sticker aus dem eingebauten Katalog: 1 Byte Inhalt.
    #[frb(sync)]
    pub fn send_sticker(&mut self, to: String, sticker: u8, now_ms: u64) -> anyhow::Result<SendInfo> {
        let k = peer_key(&to)?;
        let c = Content::Sticker(sticker);
        let body = c.encode().len();
        let id = self.node.send(&k, &c, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(SendInfo { msg_id: u32::from_be_bytes(id), text_bytes: 0, packed_bytes: 1, wire_bytes: (28 + body) as u32 })
    }

    /// Beliebiger Inhalt (Umfrage, Position, Foto, Sprache ...). Grosse Inhalte
    /// werden im Kern automatisch in Fragmente geteilt.
    #[frb(sync)]
    pub fn send(&mut self, to: String, payload: Payload, now_ms: u64) -> anyhow::Result<SendInfo> {
        let k = peer_key(&to)?;
        let c = ct::to_content(&payload)?;
        let body = c.encode().len();
        let id = self.node.send(&k, &c, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        let frames = (28 + body).div_ceil(og_core::wire::MAX_FRAME) as u32;
        Ok(SendInfo {
            msg_id: u32::from_be_bytes(id),
            text_bytes: 0,
            packed_bytes: body as u32,
            wire_bytes: (28 + body) as u32 + frames.saturating_sub(1) * 16,
        })
    }

    /// Notruf, signiert, an alle im Netz. `code` aus dem SOS-Katalog der App.
    /// "Ich bin in Sicherheit" an alle. Position nur mit `with_position`, dann auf ~1 km gerundet.
    #[frb(sync)]
    #[allow(clippy::too_many_arguments)]
    pub fn send_safe(
        &mut self,
        status: u8,
        people: u8,
        with_position: bool,
        lat: f64,
        lon: f64,
        name: String,
        now_ms: u64,
    ) -> anyhow::Result<u32> {
        let pos = if with_position {
            anyhow::ensure!((-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lon), "koordinate ungueltig");
            Some(Position::from_degrees(lat, lon, 1000.0, 0))
        } else {
            None
        };
        let id = self.node.send_safe(status, people, pos, &name, now_ms);
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Personensuche (mind. 2 Zeichen).
    #[frb(sync)]
    pub fn send_seek(&mut self, query: String, now_ms: u64) -> anyhow::Result<u32> {
        let id = self.node.send_seek(&query, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Alle bekannten Sicherheitsmeldungen, neueste zuerst.
    #[frb(sync)]
    pub fn safes(&self) -> Vec<Payload> {
        self.node.safes().into_iter().map(ct::from_safe).collect()
    }

    /// Retter: Person mit diesem Schluessel (Hex) als gefunden melden.
    #[frb(sync)]
    pub fn send_found(&mut self, key: String, now_ms: u64) -> anyhow::Result<u32> {
        let k = unhex32(&key).ok_or_else(|| anyhow::anyhow!("schluessel ungueltig"))?;
        let id = self.node.send_found(PublicId(k), now_ms);
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Alle Gefunden-Meldungen, neueste zuerst.
    #[frb(sync)]
    pub fn founds(&self) -> Vec<FoundInfo> {
        self.node
            .founds()
            .into_iter()
            .map(|f| FoundInfo { found: hex(&f.found.0), finder: hex(&f.finder.0), time_s: f.time_s })
            .collect()
    }

    /// Punkt auf die Lagekarte setzen. Liefert die Punkt-ID.
    #[frb(sync)]
    pub fn send_mark(&mut self, kind: u8, lat: f64, lon: f64, now_ms: u64) -> anyhow::Result<u32> {
        anyhow::ensure!((-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lon), "koordinate ungueltig");
        let id = self
            .node
            .send_mark(kind, Position::from_degrees(lat, lon, 30.0, 0), now_ms)
            .map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// "stimmt" / "stimmt nicht mehr" zu einem Punkt.
    #[frb(sync)]
    pub fn vote(&mut self, mark: u32, yes: bool, now_ms: u64) -> anyhow::Result<()> {
        self.node.vote(mark.to_be_bytes(), yes, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(())
    }

    /// Gueltige Punkte der Lagekarte, neueste zuerst.
    #[frb(sync)]
    pub fn marks(&self, now_ms: u64) -> Vec<MapMark> {
        self.node.marks(now_ms).into_iter().map(map_mark).collect()
    }

    #[frb(sync)]
    pub fn send_sos(
        &mut self,
        lat: f64,
        lon: f64,
        acc_m: f64,
        code: u8,
        battery: Option<u8>,
        now_ms: u64,
    ) -> anyhow::Result<u32> {
        anyhow::ensure!((-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lon), "koordinate ungueltig");
        let id = self.node.send_sos(Position::from_degrees(lat, lon, acc_m, 0), code, battery, now_ms);
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Eigener und fremde Notrufe mit "gehoert", "ich komme" und Entwarnung.
    #[frb(sync)]
    pub fn sos_list(&self, now_ms: u64) -> Vec<SosEntry> {
        self.node
            .sos_list(now_ms)
            .into_iter()
            .map(|i| SosEntry {
                key: hex(&i.sos.sender.0),
                msg_id: u32::from_be_bytes(i.msg_id),
                mine: i.mine,
                lat: i.sos.position.lat(),
                lon: i.sos.position.lon(),
                acc_m: i.sos.position.accuracy_m(),
                code: i.sos.code,
                battery: i.sos.battery,
                time_s: i.sos.time_s,
                first_s: i.first_s,
                count: i.count,
                hops: i.hops,
                heard: i.heard,
                ended_s: i.ended_s,
                coming: i
                    .coming
                    .into_iter()
                    .map(|c| ComingInfo {
                        helper: hex(&c.helper.0),
                        name: c.name,
                        eta_min: c.eta_min,
                        time_s: c.time_s,
                        lat: c.position.map(|p| p.lat()),
                        lon: c.position.map(|p| p.lon()),
                    })
                    .collect(),
            })
            .collect()
    }

    /// "Ich komme" zum Notruf von `sos_key` (an alle). `eta_min` 0 = ohne Zeit.
    #[frb(sync)]
    pub fn send_coming(
        &mut self,
        sos_key: String,
        eta_min: u8,
        lat: Option<f64>,
        lon: Option<f64>,
        now_ms: u64,
    ) -> anyhow::Result<u32> {
        let k = unhex32(&sos_key).ok_or_else(|| anyhow::anyhow!("schluessel ungueltig"))?;
        let pos = match (lat, lon) {
            (Some(a), Some(o)) if (-90.0..=90.0).contains(&a) && (-180.0..=180.0).contains(&o) => {
                Some(Position::from_degrees(a, o, 50.0, 0))
            }
            _ => None,
        };
        let name = self.hello.name.clone();
        let id = self.node.send_coming(PublicId(k), eta_min, pos, &name, now_ms);
        self.pump();
        Ok(u32::from_be_bytes(id))
    }

    /// Auf einen Notruf antworten, ohne Kontakt zu sein: der Absender wird Kontakt,
    /// mein Schluessel geht mit, bis er antwortet.
    #[frb(sync)]
    pub fn sos_contact(&mut self, key: String) -> anyhow::Result<()> {
        let k = unhex32(&key).ok_or_else(|| anyhow::anyhow!("schluessel ungueltig"))?;
        self.node.sos_contact(PublicId(k));
        Ok(())
    }

    #[frb(sync)]
    pub fn mark_read(&mut self, msg_id: u32, now_ms: u64) {
        self.node.mark_read(msg_id.to_be_bytes(), now_ms);
        self.pump();
    }

    #[frb(sync)]
    pub fn take_chunks(&mut self) -> Vec<Chunk> {
        // Vorrang: Notrufe vor Nachrichten vor Status vor Hintergrund. Stabil sortiert,
        // die Stuecke eines Rahmens bleiben zusammen und in Reihenfolge.
        let mut out = std::mem::take(&mut self.out);
        out.sort_by_key(|(p, _)| *p);
        out.into_iter().map(|(_, c)| c).collect()
    }

    #[frb(sync)]
    pub fn take_events(&mut self) -> Vec<RadioEvent> {
        std::mem::take(&mut self.events)
    }

    /// Verschluesseltes Abbild des Zustands zum Speichern (ueberlebt einen
    /// Neustart der App: getragene Nachrichten, Warteschlange, Lagekarte ...).
    #[frb(sync)]
    pub fn save_state(&mut self, now_ms: u64) -> Vec<u8> {
        self.node.extra = self.groups.encode();
        self.node.save_state(now_ms)
    }

    /// Wie [save_state], aber None, wenn sich seit dem letzten Mal nichts geaendert hat.
    #[frb(sync)]
    pub fn save_state_if_changed(&mut self, now_ms: u64) -> Option<Vec<u8>> {
        self.node.extra = self.groups.encode();
        self.node.save_state_if_changed(now_ms)
    }

    /// Gespeichertes Abbild laden, direkt nach dem Start. `false` bei einer
    /// beschaedigten oder fremden Datei; der Zustand bleibt dann leer.
    #[frb(sync)]
    pub fn load_state(&mut self, data: Vec<u8>, now_ms: u64) -> bool {
        if self.node.load_state(&data, now_ms).is_err() {
            return false;
        }
        let extra = std::mem::take(&mut self.node.extra);
        let ok = self.groups.decode(&extra, now_ms).is_ok();
        self.now = now_ms;
        self.sync_channels(true);
        ok
    }

    /// Hoechstens so viele Bytes getragene Nachrichten (Browser: wenig Platz).
    #[frb(sync)]
    pub fn set_store_limit(&mut self, bytes: u32) {
        self.node.set_store_bytes(bytes as usize);
    }

    /// Bytes, die gerade fuer fremde Nachrichten gespeichert sind.
    #[frb(sync)]
    pub fn stored(&self) -> u32 {
        self.node.stored() as u32
    }

    // --------------------------------------------------------------- gruppen

    /// Neue Gruppe, ich bin Gruender und Admin. Liefert die ID (Hex).
    #[frb(sync)]
    pub fn group_create(&mut self, name: String, now_ms: u64) -> String {
        self.now = now_ms;
        let id = self.groups.create(&name, &self.name, self.hello.logo.to_bytes(), now_ms);
        self.pump();
        hex(&id)
    }

    /// Einladung als 1:1-Nachricht an einen Kontakt (jedes Mitglied darf einladen).
    #[frb(sync)]
    pub fn group_invite(&mut self, group: String, to: String, now_ms: u64) -> anyhow::Result<SendInfo> {
        let k = peer_key(&to)?;
        let inv = self.groups.invite(&group_id(&group)?).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        let c = Content::Invite(inv.encode());
        let body = c.encode().len();
        let id = self.node.send(&k, &c, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(SendInfo { msg_id: u32::from_be_bytes(id), text_bytes: 0, packed_bytes: body as u32, wire_bytes: (28 + body) as u32 })
    }

    /// Einladung annehmen (`data` aus [PayloadKind::Invite]). Liefert die ID.
    #[frb(sync)]
    pub fn group_join(&mut self, data: Vec<u8>, now_ms: u64) -> anyhow::Result<String> {
        self.now = now_ms;
        let inv = Invite::decode(&data).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        let id = self
            .groups
            .join(&inv, &self.name, self.hello.logo.to_bytes(), now_ms)
            .map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.sync_channels(true);
        self.pump();
        Ok(hex(&id))
    }

    /// Inhalt an die Gruppe. `msg_id` der Antwort = eigene laufende Nummer.
    #[frb(sync)]
    pub fn group_send(&mut self, group: String, payload: Payload, now_ms: u64) -> anyhow::Result<SendInfo> {
        let c = ct::to_content(&payload)?;
        self.group_content(&group, c, now_ms)
    }

    #[frb(sync)]
    pub fn group_send_text(&mut self, group: String, text: String, now_ms: u64) -> anyhow::Result<SendInfo> {
        self.group_content(&group, Content::Text(text), now_ms)
    }

    #[frb(sync)]
    pub fn group_send_sticker(&mut self, group: String, sticker: u8, now_ms: u64) -> anyhow::Result<SendInfo> {
        self.group_content(&group, Content::Sticker(sticker), now_ms)
    }

    fn group_content(&mut self, group: &str, c: Content, now_ms: u64) -> anyhow::Result<SendInfo> {
        self.now = now_ms;
        let prio = match c {
            Content::Image(_) | Content::Voice { .. } | Content::Sketch(_) => Prio::BACKGROUND,
            Content::Sticker(_) | Content::Reaction { .. } => Prio::STATUS,
            _ => Prio::MESSAGE,
        };
        let data = c.encode();
        let seq = self
            .groups
            .send(&group_id(group)?, &data, prio, now_ms)
            .map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        // Kopf 10 + Eintrag: Epoche, Nonce, Absender, Nummer, Zeit, Art, Signatur, Tag
        let wire = 10 + 134 + data.len();
        Ok(SendInfo {
            msg_id: seq,
            text_bytes: 0,
            packed_bytes: data.len() as u32,
            wire_bytes: wire as u32,
        })
    }

    /// Austreten; die Gruppe ist danach hier weg.
    #[frb(sync)]
    pub fn group_leave(&mut self, group: String, now_ms: u64) -> anyhow::Result<()> {
        self.now = now_ms;
        self.groups.leave(&group_id(&group)?, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.sync_channels(true);
        self.pump();
        Ok(())
    }

    /// Mitglied entfernen (nur Admins); die anderen bekommen einen neuen Schluessel.
    #[frb(sync)]
    pub fn group_remove(&mut self, group: String, member: String, now_ms: u64) -> anyhow::Result<()> {
        self.now = now_ms;
        let k = peer_key(&member)?;
        self.groups.remove(&group_id(&group)?, &k, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(())
    }

    /// Mitglied zum Admin machen (nur Admins).
    #[frb(sync)]
    pub fn group_make_admin(&mut self, group: String, member: String, now_ms: u64) -> anyhow::Result<()> {
        self.now = now_ms;
        let k = peer_key(&member)?;
        self.groups.make_admin(&group_id(&group)?, &k, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(())
    }

    /// Bis Nummer `seq` von `from` gelesen (geht mit dem naechsten Stand raus).
    #[frb(sync)]
    pub fn group_mark_read(&mut self, group: String, from: String, seq: u32, now_ms: u64) {
        if let (Ok(id), Ok(k)) = (group_id(&group), peer_key(&from)) {
            self.groups.mark_read(&id, &k, seq, now_ms);
        }
    }

    #[frb(sync)]
    pub fn groups(&self) -> Vec<GroupInfo> {
        self.groups
            .groups()
            .map(|g| GroupInfo {
                id: hex(&g.id),
                name: g.name.clone(),
                founder: hex(&g.founder.0),
                admin: g.is_admin(&self.node.public()),
                members: g
                    .members
                    .iter()
                    .map(|m| {
                        let logo = Logo::from_bytes(m.logo);
                        GroupMember {
                            key: hex(&m.key.0),
                            name: m.name.clone(),
                            handle: m.key.handle(&m.name),
                            logo_style: logo.style,
                            logo_variant: logo.variant,
                            admin: m.admin,
                        }
                    })
                    .collect(),
            })
            .collect()
    }

    /// Zustellstatus meiner Gruppen-Nachricht `seq` bei jedem anderen Mitglied.
    #[frb(sync)]
    pub fn group_receipts(&self, group: String, seq: u32) -> Vec<GroupReceipt> {
        let Ok(id) = group_id(&group) else { return vec![] };
        self.groups
            .receipts(&id, seq)
            .into_iter()
            .map(|r| GroupReceipt { key: hex(&r.member.0), delivered: r.delivered, read: r.read })
            .collect()
    }

    fn emit(&mut self, link: LinkId, frame: &[u8]) {
        if let Some(l) = self.links.get_mut(&link) {
            for data in l.codec.split(&Packet::Frame(frame.to_vec())) {
                self.out.push((frame[1] >> 6, Chunk { link, data }));
            }
        }
    }

    fn pump(&mut self) {
        // Gruppen-Rahmen erzeugen neue Rahmen (Stand, Nachreichen): bis nichts mehr kommt
        for _ in 0..8 {
            self.pump_node();
            let outs = self.groups.take_out();
            if outs.is_empty() {
                break;
            }
            for o in outs {
                let _ = self.node.send_channel(o.ch, &o.body, o.prio, self.now);
            }
        }
        let mut changed = false;
        for ev in self.groups.take_events() {
            let e = match ev {
                GroupEvent::Message { group, from, seq, time_s, data, hops } => {
                    let Ok(c) = Content::decode(&data) else { continue };
                    let mut e = RadioEvent::new(RadioEventKind::GroupMessage);
                    e.group = hex(&group);
                    e.key = hex(&from.0);
                    e.msg_id = seq;
                    e.time_s = time_s as u64;
                    e.hops = hops;
                    let p = ct::from_content(c);
                    e.text = ct::payload_summary(&p);
                    e.payload = Some(p);
                    e
                }
                GroupEvent::Changed { group } => {
                    let mut e = RadioEvent::new(RadioEventKind::GroupChanged);
                    e.group = hex(&group);
                    changed = true;
                    e
                }
                GroupEvent::Removed { group, by } => {
                    let mut e = RadioEvent::new(RadioEventKind::GroupRemoved);
                    e.group = hex(&group);
                    e.key = hex(&by.0);
                    changed = true;
                    e
                }
            };
            self.events.push(e);
        }
        if changed {
            self.sync_channels(true);
        }
    }

    /// Kanal-Adressen der Gruppen beim Kern anmelden (bei Aenderung, Tageswechsel).
    fn sync_channels(&mut self, force: bool) {
        let day = og_core::crypto::epoch_day(self.now);
        if force || day != self.chan_day {
            self.chan_day = day;
            self.node.set_channels(self.groups.channels(self.now));
        }
    }

    fn pump_node(&mut self) {
        for a in self.node.take_actions() {
            match a {
                Action::Send { link, frame } if link >= NET_BASE => self.net_emit(link, &frame),
                Action::Send { link, frame } => self.emit(link, &frame),
                Action::Broadcast { frame, except } => {
                    let ids: Vec<_> = self.links.keys().copied().filter(|&l| Some(l) != except).collect();
                    for l in ids {
                        self.emit(l, &frame);
                    }
                    // ins Internet einmal (nicht zurueck, wenn es von dort kam)
                    if except.is_none_or(|e| e < NET_BASE) {
                        self.net_emit(NET_BASE, &frame);
                    }
                }
            }
        }
        for ev in self.node.take_events() {
            let e = match ev {
                Event::Message { from, msg_id, content, hops } => {
                    let mut e = RadioEvent::new(RadioEventKind::Message);
                    e.key = hex(&from.0);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    let p = ct::from_content(content);
                    e.text = ct::payload_summary(&p);
                    e.payload = Some(p);
                    e
                }
                Event::Sos { msg_id, sos, hops } => {
                    let mut e = RadioEvent::new(RadioEventKind::Sos);
                    let p = ct::from_sos(&sos);
                    e.key = p.key.clone();
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    e.text = ct::payload_summary(&p);
                    e.payload = Some(p);
                    e
                }
                Event::Safe { msg_id, safe, hops } => {
                    let mut e = RadioEvent::new(RadioEventKind::Safe);
                    let p = ct::from_safe(&safe);
                    e.key = p.key.clone();
                    e.name = safe.name.clone();
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    e.text = ct::payload_summary(&p);
                    e.payload = Some(p);
                    e
                }
                Event::Seek { msg_id, seek, hops } => {
                    let mut e = RadioEvent::new(RadioEventKind::Seek);
                    let p = ct::from_seek(&seek);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    e.text = ct::payload_summary(&p);
                    e.payload = Some(p);
                    e
                }
                Event::Found { msg_id, found, hops } => {
                    let mut e = RadioEvent::new(RadioEventKind::Found);
                    e.key = hex(&found.found.0);
                    e.text = hex(&found.finder.0);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    e
                }
                Event::Mark { msg_id, hops, .. } | Event::Vote { msg_id, hops, .. } => {
                    let mut e = RadioEvent::new(RadioEventKind::Map);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    e
                }
                Event::Delivered { msg_id } => {
                    let mut e = RadioEvent::new(RadioEventKind::Delivered);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e
                }
                Event::Read { msg_id } => {
                    let mut e = RadioEvent::new(RadioEventKind::Read);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e
                }
                Event::Handed { msg_id, link } => {
                    let mut e = RadioEvent::new(RadioEventKind::Handed);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.link = link;
                    e
                }
                Event::SosHeard { sos, .. } => {
                    let mut e = RadioEvent::new(RadioEventKind::SosHelp);
                    e.msg_id = u32::from_be_bytes(sos);
                    e
                }
                Event::Coming { msg_id, coming, hops } => {
                    let mut e = RadioEvent::new(RadioEventKind::SosHelp);
                    e.key = hex(&coming.sos_sender.0);
                    e.name = coming.name.clone();
                    e.text = hex(&coming.helper.0);
                    e.msg_id = u32::from_be_bytes(msg_id);
                    e.hops = hops;
                    e
                }
                Event::SosContact { key } => {
                    let mut e = RadioEvent::new(RadioEventKind::SosContact);
                    e.key = hex(&key.0);
                    e
                }
                Event::Channel { ch, body, hops, .. } => {
                    self.groups.on_channel(ch, &body, hops, self.now);
                    continue;
                }
                _ => continue,
            };
            self.events.push(e);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::content::PayloadKind;

    fn radio(seed: u8, name: &str) -> Radio {
        Radio::new(vec![seed; 32], name.into(), 6, 0x123).unwrap()
    }

    /// Kette von Radios, verbunden ueber "BLE" (Stuecke direkt weiterreichen).
    struct Air {
        r: Vec<Radio>,
        /// (a, link-id bei a) <-> (b, link-id bei b)
        wires: Vec<((usize, u32), (usize, u32))>,
        now: u64,
        chunk: u32,
        /// nachgebauter Relay: (empfaenger-marke, antwort-marke, inhalt)
        relay: Vec<(String, String, String)>,
        /// je Radio: schon zugestellte Relay-Eintraege
        got: Vec<std::collections::BTreeSet<usize>>,
    }

    /// Wert einer Marke `["name","wert"...]` aus einem Ereignis.
    fn ev_tag(ev: &str, name: &str) -> String {
        let k = format!(r#"["{name}",""#);
        let i = ev.find(&k).unwrap() + k.len();
        ev[i..i + ev[i..].find('"').unwrap()].to_string()
    }

    fn ev_content(ev: &str) -> String {
        let k = r#""content":""#;
        let i = ev.find(k).unwrap() + k.len();
        ev[i..i + ev[i..].find('"').unwrap()].to_string()
    }

    impl Air {
        fn new(names: &[&str], chunk: u32) -> Self {
            let r = names.iter().enumerate().map(|(i, n)| radio(i as u8 + 1, n)).collect();
            Air { r, wires: vec![], now: 1_796_601_600_000, chunk, relay: vec![], got: vec![Default::default(); names.len()] }
        }
        fn connect(&mut self, a: usize, b: usize) {
            let (la, lb) = (100 + b as u32, 100 + a as u32);
            self.wires.push(((a, la), (b, lb)));
            let now = self.now;
            self.r[a].link_up(la, self.chunk, now);
            self.r[b].link_up(lb, self.chunk, now);
        }
        fn run(&mut self, ms: u64) -> Vec<Vec<RadioEvent>> {
            let mut ev = vec![vec![]; self.r.len()];
            let end = self.now + ms;
            while self.now < end {
                self.now += 50;
                for _ in 0..4 {
                    for i in 0..self.r.len() {
                        for c in self.r[i].take_chunks() {
                            for &((a, la), (b, lb)) in &self.wires {
                                let now = self.now;
                                if a == i && la == c.link {
                                    self.r[b].on_chunk(lb, c.data.clone(), now);
                                } else if b == i && lb == c.link {
                                    self.r[a].on_chunk(la, c.data.clone(), now);
                                }
                            }
                        }
                    }
                }
                self.net_round();
                for (i, r) in self.r.iter_mut().enumerate() {
                    r.tick(self.now);
                    ev[i].extend(r.take_events());
                }
            }
            ev
        }
        /// Relay: Ereignisse einsammeln und an alle verteilen, die die Marke abonnieren.
        fn net_round(&mut self) {
            let now_s = self.now / 1000;
            for r in &mut self.r {
                for e in r.net_take(now_s) {
                    assert!(e.starts_with(r#"["EVENT","#));
                    self.relay.push((ev_tag(&e, "x"), ev_tag(&e, "r"), ev_content(&e)));
                }
            }
            for i in 0..self.r.len() {
                if !self.r[i].net_is_up() {
                    continue;
                }
                let tags = self.r[i].net_tags(now_s);
                for (k, (x, r, c)) in self.relay.clone().into_iter().enumerate() {
                    if tags.contains(&x) && self.got[i].insert(k) {
                        let now = self.now;
                        self.r[i].net_receive(c, r, now);
                    }
                }
            }
        }
    }

    /// Gruppe: anna gruendet, laedt ben (Kontakt) ein, ben laedt cara ein.
    fn join_via_invite(air: &mut Air, group: &str, from: usize, to: usize) -> Vec<Vec<RadioEvent>> {
        let k = air.r[to].key();
        let now = air.now;
        air.r[from].group_invite(group.into(), k, now).unwrap();
        let ev = air.run(4000);
        let inv = ev[to]
            .iter()
            .filter_map(|e| e.payload.as_ref())
            .find(|p| p.kind == PayloadKind::Invite)
            .expect("einladung angekommen")
            .clone();
        assert_eq!(inv.key, group);
        let now = air.now;
        assert_eq!(air.r[to].group_join(inv.data, now).unwrap(), group);
        air.run(4000)
    }

    fn contacts(air: &mut Air, pairs: &[(usize, usize)]) {
        for &(a, b) in pairs {
            let (ka, kb) = (air.r[a].key(), air.r[b].key());
            air.r[a].add_contact(kb).unwrap();
            air.r[b].add_contact(ka).unwrap();
        }
    }

    #[test]
    fn blocked_and_removed_contacts_and_sealed_files() {
        let mut air = Air::new(&["anna", "ben"], 180);
        contacts(&mut air, &[(0, 1)]);
        air.connect(0, 1);
        air.run(1500);
        let (anna, ben) = (air.r[0].key(), air.r[1].key());
        let got = |ev: &Vec<Vec<RadioEvent>>, i: usize, k: RadioEventKind| ev[i].iter().filter(|e| e.kind == k).count();
        for step in 0..3 {
            match step {
                0 => air.r[1].set_blocked(anna.clone(), true).unwrap(),
                1 => air.r[1].remove_contact(anna.clone()).unwrap(),
                _ => air.r[1].add_contact(anna.clone()).unwrap(),
            }
            let now = air.now;
            air.r[0].send_text(ben.clone(), format!("hallo {step}"), now).unwrap();
            let ev = air.run(4000);
            let want = usize::from(step == 2);
            assert_eq!(got(&ev, 1, RadioEventKind::Message), want, "schritt {step}");
            assert_eq!(got(&ev, 0, RadioEventKind::Delivered), want, "schritt {step}");
        }
        assert!(air.r[0].remove_contact("xyz".into()).is_err());

        let r = &air.r[0];
        let f = r.seal_file("chats".into(), "geheim ä".into());
        assert_eq!(r.open_file("chats".into(), f.clone()).as_deref(), Some("geheim ä"));
        assert_eq!(r.open_file("profile".into(), f.clone()), None);
        assert_eq!(air.r[1].open_file("chats".into(), f), None);
        assert_eq!(r.file_tag("x".into()).len(), 16);

        let now = air.now;
        assert!(air.r[0].save_state_if_changed(now).is_some());
        assert!(air.r[0].save_state_if_changed(now + 60_000).is_none());
    }

    #[test]
    fn group_chat_over_bluetooth_with_a_stranger_between() {
        // anna -- ben -- dora -- cara; dora ist nicht in der Gruppe, traegt aber weiter
        let mut air = Air::new(&["anna", "ben", "cara", "dora"], 244);
        air.connect(0, 1);
        air.connect(1, 3);
        air.connect(3, 2);
        air.run(2000);
        contacts(&mut air, &[(0, 1), (1, 2)]);
        let now = air.now;
        let g = air.r[0].group_create("festival".into(), now);
        join_via_invite(&mut air, &g, 0, 1);
        join_via_invite(&mut air, &g, 1, 2);
        for i in 0..3 {
            let gs = air.r[i].groups();
            assert_eq!(gs.len(), 1, "radio {i}");
            assert_eq!(gs[0].members.len(), 3, "radio {i}");
        }
        assert!(air.r[3].groups().is_empty());
        let now = air.now;
        let info = air.r[2].group_send_text(g.clone(), "bin an der buehne".into(), now).unwrap();
        let ev = air.run(6000);
        for i in [0, 1] {
            let m = ev[i].iter().find(|e| e.kind == RadioEventKind::GroupMessage).expect("angekommen");
            assert_eq!(m.text, "bin an der buehne");
            assert_eq!(m.group, g);
            assert_eq!(m.key, air.r[2].key());
            assert_eq!(m.msg_id, info.msg_id);
        }
        assert!(ev[3].iter().all(|e| e.kind != RadioEventKind::GroupMessage));
        // Stand kommt zurueck: angekommen bei beiden
        let ev = air.run(20_000);
        let _ = ev;
        let r = air.r[2].group_receipts(g.clone(), info.msg_id);
        assert_eq!(r.len(), 2);
        assert!(r.iter().all(|x| x.delivered), "{r:?}");
        // anna liest
        let (now, kc) = (air.now, air.r[2].key());
        air.r[0].group_mark_read(g.clone(), kc, info.msg_id, now);
        air.run(20_000);
        let r = air.r[2].group_receipts(g.clone(), info.msg_id);
        assert_eq!(r.iter().filter(|x| x.read).count(), 1);
    }

    #[test]
    fn group_over_the_internet_and_state_survives_restart() {
        let mut air = Air::new(&["anna", "ben"], 244);
        air.connect(0, 1);
        air.run(2000);
        contacts(&mut air, &[(0, 1)]);
        let now = air.now;
        let g = air.r[0].group_create("familie".into(), now);
        join_via_invite(&mut air, &g, 0, 1);
        // getrennt, beide im Internet
        air.wires.clear();
        let now = air.now;
        air.r[0].link_down(101);
        air.r[1].link_down(100);
        air.r[0].net_up(now);
        air.r[1].net_up(now);
        let now = air.now;
        air.r[1].group_send_text(g.clone(), "zug hat verspaetung".into(), now).unwrap();
        let ev = air.run(4000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::GroupMessage && e.text == "zug hat verspaetung"));
        // Neustart: Gruppe und Schluessel sind noch da
        let blob = air.r[0].save_state(air.now);
        let mut fresh = radio(1, "anna");
        assert!(fresh.load_state(blob, air.now));
        assert_eq!(fresh.groups().len(), 1);
        assert_eq!(fresh.groups()[0].members.len(), 2);
        assert!(fresh.groups()[0].admin);
        air.r[0] = fresh;
        let now = air.now;
        air.r[0].net_up(now);
        air.r[1].group_send_text(g.clone(), "nach dem neustart".into(), now).unwrap();
        let ev = air.run(4000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::GroupMessage && e.text == "nach dem neustart"));
    }

    #[test]
    fn group_remove_member_and_leave() {
        let mut air = Air::new(&["anna", "ben", "cara"], 244);
        air.connect(0, 1);
        air.connect(1, 2);
        air.run(2000);
        contacts(&mut air, &[(0, 1), (0, 2)]);
        let now = air.now;
        let g = air.r[0].group_create("nachbarn".into(), now);
        join_via_invite(&mut air, &g, 0, 1);
        join_via_invite(&mut air, &g, 0, 2);
        let (now, kc) = (air.now, air.r[2].key());
        // ben ist kein Admin
        assert!(air.r[1].group_remove(g.clone(), kc.clone(), now).is_err());
        air.r[0].group_remove(g.clone(), kc, now).unwrap();
        let ev = air.run(6000);
        assert!(ev[2].iter().any(|e| e.kind == RadioEventKind::GroupRemoved && e.group == g));
        assert!(air.r[2].groups().is_empty());
        assert_eq!(air.r[1].groups()[0].members.len(), 2);
        let now = air.now;
        air.r[0].group_send_text(g.clone(), "ohne cara".into(), now).unwrap();
        let ev = air.run(6000);
        assert!(ev[1].iter().any(|e| e.kind == RadioEventKind::GroupMessage && e.text == "ohne cara"));
        assert!(ev[2].iter().all(|e| e.kind != RadioEventKind::GroupMessage));
        // ben tritt aus
        let now = air.now;
        air.r[1].group_leave(g.clone(), now).unwrap();
        air.run(6000);
        assert!(air.r[1].groups().is_empty());
        assert_eq!(air.r[0].groups()[0].members.len(), 1);
    }

    #[test]
    fn two_phones_over_the_internet() {
        let mut air = Air::new(&["anna", "ben"], 244);
        let (ka, kb) = (air.r[0].key(), air.r[1].key());
        air.r[0].add_contact(kb.clone()).unwrap();
        air.r[1].add_contact(ka).unwrap();
        let now = air.now;
        air.r[0].net_up(now);
        air.r[1].net_up(now);
        let info = air.r[0].send_text(kb, "bin in hamburg, alles gut".into(), air.now).unwrap();
        let ev = air.run(3000);
        let m = ev[1].iter().find(|e| e.kind == RadioEventKind::Message).expect("angekommen");
        assert_eq!(m.text, "bin in hamburg, alles gut");
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Handed && e.msg_id == info.msg_id));
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Delivered && e.msg_id == info.msg_id));
        // der Relay sieht keinen Klartext
        assert!(air.relay.iter().all(|(_, _, c)| !String::from_utf8_lossy(&crate::nostr::unb64(c).unwrap()).contains("hamburg")));
    }

    #[test]
    fn relay_keeps_it_until_the_other_comes_online() {
        let mut air = Air::new(&["anna", "ben"], 244);
        let (ka, kb) = (air.r[0].key(), air.r[1].key());
        air.r[0].add_contact(kb.clone()).unwrap();
        air.r[1].add_contact(ka).unwrap();
        let now = air.now;
        air.r[0].net_up(now);
        air.r[0].send_text(kb, "melde dich".into(), air.now).unwrap();
        let ev = air.run(2000);
        assert!(ev[1].is_empty());
        let now = air.now;
        air.r[1].net_up(now);
        let ev = air.run(2000);
        assert!(ev[1].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "melde dich"));
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Delivered));
    }

    #[test]
    fn bridge_carries_out_of_the_mesh_and_back() {
        // anna (internet) ... relay ... ben (internet) -- bluetooth -- cara (ohne internet)
        let mut air = Air::new(&["anna", "ben", "cara"], 244);
        let (ka, kc) = (air.r[0].key(), air.r[2].key());
        air.r[0].add_contact(kc.clone()).unwrap();
        air.r[2].add_contact(ka.clone()).unwrap();
        air.connect(1, 2);
        let now = air.now;
        air.r[0].net_up(now);
        air.r[1].net_up(now);
        air.run(500);
        let info = air.r[0].send_text(kc, "wir holen dich am bahnhof ab".into(), air.now).unwrap();
        let ev = air.run(5000);
        assert!(ev[2].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "wir holen dich am bahnhof ab"));
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Delivered && e.msg_id == info.msg_id), "quittung zurueck");
        // und die Antwort aus dem Funkloch hinaus
        air.r[2].send_text(ka, "danke!".into(), air.now).unwrap();
        let ev = air.run(5000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "danke!"));
    }

    #[test]
    fn sos_reaches_the_area_over_the_internet() {
        let mut air = Air::new(&["anna", "nachbar", "weit weg"], 244);
        let now = air.now;
        for r in &mut air.r {
            r.net_up(now);
        }
        air.r[0].net_area(50.11, 8.68);
        air.r[1].net_area(50.31, 8.68); // naechstes Feld noerdlich
        air.r[2].net_area(52.52, 13.40); // Berlin
        air.r[0].send_sos(50.11, 8.68, 20.0, 1, Some(80), now).unwrap();
        let ev = air.run(2000);
        assert!(ev[1].iter().any(|e| e.kind == RadioEventKind::Sos));
        assert!(!ev[2].iter().any(|e| e.kind == RadioEventKind::Sos));
    }

    #[test]
    fn quiet_and_hidden_never_use_the_internet() {
        let mut r = radio(1, "anna");
        r.net_up(1);
        assert!(r.net_is_up());
        r.set_protect(1);
        assert!(!r.net_is_up());
        r.net_up(2);
        assert!(!r.net_is_up());
        r.set_protect(0);
        r.net_up(3);
        assert!(r.net_is_up());
        r.net_down();
        assert!(!r.net_is_up());
    }

    #[test]
    fn browser_learns_the_bigger_chunk_from_hello() {
        let mut air = Air::new(&["browser", "handy"], 20);
        air.wires.push(((0, 101), (1, 100)));
        let now = air.now;
        air.r[0].link_up(101, 20, now); // Browser: kennt die Paketgroesse nicht
        air.r[1].link_up(100, 244, now); // Handy: ausgehandelt
        air.run(300);
        assert_eq!(air.r[0].links[&101].codec.chunk(), 244);
        assert_eq!(air.r[1].links[&100].codec.chunk(), 244);
        // spaeter noch groesser ausgehandelt: neues HELLO
        air.r[1].set_chunk(100, 509);
        air.run(300);
        assert_eq!(air.r[0].links[&101].codec.chunk(), 509);
    }

    #[test]
    fn rate_is_reported_after_a_bigger_transfer() {
        let mut air = Air::new(&["ich", "anna"], 244);
        air.connect(0, 1);
        air.run(200);
        let r = &mut air.r[0];
        let t = 1_796_601_700_000u64;
        for i in 0..40 {
            r.on_chunk(101, vec![0x05; 244], t + i * 10); // 9760 B in 390 ms
        }
        r.tick(t + 500);
        assert!(r.take_events().iter().all(|e| e.kind != RadioEventKind::LinkRate), "noch im Schub");
        r.tick(t + 1_500);
        let ev = r.take_events();
        let e = ev.iter().find(|e| e.kind == RadioEventKind::LinkRate).expect("rate");
        assert_eq!(e.link, 101);
        assert_eq!(e.msg_id, 9760 * 1000 / 390);
        // kleine Mengen melden nichts
        r.on_chunk(101, vec![0x05; 100], t + 5_000);
        r.tick(t + 7_000);
        assert!(r.take_events().iter().all(|e| e.kind != RadioEventKind::LinkRate));
    }

    #[test]
    fn lora_module_status_is_passed_on() {
        let mut air = Air::new(&["ich", "anna"], 244);
        air.connect(0, 1);
        air.run(200);
        let r = &mut air.r[0];
        r.take_events();
        // ein Stueck (ende-bit) mit STATUS: 23 % Sendezeit, 2 wartend, 5 aufgehoben
        r.on_chunk(101, vec![0x85, 0x03, 1, 23, 2, 5], 1_796_601_700_000);
        let ev = r.take_events();
        let e = ev.iter().find(|e| e.kind == RadioEventKind::LoraStatus).expect("status");
        assert_eq!(e.link, 101);
        assert_eq!(e.msg_id, 23 | 2 << 8 | 5 << 16);
    }

    #[test]
    fn hello_shows_neighbor() {
        let mut air = Air::new(&["ich", "anna"], 20);
        air.connect(0, 1);
        let ev = air.run(200);
        let n = ev[0].iter().find(|e| e.kind == RadioEventKind::Neighbor).expect("hello");
        assert_eq!(n.name, "anna");
        assert_eq!(n.key, air.r[1].key());
        assert!(n.handle.starts_with("anna#"));
        assert_eq!(n.logo_style, 6);
    }

    #[test]
    fn three_phones_in_a_row() {
        // ich -- ben -- anna ; ich und anna kennen sich, ben ist nur Relais
        let mut air = Air::new(&["ich", "ben", "anna"], 23);
        let (k0, k2) = (air.r[0].key(), air.r[2].key());
        air.r[0].add_contact(k2.clone()).unwrap();
        air.r[2].add_contact(k0.clone()).unwrap();
        air.connect(0, 1);
        air.connect(1, 2);
        air.run(500);
        let info = air.r[0].send_text(k2, "hallo anna, ueber ben".into(), air.now).unwrap();
        let ev = air.run(5000);
        let m = ev[2].iter().find(|e| e.kind == RadioEventKind::Message).expect("angekommen");
        assert_eq!(m.text, "hallo anna, ueber ben");
        // an ben uebergeben: unterwegs
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Handed && e.msg_id == info.msg_id));
        assert_eq!(m.key, k0);
        assert_eq!(m.hops, 2);
        assert!(ev[1].iter().all(|e| e.kind != RadioEventKind::Message), "relais liest nicht mit");
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Delivered && e.msg_id == info.msg_id));
        let id = m.msg_id;
        air.r[2].mark_read(id, air.now);
        let ev = air.run(5000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Read && e.msg_id == info.msg_id));
    }

    #[test]
    fn store_and_forward_when_peer_comes_later() {
        let mut air = Air::new(&["ich", "ben", "anna"], 182);
        let k2 = air.r[2].key();
        let k0 = air.r[0].key();
        air.r[0].add_contact(k2.clone()).unwrap();
        air.r[2].add_contact(k0).unwrap();
        air.connect(0, 1);
        air.run(300);
        air.r[0].send_text(k2, "bin vorgegangen".into(), air.now).unwrap();
        air.run(3000);
        // ben trifft spaeter anna
        air.connect(1, 2);
        let ev = air.run(5000);
        assert!(ev[2].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "bin vorgegangen"));
    }

    #[test]
    fn safe_report_and_search_over_relay() {
        let mut air = Air::new(&["ich", "ben", "anna"], 183);
        air.connect(0, 1);
        air.connect(1, 2);
        air.run(500);
        let now = air.now;
        // anna meldet sich, mit grober position; ich kenne sie nicht als kontakt
        air.r[2].send_safe(1, 3, true, 50.11234, 8.68321, "anna weber".into(), now).unwrap();
        let ev = air.run(10_000);
        let s = ev[0].iter().find(|e| e.kind == RadioEventKind::Safe).expect("sicher");
        let p = s.payload.as_ref().unwrap();
        assert_eq!((p.text.as_str(), p.num, p.choice, s.key.clone()), ("anna weber", 1, 3, air.r[2].key()));
        assert!(p.acc_m >= 990.0, "nur grob");
        assert_eq!(s.text, "[sicher] anna weber");
        assert_eq!(air.r[0].safes().len(), 1);
        assert_eq!(air.r[1].safes().len(), 1, "auch das relais kennt sie");
        // suche: kommt bei anna als hinweis an
        let now = air.now;
        air.r[0].send_seek("Weber".into(), now).unwrap();
        assert!(air.r[0].send_seek("w".into(), now).is_err());
        let ev = air.run(10_000);
        let q = ev[2].iter().find(|e| e.kind == RadioEventKind::Seek).expect("suche");
        assert_eq!(q.payload.as_ref().unwrap().text, "Weber");
    }

    #[test]
    fn poll_photo_voice_and_sos_over_relay() {
        let mut air = Air::new(&["ich", "ben", "anna"], 182);
        let (k0, k2) = (air.r[0].key(), air.r[2].key());
        air.r[0].add_contact(k2.clone()).unwrap();
        air.r[2].add_contact(k0.clone()).unwrap();
        air.connect(0, 1);
        air.connect(1, 2);
        air.run(500);
        let now = air.now;
        let poll = Payload::poll(9, "wann los?".into(), vec!["jetzt".into(), "spaeter".into()]);
        air.r[0].send(k2.clone(), poll, now).unwrap();
        let rgba: Vec<u8> = (0..400 * 300).flat_map(|i| [(i % 400) as u8, (i / 400 % 256) as u8, 90, 255]).collect();
        let foto = ct::image_from_rgba(rgba, 400, 300, 80, 16, true, 1.0, 0.0, false).unwrap();
        let fi = air.r[0].send(k2.clone(), foto.clone(), now).unwrap();
        assert!(fi.wire_bytes > 200, "foto braucht mehrere rahmen");
        let pcm: Vec<i16> = (0..16_000).map(|i| ((i as f32 * 0.11).sin() * 9000.0) as i16).collect();
        air.r[0].send(k2.clone(), ct::voice_encode(pcm, 8000, ct::VOICE_1200).unwrap(), now).unwrap();
        air.r[2].send_sos(50.11, 8.68, 15.0, 1, None, now).unwrap();
        let ev = air.run(15_000);
        let got: Vec<_> = ev[2].iter().filter(|e| e.kind == RadioEventKind::Message).collect();
        assert_eq!(got.len(), 3, "{got:?}");
        assert!(got.iter().any(|e| e.text == "[umfrage] wann los?"));
        let img = got.iter().find_map(|e| e.payload.clone().filter(|p| p.kind == PayloadKind::Image)).unwrap();
        assert_eq!(img.shades, foto.shades);
        let v = got.iter().find_map(|e| e.payload.clone().filter(|p| p.kind == PayloadKind::Voice)).unwrap();
        assert_eq!(v.num, 2000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Delivered && e.msg_id == fi.msg_id));
        // SOS kommt bei allen an, auch beim Relais, mit Absender
        for i in [0, 1] {
            let s = ev[i].iter().find(|e| e.kind == RadioEventKind::Sos).expect("sos");
            assert_eq!(s.key, k2);
            assert!((s.payload.as_ref().unwrap().lat - 50.11).abs() < 1e-6);
        }
    }

    #[test]
    fn bad_keys_are_errors() {
        let mut r = radio(1, "x");
        assert!(r.add_contact("zz".into()).is_err());
        assert!(r.send_text("00".repeat(32), "x".into(), 0).is_err() || r.add_contact("00".repeat(32)).is_err());
        assert!(Radio::new(vec![1; 5], "x".into(), 0, 0).is_err());
        assert_eq!(new_secret().len(), 32);
        let a = radio(1, "a");
        let b = radio(2, "b");
        assert!(a.should_connect(b.adv_name()) ^ b.should_connect(a.adv_name()));
        // verschuettet: name in grossbuchstaben, der andere verbindet immer
        let mut a = a;
        a.set_buried(true);
        assert_eq!(a.adv_name(), a.adv_name().to_uppercase());
        assert!(b.should_connect(a.adv_name()));
        assert!(!a.should_connect(b.adv_name()));
    }
}

/// Groessen einer gesendeten Nachricht.
#[derive(Clone, Debug)]
pub struct SendInfo {
    pub msg_id: u32,
    pub text_bytes: u32,
    pub packed_bytes: u32,
    /// Bytes auf der Luft inkl. Kopf, Hinweis, Tag.
    pub wire_bytes: u32,
}

/// Bytes nach og-pack (fuer die Anzeige beim Tippen).
#[frb(sync)]
pub fn packed_size(text: String) -> u32 {
    og_core::pack::sizes(&text).1 as u32
}

#[frb(init)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}
