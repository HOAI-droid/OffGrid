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
use og_core::link::{self, Hello, Intro, LinkCodec, Packet, Trust};
use og_core::mesh::{Action, Config, Event, LinkId, Node, RxInfo};
use rand_core::{OsRng, RngCore};
use og_core::card::Card;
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
    /// Nachbar hat sich vorgestellt (HELLO, bei neuen Versionen mit gepruefter
    /// Unterschrift), siehe `trust`.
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
    /// Jemand hat meinen Kontakt-Link benutzt: `key`, jetzt Kontakt. Name und Logo
    /// folgen als `Message` mit [crate::api::content::PayloadKind::Hello].
    LinkContact,
    /// Nach einem Umzug: meine Nachricht `msg_id` in `group` hat jetzt die Nummer
    /// `time_s`.
    GroupRenumbered,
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
    /// so viele von `yes` sind meine Kontakte (alle Stimmen sind unterschrieben)
    pub yes_known: u32,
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
    /// Bei `Neighbor`: 0 hat sich ausgewiesen, 1 weist sich nicht aus (LoRa-Modul),
    /// 2 aeltere Version (Notrufe gehen, normale Nachrichten nicht).
    pub trust: u8,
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
            trust: 0,
        }
    }
}

struct LinkState {
    codec: LinkCodec,
    /// Vorstellung und Nachweis; erst danach ([Self::up]) laufen Nachrichten
    intro: Intro,
    up: bool,
    /// zuletzt der App gemeldet (Schluessel, Name, Logo, trust)
    told: Option<(PublicId, String, [u8; 2], u8)>,
    /// Vorstellung wiederholen, wenn nichts zurueckkommt: wann, wie oft schon
    ask_at: u64,
    asked: u32,
    /// Internet-Marken, auf die der Nachbar ueber mich hoeren will
    wants: Vec<[u8; 8]>,
    /// meine Marken, die er schon hat
    gave: Vec<[u8; 8]>,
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
    fn new(codec: LinkCodec, now: u64) -> Self {
        let mut nonce = [0u8; 8];
        OsRng.fill_bytes(&mut nonce);
        Self {
            codec,
            intro: Intro::new(nonce),
            up: false,
            told: None,
            ask_at: now + ASK_MS,
            asked: 0,
            wants: vec![],
            gave: vec![],
            rssi: -70,
            rx_start: 0,
            rx_last: 0,
            rx_bytes: 0,
        }
    }

    /// Gegenseite hat sich ausgewiesen (also ein Handy mit dieser Version).
    fn proved(&self) -> bool {
        self.up && self.told.as_ref().is_some_and(|t| t.3 == 0)
    }

    /// Kanal ohne einzelne Gegenseite (Meshtastic).
    fn shared(&self) -> bool {
        self.up && self.told.is_none()
    }

    fn uplink(&self) -> bool {
        self.proved() && self.intro.peer().is_some_and(|h| h.uplink)
    }
}

/// Keine Antwort auf mein HELLO: nach 2, 4, 8 ... s noch einmal.
const ASK_MS: u64 = 2_000;
const ASK_MAX: u32 = 6;

/// Bytes auf der Luft fuer einen verschluesselten Inhalt: Kopf 10, Schloss 8,
/// Tag 16; grosse Inhalte in Stuecken mit eigenem Kopf und Schloss.
fn wire_size(body: usize) -> u32 {
    use og_core::wire::{FRAG_ROOM_LOCKED, HEADER_LEN, MAX_FRAME};
    let sealed = body + crypto::OVERHEAD;
    if HEADER_LEN + sealed <= MAX_FRAME {
        return (HEADER_LEN + sealed) as u32;
    }
    let parts = sealed.div_ceil(FRAG_ROOM_LOCKED);
    (sealed + parts * (MAX_FRAME - FRAG_ROOM_LOCKED)) as u32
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
    /// Werbe-Kennung, mit der ich gerade werbe (wechselt stuendlich)
    adv: [u8; 3],
    /// Kontakte aus einem Link: wann ich mich zuletzt vorgestellt habe
    introduced: BTreeMap<PublicId, u64>,
}

const HOUR_MS: u64 = 3_600_000;
const DAY_MS: u64 = 24 * HOUR_MS;
/// Kontakt aus einem Link antwortet nicht: so oft hoechstens neu vorstellen
/// (und erst, wenn die letzte Vorstellung nicht mehr unterwegs ist).
const INTRODUCE_MS: u64 = HOUR_MS;

/// Verbindungen ab hier sind der Internet-Weg (keine BLE-Stuecke).
const NET_BASE: LinkId = 0xF000_0000;
/// So viele Gegenstellen im Internet merkt sich der Kern gleichzeitig.
const NET_PEERS_MAX: usize = 64;

/// Antwort-Marken bleiben so lange abonniert, wie Relays etwas aufheben.
const REPLY_KEEP_MS: u64 = 24 * 3_600_000;
const REPLY_MAX: usize = 100;
/// Hoechstens so viele Marken abonnieren (Relays begrenzen das ebenfalls).
const NET_TAGS_MAX: usize = 400;
/// Marken fremder Nachrichten merken (Bruecke).
const NET_OF_MAX: usize = 4096;
/// Marken spaetestens so oft neu berechnen.
const NET_TAGS_MS: u64 = 10 * 60_000;

#[frb(ignore)]
struct Net {
    up: bool,
    /// Fotos und Sprache auch uebers Internet
    bulk: bool,
    area: Option<(i32, i32)>,
    /// virtuelle Verbindungen: Antwort-Marke der Gegenstelle, zuletzt benutzt
    peers: BTreeMap<LinkId, (String, u64)>,
    next: LinkId,
    /// Rahmen fuer die Relays: (Empfaenger-Marke, Rahmen)
    out: Vec<(String, Vec<u8>)>,
    /// schon hinausgegeben (Ziel, Art, ID): Wiederholungen liegen ohnehin auf dem Relay
    sent: VecDeque<(String, u8, [u8; 4])>,
    /// Marke, die ein Nachbar zu einer Nachricht mitgegeben hat: nur die beiden
    /// Gespraechspartner koennen sie berechnen, wer weitergibt, muss sie kennen
    of: BTreeMap<[u8; 4], [u8; 8]>,
    of_order: VecDeque<[u8; 4]>,
    /// Antwort-Marken, auf die ich hoere, bis wann
    replies: Vec<(String, u64)>,
    /// etwas hat sich geaendert: Marken neu berechnen
    dirty: bool,
    checked: u64,
    /// aktuelles Abo und seine Nummer
    tags: Vec<String>,
    rev: u32,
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
            of: BTreeMap::new(),
            of_order: VecDeque::new(),
            replies: vec![],
            dirty: true,
            checked: 0,
            tags: vec![],
            rev: 0,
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
        yes_known: m.yes_known,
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
        let hello = Hello {
            key: id.public(),
            logo,
            profile_version: 1,
            name,
            max_write: 0,
            proto: link::PROTO,
            uplink: false,
            nonce: None,
        };
        let adv = id.public().node_id().0;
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
            adv,
            introduced: BTreeMap::new(),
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

    /// Name fuer die BLE-Werbung, z. B. `og1b6e01`. Er wechselt zu jeder vollen
    /// Stunde, damit man das Handy nicht daran wiedererkennt. Nur im
    /// Verschuettet-Modus ist er fest und in Grossbuchstaben (`OG9B6E01`):
    /// dann soll man gefunden werden.
    #[frb(sync)]
    pub fn adv_name(&mut self, now_ms: u64) -> String {
        if self.buried {
            return link::adv_name_buried(self.node.node_id().0);
        }
        self.adv = crypto::adv_id(self.node.identity(), (now_ms / HOUR_MS) as u32);
        link::adv_name(self.adv)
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
        self.net.dirty = true;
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
        self.uplink_changed();
        self.pump();
    }

    /// Nachbarn sagen, ob sie ihre Post ueber mich aus dem Internet holen koennen.
    fn uplink_changed(&mut self) {
        self.net.dirty = true;
        let ids: Vec<_> = self.links.iter().filter(|(_, l)| !l.up || l.proved()).map(|(&i, _)| i).collect();
        for i in ids {
            self.greet(i);
        }
    }

    /// Mein HELLO (neu) an eine Verbindung, mit PROOF, wenn sich mein Profil
    /// geaendert hat.
    fn greet(&mut self, link: LinkId) {
        let Some(l) = self.links.get_mut(&link) else { return };
        let h = Hello { max_write: max_write(l.codec.chunk() as u32), uplink: self.net.up, ..self.hello.clone() };
        let ps = l.intro.hello(self.node.identity(), &h);
        for p in ps {
            for data in l.codec.split(&p) {
                self.out.push((0, Chunk { link, data }));
            }
        }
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
        self.uplink_changed();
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
        self.net.dirty = true;
    }

    /// Marken, die ich bei den Relays abonniere: je Kontakt eine (nur wir beide
    /// koennen sie berechnen), je Gruppe eine, die meiner Nachbarn ohne Internet
    /// (Bruecke) und die Gebietsfelder um mich herum; heute und gestern.
    #[frb(sync)]
    pub fn net_tags(&mut self, now_ms: u64) -> Vec<String> {
        self.now = self.now.max(now_ms);
        self.net.dirty = true;
        self.refresh_tags();
        self.net.tags.clone()
    }

    /// Nummer des Abos: aendert sie sich, [Self::net_tags] neu abonnieren.
    #[frb(sync)]
    pub fn net_rev(&self) -> u32 {
        self.net.rev
    }

    /// Marken, unter denen Post fuer mich liegt.
    fn my_tags(&self) -> Vec<[u8; 8]> {
        let mut v = self.node.net_inbox(self.now);
        v.extend(self.groups.net_inbox(self.now));
        v
    }

    /// Abo und die Marken bei den Nachbarn auf den neuesten Stand bringen.
    fn refresh_tags(&mut self) {
        let now = self.now;
        let day = |t: u64| t / DAY_MS;
        if !self.net.dirty && day(now) == day(self.net.checked) && now < self.net.checked + NET_TAGS_MS {
            return;
        }
        self.net.dirty = false;
        self.net.checked = now;
        let mine = self.my_tags();
        // Nachbarn mit Internet holen meine Post mit, solange ich selbst keins habe
        let ask = !self.net.up && self.protect == 0;
        let give = if ask { &mine[..mine.len().min(link::NET_TAGS_MAX)] } else { &[] };
        for (&id, l) in &mut self.links {
            let want = if l.uplink() { give } else { &[] };
            if l.proved() && l.gave != want {
                l.gave = want.to_vec();
                for data in l.codec.split(&Packet::NetTags(l.gave.clone())) {
                    self.out.push((1, Chunk { link: id, data }));
                }
            }
        }
        self.net.replies.retain(|(_, until)| *until > now);
        let mut tags: Vec<String> = mine.iter().map(|t| hex(t)).collect();
        if let Some((y, x)) = self.net.area {
            for d in [day(now) as u32, (day(now) as u32).saturating_sub(1)] {
                for dy in -1..=1 {
                    for dx in -1..=1 {
                        tags.push(nostr::area_tag((y + dy, x + dx), d));
                    }
                }
            }
        }
        tags.extend(self.net.replies.iter().map(|(t, _)| t.clone()));
        tags.extend(self.links.values().flat_map(|l| l.wants.iter().map(|t| hex(t))));
        tags.truncate(NET_TAGS_MAX);
        tags.sort();
        tags.dedup();
        if tags != self.net.tags {
            self.net.tags = tags;
            self.net.rev = self.net.rev.wrapping_add(1);
        }
    }

    /// Unter welchen Marken gehoert diese Nachricht ins Internet? Die eine, die
    /// der Absender mitgegeben hat, und die meines eigenen Kontakts. Ohne beides
    /// (z. B. nach einem Weg ueber LoRa) bleibt sie im Funknetz.
    fn tags_of(&self, h: &Header) -> Vec<[u8; 8]> {
        if !matches!(h.kind, Kind::Data | Kind::Frag) || h.dst == NodeId::BROADCAST || h.dst == NodeId::REVERSE {
            return vec![];
        }
        let mut v: Vec<[u8; 8]> = self.net.of.get(&h.msg_id).copied().into_iter().collect();
        let own = self.node.net_tag(h.dst, self.now).or_else(|| self.groups.net_tag_of(h.dst, self.now));
        v.extend(own.filter(|t| !v.contains(t)));
        v
    }

    /// Marke, unter der die Antwort auf etwas unter `tag` zu mir kommt.
    fn reply_to(&mut self, tag: &str) -> String {
        let t = nostr::unhex8(tag);
        if let Some(r) = t.and_then(|t| self.node.net_reply(&t, self.now)) {
            return hex(&r);
        }
        // Gruppe: alle hoeren ohnehin auf dieselbe Marke
        if t.is_some_and(|t| self.groups.net_inbox(self.now).contains(&t)) {
            return tag.to_string();
        }
        let r = hex(&crypto::reply_tag(self.node.identity(), tag.as_bytes()));
        let until = self.now + REPLY_KEEP_MS;
        match self.net.replies.iter_mut().find(|(t, _)| *t == r) {
            Some(e) => e.1 = until,
            None => {
                if self.net.replies.len() >= REPLY_MAX {
                    self.net.replies.remove(0);
                }
                self.net.replies.push((r.clone(), until));
                self.net.dirty = true;
            }
        }
        r
    }

    /// Fertige Ereignisse fuer die Relays (`["EVENT", ...]`).
    #[frb(sync)]
    pub fn net_take(&mut self, now_s: u64) -> Vec<String> {
        let mut by: Vec<(String, Vec<Vec<u8>>)> = vec![];
        for (tag, frame) in std::mem::take(&mut self.net.out) {
            match by.iter_mut().find(|(t, _)| *t == tag) {
                Some((_, v)) => v.push(frame),
                None => by.push((tag, vec![frame])),
            }
        }
        let mut out = vec![];
        for (tag, frames) in by {
            let reply = self.reply_to(&tag);
            for b in nostr::batches(frames) {
                out.push(nostr::event(&tag, &reply, &b, now_s));
            }
        }
        self.refresh_tags();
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
        // Standort-Staende haben denselben Vorrang wie Fotos, sind aber winzig
        let small = h.kind == Kind::Data && frame.len() <= 200;
        if !self.net.bulk && h.prio == Prio::BACKGROUND && !small {
            return;
        }
        let tags: Vec<String> = if h.dst == NodeId::BROADCAST {
            let cell = self.net.area.filter(|_| area);
            cell.map(|c| nostr::area_tag(c, (self.now / DAY_MS) as u32)).into_iter().collect()
        } else if h.dst == NodeId::REVERSE {
            self.net.peers.get(&link).map(|(t, _)| t.clone()).into_iter().collect()
        } else {
            self.tags_of(&h).iter().map(|t| hex(t)).collect()
        };
        for tag in tags {
            let k = (tag.clone(), h.kind as u8, h.msg_id);
            if self.net.sent.contains(&k) {
                continue;
            }
            if self.net.sent.len() >= 4096 {
                self.net.sent.pop_front();
            }
            self.net.sent.push_back(k);
            self.net.out.push((tag, frame.to_vec()));
        }
    }

    /// Soll Bluetooth werben? Im Schutzmodus nicht – ausser verschuettet,
    /// dann muss man gefunden werden.
    #[frb(sync)]
    pub fn advertises(&self) -> bool {
        self.buried || self.protect == 0
    }

    /// Soll ich mich mit dem Geraet mit diesem Werbe-Namen verbinden?
    /// (Nur einer von beiden baut die Verbindung auf; zu Verschuetteten
    /// verbindet sich jeder, sie selbst verbinden nie.) Verglichen wird mit dem
    /// Namen, unter dem ich gerade werbe ([Self::adv_name]).
    #[frb(sync)]
    pub fn should_connect(&self, peer_adv_name: String) -> bool {
        // wer nicht wirbt, wird nicht gefunden: dann baue ich selbst auf
        if !self.advertises() {
            return link::parse_adv_name(&peer_adv_name).is_some();
        }
        link::should_connect_to(self.adv, self.buried, &peer_adv_name)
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
        let ids: Vec<_> = self.links.iter().filter(|(_, l)| !l.shared()).map(|(&i, _)| i).collect();
        for id in ids {
            self.greet(id);
        }
    }

    #[frb(sync)]
    pub fn add_contact(&mut self, key: String) -> anyhow::Result<()> {
        let k = peer_key(&key)?;
        self.node.add_contact(k);
        self.net.dirty = true;
        Ok(())
    }

    // ------------------------------------------------------------ kontakt-link

    /// Meine Kontakt-Karte fuer Link und QR-Code. `renew`: neue Einladung, alle
    /// bisherigen Links gelten dann nicht mehr.
    #[frb(sync)]
    pub fn my_card(&mut self, renew: bool) -> String {
        let invite = self.node.my_invite(renew);
        self.net.dirty = true;
        Card { key: self.hello.key, invite, logo: self.hello.logo, name: self.name.clone() }.encode()
    }

    /// Kontakt aus einer Karte ([crate::api::transfer::read_card]) aufnehmen und
    /// mich ihm vorstellen.
    #[frb(sync)]
    pub fn link_contact(&mut self, code: String, now_ms: u64) -> anyhow::Result<()> {
        self.now = now_ms;
        let c = Card::find(&code).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        anyhow::ensure!(c.key != self.hello.key, "eigener link");
        self.node.link_contact(c.key, c.invite);
        self.net.dirty = true;
        self.introduce(c.key);
        self.pump();
        Ok(())
    }

    /// Kontakte aus Links, die sich noch nicht gemeldet haben (Schluessel, Hex).
    #[frb(sync)]
    pub fn link_waiting(&self) -> Vec<String> {
        self.node.link_waiting().iter().map(|k| hex(&k.0)).collect()
    }

    fn introduce(&mut self, to: PublicId) {
        self.introduced.insert(to, self.now);
        let c = Content::Contact { key: self.hello.key, logo: self.hello.logo, name: self.name.clone(), flags: 0 };
        let _ = self.node.send(&to, &c, self.now);
    }

    /// Wann ich mich diesem Kontakt wieder vorstelle (None: er ist noch dran).
    fn introduce_at(&self, k: &PublicId) -> Option<u64> {
        let last = self.introduced.get(k).map_or(0, |t| t + INTRODUCE_MS);
        (self.protect == 0 && !self.node.sending_to(k)).then_some(last)
    }

    /// Nachricht nicht weiter versuchen (geloescht, bevor sie ankam).
    #[frb(sync)]
    pub fn cancel(&mut self, msg_id: u32) {
        self.node.cancel(msg_id.to_be_bytes());
    }

    /// Kontakt entfernen: seine privaten Nachrichten kommen nicht mehr an.
    #[frb(sync)]
    pub fn remove_contact(&mut self, key: String) -> anyhow::Result<()> {
        self.node.remove_contact(&peer_key(&key)?);
        self.net.dirty = true;
        self.pump();
        Ok(())
    }

    /// Kontakt blockieren oder wieder zulassen (Notrufe kommen immer an).
    #[frb(sync)]
    pub fn set_blocked(&mut self, key: String, on: bool) -> anyhow::Result<()> {
        self.node.set_blocked(peer_key(&key)?, on);
        self.net.dirty = true;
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
    /// `shared`: ein Kanal, auf dem viele zugleich funken (Meshtastic). Dort gibt
    /// es keine einzelne Gegenseite, also keine Vorstellung; Rahmen laufen sofort.
    #[frb(sync)]
    pub fn link_up(&mut self, link: u32, chunk: u32, shared: bool, now_ms: u64) {
        self.now = now_ms;
        // erst vorstellen; Nachrichten laufen, sobald feststeht, wer da ist ([Self::met])
        self.links.insert(link, LinkState::new(LinkCodec::new(chunk as usize), now_ms));
        if shared {
            if let Some(l) = self.links.get_mut(&link) {
                l.up = true;
            }
            self.node.link_up(link, now_ms);
            self.groups.nudge(now_ms);
        } else {
            self.greet(link);
        }
        self.pump();
    }

    /// Gegenseite steht fest (oder hat ein neues Profil): Verbindung frei geben und
    /// der App melden.
    fn met(&mut self, link: LinkId) {
        let Some(l) = self.links.get_mut(&link) else { return };
        let Some((h, trust)) = l.intro.known() else { return };
        let trust = match trust {
            Trust::Proved => 0u8,
            Trust::Unproved => 1,
            Trust::Outdated => 2,
        };
        let now = self.now;
        let told = Some((h.key, h.name.clone(), h.logo.to_bytes(), trust));
        if l.told != told {
            let mut e = RadioEvent::new(RadioEventKind::Neighbor);
            e.link = link;
            e.key = hex(&h.key.0);
            e.handle = h.key.handle(&h.name);
            e.fingerprint = h.key.fingerprint();
            e.logo_style = h.logo.style;
            e.logo_variant = h.logo.variant;
            e.name = h.name.clone();
            e.trust = trust;
            self.events.push(e);
            l.told = told;
        }
        self.net.dirty = true;
        if !l.up {
            l.up = true;
            if trust == 2 {
                self.node.link_up_old(link, now);
            } else {
                self.node.link_up(link, now);
            }
            // neuer Nachbar: Gruppen-Stand bald senden (Fehlendes kommt so nach)
            self.groups.nudge(now);
        }
        self.pump();
    }

    #[frb(sync)]
    pub fn set_chunk(&mut self, link: u32, chunk: u32) {
        if let Some(l) = self.links.get_mut(&link) {
            let grew = chunk as usize > l.codec.chunk();
            l.codec.set_chunk(chunk as usize);
            // groessere Pakete ausgehandelt: der Gegenseite sagen (HELLO neu)
            if grew && max_write(chunk) > 0 && !l.shared() {
                self.greet(link);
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
            if let Some((key, name, ..)) = l.told {
                e.key = hex(&key.0);
                e.name = name;
            }
            self.net.dirty = true;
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
                // schon bekannt und noch einmal dasselbe: ihr fehlt mein Nachweis
                let again = l.up && l.intro.peer() == Some(&h);
                let me = self.node.identity();
                let first = l.intro.on_hello(me, h.clone());
                let answer = first.or_else(|| if again { l.intro.prove_again(me) } else { None });
                for data in answer.iter().flat_map(|p| l.codec.split(p)) {
                    self.out.push((0, Chunk { link, data }));
                }
                self.met(link);
            }
            Some(Ok(Packet::Proof(sig))) if l.intro.on_proof(&self.hello.key, &sig) => self.met(link),
            Some(Ok(Packet::NetTags(tags))) if l.proved() => {
                l.wants = tags;
                self.net.dirty = true;
            }
            Some(Ok(p @ (Packet::Frame(_) | Packet::NetFrame(..)))) if l.up => {
                let f = match p {
                    Packet::NetFrame(tag, f) => {
                        self.net_note(&f, tag);
                        f
                    }
                    Packet::Frame(f) => f,
                    _ => return,
                };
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

    /// Marke zu einer Nachricht merken, die ein Nachbar mitgegeben hat.
    fn net_note(&mut self, frame: &[u8], tag: [u8; 8]) {
        let Ok((h, _)) = Header::decode(frame) else { return };
        if self.net.of.insert(h.msg_id, tag).is_none() {
            self.net.of_order.push_back(h.msg_id);
            if self.net.of_order.len() > NET_OF_MAX {
                if let Some(old) = self.net.of_order.pop_front() {
                    self.net.of.remove(&old);
                }
            }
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
            if !l.up && l.asked < ASK_MAX {
                due = due.min(l.ask_at);
            }
        }
        if self.net.dirty {
            due = now_ms;
        }
        for k in self.node.link_waiting() {
            due = due.min(self.introduce_at(&k).unwrap_or(u64::MAX));
        }
        // volle Stunde: neuer Werbe-Name, um Mitternacht (UTC) neue Marken
        due = due.min((now_ms / HOUR_MS + 1) * HOUR_MS);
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
        let mut ask = vec![];
        for (&link, l) in self.links.iter_mut() {
            if !l.up && l.asked < ASK_MAX && now_ms >= l.ask_at {
                l.asked += 1;
                l.ask_at = now_ms + (ASK_MS << l.asked);
                ask.push(link);
            }
        }
        for link in ask {
            self.greet(link);
        }
        self.node.tick(now_ms);
        for k in self.node.link_waiting() {
            if self.introduce_at(&k).is_some_and(|t| t <= now_ms) {
                self.introduce(k);
            }
        }
        // unsichtbar: kein Stand (er waere eine Lesebestaetigung), kein Nachreichen
        if self.protect < 2 {
            self.groups.tick(now_ms);
        }
        self.sync_channels(false);
        self.pump();
        self.refresh_tags();
    }

    #[frb(sync)]
    pub fn send_text(&mut self, to: String, text: String, now_ms: u64) -> anyhow::Result<SendInfo> {
        self.now = now_ms;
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
            wire_bytes: wire_size(body),
        })
    }

    /// Sticker aus dem eingebauten Katalog: 1 Byte Inhalt.
    #[frb(sync)]
    pub fn send_sticker(&mut self, to: String, sticker: u8, now_ms: u64) -> anyhow::Result<SendInfo> {
        self.now = now_ms;
        let k = peer_key(&to)?;
        let c = Content::Sticker(sticker);
        let body = c.encode().len();
        let id = self.node.send(&k, &c, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(SendInfo { msg_id: u32::from_be_bytes(id), text_bytes: 0, packed_bytes: 1, wire_bytes: wire_size(body) })
    }

    /// Beliebiger Inhalt (Umfrage, Position, Foto, Sprache ...). Grosse Inhalte
    /// werden im Kern automatisch in Fragmente geteilt.
    #[frb(sync)]
    pub fn send(&mut self, to: String, payload: Payload, now_ms: u64) -> anyhow::Result<SendInfo> {
        self.now = now_ms;
        let k = peer_key(&to)?;
        let c = ct::to_content(&payload)?;
        let body = c.encode().len();
        let prio = ct::live_update(&payload).then(|| ct::live_prio(&payload));
        let id = self.node.send_as(&k, &c, prio, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(SendInfo {
            msg_id: u32::from_be_bytes(id),
            text_bytes: 0,
            packed_bytes: body as u32,
            wire_bytes: wire_size(body),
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
        self.now = now_ms;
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
        self.now = now_ms;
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
        self.now = now_ms;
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
        self.now = now_ms;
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
        self.now = now_ms;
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
        self.now = now_ms;
        anyhow::ensure!((-90.0..=90.0).contains(&lat) && (-180.0..=180.0).contains(&lon), "koordinate ungueltig");
        let id = self.node.send_sos(Position::from_degrees(lat, lon, acc_m, 0), code, battery, now_ms);
        // Unbekannte duerfen jetzt antworten: auf meine offene Marke hoeren
        self.net.dirty = true;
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
        self.now = now_ms;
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
        self.net.dirty = true;
        Ok(())
    }

    #[frb(sync)]
    pub fn mark_read(&mut self, msg_id: u32, now_ms: u64) {
        self.now = now_ms;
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

    /// Zustand fuer die Sicherungsdatei: ohne fremde Nachrichten, die dieses Handy
    /// nur weitertraegt; Gruppen gleichen auf dem neuen Handy zuerst ab.
    #[frb(sync)]
    pub fn backup_state(&mut self, now_ms: u64) -> Vec<u8> {
        self.node.extra = self.groups.encode_moved();
        self.node.save_own_state(now_ms)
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
        self.now = now_ms;
        let k = peer_key(&to)?;
        let inv = self.groups.invite(&group_id(&group)?).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        let c = Content::Invite(inv.encode());
        let body = c.encode().len();
        let id = self.node.send(&k, &c, now_ms).map_err(|e| anyhow::anyhow!("{e:?}"))?;
        self.pump();
        Ok(SendInfo { msg_id: u32::from_be_bytes(id), text_bytes: 0, packed_bytes: body as u32, wire_bytes: wire_size(body) })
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
        if ct::live_update(&payload) {
            // Zwischenstand: ohne Nummer, bleibt nicht im Verlauf der Gruppe
            self.now = now_ms;
            let data = c.encode();
            self.groups
                .send_live(&group_id(&group)?, &data, ct::live_prio(&payload), now_ms)
                .map_err(|e| anyhow::anyhow!("{e:?}"))?;
            self.pump();
            return Ok(SendInfo {
                msg_id: 0,
                text_bytes: 0,
                packed_bytes: data.len() as u32,
                wire_bytes: (10 + 134 + data.len()) as u32,
            });
        }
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
        let prio = match c.inner() {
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
        if !self.node.understands(link, frame) {
            return;
        }
        // ohne eigenes Internet: die Marke mitgeben, dann kann es der Naechste, der
        // welches hat, dort ablegen (er kann sie nicht selbst berechnen)
        let tag = match Header::decode(frame) {
            Ok((h, _)) if !self.net.up && self.protect == 0 => self.tags_of(&h).first().copied(),
            _ => None,
        };
        if let Some(l) = self.links.get_mut(&link).filter(|l| l.up) {
            let p = match tag.filter(|_| l.proved()) {
                Some(t) => Packet::NetFrame(t, frame.to_vec()),
                None => Packet::Frame(frame.to_vec()),
            };
            for data in l.codec.split(&p) {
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
                let _ = self.node.send_channel(o.ch, &o.body, o.prio, o.ttl_ms, self.now);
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
                GroupEvent::Renumbered { group, old, new } => {
                    let mut e = RadioEvent::new(RadioEventKind::GroupRenumbered);
                    e.group = hex(&group);
                    e.msg_id = old;
                    e.time_s = new as u64;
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
            self.net.dirty = true;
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
                    self.net.dirty = true;
                    let mut e = RadioEvent::new(RadioEventKind::SosContact);
                    e.key = hex(&key.0);
                    e
                }
                Event::LinkContact { key } => {
                    self.net.dirty = true;
                    let mut e = RadioEvent::new(RadioEventKind::LinkContact);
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
            self.r[a].link_up(la, self.chunk, false, now);
            self.r[b].link_up(lb, self.chunk, false, now);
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
            let now = self.now;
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
                let tags = self.r[i].net_tags(now);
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

    fn of(ev: &[RadioEvent], k: RadioEventKind) -> Vec<RadioEvent> {
        ev.iter().filter(|e| e.kind == k).cloned().collect()
    }

    /// Nie begegnet, nur Internet: Link oeffnen, schon koennen sich beide schreiben.
    #[test]
    fn contact_link_over_the_internet() {
        let mut air = Air::new(&["anna", "ben", "eve"], 180);
        let now = air.now;
        for r in &mut air.r {
            r.net_up(now);
        }
        air.run(500);
        let link = format!("https://example.org/k/#{}", air.r[0].my_card(false));
        assert_eq!(link, format!("https://example.org/k/#{}", air.r[0].my_card(false)), "bleibt gleich");
        let info = crate::api::transfer::read_card(link.clone()).unwrap();
        assert_eq!((info.key, info.name.as_str(), info.handle), (air.r[0].key(), "anna", air.r[0].handle()));
        let now = air.now;
        air.r[1].link_contact(link.clone(), now).unwrap();
        assert_eq!(air.r[1].link_waiting(), [air.r[0].key()]);
        assert!(air.r[0].link_contact(link, now).is_err(), "eigener link");
        let ev = air.run(4_000);
        let ben = air.r[1].key();
        assert_eq!(of(&ev[0], RadioEventKind::LinkContact)[0].key, ben);
        let hello = of(&ev[0], RadioEventKind::Message)[0].clone();
        let p = hello.payload.unwrap();
        assert_eq!((p.kind, p.text.as_str(), hello.key), (PayloadKind::Hello, "ben", ben.clone()));
        assert!(air.r[1].link_waiting().is_empty());
        assert!(ev[2].is_empty());
        let (anna, now) = (air.r[0].key(), air.now);
        air.r[0].send_text(ben, "hallo ben".into(), now).unwrap();
        air.r[1].send_text(anna, "hallo anna".into(), now).unwrap();
        let ev = air.run(4_000);
        for e in &ev[..2] {
            assert_eq!(of(e, RadioEventKind::Message).len(), 1);
            assert_eq!(of(e, RadioEventKind::Delivered).len(), 1);
        }
    }

    /// Der andere ist tagelang aus: die Vorstellung kommt trotzdem an.
    #[test]
    fn contact_link_keeps_trying_for_days() {
        let mut air = Air::new(&["anna", "ben"], 180);
        let code = air.r[0].my_card(false);
        let now = air.now;
        air.r[1].link_contact(code, now).unwrap();
        for _ in 0..30 {
            air.now += 2 * HOUR_MS;
            let now = air.now;
            air.r[1].tick(now);
            // danach ist Ruhe: kein Aufwachen im Takt
            let mut t = now;
            for _ in 0..5 {
                t = air.r[1].next_due(t).max(t + 1);
                air.r[1].tick(t);
            }
            assert!(t > now + 30_000, "wacht staendig auf: {}", t - now);
        }
        assert_eq!(air.r[1].link_waiting().len(), 1);
        air.connect(0, 1);
        let ev = air.run(20_000);
        assert_eq!(of(&ev[0], RadioEventKind::LinkContact).len(), 1);
        assert!(air.r[1].link_waiting().is_empty());
    }

    #[test]
    fn a_reply_in_a_group_names_its_author() {
        let mut air = Air::new(&["anna", "ben"], 180);
        contacts(&mut air, &[(0, 1)]);
        air.connect(0, 1);
        air.run(2_000);
        let now = air.now;
        let g = air.r[0].group_create("haus".into(), now);
        join_via_invite(&mut air, &g, 0, 1);
        let (anna, now) = (air.r[0].key(), air.now);
        let p = Payload { reply: Some(3), reply_key: anna.clone(), ttl: Some(60), ..Payload::plain("ja".into()) };
        air.r[1].group_send(g, p, now).unwrap();
        let ev = air.run(4_000);
        let m = of(&ev[0], RadioEventKind::GroupMessage)[0].payload.clone().unwrap();
        assert_eq!((m.reply, m.reply_key.as_str(), m.ttl), (Some(3), &anna[..8], Some(60)));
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
    fn a_shared_position_keeps_only_the_newest_state() {
        let mut air = Air::new(&["anna", "ben"], 180);
        contacts(&mut air, &[(0, 1)]);
        air.connect(0, 1);
        air.run(2_000);
        let (anna, ben, now) = (air.r[0].key(), air.r[1].key(), air.now);
        let at = |mode: u8, left: i32| Payload {
            num: 77,
            lat: 49.8731,
            lon: 8.6521,
            acc_m: 10.0,
            time_s: 1_796_003_640,
            nums: vec![left],
            mode,
            ..Payload::empty(PayloadKind::Live)
        };
        let live = |ev: &[RadioEvent], k: RadioEventKind| {
            of(ev, k).iter().map(|e| (e.msg_id, e.payload.clone().unwrap())).collect::<Vec<_>>()
        };
        // 1:1: Anfang, Antwort "verstanden", Zwischenstand
        air.r[0].send(ben, at(0, 3_600), now).unwrap();
        let ev = air.run(2_000);
        let l = live(&ev[1], RadioEventKind::Message);
        assert_eq!((l.len(), l[0].1.kind, l[0].1.num, l[0].1.nums[0]), (1, PayloadKind::Live, 77, 3_600));
        let now = air.now;
        air.r[1].send(anna.clone(), Payload { num: 77, choice: 2, ..Payload::empty(PayloadKind::Live) }, now).unwrap();
        let ev = air.run(2_000);
        assert_eq!(live(&ev[0], RadioEventKind::Message)[0].1.choice, 2);
        let (ben, now) = (air.r[1].key(), air.now);
        air.r[0].send(ben, at(1, 3_500), now).unwrap();
        let ev = air.run(2_000);
        assert_eq!(live(&ev[1], RadioEventKind::Message)[0].1.nums[0], 3_500);
        // gruppe: nur Anfang und Ende haben eine Nummer
        let now = air.now;
        let g = air.r[0].group_create("tour".into(), now);
        join_via_invite(&mut air, &g, 0, 1);
        let mut seqs = vec![];
        for p in [at(0, 3_400), at(1, 3_300), at(2, 3_200), Payload { num: 77, choice: 1, ..Payload::empty(PayloadKind::Live) }] {
            let now = air.now;
            air.r[0].group_send(g.clone(), p, now).unwrap();
            let ev = air.run(2_000);
            let l = live(&ev[1], RadioEventKind::GroupMessage);
            assert_eq!(l.len(), 1);
            seqs.push(l[0].0);
        }
        assert!(seqs[0] > 0 && seqs[1..3] == [0, 0] && seqs[3] == seqs[0] + 1, "{seqs:?}");
        // und nichts davon wird spaeter nachgereicht
        let ev = air.run(60_000);
        assert!(of(&ev[1], RadioEventKind::GroupMessage).is_empty());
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
        for (i, r) in air.r.iter().take(3).enumerate() {
            let gs = r.groups();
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
    fn the_relay_sees_a_different_tag_for_every_pair_and_day() {
        let mut air = Air::new(&["anna", "ben", "cara"], 244);
        contacts(&mut air, &[(0, 1), (0, 2), (1, 2)]);
        let now = air.now;
        for r in &mut air.r {
            r.net_up(now);
        }
        let k: Vec<_> = air.r.iter().map(|r| r.key()).collect();
        let mut days: Vec<std::collections::BTreeSet<String>> = vec![];
        for _ in 0..2 {
            air.relay.clear();
            air.got.iter_mut().for_each(|g| g.clear());
            for (a, b) in [(0, 1), (0, 2), (1, 2), (2, 0)] {
                let now = air.now;
                air.r[a].send_text(k[b].clone(), format!("{a}{b}"), now).unwrap();
            }
            let ev = air.run(3000);
            let got: Vec<usize> =
                ev.iter().map(|e| e.iter().filter(|e| e.kind == RadioEventKind::Message).count()).collect();
            assert_eq!(got, [1, 1, 2]);
            // 4 richtungen mit nachrichten, dazu quittungen auf den gegenrichtungen
            let tags: std::collections::BTreeSet<_> = air.relay.iter().map(|(x, _, _)| x.clone()).collect();
            assert_eq!(tags.len(), 6, "je paar und richtung eine marke");
            // die alte, aus der knoten-id ausrechenbare marke kommt nicht mehr vor
            days.push(tags);
            air.now += DAY_MS;
        }
        assert!(days[0].is_disjoint(&days[1]));
        // niemand sonst kann sie abonnieren: caras abo enthaelt nichts von anna <-> ben
        let now = air.now;
        let (a, b, c) = (air.r[0].net_tags(now), air.r[1].net_tags(now), air.r[2].net_tags(now));
        assert!(a.iter().all(|t| !b.contains(t) && !c.contains(t)));
        assert_eq!((a.len(), b.len(), c.len()), (4, 4, 4), "zwei kontakte, heute und gestern");
    }

    #[test]
    fn bridge_over_two_hops_and_never_without_a_tag() {
        // anna (internet) ... relay ... dora (internet) -- ben -- cara (beide ohne)
        let mut air = Air::new(&["anna", "ben", "cara", "dora"], 244);
        contacts(&mut air, &[(0, 2)]);
        air.connect(3, 1);
        air.connect(1, 2);
        let now = air.now;
        air.r[0].net_up(now);
        air.r[3].net_up(now);
        air.run(500);
        let (ka, now) = (air.r[0].key(), air.now);
        air.r[2].send_text(ka.clone(), "bin im keller".into(), now).unwrap();
        let ev = air.run(6000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "bin im keller"));
        // die quittung findet den weg zurueck (antwort-marke der bruecke)
        assert!(ev[2].iter().any(|e| e.kind == RadioEventKind::Delivered));
        // kam sie ohne marke an (z. B. ueber lora), geht sie nicht ins internet
        let n = air.relay.len();
        let mut fremd = radio(9, "fremd");
        fremd.add_contact(ka).unwrap();
        let to = peer_key(&air.r[0].key()).unwrap();
        fremd.node.send(&to, &Content::Text("ohne marke".into()), air.now).unwrap();
        let f = fremd.node.take_actions().into_iter().find_map(|a| match a {
            Action::Broadcast { frame, .. } => Some(frame),
            _ => None,
        });
        let now = air.now;
        air.r[3].link_up(55, 180, false, now);
        say(&mut air.r[3], 55, &Packet::Hello(Hello { proto: link::PROTO, nonce: None, ..hello_of(8, "lora") }), now);
        say(&mut air.r[3], 55, &Packet::Frame(f.unwrap()), now);
        air.run(2000);
        assert_eq!(air.relay.len(), n);
    }

    #[test]
    fn answer_to_an_sos_over_the_internet_without_being_contacts() {
        let mut air = Air::new(&["anna", "helfer"], 244);
        let now = air.now;
        for r in &mut air.r {
            r.net_area(50.11, 8.68);
            r.net_up(now);
        }
        air.r[0].send_sos(50.11, 8.68, 20.0, 1, None, now).unwrap();
        let ev = air.run(3000);
        let sos = ev[1].iter().find(|e| e.kind == RadioEventKind::Sos).expect("notruf");
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::SosHelp), "gehoert kommt zurueck");
        air.r[1].sos_contact(sos.key.clone()).unwrap();
        let now = air.now;
        air.r[1].send_text(sos.key.clone(), "wir sind unterwegs".into(), now).unwrap();
        let ev = air.run(3000);
        assert!(ev[0].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "wir sind unterwegs"));
        assert!(ev[1].iter().any(|e| e.kind == RadioEventKind::Delivered));
        let (kh, now) = (air.r[1].key(), air.now);
        air.r[0].send_text(kh, "danke".into(), now).unwrap();
        let ev = air.run(3000);
        assert!(ev[1].iter().any(|e| e.kind == RadioEventKind::Message && e.text == "danke"));
    }

    #[test]
    fn neighbours_get_my_tags_only_while_they_have_internet_and_i_do_not() {
        let mut air = Air::new(&["ich", "anna"], 244);
        contacts(&mut air, &[(0, 1)]);
        air.connect(0, 1);
        air.run(500);
        let wants = |air: &Air| air.r[1].links[&100].wants.len();
        assert_eq!(wants(&air), 0);
        let now = air.now;
        let rev = air.r[1].net_rev();
        air.r[1].net_up(now);
        air.run(500);
        assert_eq!(wants(&air), 2);
        assert_ne!(air.r[1].net_rev(), rev, "abo erneuern");
        let now = air.now;
        air.r[0].net_up(now);
        air.run(500);
        assert_eq!(wants(&air), 0);
        air.r[0].net_down();
        air.run(500);
        assert_eq!(wants(&air), 2);
        // leise: auch nicht ueber andere ins internet
        air.r[0].set_protect(1);
        air.run(500);
        assert_eq!(wants(&air), 0);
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
        air.r[0].link_up(101, 20, false, now); // Browser: kennt die Paketgroesse nicht
        air.r[1].link_up(100, 244, false, now); // Handy: ausgehandelt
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

    /// HELLO von Hand, wie eine fremde oder aeltere Gegenseite es schickt.
    fn say(r: &mut Radio, link: u32, p: &Packet, now: u64) {
        for c in LinkCodec::new(180).split(p) {
            r.on_chunk(link, c, now);
        }
    }

    fn hello_of(seed: u8, name: &str) -> Hello {
        Hello { proto: 1, ..radio(seed, name).hello }
    }

    fn sent(r: &mut Radio) -> Vec<Packet> {
        let mut c = LinkCodec::new(180);
        r.take_chunks().iter().filter_map(|d| c.push(&d.data)).map(|p| p.unwrap()).collect()
    }

    #[test]
    fn a_stranger_cannot_pass_as_a_contact() {
        let t = 1_796_601_600_000;
        let mut ich = radio(1, "ich");
        ich.add_contact(radio(2, "anna").key()).unwrap();
        ich.link_up(7, 180, false, t);
        // annas schluessel, anderer name, aber keine passende unterschrift
        let h = Hello { proto: link::PROTO, nonce: Some([9; 8]), ..hello_of(2, "betrueger") };
        say(&mut ich, 7, &Packet::Hello(h.clone()), t);
        let eve = Identity::from_secret([66; 32]);
        for p in [eve.sign(b"og/2/hello"), [0; 64]] {
            say(&mut ich, 7, &Packet::Proof(p), t);
        }
        assert!(ich.take_events().is_empty(), "nicht einmal angezeigt");
        // und bekommt auch keine nachrichten
        ich.send_text(radio(2, "anna").key(), "geheim".into(), t).unwrap();
        ich.tick(t + 50);
        assert!(sent(&mut ich).iter().all(|p| matches!(p, Packet::Hello(_) | Packet::Proof(_))));
        // ohne nachweis (wie ein lora-modul): sichtbar, aber gekennzeichnet
        ich.link_up(8, 180, false, t);
        say(&mut ich, 8, &Packet::Hello(Hello { nonce: None, ..h }), t);
        assert_eq!(ich.take_events()[0].trust, 1);
    }

    #[test]
    fn an_older_version_is_named_and_gets_only_emergencies() {
        let t = 1_796_601_600_000;
        let mut ich = radio(1, "ich");
        let anna = radio(2, "anna").key();
        ich.add_contact(anna.clone()).unwrap();
        ich.link_up(7, 180, false, t);
        say(&mut ich, 7, &Packet::Hello(hello_of(2, "anna")), t);
        let ev = ich.take_events();
        assert_eq!((ev[0].kind, ev[0].trust, ev[0].key.clone()), (RadioEventKind::Neighbor, 2, anna.clone()));
        sent(&mut ich);
        ich.send_text(anna, "hallo".into(), t).unwrap();
        ich.send_sos(50.0, 8.0, 10.0, 1, None, t).unwrap();
        ich.tick(t + 50);
        let kinds: Vec<_> = sent(&mut ich)
            .iter()
            .filter_map(|p| match p {
                Packet::Frame(f) => Some(Header::decode(f).unwrap().0.kind),
                _ => None,
            })
            .collect();
        assert!(kinds.contains(&Kind::Sos) && !kinds.contains(&Kind::Data), "{kinds:?}");
        assert!(ich.take_events().iter().all(|e| e.kind != RadioEventKind::Handed), "nicht als unterwegs anzeigen");
    }

    #[test]
    fn a_shared_channel_needs_no_introduction() {
        let t = 1_796_601_600_000;
        let (mut a, mut b) = (radio(1, "a"), radio(2, "b"));
        a.add_contact(b.key()).unwrap();
        b.add_contact(a.key()).unwrap();
        a.link_up(7, 232, true, t);
        b.link_up(7, 232, true, t);
        a.set_profile("anna".into(), 1, 1);
        a.set_chunk(7, 240);
        a.net_up(t);
        a.net_down();
        a.send_text(b.key(), "hallo".into(), t).unwrap();
        a.tick(t + 50);
        for c in a.take_chunks() {
            assert_eq!(c.data[1], 0x02, "nur Rahmen, ohne Marke");
            b.on_chunk(7, c.data, t + 60);
        }
        assert!(b.take_events().iter().any(|e| e.kind == RadioEventKind::Message));
    }

    #[test]
    fn a_lost_introduction_is_repeated() {
        let t = 1_796_601_600_000;
        for lost in 1..4 {
            let mut air = Air::new(&["ich", "anna"], 244);
            air.connect(0, 1);
            // bit 0: mein HELLO geht verloren, bit 1: ihres
            for (i, r) in air.r.iter_mut().enumerate() {
                if lost >> i & 1 == 1 {
                    r.take_chunks();
                }
            }
            let ev = air.run(7_000);
            for (i, e) in ev.iter().enumerate() {
                assert_eq!(e.iter().filter(|e| e.kind == RadioEventKind::Neighbor).count(), 1, "{lost}/{i}");
            }
        }
        // ihr nachweis geht verloren: sie kennt mich, ich sie nicht
        let mut air = Air::new(&["ich", "anna"], 244);
        air.connect(0, 1);
        let (a, b) = (sent(&mut air.r[0]), sent(&mut air.r[1]));
        say(&mut air.r[0], 101, &b[0], t);
        say(&mut air.r[1], 100, &a[0], t);
        sent(&mut air.r[1]); // weg
        let ev = air.run(7_000);
        for e in &ev {
            assert!(e.iter().any(|e| e.kind == RadioEventKind::Neighbor && e.trust == 0));
        }
        // niemand antwortet: irgendwann ist Ruhe
        let mut r = radio(1, "ich");
        r.link_up(7, 180, false, t);
        for k in 0..600 {
            r.tick(t + k * 1000);
        }
        assert_eq!(sent(&mut r).len(), 1 + ASK_MAX as usize);
    }

    #[test]
    fn a_new_name_reaches_the_neighbours_with_proof() {
        let mut air = Air::new(&["ich", "anna"], 100);
        air.connect(0, 1);
        air.run(500);
        air.r[1].set_profile("anna w".into(), 3, 7);
        let ev = air.run(500);
        let n: Vec<_> = ev[0].iter().filter(|e| e.kind == RadioEventKind::Neighbor).collect();
        assert_eq!(n.len(), 1);
        assert_eq!((n[0].name.as_str(), n[0].logo_style, n[0].trust), ("anna w", 3, 0));
    }

    #[test]
    fn hello_shows_neighbor() {
        let mut air = Air::new(&["ich", "anna"], 20);
        air.connect(0, 1);
        let ev = air.run(200);
        let n = ev[0].iter().find(|e| e.kind == RadioEventKind::Neighbor).expect("hello");
        assert_eq!((n.name.as_str(), n.trust), ("anna", 0));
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
    }

    #[test]
    fn the_advertised_name_changes_every_hour_except_when_buried() {
        let (mut a, mut b) = (radio(1, "a"), radio(2, "b"));
        let t = 1_796_601_600_000 / HOUR_MS * HOUR_MS;
        let mut names = std::collections::BTreeSet::new();
        for h in 0..48 {
            let (na, nb) = (a.adv_name(t + h * HOUR_MS), b.adv_name(t + h * HOUR_MS));
            assert_eq!(na, a.adv_name(t + h * HOUR_MS + HOUR_MS - 1), "innerhalb der stunde gleich");
            assert!(na < "og80".into() && na.starts_with("og"), "ff vorn gehoert lora-modulen");
            // genau einer von beiden baut auf
            assert!(a.should_connect(nb.clone()) ^ b.should_connect(na.clone()));
            names.insert(na);
        }
        assert!(names.len() >= 47, "{names:?}");
        let id = a.node.node_id().0;
        assert!(!names.contains(&link::adv_name(id)));
        // rechtzeitig aufwachen
        assert!(a.next_due(t + 5) <= t + HOUR_MS);
        // verschuettet: fest, in grossbuchstaben, der andere verbindet immer
        a.set_buried(true);
        let fixed = a.adv_name(t);
        assert_eq!(fixed, a.adv_name(t + 5 * HOUR_MS));
        assert_eq!(Some(fixed.clone()), buried_adv_name(a.key()));
        assert!(b.should_connect(fixed));
        let nb = b.adv_name(t);
        assert!(!a.should_connect(nb));
    }
}

/// Groessen einer gesendeten Nachricht.
#[derive(Clone, Debug)]
pub struct SendInfo {
    pub msg_id: u32,
    pub text_bytes: u32,
    pub packed_bytes: u32,
    /// Bytes auf der Luft inkl. Kopf, Schloss, Tag.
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
