//! Mesh-Knoten (PROTOKOLL.md, Abschnitt 3).
//!
//! Der Knoten ist eine reine Zustandsmaschine ohne eigene Uhr und ohne Funk:
//!
//! * empfangene Rahmen → [`Node::on_frame`]
//! * neuer / verlorener Nachbar → [`Node::link_up`] / [`Node::link_down`]
//! * regelmaessig (z. B. alle 50 ms) → [`Node::tick`]
//! * danach [`Node::take_actions`] auf den Transporten ausfuehren und
//!   [`Node::take_events`] an die Oberflaeche geben.
//!
//! Umgesetzt: gesteuertes Fluten mit Unterdrueckung, gelernte Wege, verborgener
//! Absender mit Rueckweg, Quittungen (zugestellt / gelesen), Speichern und
//! Weiterleiten bis 24 h mit Bereichsabgleich beim Treffen, Traceroute, signierter SOS.
//!
//! Grosse Nachrichten (> [`wire::MAX_FRAME`]) werden einmal als Ganzes
//! verschluesselt und dann in `Frag`-Rahmen geteilt. Jedes Fragment ist ein
//! eigener Rahmen mit eigener ID (wird einzeln gespeichert, weitergeleitet,
//! quittiert, wiederholt). "Zugestellt" gilt, wenn alle Fragmente quittiert sind.
//!
//! Noch offen: Kanaele im Mesh, Announce mit Faehigkeiten, Quittungen ebenfalls
//! speichern-und-weiterleiten.

use crate::card::Invite;
use crate::content::{Content, Live, Position, LIVE_TTL_MS};
use crate::crypto;
use crate::identity::{Identity, NodeId, PublicId};
use crate::store::{Store, Stored};
use crate::wire::{
    self, Ack, AckState, Bloom, Coming, Found, FragHead, Header, Kind, Mark, Prio, Reassembly,
    Safe, Seek, Sos, SosHelp, SyncMsg, SyncPart, Trace, TraceHop, Vote,
};
use crate::{Error, Result};
use rand_core::RngCore;
use std::collections::{BTreeMap, BTreeSet, HashMap, HashSet};

/// Kennung eines Nachbarn, vergeben vom Transport (BLE-Verbindung, LoRa = 0, ...).
pub type LinkId = u32;

/// Empfangsdaten eines Rahmens.
#[derive(Clone, Copy, Debug)]
pub struct RxInfo {
    pub rssi: i16,
    pub snr_q: i8,
    /// 0 ble, 1 wlan, 2 lora, 3 funk, 4 internet
    pub transport: u8,
}

impl Default for RxInfo {
    fn default() -> Self {
        Self {
            rssi: -80,
            snr_q: 20,
            transport: 0,
        }
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Action {
    /// An genau einen Nachbarn senden.
    Send { link: LinkId, frame: Vec<u8> },
    /// An alle Nachbarn senden (ausser dem, von dem der Rahmen kam).
    Broadcast {
        frame: Vec<u8>,
        except: Option<LinkId>,
    },
}

#[derive(Clone, Debug, PartialEq)]
pub enum Event {
    Message {
        from: PublicId,
        msg_id: [u8; 4],
        content: Content,
        hops: u8,
    },
    Delivered {
        msg_id: [u8; 4],
    },
    Read {
        msg_id: [u8; 4],
    },
    /// Eigene Nachricht hat dieses Handy verlassen: erstmals an `link`
    /// uebergeben (je Verbindung einmal). Ab hier ist sie unterwegs.
    Handed {
        msg_id: [u8; 4],
        link: LinkId,
    },
    Trace {
        msg_id: [u8; 4],
        hops: Vec<TraceHop>,
    },
    Sos {
        msg_id: [u8; 4],
        sos: Sos,
        hops: u8,
    },
    /// Neue oder neuere Sicherheitsmeldung (je Absender nur die neueste).
    Safe {
        msg_id: [u8; 4],
        safe: Safe,
        hops: u8,
    },
    /// Jemand sucht nach einem Namen.
    Seek {
        msg_id: [u8; 4],
        seek: Seek,
        hops: u8,
    },
    /// Ein Retter hat eine verschuettete Person gefunden (je Person nur einmal).
    Found {
        msg_id: [u8; 4],
        found: Found,
        hops: u8,
    },
    /// Neuer Punkt auf der Lagekarte.
    Mark {
        msg_id: [u8; 4],
        mark: Mark,
        hops: u8,
    },
    /// Neue oder geaenderte Stimme zu einem Punkt.
    Vote {
        msg_id: [u8; 4],
        vote: Vote,
        hops: u8,
    },
    /// Mein Notruf wurde von einem weiteren Handy angezeigt.
    SosHeard {
        sos: [u8; 4],
        /// verschiedene Handys bisher (ueber alle Wiederholungen)
        count: u32,
    },
    /// Jemand ist zu einem Notruf unterwegs (oder hat die Zeit geaendert).
    Coming {
        msg_id: [u8; 4],
        coming: Coming,
        hops: u8,
    },
    /// Ein bisher Unbekannter hat auf meinen Notruf geantwortet; er ist jetzt
    /// vorlaeufiger Kontakt (die Nachricht selbst folgt als `Message`).
    SosContact {
        key: PublicId,
    },
    /// Jemand hat meinen Kontakt-Link benutzt und ist jetzt Kontakt (die
    /// Nachricht selbst folgt als `Message`).
    LinkContact {
        key: PublicId,
    },
    /// Rahmen an einen abonnierten Kanal (Gruppe, siehe [`Node::set_channels`]).
    /// `body` ist der (bei grossen Nachrichten wieder zusammengesetzte) Rumpf,
    /// noch verschluesselt; das Oeffnen ist Sache der Gruppenschicht.
    Channel {
        ch: NodeId,
        msg_id: [u8; 4],
        body: Vec<u8>,
        hops: u8,
    },
}

/// Gefunden-Meldungen werden so lange gemerkt.
pub const FOUND_KEEP_MS: u64 = 3 * 24 * 3_600_000;
/// Hoechstens so viele Punkte auf der Lagekarte.
pub const MARK_MAX: usize = 4000;
/// Hoechstens so viele Stimmen je Punkt. Die meiner Kontakte zaehlen immer: nur
/// deren Zahl ist verlaesslich, fremde Schluessel kann sich jeder beliebig
/// viele anlegen.
pub const VOTERS_MAX: usize = 500;
/// Hoechstens so viele langlebige Inhalte (Punkte, Stimmen, Gefunden, "ich komme").
pub const LASTING_MAX: usize = 10_000;
/// Hoechstens so viele "ich komme" bzw. Gefunden-Meldungen.
pub const HELP_MAX: usize = 2000;
/// Hoechstens so viele gesehene Nachrichten merken.
pub const SEEN_MAX: usize = 100_000;
/// Notrufe bleiben so lange nach dem letzten Lebenszeichen (bzw. der Entwarnung)
/// sichtbar; so lange nimmt mein Notruf auch Antworten von Unbekannten an.
pub const SOS_KEEP_MS: u64 = 72 * 3_600_000;
/// Hoechstens so viele fremde Notrufe merken.
pub const SOS_MAX: usize = 500;
/// Jeder Knoten leitet hoechstens so viele "gehoert" je Notruf zurueck.
pub const SOS_HEARD_FWD_MAX: u8 = 20;
/// "Ich komme" gilt so lange.
pub const COMING_KEEP_MS: u64 = 24 * 3_600_000;
/// So oft raeumt [`Node::tick`] abgelaufene Eintraege weg.
pub const GC_EVERY_MS: u64 = 10_000;
/// So oft gehen gebremste Rahmen in einem Schub weiter.
pub const LATE_EVERY_MS: u64 = 1_000;
/// So weit darf die Uhr eines anderen vorgehen (Lagekarte, Gefunden).
pub const AHEAD_MAX_MS: u64 = 24 * 3_600_000;

/// Notruf mit allem, was dazu bekannt ist (eigener oder fremder).
#[derive(Clone, Debug)]
pub struct SosInfo {
    /// ID der neuesten Fassung
    pub msg_id: [u8; 4],
    /// neueste Fassung (Position, Akku, Zeit)
    pub sos: Sos,
    pub mine: bool,
    /// Zeit des ersten Notrufs dieser Reihe (Sekunden seit 1970)
    pub first_s: u32,
    /// so viele Fassungen bisher
    pub count: u32,
    pub hops: u8,
    /// eigener Notruf: so viele Handys haben ihn angezeigt
    pub heard: u32,
    /// Entwarnung ("ich bin in sicherheit") vom selben Absender, falls gesendet
    pub ended_s: Option<u32>,
    /// wer unterwegs ist, neueste zuerst
    pub coming: Vec<Coming>,
    /// zuletzt empfangen bzw. gesendet (ms)
    pub at: u64,
}

/// Fremder Notruf: neueste Fassung je Absender.
struct SosSeen {
    sos: Sos,
    msg_id: [u8; 4],
    first_s: u32,
    count: u32,
    hops: u8,
    at: u64,
}

/// Eigener Notruf (die laufende Reihe).
struct MySos {
    /// IDs der letzten Fassungen (fuer "gehoert")
    ids: Vec<[u8; 4]>,
    sos: Sos,
    first_s: u32,
    count: u32,
    at: u64,
    /// Node-IDs der Handys, die ihn angezeigt haben
    heard: BTreeSet<[u8; 3]>,
}

/// Punkt der Lagekarte mit gezaehlten Stimmen.
#[derive(Clone, Debug)]
pub struct MarkInfo {
    pub id: [u8; 4],
    pub mark: Mark,
    /// Bestaetigungen; wer den Punkt gesetzt hat, zaehlt als erste
    pub yes: u32,
    pub no: u32,
    /// davon von meinen Kontakten (nur diese Zahl kann niemand aufblaehen)
    pub yes_known: u32,
    /// meine Stimme, falls abgegeben (eigene Punkte: true)
    pub mine: Option<bool>,
    /// zuletzt bestaetigt (Sekunden seit 1970), sonst Zeit des Punkts
    pub last_yes_s: u32,
}

/// Inhalt, der laenger gilt als ein Rahmen im Speicher (24 h): wird bei Bedarf
/// unter neuer ID wieder in den Speicher gelegt, damit neue Nachbarn ihn bekommen.
struct Lasting {
    kind: Kind,
    prio: Prio,
    body: Vec<u8>,
    until: u64,
    /// bis dahin liegt eine Kopie im Speicher (oder wurde verdraengt)
    kept_until: u64,
}

/// Sicherheitsmeldungen werden so lange gemerkt (auch nach Ablauf im Speicher).
pub const SAFE_KEEP_MS: u64 = 7 * 24 * 3_600_000;
/// Hoechstens so viele Personen im Verzeichnis.
pub const SAFE_MAX: usize = 2000;
/// Auf eine Suche hin hoechstens so viele Meldungen erneut aussenden.
pub const SEEK_MAX_ANSWERS: usize = 3;
/// Dieselbe Meldung frühestens nach dieser Zeit wieder aussenden.
pub const ECHO_PAUSE_MS: u64 = 10 * 60_000;
/// Suchen leben im Netz eine Stunde.
pub const SEEK_TTL_MS: u64 = 3_600_000;

#[derive(Clone, Debug)]
pub struct Config {
    /// Speicher fuer fremde Nachrichten (Handy 2 MB, ESP32 256 kB).
    pub store_bytes: usize,
    /// Quittungen werden so lange gesammelt.
    pub ack_delay_ms: u64,
    /// Wartezeit vor dem Weiterleiten: Basis + Anteil nach Empfangsstaerke + Zufall.
    pub flood_base_ms: u64,
    pub flood_span_ms: u64,
    pub flood_jitter_ms: u64,
    /// Nach so vielen gehoerten Kopien anderer Knoten wird nicht mehr weitergeleitet.
    pub flood_suppress_after: u8,
    /// Ohne Zustellung nach dieser Zeit wird ein gelernter Weg verworfen und neu geflutet.
    pub retry_ms: u64,
    pub route_ttl_ms: u64,
    /// Lesebestaetigungen senden?
    pub read_receipts: bool,
    /// Fremde Nachrichten weiterleiten und fuer andere aufbewahren?
    /// (Schutzmodus "unsichtbar": nein, nur empfangen.)
    pub relay: bool,
    /// Sendebremse: so viele fremde Rahmen je Sekunde leitet dieses Handy von
    /// EINEM Nachbarn weiter (Notrufe ausgenommen), mit Vorrat fuer kurze Spitzen.
    /// Ein Handy, das das Netz flutet, bremst so nur sich selbst aus.
    pub relay_per_s: u32,
    pub relay_burst: u32,
    /// Notrufe desselben Absenders werden hoechstens so oft weitergeleitet
    /// (der Verschuettet-Modus wiederholt alle 10 Minuten).
    pub sos_gap_ms: u64,
    /// Empfangene Notrufe mit "gehoert" quittieren (Handys mit Bildschirm).
    pub sos_heard: bool,
    /// Zustellquittungen fuer Nachrichten an mich senden?
    pub send_acks: bool,
    /// Auf Personensuchen mit bekannten Meldungen antworten?
    pub answer_seeks: bool,
}

/// Schutzmodus (PROTOKOLL.md 3.6).
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Protect {
    /// alles wie gewohnt
    Normal,
    /// sendet nichts von selbst: keine Lesebestaetigungen, keine Antworten auf
    /// Suchen; leitet aber weiter und quittiert Zustellungen
    Quiet,
    /// nur empfangen: weder weiterleiten noch quittieren
    Hidden,
}

impl Config {
    pub fn set_protect(&mut self, p: Protect) {
        let (relay, acks, answers) = match p {
            Protect::Normal => (true, true, true),
            Protect::Quiet => (true, true, false),
            Protect::Hidden => (false, false, false),
        };
        self.relay = relay;
        self.send_acks = acks;
        self.answer_seeks = answers;
        self.read_receipts = p == Protect::Normal;
    }
}

impl Default for Config {
    fn default() -> Self {
        Self {
            store_bytes: 2 * 1024 * 1024,
            ack_delay_ms: 800,
            flood_base_ms: 30,
            flood_span_ms: 600,
            flood_jitter_ms: 60,
            flood_suppress_after: 3,
            retry_ms: 30_000,
            route_ttl_ms: 30 * 60_000,
            read_receipts: true,
            relay: true,
            send_acks: true,
            answer_seeks: true,
            relay_per_s: 20,
            relay_burst: 200,
            sos_gap_ms: 20_000,
            sos_heard: true,
        }
    }
}

/// Stimmen zu einem Punkt: Waehler -> (stimmt, zeit)
type Ballots = BTreeMap<PublicId, (bool, u32)>;

struct Meta {
    from: Option<LinkId>,
    dst: NodeId,
    kind: Kind,
    expires: u64,
    /// zuletzt weitergeleitet oder quittiert (fuer wiederholungen)
    last: u64,
    /// groesste gesehene Reichweite (Wiederholung mit groesserer: weiterstreuen)
    max: u8,
    /// Schloss der Nachricht: nur ein passender Nachweis quittiert sie
    lock: Option<[u8; 8]>,
}

/// Aus dem gemeinsamen Schluessel mit einem Kontakt abgeleitet, einmal berechnet.
#[derive(Clone, Copy)]
struct PeerKeys {
    shared: [u8; 32],
    ack: [u8; 32],
}

impl PeerKeys {
    fn new(me: &Identity, peer: &PublicId) -> Result<Self> {
        let shared = crypto::shared_secret(me, peer)?;
        Ok(Self {
            shared,
            ack: crypto::proof_key(&shared),
        })
    }
}

/// Von wem ein Rahmen an mich kommt und was ich dafuer zurueckgeben kann.
struct Origin {
    from: PublicId,
    keys: PeerKeys,
    /// Nachweis "gelesen"
    read: [u8; 8],
    /// Unbekannter, der sich mit meinem Kontakt-Link vorgestellt hat
    by_link: bool,
}

struct Pending {
    due: u64,
    frame: Vec<u8>,
    except: Option<LinkId>,
    /// Kopien von anderen Nachbarn waehrend der Wartezeit
    dups: u8,
}

struct Outgoing {
    dst: NodeId,
    sent_at: u64,
    retries: u8,
    /// Fragment einer grossen Nachricht (ID des Ganzen)
    group: Option<[u8; 4]>,
}

/// Eigene grosse Nachricht: welche Fragmente sind noch nicht quittiert?
struct GroupOut {
    open: BTreeSet<[u8; 4]>,
    sent_at: u64,
}

/// Grosse Nachricht an mich, noch unvollstaendig.
struct GroupIn {
    parts: Reassembly,
    prio: Prio,
    expires: u64,
    /// Absender, sobald ein Stueck ihn verraet
    from: Option<(PublicId, PeerKeys, bool)>,
    /// Stuecke von jemandem, den ich (noch) nicht kenne: sein Schluessel steht
    /// nur im ersten Stueck, das spaeter kommen kann
    wait: Vec<([u8; 4], Vec<u8>, LinkId)>,
}

impl GroupIn {
    fn new(prio: Prio, expires: u64) -> Self {
        Self {
            parts: Reassembly::default(),
            prio,
            expires,
            from: None,
            wait: vec![],
        }
    }

    fn bytes(&self) -> usize {
        self.parts.bytes() + self.wait.iter().map(|w| w.1.len()).sum::<usize>()
    }
}

/// Hoechstens so viele unvollstaendige grosse Nachrichten gleichzeitig / so viele Bytes.
const MAX_GROUPS_IN: usize = 64;
const MAX_GROUP_BYTES: usize = 64 * 1024;

/// Wiederholungen ohne Quittung: nach `retry_ms`, dann jeweils viermal so lange
/// Pause (30 s, 2 min, 8 min), hoechstens [`RETRY_GROWTH_MAX`]-mal `retry_ms`.
/// Schont die LoRa-Sendezeit und hilft beim Weitertragen, wenn der Empfaenger
/// erst spaeter in Reichweite kommt.
const MAX_RETRIES: u8 = 3;
/// Fragmente: mehr Versuche, denn ein einziges fehlendes Teil macht das Ganze unbrauchbar.
const MAX_RETRIES_FRAG: u8 = 8;
/// Laengste Pause zwischen zwei Wiederholungen, in `retry_ms`.
pub const RETRY_GROWTH_MAX: u64 = 16;

pub struct Node {
    me: Identity,
    public: PublicId,
    node_id: NodeId,
    contacts: Vec<PublicId>,
    /// Blockierte: ihre privaten Nachrichten oeffne und quittiere ich nicht,
    /// auch nicht als Antwort auf meinen Notruf.
    blocked: HashSet<PublicId>,
    /// Je Kontakt: gemeinsamer Schluessel und Schluessel fuer den Nachweis
    keys: HashMap<PublicId, PeerKeys>,
    /// Pruefsumme des zuletzt gesicherten Zustands
    saved_sum: Option<u64>,
    pub cfg: Config,
    rng: Box<dyn RngCore + Send + Sync>,
    links: BTreeSet<LinkId>,
    /// davon Nachbarn mit aelterem Funkformat: sie bekommen nur, was sie verstehen
    /// (Notrufe, Sicherheitsmeldungen, Suche, Punkte der Lagekarte)
    old_links: BTreeSet<LinkId>,
    seen: HashMap<[u8; 4], Meta>,
    store: Store,
    routes: HashMap<NodeId, (LinkId, u64)>,
    outbox: HashMap<[u8; 4], Outgoing>,
    delivered: BTreeSet<[u8; 4]>,
    read: BTreeSet<[u8; 4]>,
    /// Rahmen an mich, die ich annehmen konnte: Nachweis "gelesen" (daraus folgt
    /// "angekommen"). Was hier fehlt, wird nie quittiert.
    proofs: BTreeMap<[u8; 4], [u8; 8]>,
    /// empfangene nachrichten, die schon gelesen wurden
    read_in: BTreeSet<[u8; 4]>,
    /// fremde nachrichten, deren quittung hier durchkam: ihr nachweis (fuer
    /// verlorene quittungen)
    acked: BTreeMap<[u8; 4], [u8; 8]>,
    traces: BTreeSet<[u8; 4]>,
    groups_out: HashMap<[u8; 4], GroupOut>,
    groups_in: HashMap<[u8; 4], GroupIn>,
    /// fertige grosse Nachricht -> ID des letzten Fragments (fuer die Lesequittung)
    group_last: HashMap<[u8; 4], [u8; 4]>,
    /// je Nachbar: beim Abgleich schon geschickt (nichts doppelt)
    sync_sent: HashMap<LinkId, HashSet<[u8; 4]>>,
    /// Nachbarn (alte Version), denen wir unseren Bloom-Filter geschickt haben
    bloom_sent: HashSet<LinkId>,
    /// unser Token beim Eroeffnen des Abgleichs je Nachbar
    sync_open: HashMap<LinkId, u32>,
    pending: BTreeMap<[u8; 4], Pending>,
    acks: BTreeMap<LinkId, (u64, Vec<Ack>)>,
    actions: Vec<Action>,
    events: Vec<Event>,
    /// eigene Nachrichten (bzw. Ganzes bei Fragmenten), die schon an diese
    /// Verbindung gingen
    handed: BTreeSet<([u8; 4], LinkId)>,
    /// Sicherheitsmeldungen: neueste je Absender, mit Empfangszeit
    safes: HashMap<PublicId, (Safe, u64)>,
    /// geplante Wiederholungen auf eine Suche hin: (absender, zeit) -> faellig
    echo_due: BTreeMap<(PublicId, u32), u64>,
    /// zuletzt wiederholt: (absender, zeit) -> wann
    echoed: HashMap<(PublicId, u32), u64>,
    /// Gefunden: Person -> Meldung
    founds: HashMap<PublicId, Found>,
    /// Lagekarte: Punkt-ID -> Punkt
    marks: HashMap<[u8; 4], Mark>,
    /// selbst gesetzte Punkte
    my_marks: BTreeSet<[u8; 4]>,
    /// Stimmen: Punkt-ID -> (Waehler -> (stimmt, zeit))
    votes: HashMap<[u8; 4], Ballots>,
    /// langlebige Inhalte (Punkte, Stimmen, Gefunden), Schluessel = Inhalt
    lasting: HashMap<Vec<u8>, Lasting>,
    /// naechstes Aufraeumen (abgelaufene Eintraege entfernen)
    gc_at: u64,
    /// Sendebremse: Nachbar -> (Vorrat, zuletzt aufgefuellt)
    brake: HashMap<LinkId, (f64, u64)>,
    /// gebremst, aber gespeichert: geht spaeter im erlaubten Takt weiter
    late: HashMap<LinkId, BTreeSet<Late>>,
    /// naechster Schub aus [`Node::late`]
    late_at: u64,
    /// Notrufe: Absender -> zuletzt weitergeleitet
    sos_last: HashMap<PublicId, u64>,
    /// fremde Notrufe: Absender -> neueste Fassung
    soses: HashMap<PublicId, SosSeen>,
    /// eigener Notruf
    my_sos: Option<MySos>,
    /// "gehoert" je Notruf schon zurueckgeleitet
    heard_fwd: HashMap<[u8; 4], u8>,
    /// "ich komme": (notruf-absender, helfer) -> meldung
    comings: HashMap<(PublicId, PublicId), Coming>,
    /// an diese Kontakte geht der eigene Schluessel vor jeder Nachricht mit,
    /// bis sie antworten: Antwort auf einen Notruf ohne Kontakt (None) oder
    /// Kontakt-Link mit seiner Einladung
    intro_to: BTreeMap<PublicId, Option<Invite>>,
    /// Wievielter Kontakt-Link gerade gilt (0: noch nie einen gezeigt)
    invite_gen: u32,
    /// abonnierte Kanaele (Gruppen-Adressen)
    channels: BTreeSet<NodeId>,
    /// eigene Kanal-Rahmen: Rahmen-ID -> (ID des Ganzen, gesendet)
    chan_out: HashMap<[u8; 4], ([u8; 4], u64)>,
    /// Zustand der Schicht darueber (Gruppen), wird mit dem Abbild gesichert
    pub extra: Vec<u8>,
    /// Statistik
    pub forwarded: u64,
    /// von der Sendebremse aufgehalten (spaeter gesendet oder verworfen)
    pub braked: u64,
}

/// Gebremster Rahmen: (Vorrang, neueste zuerst, ID); der Inhalt liegt im Speicher.
type Late = (Prio, std::cmp::Reverse<u64>, [u8; 4]);

/// Rahmen fuer den Abgleich: (Rang, neueste zuerst, ID, Rahmen).
type SyncOut = (u8, std::cmp::Reverse<u64>, [u8; 4], Vec<u8>);

/// Groesste Zahl eigener IDs in einem Bereich, die als Liste statt als
/// Teilung mit Pruefsummen geht.
const SYNC_IDS_MAX: usize = 24;

/// Eigene IDs im Bereich `lo..=hi` (aus der sortierten Liste).
fn sync_range(have: &[u32], lo: u32, hi: u32) -> &[u32] {
    let a = have.partition_point(|&x| x < lo);
    let b = have.partition_point(|&x| x <= hi);
    &have[a..b.max(a)]
}

fn sync_count(ids: &[u32]) -> u16 {
    ids.len().min(u16::MAX as usize) as u16
}

/// Bereich `lo..=hi` beschreiben: wenige IDs als Liste, sonst geteilt in 16
/// mit Anzahl und Pruefsumme je Teil.
fn sync_split(have: &[u32], lo: u32, hi: u32) -> Vec<SyncPart> {
    let all = sync_range(have, lo, hi);
    if all.len() <= SYNC_IDS_MAX || (hi - lo) < 16 {
        return vec![SyncPart::Ids {
            hi,
            ids: all.to_vec(),
        }];
    }
    let kids = wire::sync_children(lo, hi)
        .into_iter()
        .map(|(a, b)| {
            let part = sync_range(have, a, b);
            (sync_count(part), wire::sync_fp(part))
        })
        .collect();
    vec![SyncPart::Split { hi, kids }]
}

/// Reihenfolge beim Abgleich: 0 SOS, 1 Hilfe/Sicherheit/Gefunden/Suche,
/// 2 Text, 3 Lagekarte, 4 Medien und Hintergrund.
fn sync_rank(frame: &[u8]) -> u8 {
    let Ok((h, _)) = Header::decode(frame) else {
        return 9;
    };
    match h.kind {
        Kind::Sos => 0,
        Kind::SosHelp | Kind::Safe | Kind::Found | Kind::Seek => 1,
        Kind::Data if h.prio != Prio::BACKGROUND => 2,
        Kind::Mark | Kind::Vote => 3,
        _ => 4,
    }
}

/// Aelter als `keep_ms`? Schuetzt davor, dass jemand eine alte, echt signierte
/// Meldung wieder abspielt. Ein Notruf mit vorgehender Uhr gilt dagegen immer:
/// lieber einer zu viel als einer zu wenig.
fn stale(time_s: u32, keep_ms: u64, now: u64) -> bool {
    now > time_s as u64 * 1000 + keep_ms
}

/// Zeit unglaubwuerdig weit in der Zukunft (bliebe sonst ewig stehen)?
fn ahead(time_s: u32, now: u64) -> bool {
    time_s as u64 * 1000 > now + AHEAD_MAX_MS
}

/// Schloss vor den Rumpf setzen: `[schloss 8][rumpf]`.
fn locked(ack_key: &[u8; 32], h: &Header, rest: &[u8]) -> Vec<u8> {
    let mut v = crypto::proofs(ack_key, h.msg_id, &h.aad(), rest)
        .lock
        .to_vec();
    v.extend_from_slice(rest);
    v
}

fn ttl_units(remaining_ms: u64) -> u8 {
    remaining_ms
        .div_ceil(wire::TTL_UNIT_MS)
        .clamp(1, wire::TTL_MAX_UNITS as u64) as u8
}

impl Node {
    pub fn new(me: Identity, rng: Box<dyn RngCore + Send + Sync>, cfg: Config) -> Self {
        let public = me.public();
        Self {
            node_id: public.node_id(),
            public,
            me,
            contacts: vec![],
            blocked: HashSet::new(),
            keys: HashMap::new(),
            proofs: BTreeMap::new(),
            saved_sum: None,
            cfg,
            rng,
            links: BTreeSet::new(),
            old_links: BTreeSet::new(),
            seen: HashMap::new(),
            store: Store::default(),
            routes: HashMap::new(),
            outbox: HashMap::new(),
            delivered: BTreeSet::new(),
            read: BTreeSet::new(),
            read_in: BTreeSet::new(),
            acked: BTreeMap::new(),
            traces: BTreeSet::new(),
            groups_out: HashMap::new(),
            groups_in: HashMap::new(),
            group_last: HashMap::new(),
            sync_sent: HashMap::new(),
            bloom_sent: HashSet::new(),
            sync_open: HashMap::new(),
            pending: BTreeMap::new(),
            handed: BTreeSet::new(),
            acks: BTreeMap::new(),
            actions: vec![],
            events: vec![],
            safes: HashMap::new(),
            echo_due: BTreeMap::new(),
            echoed: HashMap::new(),
            founds: HashMap::new(),
            marks: HashMap::new(),
            votes: HashMap::new(),
            my_marks: BTreeSet::new(),
            lasting: HashMap::new(),
            gc_at: 0,
            brake: HashMap::new(),
            late: HashMap::new(),
            late_at: 0,
            sos_last: HashMap::new(),
            soses: HashMap::new(),
            my_sos: None,
            heard_fwd: HashMap::new(),
            comings: HashMap::new(),
            intro_to: BTreeMap::new(),
            invite_gen: 0,
            channels: BTreeSet::new(),
            chan_out: HashMap::new(),
            extra: vec![],
            forwarded: 0,
            braked: 0,
        }
    }

    pub fn public(&self) -> PublicId {
        self.public
    }

    pub fn identity(&self) -> &Identity {
        &self.me
    }

    /// Derselbe Knoten frisch gestartet: gleicher Schluessel, gleiche
    /// Einstellungen und Kontakte, sonst leer (fuer Neustart-Tests).
    pub fn fresh(&self, rng: Box<dyn RngCore + Send + Sync>) -> Self {
        let mut n = Node::new(
            Identity::from_secret(self.me.secret_bytes()),
            rng,
            self.cfg.clone(),
        );
        n.contacts = self.contacts.clone();
        n.keys = self.keys.clone();
        n.blocked = self.blocked.clone();
        n
    }
    pub fn node_id(&self) -> NodeId {
        self.node_id
    }
    pub fn add_contact(&mut self, p: PublicId) {
        if !self.contacts.contains(&p) {
            self.contacts.push(p);
            if let Ok(k) = PeerKeys::new(&self.me, &p) {
                self.keys.insert(p, k);
            }
        }
    }

    fn peer_keys(&self, p: &PublicId) -> Result<PeerKeys> {
        match self.keys.get(p) {
            Some(k) => Ok(*k),
            None => PeerKeys::new(&self.me, p),
        }
    }

    // ------------------------------------------------ kontakt-link

    /// Einladung, die gerade gilt (None: noch nie einen Link gezeigt).
    fn invite(&self) -> Option<Invite> {
        (self.invite_gen > 0).then(|| crypto::invite(&self.me, self.invite_gen))
    }

    /// Einladung fuer meinen Kontakt-Link. `renew`: eine neue, die bisherigen
    /// Links gelten dann nicht mehr.
    pub fn my_invite(&mut self, renew: bool) -> Invite {
        if renew || self.invite_gen == 0 {
            self.invite_gen += 1;
        }
        self.invite().expect("mindestens 1")
    }

    /// Kontakt aus einem Link: bis er antwortet, geht mein Schluessel (nur fuer
    /// ihn lesbar) vor jeder Nachricht mit.
    pub fn link_contact(&mut self, p: PublicId, invite: Invite) {
        if p == self.public {
            return;
        }
        self.set_blocked(p, false);
        self.intro_to.insert(p, Some(invite));
    }

    /// Kontakte aus Links, die noch nicht geantwortet haben.
    pub fn link_waiting(&self) -> Vec<PublicId> {
        let w = self.intro_to.iter().filter(|(_, i)| i.is_some());
        w.map(|(p, _)| *p).collect()
    }

    /// Ist noch eine unquittierte Nachricht an `p` unterwegs?
    pub fn sending_to(&self, p: &PublicId) -> bool {
        let dst = p.node_id();
        self.outbox
            .iter()
            .any(|(id, o)| o.dst == dst && !self.delivered.contains(id))
    }

    /// Eigene Nachricht nicht weiter versuchen (geloescht). Was schon bei anderen
    /// liegt, laesst sich nicht zurueckholen.
    pub fn cancel(&mut self, msg_id: [u8; 4]) {
        let parts: Vec<[u8; 4]> = self
            .outbox
            .iter()
            .filter(|(id, o)| **id == msg_id || o.group == Some(msg_id))
            .map(|(id, _)| *id)
            .collect();
        for id in parts {
            self.outbox.remove(&id);
            self.store.remove(&id);
            self.pending.remove(&id);
        }
        self.groups_out.remove(&msg_id);
    }

    // ------------------------------------------------ marken fuers internet

    /// Marken, unter denen im Internet Post fuer mich liegt: je Kontakt eine
    /// (heute und gestern); solange ich um Hilfe rufe, dazu die offene.
    pub fn net_inbox(&self, now: u64) -> Vec<[u8; 8]> {
        let day = (now / 86_400_000) as u32;
        let days = [day, day.saturating_sub(1)];
        let mut v = vec![];
        for d in days {
            for k in self.contacts.iter().filter_map(|c| self.keys.get(c)) {
                v.push(crypto::pair_tag(&k.shared, &self.public, d));
            }
            if self.sos_accepts(now) {
                v.push(crypto::open_tag(&self.public, d));
            }
            if let Some(i) = self.invite() {
                v.push(crypto::invite_tag(&i, d));
            }
        }
        v
    }

    /// Marke, unter der eine Nachricht an `dst` hinausgeht: nur bei Kontakten
    /// bekannt. Wer mich noch nicht kennt (Antwort auf einen Notruf), hoert auf
    /// seine offene Marke.
    pub fn net_tag(&self, dst: NodeId, now: u64) -> Option<[u8; 8]> {
        let day = (now / 86_400_000) as u32;
        let c = self.contacts.iter().find(|c| c.node_id() == dst)?;
        match self.intro_to.get(c) {
            Some(None) => return Some(crypto::open_tag(c, day)),
            Some(Some(i)) => return Some(crypto::invite_tag(i, day)),
            None => {}
        }
        Some(crypto::pair_tag(&self.keys.get(c)?.shared, c, day))
    }

    /// Schreibe ich unter `target` an einen Kontakt, antwortet er unter der
    /// Marke, auf die ich ohnehin hoere. Sonst None.
    pub fn net_reply(&self, target: &[u8; 8], now: u64) -> Option<[u8; 8]> {
        let day = (now / 86_400_000) as u32;
        [day, day.saturating_sub(1), day + 1]
            .into_iter()
            .find_map(|d| {
                let c = self.contacts.iter().find(|c| {
                    let k = self.keys.get(c);
                    k.is_some_and(|k| crypto::pair_tag(&k.shared, c, d) == *target)
                })?;
                Some(crypto::pair_tag(&self.keys[c].shared, &self.public, d))
            })
    }

    /// Kontakt entfernen: seine Nachrichten kann ich dann nicht mehr oeffnen, und
    /// was ich ihm noch schicken wollte, wird nicht weiter versucht.
    pub fn remove_contact(&mut self, p: &PublicId) {
        self.contacts.retain(|c| c != p);
        self.keys.remove(p);
        self.blocked.remove(p);
        self.intro_to.remove(p);
        let to = p.node_id();
        let ids: Vec<[u8; 4]> = self
            .outbox
            .iter()
            .filter(|(_, o)| o.dst == to)
            .map(|(id, _)| *id)
            .collect();
        for id in &ids {
            self.outbox.remove(id);
            self.store.remove(id);
        }
        self.groups_out
            .retain(|_, g| !g.open.iter().any(|id| ids.contains(id)));
    }

    /// Kontakt blockieren oder wieder zulassen. Notrufe und Meldungen an alle
    /// kommen weiter an, fremde Post wird weiter mitgetragen.
    pub fn set_blocked(&mut self, p: PublicId, on: bool) {
        if on {
            self.contacts.retain(|c| *c != p);
            self.keys.remove(&p);
            self.blocked.insert(p);
        } else {
            self.blocked.remove(&p);
            self.add_contact(p);
        }
    }

    /// Darf dieser Rahmen an diese Verbindung (versteht die Gegenseite ihn)?
    pub fn understands(&self, link: LinkId, frame: &[u8]) -> bool {
        !self.old_links.contains(&link) || frame.first().is_some_and(|b| b >> 4 == 1)
    }

    /// Bei [`Action::Broadcast`] prueft der Aufrufer je Verbindung [`Node::understands`].
    pub fn take_actions(&mut self) -> Vec<Action> {
        self.note_handed();
        let mut a = std::mem::take(&mut self.actions);
        a.retain(|a| match a {
            Action::Send { link, frame } => self.understands(*link, frame),
            Action::Broadcast { .. } => true,
        });
        a
    }
    pub fn take_events(&mut self) -> Vec<Event> {
        self.note_handed();
        std::mem::take(&mut self.events)
    }

    /// Ausgehende Rahmen ansehen: eigene Nachricht erstmals an eine
    /// Verbindung → [`Event::Handed`].
    fn note_handed(&mut self) {
        let mut new = vec![];
        for a in &self.actions {
            let (frame, links): (&[u8], Vec<LinkId>) = match a {
                Action::Send { link, frame } => (frame, vec![*link]),
                Action::Broadcast { frame, except } => (
                    frame,
                    self.links
                        .iter()
                        .copied()
                        .filter(|l| Some(*l) != *except)
                        .collect(),
                ),
            };
            if links.is_empty() || frame.len() < wire::HEADER_LEN {
                continue;
            }
            let Ok((h, _)) = Header::decode(frame) else {
                continue;
            };
            if !matches!(h.kind, Kind::Data | Kind::Frag) {
                continue;
            }
            let id = match (self.outbox.get(&h.msg_id), self.chan_out.get(&h.msg_id)) {
                (Some(o), _) => o.group.unwrap_or(h.msg_id),
                (None, Some((whole, _))) => *whole,
                _ => continue,
            };
            for l in links {
                if self.links.contains(&l)
                    && !self.old_links.contains(&l)
                    && !self.handed.contains(&(id, l))
                {
                    new.push((id, l));
                }
            }
        }
        for (id, link) in new {
            if self.handed.insert((id, link)) {
                self.events.push(Event::Handed { msg_id: id, link });
            }
        }
    }
    /// Obergrenze fuer getragene Rahmen aendern (Browser: wenig Platz) und
    /// sofort einhalten.
    pub fn set_store_bytes(&mut self, bytes: usize) {
        self.cfg.store_bytes = bytes;
        self.trim_store();
    }
    /// IDs, die dieses Handy kennt und beim Abgleich als "habe ich" meldet.
    pub fn known_ids(&self, now: u64) -> Vec<u32> {
        self.sync_have(now)
    }

    /// Anzahl gespeicherter (noch nicht zugestellter) Nachrichten.
    pub fn stored(&self) -> usize {
        self.store.len()
    }

    /// Alle gerade gespeicherten Rahmen (fuer Tests und Statistik).
    pub fn stored_frames(&self) -> Vec<Vec<u8>> {
        self.store.iter().map(|(_, s)| s.frame.clone()).collect()
    }

    fn new_id(&mut self) -> [u8; 4] {
        loop {
            let mut id = [0u8; 4];
            self.rng.fill_bytes(&mut id);
            if !self.seen.contains_key(&id) {
                return id;
            }
        }
    }

    // ------------------------------------------------------------ nachbarn

    /// Nachbar mit aelterem Funkformat ([`crate::link::Hello::outdated`]).
    pub fn link_up_old(&mut self, link: LinkId, now: u64) {
        self.link_up(link, now);
        self.old_links.insert(link);
    }

    pub fn link_up(&mut self, link: LinkId, now: u64) {
        self.old_links.remove(&link);
        self.links.insert(link);
        self.sync_sent.remove(&link);
        self.bloom_sent.remove(&link);
        // Bereichsabgleich (PROTOKOLL 3.4.2): ueber den ganzen ID-Raum
        let token = self.rng.next_u32();
        self.sync_open.insert(link, token);
        let have = self.sync_have(now);
        let parts = sync_split(&have, 0, u32::MAX);
        self.send_sync(link, 0, Some(token), parts);
    }

    /// Alter Abgleich: Bloom-Filter ueber die 100 neuesten IDs (nur fuer
    /// Nachbarn mit aelterer Version, die uns ihren Filter geschickt haben).
    fn send_bloom(&mut self, link: LinkId) {
        let mut bloom = Bloom::default();
        let mut recent: Vec<(&[u8; 4], &Meta)> = self
            .seen
            .iter()
            .filter(|(_, m)| m.kind.store_and_forward())
            .collect();
        recent.sort_by_key(|(_, m)| std::cmp::Reverse(m.expires));
        for (id, _) in recent.into_iter().take(100) {
            bloom.insert(*id);
        }
        let mut h = Header::new(
            Kind::SyncOffer,
            Prio::BACKGROUND,
            self.new_id(),
            NodeId::REVERSE,
        );
        h.max_hops = 0;
        self.actions.push(Action::Send {
            link,
            frame: wire::frame(&h, &bloom.0),
        });
    }

    /// Was wir haben (gesehen, noch gueltig, speicherbar), sortiert. Grosse
    /// Nachrichten zaehlen nur mit ihren Fragmenten, nicht mit der Gruppen-ID.
    fn sync_have(&self, now: u64) -> Vec<u32> {
        let mut v: Vec<u32> = self
            .seen
            .iter()
            .filter(|(id, m)| {
                m.expires > now
                    && m.kind.store_and_forward()
                    && !self.group_last.contains_key(*id)
                    && !self.groups_out.contains_key(*id)
            })
            .map(|(id, _)| u32::from_be_bytes(*id))
            .collect();
        v.sort_unstable();
        v
    }

    fn send_sync(&mut self, link: LinkId, lo: u32, open: Option<u32>, parts: Vec<SyncPart>) {
        let room = wire::MAX_FRAME - wire::HEADER_LEN;
        for msg in SyncMsg::pack(lo, open, parts, room) {
            let mut h = Header::new(Kind::SyncReq, Prio::STATUS, self.new_id(), NodeId::REVERSE);
            h.max_hops = 0;
            self.actions.push(Action::Send {
                link,
                frame: wire::frame(&h, &msg.encode()),
            });
        }
    }

    /// Abgleich-Nachricht beantworten: gleiche Bereiche abhaken, abweichende
    /// teilen oder als Liste schicken, Fehlendes senden bzw. anfordern.
    fn on_sync(&mut self, link: LinkId, msg: SyncMsg, now: u64) {
        // beide haben eroeffnet: nur einer antwortet
        if let (Some(theirs), Some(&mine)) = (msg.open, self.sync_open.get(&link)) {
            if mine < theirs {
                return;
            }
        }
        let have = self.sync_have(now);
        let mut lo = msg.lo;
        let mut reply: Vec<SyncPart> = Vec::new();
        let mut give: Vec<u32> = Vec::new();
        // ID-Raum zu Ende: danach zaehlen nur noch Anforderungen
        let mut ended = false;
        for part in msg.parts {
            let end = part.hi();
            if end.is_some() && (ended || end.is_some_and(|hi| hi < lo)) {
                break; // kaputt: Bereiche muessen aufsteigen
            }
            match part {
                SyncPart::Skip { hi } => reply.push(SyncPart::Skip { hi }),
                SyncPart::Split { hi, kids } => {
                    let parts = wire::sync_children(lo, hi);
                    if parts.len() != kids.len() {
                        break; // kaputt: andere Teilung
                    }
                    for ((a, b), (count, fp)) in parts.into_iter().zip(kids) {
                        let mine = sync_range(&have, a, b);
                        if sync_count(mine) == count && wire::sync_fp(mine) == fp {
                            reply.push(SyncPart::Skip { hi: b });
                        } else {
                            reply.extend(sync_split(&have, a, b));
                        }
                    }
                }
                SyncPart::Ids { hi, ids } => {
                    let theirs: HashSet<u32> = ids.iter().copied().collect();
                    give.extend(
                        sync_range(&have, lo, hi)
                            .iter()
                            .filter(|id| !theirs.contains(id)),
                    );
                    let want: Vec<u32> = ids
                        .into_iter()
                        .filter(|id| (lo..=hi).contains(id) && have.binary_search(id).is_err())
                        .collect();
                    reply.push(SyncPart::Skip { hi });
                    if !want.is_empty() {
                        reply.push(SyncPart::Want { ids: want });
                    }
                }
                SyncPart::Want { ids } => give.extend(ids),
            }
            match end {
                Some(u32::MAX) => ended = true,
                Some(hi) => lo = hi + 1,
                None => {}
            }
        }
        let ids: Vec<[u8; 4]> = give.into_iter().map(u32::to_be_bytes).collect();
        self.sync_give(link, ids, now);
        // nur Abgehaktes: keine Antwort noetig
        if reply.iter().all(|p| matches!(p, SyncPart::Skip { .. })) {
            return;
        }
        // fuehrende "gleich"-Bereiche weglassen
        let mut start = msg.lo;
        while let Some(SyncPart::Skip { hi }) = reply.first() {
            start = hi.wrapping_add(1);
            reply.remove(0);
        }
        while matches!(reply.last(), Some(SyncPart::Skip { .. })) {
            reply.pop();
        }
        // aufeinanderfolgende "gleich"-Bereiche zusammenfassen
        let mut merged: Vec<SyncPart> = Vec::with_capacity(reply.len());
        for p in reply {
            if let (SyncPart::Skip { hi }, Some(SyncPart::Skip { hi: last })) =
                (&p, merged.last_mut())
            {
                *last = *hi;
                continue;
            }
            merged.push(p);
        }
        self.send_sync(link, start, None, merged);
    }

    /// Fehlende Nachrichten an einen Nachbarn: das Wichtigste zuerst
    /// (SOS, Hilfe/Sicherheit, Text, Lagekarte, Medien), je das Neueste zuerst.
    fn sync_give(&mut self, link: LinkId, ids: Vec<[u8; 4]>, now: u64) {
        let sent = self.sync_sent.entry(link).or_default();
        let mut out: Vec<SyncOut> = Vec::new();
        for id in ids {
            let Some(s) = self.store.get(&id) else {
                continue;
            };
            if s.expires <= now || sent.contains(&id) {
                continue;
            }
            // ohne weiterleiten nur eigene nachrichten anbieten
            if !self.cfg.relay && !self.outbox.contains_key(&id) {
                continue;
            }
            sent.insert(id);
            let mut f = s.frame.clone();
            f[9] = ttl_units(s.expires - now);
            out.push((sync_rank(&f), std::cmp::Reverse(s.expires), id, f));
        }
        out.sort();
        for (_, _, _, frame) in out {
            self.actions.push(Action::Send { link, frame });
        }
    }

    pub fn link_down(&mut self, link: LinkId) {
        self.links.remove(&link);
        self.old_links.remove(&link);
        self.sync_sent.remove(&link);
        self.bloom_sent.remove(&link);
        self.sync_open.remove(&link);
        self.routes.retain(|_, (l, _)| *l != link);
        self.acks.remove(&link);
    }

    // ------------------------------------------------------------ senden

    /// Verschluesselte Nachricht an einen Kontakt. Liefert die Nachrichten-ID.
    pub fn send(&mut self, to: &PublicId, content: &Content, now: u64) -> Result<[u8; 4]> {
        self.send_as(to, content, None, now)
    }

    /// Wie [`Self::send`], mit eigenem Vorrang: `Prio::BACKGROUND` nimmt LoRa nicht mit.
    pub fn send_as(
        &mut self,
        to: &PublicId,
        content: &Content,
        prio: Option<Prio>,
        now: u64,
    ) -> Result<[u8; 4]> {
        let id = self.new_id();
        let mut h = Header::new(Kind::Data, Prio::MESSAGE, id, to.node_id());
        // Notfallbausteine (Status) bleiben auf Nachrichten-Vorrang.
        let kind = content.inner();
        if matches!(kind, Content::Sticker(_) | Content::Reaction { .. }) {
            h.prio = Prio::STATUS;
        }
        if matches!(
            kind,
            Content::Image(_) | Content::Voice { .. } | Content::Sketch(_)
        ) {
            h.prio = Prio::BACKGROUND;
        }
        if matches!(kind, Content::Live { state: Live::At { .. }, .. }) {
            h.prio = Prio::STATUS;
            h.ttl_units = ttl_units(LIVE_TTL_MS);
        }
        if let Some(p) = prio {
            h.prio = p;
        }
        let keys = self.peer_keys(to)?;
        let mut body = crypto::seal(
            &keys.shared,
            &self.public,
            to,
            crypto::epoch_day(now),
            id,
            &h.aad(),
            &content.encode(),
        )?;
        if let Some(invite) = self.intro_to.get(to) {
            // der andere kennt mich noch nicht: Schluessel voran (PROTOKOLL 4.8),
            // mit Einladung verdeckt (4.9)
            let key = self.public.0;
            let mut b = invite
                .map_or(key, |i| crypto::invite_mask(&i, id, &key))
                .to_vec();
            b.extend_from_slice(&body);
            body = b;
        }
        if wire::HEADER_LEN + crypto::LOCK_LEN + body.len() > wire::MAX_FRAME {
            return self.send_fragments(id, &h, &body, &keys.ack, now);
        }
        let body = locked(&keys.ack, &h, &body);
        self.remember(id, None, &h, &body, now);
        let frame = wire::frame(&h, &body);
        self.outbox.insert(
            id,
            Outgoing {
                dst: h.dst,
                sent_at: now,
                retries: 0,
                group: None,
            },
        );
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.dispatch(h.dst, frame, None, None, now);
        Ok(id)
    }

    /// Kanaele (Gruppen-Adressen), deren Rahmen hier als [`Event::Channel`]
    /// ankommen sollen. Ersetzt die bisherigen.
    pub fn set_channels(&mut self, ch: impl IntoIterator<Item = NodeId>) {
        self.channels = ch.into_iter().collect();
    }

    pub fn channels(&self) -> impl Iterator<Item = &NodeId> {
        self.channels.iter()
    }

    /// Fertigen (schon verschluesselten) Rumpf an einen Kanal senden: wie eine
    /// Nachricht an einen unbekannten Knoten – geflutet, unterwegs gespeichert,
    /// gross in Fragmenten –, aber ohne Quittung und ohne Wiederholung (das
    /// regelt die Gruppenschicht mit ihrem Stand). `ttl_ms` kuerzer als ueblich
    /// (nur ohne Fragmente). Liefert die ID des Ganzen.
    pub fn send_channel(
        &mut self,
        ch: NodeId,
        body: &[u8],
        prio: Prio,
        ttl_ms: Option<u64>,
        now: u64,
    ) -> Result<[u8; 4]> {
        let id = self.new_id();
        if wire::HEADER_LEN + body.len() <= wire::MAX_FRAME {
            let mut h = Header::new(Kind::Data, prio, id, ch);
            if let Some(t) = ttl_ms {
                h.ttl_units = ttl_units(t);
            }
            let frame = wire::frame(&h, body);
            self.remember(id, None, &h, &[], now);
            self.chan_out.insert(id, (id, now));
            self.keep(id, &frame, now + h.ttl_ms(), h.prio);
            self.dispatch(ch, frame, None, None, now);
            return Ok(id);
        }
        for part in wire::fragment(id, body, wire::FRAG_ROOM)? {
            let fid = self.new_id();
            let fh = Header::new(Kind::Frag, prio, fid, ch);
            let frame = wire::frame(&fh, &part);
            self.remember(fid, None, &fh, &[], now);
            self.chan_out.insert(fid, (id, now));
            self.keep(fid, &frame, now + fh.ttl_ms(), fh.prio);
            self.dispatch(ch, frame, None, None, now);
        }
        Ok(id)
    }

    /// Verschluesselten Rumpf in Fragmente teilen und jedes als eigenen Rahmen senden.
    fn send_fragments(
        &mut self,
        group: [u8; 4],
        h: &Header,
        body: &[u8],
        ack_key: &[u8; 32],
        now: u64,
    ) -> Result<[u8; 4]> {
        let parts = wire::fragment(group, body, wire::FRAG_ROOM_LOCKED)?;
        let mut open = BTreeSet::new();
        for part in parts {
            let fid = self.new_id();
            let fh = Header::new(Kind::Frag, h.prio, fid, h.dst);
            let part = locked(ack_key, &fh, &part);
            let frame = wire::frame(&fh, &part);
            self.remember(fid, None, &fh, &part, now);
            self.outbox.insert(
                fid,
                Outgoing {
                    dst: h.dst,
                    sent_at: now,
                    retries: 0,
                    group: Some(group),
                },
            );
            self.keep(fid, &frame, now + fh.ttl_ms(), fh.prio);
            self.dispatch(fh.dst, frame, None, None, now);
            open.insert(fid);
        }
        self.groups_out
            .insert(group, GroupOut { open, sent_at: now });
        Ok(group)
    }

    /// Signierter Notruf an alle. Ein weiterer Notruf vor der Entwarnung
    /// gehoert zur selben Reihe (neue Position, neuer Akkustand).
    pub fn send_sos(
        &mut self,
        position: Position,
        code: u8,
        battery: Option<u8>,
        now: u64,
    ) -> [u8; 4] {
        let id = self.new_id();
        let sos = Sos::new(&self.me, id, position, code, (now / 1000) as u32, battery);
        let fresh = match &self.my_sos {
            None => true,
            Some(m) => self.ended_s(&self.public, m.sos.time_s).is_some(),
        };
        if fresh {
            self.my_sos = Some(MySos {
                ids: vec![],
                sos: sos.clone(),
                first_s: sos.time_s,
                count: 0,
                at: now,
                heard: BTreeSet::new(),
            });
        }
        if let Some(m) = self.my_sos.as_mut() {
            m.ids.push(id);
            if m.ids.len() > 64 {
                m.ids.remove(0);
            }
            m.sos = sos.clone();
            m.count += 1;
            m.at = now;
        }
        let mut h = Header::new(Kind::Sos, Prio::SOS, id, NodeId::BROADCAST);
        // notrufe sollen weit kommen
        h.max_hops = 11;
        let frame = wire::frame(&h, &sos.encode());
        self.remember(id, None, &h, &[], now);
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.actions.push(Action::Broadcast {
            frame,
            except: None,
        });
        id
    }

    /// "Ich bin in Sicherheit" an alle. `position` wird auf ~1 km vergroebert.
    pub fn send_safe(
        &mut self,
        status: u8,
        people: u8,
        position: Option<Position>,
        name: &str,
        now: u64,
    ) -> [u8; 4] {
        let safe = Safe::new(
            &self.me,
            status,
            people,
            position,
            (now / 1000) as u32,
            name,
        );
        self.learn_safe(&safe, now);
        self.broadcast_safe(&safe, now)
    }

    fn broadcast_safe(&mut self, safe: &Safe, now: u64) -> [u8; 4] {
        let id = self.new_id();
        let h = Header::new(Kind::Safe, Prio::MESSAGE, id, NodeId::BROADCAST);
        let frame = wire::frame(&h, &safe.encode());
        self.remember(id, None, &h, &[], now);
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.actions.push(Action::Broadcast {
            frame,
            except: None,
        });
        self.echoed.insert((safe.sender, safe.time_s), now);
        id
    }

    /// Nach einem Namen suchen (mind. 2 Zeichen). Handys mit passenden
    /// Sicherheitsmeldungen senden diese erneut aus.
    pub fn send_seek(&mut self, query: &str, now: u64) -> Result<[u8; 4]> {
        let q = query.trim();
        if q.chars().count() < 2 || q.len() > wire::SAFE_NAME_MAX {
            return Err(Error::Invalid("suche"));
        }
        let id = self.new_id();
        let mut h = Header::new(Kind::Seek, Prio::STATUS, id, NodeId::BROADCAST);
        h.ttl_units = ttl_units(SEEK_TTL_MS);
        let frame = wire::frame(
            &h,
            &Seek {
                query: q.to_string(),
                time_s: (now / 1000) as u32,
            }
            .encode(),
        );
        self.remember(id, None, &h, &[], now);
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.actions.push(Action::Broadcast {
            frame,
            except: None,
        });
        Ok(id)
    }

    // ------------------------------------------------------------ gefunden / lagekarte

    /// Langlebigen Inhalt an alle senden und fuer spaetere Nachbarn bereithalten.
    fn broadcast_lasting(
        &mut self,
        kind: Kind,
        prio: Prio,
        key: Vec<u8>,
        body: Vec<u8>,
        until: u64,
        now: u64,
    ) -> [u8; 4] {
        let id = self.new_id();
        let mut h = Header::new(kind, prio, id, NodeId::BROADCAST);
        h.ttl_units = ttl_units(until.saturating_sub(now));
        let frame = wire::frame(&h, &body);
        self.remember(id, None, &h, &[], now);
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.lasting.insert(
            key,
            Lasting {
                kind,
                prio,
                body,
                until,
                kept_until: now + h.ttl_ms(),
            },
        );
        self.actions.push(Action::Broadcast {
            frame,
            except: None,
        });
        id
    }

    /// Empfangenen langlebigen Inhalt merken (ohne zu senden).
    fn learn_lasting(&mut self, h: &Header, key: Vec<u8>, body: &[u8], until: u64, now: u64) {
        let kept_until = now + h.ttl_ms();
        self.lasting.insert(
            key,
            Lasting {
                kind: h.kind,
                prio: h.prio,
                body: body.to_vec(),
                until,
                kept_until,
            },
        );
    }

    /// Retter: verschuettete Person als gefunden melden.
    pub fn send_found(&mut self, found: PublicId, now: u64) -> [u8; 4] {
        let f = Found::new(&self.me, found, (now / 1000) as u32);
        self.founds.entry(found).or_insert_with(|| f.clone());
        let body = f.encode();
        self.broadcast_lasting(
            Kind::Found,
            Prio::STATUS,
            found.0.to_vec(),
            body,
            now + FOUND_KEEP_MS,
            now,
        )
    }

    // ------------------------------------------------------------ hilfe zum notruf

    /// "Ich komme" zu einem Notruf, an alle (auch andere Helfer sehen es).
    /// `eta_min` 0 = ohne Zeitangabe. Erneut senden aendert die Zeit.
    pub fn send_coming(
        &mut self,
        sos_sender: PublicId,
        eta_min: u8,
        position: Option<Position>,
        name: &str,
        now: u64,
    ) -> [u8; 4] {
        let c = Coming::new(
            &self.me,
            sos_sender,
            eta_min,
            position,
            (now / 1000) as u32,
            name,
        );
        self.comings.insert((sos_sender, self.public), c.clone());
        let key = coming_key(&c);
        self.broadcast_lasting(
            Kind::SosHelp,
            Prio::MESSAGE,
            key,
            SosHelp::Coming(c).encode(),
            now + COMING_KEEP_MS,
            now,
        )
    }

    /// Auf einen Notruf antworten, ohne Kontakt zu sein: der Absender wird
    /// Kontakt, und bis er antwortet geht mein Schluessel vor jeder Nachricht mit.
    pub fn sos_contact(&mut self, sos_sender: PublicId) {
        if sos_sender == self.public {
            return;
        }
        self.set_blocked(sos_sender, false);
        self.intro_to.insert(sos_sender, None);
    }

    /// Entwarnung: neueste Sicherheitsmeldung des Absenders, wenn sie nicht
    /// aelter ist als der Notruf.
    fn ended_s(&self, sender: &PublicId, sos_time_s: u32) -> Option<u32> {
        self.safes
            .get(sender)
            .map(|(s, _)| s.time_s)
            .filter(|&t| t >= sos_time_s)
    }

    /// Nimmt mein Notruf gerade Antworten von Unbekannten an?
    fn sos_accepts(&self, now: u64) -> bool {
        self.my_sos.as_ref().is_some_and(|m| {
            self.ended_s(&self.public, m.sos.time_s)
                .is_none_or(|t| now < t as u64 * 1000 + SOS_KEEP_MS)
        })
    }

    fn coming_for(&self, sender: &PublicId) -> Vec<Coming> {
        let mut v: Vec<Coming> = self
            .comings
            .iter()
            .filter(|((s, _), _)| s == sender)
            .map(|(_, c)| c.clone())
            .collect();
        v.sort_by_key(|c| std::cmp::Reverse(c.time_s));
        v
    }

    /// Eigener und fremde Notrufe mit "gehoert", "ich komme" und Entwarnung,
    /// neueste zuerst. Notrufe verschwinden 72 h nach dem letzten Lebenszeichen
    /// bzw. nach der Entwarnung.
    pub fn sos_list(&self, now: u64) -> Vec<SosInfo> {
        let mut v = vec![];
        if let Some(m) = &self.my_sos {
            let ended_s = self.ended_s(&self.public, m.sos.time_s);
            if ended_s.is_none_or(|t| now < t as u64 * 1000 + SOS_KEEP_MS) {
                v.push(SosInfo {
                    msg_id: m.ids.last().copied().unwrap_or_default(),
                    sos: m.sos.clone(),
                    mine: true,
                    first_s: m.first_s,
                    count: m.count,
                    hops: 0,
                    heard: m.heard.len() as u32,
                    ended_s,
                    coming: self.coming_for(&self.public),
                    at: m.at,
                });
            }
        }
        for e in self.soses.values() {
            let ended_s = self.ended_s(&e.sos.sender, e.sos.time_s);
            let last = ended_s.map_or(e.at, |t| e.at.max(t as u64 * 1000));
            if now >= last + SOS_KEEP_MS {
                continue;
            }
            v.push(SosInfo {
                msg_id: e.msg_id,
                sos: e.sos.clone(),
                mine: false,
                first_s: e.first_s,
                count: e.count,
                hops: e.hops,
                heard: 0,
                ended_s,
                coming: self.coming_for(&e.sos.sender),
                at: e.at,
            });
        }
        v.sort_by_key(|i| std::cmp::Reverse(i.sos.time_s));
        v
    }

    /// Fremden Notruf merken (neueste Fassung je Absender).
    fn learn_sos(&mut self, sos: &Sos, msg_id: [u8; 4], hops: u8, now: u64) {
        match self.soses.get_mut(&sos.sender) {
            Some(e) if e.sos.time_s >= sos.time_s => {}
            Some(e) => {
                e.sos = sos.clone();
                e.msg_id = msg_id;
                e.count += 1;
                e.hops = hops;
                e.at = now;
            }
            None => {
                if self.soses.len() >= SOS_MAX {
                    if let Some(k) = self.soses.iter().min_by_key(|(_, e)| e.at).map(|(k, _)| *k) {
                        self.soses.remove(&k);
                    }
                }
                self.soses.insert(
                    sos.sender,
                    SosSeen {
                        sos: sos.clone(),
                        msg_id,
                        first_s: sos.time_s,
                        count: 1,
                        hops,
                        at: now,
                    },
                );
            }
        }
    }

    /// "Gehoert" an den Nachbarn, von dem der Notruf kam (Rueckweg).
    fn send_heard(&mut self, sos: [u8; 4], link: LinkId, now: u64) {
        let id = self.new_id();
        let mut h = Header::new(Kind::SosHelp, Prio::STATUS, id, NodeId::REVERSE);
        h.max_hops = 15;
        h.ttl_units = 1;
        self.remember(id, None, &h, &[], now);
        let body = SosHelp::Heard {
            sos,
            by: self.node_id,
        }
        .encode();
        self.actions.push(Action::Send {
            link,
            frame: wire::frame(&h, &body),
        });
    }

    /// Von wem ist ein Rahmen an mich? Das Schloss passt nur zum Absender. Einen
    /// Unbekannten nehme ich an, wenn sein Schluessel vorangestellt ist (`key`,
    /// mit der ID der ganzen Nachricht)
    /// und mein Notruf gerade Antworten erlaubt oder er meinen Kontakt-Link hat.
    fn origin(
        &self,
        h: &Header,
        body: &[u8],
        key: Option<([u8; 4], &[u8])>,
        now: u64,
    ) -> Option<Origin> {
        let (lock, rest) = body.split_at_checked(crypto::LOCK_LEN)?;
        let fits = |from: PublicId, keys: PeerKeys, by_link: bool| {
            let p = crypto::proofs(&keys.ack, h.msg_id, &h.aad(), rest);
            (p.lock == lock).then_some(Origin {
                from,
                keys,
                read: p.read,
                by_link,
            })
        };
        for c in &self.contacts {
            if let Some(o) = self.keys.get(c).and_then(|k| fits(*c, *k, false)) {
                return Some(o);
            }
        }
        let (id, key) = key?;
        let key: [u8; 32] = key.get(..32)?.try_into().ok()?;
        let try_key = |k: [u8; 32], by_link| {
            let k = PublicId(k);
            if k == self.public || self.blocked.contains(&k) {
                return None;
            }
            fits(k, PeerKeys::new(&self.me, &k).ok()?, by_link)
        };
        let invited = self
            .invite()
            .and_then(|i| try_key(crypto::invite_mask(&i, id, &key), true));
        invited.or_else(|| {
            let sos = self.sos_accepts(now);
            sos.then(|| try_key(key, false)).flatten()
        })
    }

    /// Inhalt von `from` entschluesseln; steht sein Schluessel davor
    /// (Einfuehrung), ihn ueberspringen. Ein Unbekannter wird damit Kontakt.
    fn open_from(&mut self, o: &Origin, h: &Header, sealed: &[u8], now: u64) -> Option<Vec<u8>> {
        let from = o.from;
        let day = crypto::epoch_day(now);
        let (me, id) = (&self.public, h.msg_id);
        let open = |ct| crypto::open(&o.keys.shared, &from, me, day, id, &h.aad(), ct);
        // steht der Schluessel davor (offen oder verdeckt), hinter ihm weiterlesen
        let plain = open(sealed).or_else(|| open(sealed.get(32..)?))?;
        if !self.contacts.contains(&from) {
            self.add_contact(from);
            self.events.push(if o.by_link {
                Event::LinkContact { key: from }
            } else {
                Event::SosContact { key: from }
            });
        }
        Some(plain)
    }

    /// Meine Quittung fuer einen angenommenen Rahmen: "gelesen" oder "angekommen".
    fn my_ack(&self, id: &[u8; 4]) -> Option<[u8; 8]> {
        let &read = self.proofs.get(id)?;
        Some(if self.read_in.contains(id) {
            read
        } else {
            crypto::step(*id, read)
        })
    }

    /// Alle Gefunden-Meldungen.
    pub fn founds(&self) -> Vec<&Found> {
        let mut v: Vec<&Found> = self.founds.values().collect();
        v.sort_by_key(|f| std::cmp::Reverse(f.time_s));
        v
    }

    /// Punkt auf die Lagekarte setzen. Liefert die Punkt-ID.
    pub fn send_mark(&mut self, kind: u8, position: Position, now: u64) -> Result<[u8; 4]> {
        if kind >= wire::mark_kind::COUNT {
            return Err(Error::Invalid("art"));
        }
        let m = Mark {
            kind,
            position,
            time_s: (now / 1000) as u32,
        };
        let id = m.id();
        let body = m.encode();
        let until = m.expires_ms();
        self.marks.insert(id, m);
        self.my_marks.insert(id);
        self.broadcast_lasting(Kind::Mark, Prio::STATUS, id.to_vec(), body, until, now);
        Ok(id)
    }

    /// "stimmt" bzw. "stimmt nicht mehr" zu einem bekannten Punkt.
    pub fn vote(&mut self, mark: [u8; 4], yes: bool, now: u64) -> Result<()> {
        let until = self
            .marks
            .get(&mark)
            .ok_or(Error::Invalid("punkt"))?
            .expires_ms();
        let v = Vote::sign(&self.me, mark, yes, (now / 1000) as u32);
        self.vote_in(mark, v.voter, yes, v.time_s);
        let mut key = mark.to_vec();
        key.extend_from_slice(&v.voter.0);
        self.broadcast_lasting(Kind::Vote, Prio::BACKGROUND, key, v.encode(), until, now);
        Ok(())
    }

    /// Stimme zaehlen; true, wenn sie neu ist oder etwas aendert.
    fn vote_in(&mut self, mark: [u8; 4], voter: PublicId, yes: bool, time_s: u32) -> bool {
        let m = self.votes.entry(mark).or_default();
        match m.get(&voter) {
            Some(&(_, t)) if t >= time_s => false,
            None if m.len() >= VOTERS_MAX
                && voter != self.public
                && !self.contacts.contains(&voter) =>
            {
                false
            }
            _ => {
                m.insert(voter, (yes, time_s));
                true
            }
        }
    }

    /// Gueltige Punkte der Lagekarte mit Stimmen, neueste zuerst.
    pub fn marks(&self, now: u64) -> Vec<MarkInfo> {
        let mut v: Vec<MarkInfo> = self
            .marks
            .iter()
            .filter(|(_, m)| m.expires_ms() > now)
            .map(|(id, m)| {
                let votes = self.votes.get(id);
                let count = |b: bool| {
                    votes.map_or(0, |vs| vs.values().filter(|(y, _)| *y == b).count() as u32)
                };
                let last_yes_s = votes
                    .and_then(|vs| vs.values().filter(|(y, _)| *y).map(|(_, t)| *t).max())
                    .unwrap_or(m.time_s)
                    .max(m.time_s);
                MarkInfo {
                    id: *id,
                    mark: m.clone(),
                    yes: 1 + count(true),
                    no: count(false),
                    yes_known: votes.map_or(0, |vs| {
                        let known = |k: &PublicId| self.contacts.contains(k);
                        vs.iter().filter(|(k, (y, _))| *y && known(k)).count() as u32
                    }),
                    mine: votes
                        .and_then(|vs| vs.get(&self.public))
                        .map(|(y, _)| *y)
                        .or(self.my_marks.contains(id).then_some(true)),
                    last_yes_s,
                }
            })
            .collect();
        v.sort_by_key(|m| std::cmp::Reverse(m.mark.time_s));
        v
    }

    /// Alle bekannten Sicherheitsmeldungen, neueste zuerst.
    pub fn safes(&self) -> Vec<&Safe> {
        let mut v: Vec<&Safe> = self.safes.values().map(|(s, _)| s).collect();
        v.sort_by_key(|s| std::cmp::Reverse(s.time_s));
        v
    }

    /// Meldung merken; true, wenn sie neu oder neuer ist.
    fn learn_safe(&mut self, s: &Safe, now: u64) -> bool {
        if let Some((old, _)) = self.safes.get(&s.sender) {
            if old.time_s >= s.time_s {
                return false;
            }
        }
        self.safes.insert(s.sender, (s.clone(), now));
        if self.safes.len() > SAFE_MAX {
            if let Some(k) = self
                .safes
                .iter()
                .min_by_key(|(_, (s, _))| s.time_s)
                .map(|(k, _)| *k)
            {
                self.safes.remove(&k);
            }
        }
        true
    }

    /// Ping / Traceroute zu einem Knoten.
    pub fn send_trace(&mut self, to: NodeId, now: u64) -> [u8; 4] {
        let id = self.new_id();
        let mut h = Header::new(Kind::Trace, Prio::STATUS, id, to);
        h.ttl_units = 1;
        let t = Trace {
            reply: false,
            reference: id,
            hops: vec![],
        };
        self.remember(id, None, &h, &[], now);
        self.traces.insert(id);
        self.dispatch(to, wire::frame(&h, &t.encode()), None, None, now);
        id
    }

    /// Person hat die empfangene Nachricht gelesen → Lesebestaetigung.
    pub fn mark_read(&mut self, msg_id: [u8; 4], now: u64) {
        if !self.cfg.read_receipts {
            return;
        }
        self.read_in.insert(msg_id);
        // grosse Nachricht: die Quittung bezieht sich auf das letzte Fragment,
        // denn nur dessen ID kennen die Weiterleiter
        let r = self.group_last.get(&msg_id).copied().unwrap_or(msg_id);
        self.read_in.insert(r);
        let from = self.seen.get(&r).and_then(|m| m.from);
        if let (Some(link), Some(&proof)) = (from, self.proofs.get(&r)) {
            self.queue_ack(link, r, proof, now);
        }
    }

    // ------------------------------------------------------------ empfang

    pub fn on_frame(&mut self, link: LinkId, bytes: &[u8], rx: RxInfo, now: u64) -> Result<()> {
        let (mut h, body) = Header::decode(bytes)?;
        // ueber die reichweite hinaus nur auf gelernten wegen (oder am ziel)
        let sync = matches!(h.kind, Kind::SyncOffer | Kind::SyncReq);
        if !sync
            && h.hops >= h.max_hops
            && h.dst != self.node_id
            && self.route(h.dst, Some(link), now).is_none()
        {
            return Ok(());
        }

        if let Some(p) = self.pending.get_mut(&h.msg_id) {
            // mehrere andere haben schon weitergeleitet → wir koennen schweigen
            if p.except != Some(link) {
                p.dups += 1;
                if p.dups >= self.cfg.flood_suppress_after {
                    self.pending.remove(&h.msg_id);
                }
            }
            return Ok(());
        }
        if let Some(m) = self.seen.get_mut(&h.msg_id) {
            // wiederholung mit groesserer reichweite (keine quittung beim absender):
            // einmal weiter streuen als beim ersten mal
            if matches!(h.kind, Kind::Data | Kind::Frag) && h.max_hops > m.max {
                m.max = h.max_hops;
                m.last = now;
                // an mich, oder die quittung kam hier schon durch, ging aber
                // dahinter verloren
                let proof = self.my_ack(&h.msg_id);
                if let Some(p) = proof.or_else(|| self.acked.get(&h.msg_id).copied()) {
                    self.queue_ack(link, h.msg_id, p, now);
                } else {
                    self.relay(&mut h, body, link, rx, now);
                }
                return Ok(());
            }
            let m = &*m;
            // wiederholung vom selben vorgaenger = die quittung ist nicht angekommen
            let again = matches!(h.kind, Kind::Data | Kind::Frag)
                && m.from == Some(link)
                && now >= m.last + self.cfg.retry_ms / 2;
            if again {
                self.seen.get_mut(&h.msg_id).expect("da").last = now;
                let proof = self.my_ack(&h.msg_id);
                if let Some(p) = proof.or_else(|| self.acked.get(&h.msg_id).copied()) {
                    // an mich, oder die quittung kam hier schon durch
                    self.queue_ack(link, h.msg_id, p, now);
                } else if let Some(stored) = self
                    .store
                    .get(&h.msg_id)
                    .filter(|st| Header::decode(&st.frame).is_ok_and(|(x, _)| x.hops < x.max_hops))
                {
                    let frame = stored.frame.clone();
                    let dst = h.dst;
                    self.forwarded += 1;
                    self.routes.remove(&dst);
                    self.actions.push(Action::Broadcast {
                        frame,
                        except: Some(link),
                    });
                }
            }
            return Ok(());
        }
        if !sync {
            self.remember(h.msg_id, Some(link), &h, body, now);
        }

        match h.kind {
            Kind::Data => {
                if h.dst == self.node_id {
                    let sealed = body.get(crypto::LOCK_LEN..).unwrap_or(&[]);
                    if let Some(o) = self.origin(&h, body, Some((h.msg_id, sealed)), now) {
                        // das Schloss passt: der Rahmen ist echt und unveraendert
                        let Some(plain) = self.open_from(&o, &h, sealed, now) else {
                            return Err(Error::Crypto);
                        };
                        let content = Content::decode(&plain)?;
                        // er kennt mich: Schluessel nicht mehr mitschicken
                        self.intro_to.remove(&o.from);
                        self.events.push(Event::Message {
                            from: o.from,
                            msg_id: h.msg_id,
                            content,
                            hops: h.hops + 1,
                        });
                        self.accept(h.msg_id, o.read, link, now);
                        return Ok(());
                    }
                    // ID-Kollision oder unbekannter absender: wie fremde nachricht
                    // behandeln, nie quittieren
                } else if self.channels.contains(&h.dst) {
                    // Gruppe: hier abgeben und trotzdem weiter fluten (die anderen Mitglieder)
                    self.events.push(Event::Channel {
                        ch: h.dst,
                        msg_id: h.msg_id,
                        body: body.to_vec(),
                        hops: h.hops + 1,
                    });
                }
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Frag => {
                if h.dst == self.node_id {
                    return self.on_fragment(&h, body, link, now);
                }
                if self.channels.contains(&h.dst) {
                    self.on_channel_fragment(&h, body, link, now)?;
                }
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Sos => {
                let sos = Sos::decode(body)?;
                sos.verify(h.msg_id)?;
                let sender = sos.sender;
                // Alter Notruf wieder abgespielt, oder schon in neuerer Fassung da.
                // Eine Fassung "aus der Zukunft" zaehlt nicht als neuer: sonst
                // sperrte eine Uhr, die vorging und gestellt wurde, alle folgenden.
                if stale(sos.time_s, SOS_KEEP_MS, now)
                    || self.soses.get(&sender).is_some_and(|e| {
                        let t = e.sos.time_s;
                        e.msg_id == h.msg_id || (t > sos.time_s && t as u64 * 1000 <= now)
                    })
                {
                    return Ok(());
                }
                if sender != self.public {
                    self.learn_sos(&sos, h.msg_id, h.hops + 1, now);
                    if self.cfg.sos_heard {
                        self.send_heard(h.msg_id, link, now);
                    }
                }
                self.events.push(Event::Sos {
                    msg_id: h.msg_id,
                    sos,
                    hops: h.hops + 1,
                });
                // derselbe absender in kurzer folge: anzeigen, aber nicht weiter fluten
                if self
                    .sos_last
                    .get(&sender)
                    .is_some_and(|&t| now < t + self.cfg.sos_gap_ms)
                {
                    self.braked += 1;
                    return Ok(());
                }
                self.sos_last.insert(sender, now);
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Safe => {
                let safe = Safe::decode(body)?;
                safe.verify()?;
                if stale(safe.time_s, SAFE_KEEP_MS, now) {
                    return Ok(());
                }
                // ein anderer hat schon geantwortet → selbst schweigen
                let key = (safe.sender, safe.time_s);
                self.echo_due.remove(&key);
                self.echoed.insert(key, now);
                if self.learn_safe(&safe, now) {
                    self.events.push(Event::Safe {
                        msg_id: h.msg_id,
                        safe,
                        hops: h.hops + 1,
                    });
                }
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Seek => {
                let seek = Seek::decode(body)?;
                // passende meldungen nach kurzer, zufaelliger wartezeit erneut aussenden
                let mut hits: Vec<&Safe> = self
                    .safes
                    .values()
                    .map(|(s, _)| s)
                    .filter(|s| s.matches(&seek.query))
                    .collect();
                hits.sort_by_key(|s| std::cmp::Reverse(s.time_s));
                let keys: Vec<(PublicId, u32)> = hits
                    .iter()
                    .map(|s| (s.sender, s.time_s))
                    .filter(|k| self.echoed.get(k).is_none_or(|&t| now >= t + ECHO_PAUSE_MS))
                    .take(SEEK_MAX_ANSWERS)
                    .collect();
                // wer naeher am suchenden ist, antwortet zuerst; die anderen hoeren die
                // antwort vorbeikommen und schweigen (1,5 s je sprung reicht auch fuer lora)
                let hops = h.hops as u64 + 1;
                for k in keys.into_iter().filter(|_| self.cfg.answer_seeks) {
                    let due = now + 500 + hops * 1500 + (self.rng.next_u32() as u64 % 800);
                    self.echo_due.entry(k).or_insert(due);
                }
                self.events.push(Event::Seek {
                    msg_id: h.msg_id,
                    seek,
                    hops: h.hops + 1,
                });
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Found => {
                let f = Found::decode(body)?;
                f.verify()?;
                if stale(f.time_s, FOUND_KEEP_MS, now)
                    || ahead(f.time_s, now)
                    || self.founds.contains_key(&f.found)
                {
                    return Ok(()); // schon bekannt: nicht erneut fluten
                }
                self.founds.insert(f.found, f.clone());
                self.learn_lasting(&h, f.found.0.to_vec(), body, now + FOUND_KEEP_MS, now);
                self.events.push(Event::Found {
                    msg_id: h.msg_id,
                    found: f,
                    hops: h.hops + 1,
                });
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Mark => {
                let m = Mark::decode(body)?;
                let id = m.id();
                if self.marks.contains_key(&id)
                    || m.expires_ms() <= now
                    || ahead(m.time_s, now)
                    || m.kind >= wire::mark_kind::COUNT
                {
                    return Ok(());
                }
                if self.marks.len() >= MARK_MAX {
                    // der am fruehesten ablaufende Punkt geht
                    if let Some(k) = self
                        .marks
                        .iter()
                        .min_by_key(|(_, m)| m.expires_ms())
                        .map(|(k, _)| *k)
                    {
                        self.marks.remove(&k);
                        self.votes.remove(&k);
                    }
                }
                self.learn_lasting(&h, id.to_vec(), body, m.expires_ms(), now);
                self.marks.insert(id, m.clone());
                self.events.push(Event::Mark {
                    msg_id: h.msg_id,
                    mark: m,
                    hops: h.hops + 1,
                });
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Vote => {
                let v = Vote::decode(body)?;
                let old = self.votes.get(&v.mark).and_then(|vs| vs.get(&v.voter));
                if ahead(v.time_s, now) || old.is_some_and(|(_, t)| *t >= v.time_s) {
                    return Ok(());
                }
                v.verify()?;
                if !self.vote_in(v.mark, v.voter, v.yes, v.time_s) {
                    return Ok(());
                }
                // Stimme vor dem Punkt angekommen: trotzdem zaehlen, gilt hoechstens 3 Tage
                let until = self
                    .marks
                    .get(&v.mark)
                    .map_or(now + 72 * 3_600_000, |m| m.expires_ms());
                let mut key = v.mark.to_vec();
                key.extend_from_slice(&v.voter.0);
                self.learn_lasting(&h, key, body, until, now);
                self.events.push(Event::Vote {
                    msg_id: h.msg_id,
                    vote: v,
                    hops: h.hops + 1,
                });
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::SosHelp => match SosHelp::decode(body)? {
                SosHelp::Heard { sos, by } => {
                    if let Some(m) = self.my_sos.as_mut().filter(|m| m.ids.contains(&sos)) {
                        if m.heard.insert(by.0) {
                            let count = m.heard.len() as u32;
                            self.events.push(Event::SosHeard { sos, count });
                        }
                        return Ok(());
                    }
                    // nur auf dem Rueckweg des Notrufs, und gedeckelt
                    let Some(back) = self.seen.get(&sos).and_then(|m| m.from) else {
                        return Ok(());
                    };
                    if self.heard_fwd.len() > 4096 {
                        self.heard_fwd.clear();
                    }
                    let n = self.heard_fwd.entry(sos).or_insert(0);
                    if *n >= SOS_HEARD_FWD_MAX {
                        self.braked += 1;
                        return Ok(());
                    }
                    *n += 1;
                    h.hops = h.hops.saturating_add(1).min(15);
                    self.forwarded += 1;
                    self.actions.push(Action::Send {
                        link: back,
                        frame: wire::frame(&h, body),
                    });
                }
                SosHelp::Coming(c) => {
                    c.verify()?;
                    if stale(c.time_s, COMING_KEEP_MS, now) {
                        return Ok(());
                    }
                    let k = (c.sos_sender, c.helper);
                    if self.comings.get(&k).is_some_and(|o| o.time_s >= c.time_s) {
                        return Ok(());
                    }
                    self.learn_lasting(&h, coming_key(&c), body, now + COMING_KEEP_MS, now);
                    self.comings.insert(k, c.clone());
                    self.events.push(Event::Coming {
                        msg_id: h.msg_id,
                        coming: c,
                        hops: h.hops + 1,
                    });
                    self.relay(&mut h, body, link, rx, now);
                }
            },
            Kind::Ack => self.on_acks(link, &wire::decode_acks(body)?, now),
            Kind::Trace => {
                let mut t = Trace::decode(body)?;
                if t.reply {
                    if self.traces.remove(&t.reference) {
                        self.events.push(Event::Trace {
                            msg_id: t.reference,
                            hops: t.hops,
                        });
                    } else if let Some(back) = self.seen.get(&t.reference).and_then(|m| m.from) {
                        self.actions.push(Action::Send {
                            link: back,
                            frame: bytes.to_vec(),
                        });
                    }
                    return Ok(());
                }
                t.hops.push(TraceHop {
                    node: self.node_id,
                    rssi_neg: (-rx.rssi).clamp(0, 255) as u8,
                    snr_q: rx.snr_q,
                    transport: rx.transport,
                });
                if h.dst == self.node_id {
                    let rid = self.new_id();
                    let mut rh = Header::new(Kind::Trace, Prio::STATUS, rid, NodeId::REVERSE);
                    rh.ttl_units = 1;
                    let reply = Trace {
                        reply: true,
                        reference: t.reference,
                        hops: t.hops,
                    };
                    self.remember(rid, None, &rh, &[], now);
                    self.actions.push(Action::Send {
                        link,
                        frame: wire::frame(&rh, &reply.encode()),
                    });
                } else {
                    let body = t.encode();
                    self.relay(&mut h, &body, link, rx, now);
                }
            }
            Kind::SyncOffer => {
                // Nachbar mit aelterer Version: alles, was nicht im Filter ist
                let bloom = Bloom(body.try_into().map_err(|_| Error::Truncated)?);
                let missing: Vec<[u8; 4]> = self
                    .store
                    .iter()
                    .map(|(id, _)| *id)
                    .filter(|id| !bloom.contains(*id))
                    .collect();
                self.sync_give(link, missing, now);
                // ... und unseren Filter, damit er uns auch schickt, was fehlt
                if self.bloom_sent.insert(link) {
                    self.send_bloom(link);
                }
            }
            Kind::SyncReq => {
                let msg = SyncMsg::decode(body)?;
                self.on_sync(link, msg, now);
            }
            // reserviert / noch nicht umgesetzt
            Kind::Announce | Kind::RouteReq | Kind::RouteRep => {}
        }
        Ok(())
    }

    /// Rahmen an mich angenommen: Nachweis merken und "angekommen" quittieren.
    fn accept(&mut self, id: [u8; 4], read: [u8; 8], link: LinkId, now: u64) {
        self.proofs.insert(id, read);
        self.queue_ack(link, id, crypto::step(id, read), now);
    }

    /// Platz fuer eine weitere unvollstaendige grosse Nachricht: voll weicht die,
    /// die zuerst ablaeuft.
    fn group_in(&mut self, group: [u8; 4], h: &Header, now: u64) -> &mut GroupIn {
        if !self.groups_in.contains_key(&group) && self.groups_in.len() >= MAX_GROUPS_IN {
            if let Some(k) = self
                .groups_in
                .iter()
                .min_by_key(|(_, g)| g.expires)
                .map(|(k, _)| *k)
            {
                self.groups_in.remove(&k);
            }
        }
        self.groups_in
            .entry(group)
            .or_insert_with(|| GroupIn::new(h.prio, now + h.ttl_ms()))
    }

    /// Fragment an mich: Absender pruefen, quittieren, sammeln, bei
    /// Vollstaendigkeit entschluesseln. Stuecke von niemandem, den ich kenne,
    /// werden nicht quittiert: beim Absender steht nicht faelschlich "angekommen".
    fn on_fragment(&mut self, h: &Header, body: &[u8], link: LinkId, now: u64) -> Result<()> {
        let (fh, part) = FragHead::decode(body.get(crypto::LOCK_LEN..).unwrap_or(&[]))?;
        let first = (fh.index == 0).then_some((fh.group, part));
        let group = self.groups_in.get(&fh.group).and_then(|g| g.from);
        let origin = self.origin(h, body, first, now).or_else(|| {
            // Unbekannter, dessen Schluessel im ersten Stueck schon da war
            let (from, keys, by_link) = group?;
            let (lock, rest) = body.split_at_checked(crypto::LOCK_LEN)?;
            let p = crypto::proofs(&keys.ack, h.msg_id, &h.aad(), rest);
            (p.lock == lock).then_some(Origin {
                from,
                keys,
                read: p.read,
                by_link,
            })
        });
        let Some(o) = origin else {
            // der Schluessel kommt vielleicht noch: aufheben, nicht quittieren
            let open = self.sos_accepts(now) || self.invite_gen > 0;
            if open && !self.group_last.contains_key(&fh.group) {
                let g = self.group_in(fh.group, h, now);
                if g.from.is_none() && g.bytes() + body.len() <= MAX_GROUP_BYTES {
                    g.wait.push((h.msg_id, body.to_vec(), link));
                }
            }
            return Ok(());
        };
        if group.is_some_and(|(from, ..)| from != o.from) {
            return Err(Error::Invalid("fragment")); // gleiche Nummer, anderer Absender
        }
        self.accept(h.msg_id, o.read, link, now);
        if self.group_last.contains_key(&fh.group) {
            return Ok(()); // schon fertig
        }
        let g = self.group_in(fh.group, h, now);
        g.from = Some((o.from, o.keys, o.by_link));
        let wait = std::mem::take(&mut g.wait);
        if g.bytes() + body.len() > MAX_GROUP_BYTES {
            self.groups_in.remove(&fh.group);
            return Err(Error::Invalid("zu gross"));
        }
        let whole = g.parts.add(&body[crypto::LOCK_LEN..])?;
        let prio = g.prio;
        let Some(sealed) = whole else {
            // jetzt, wo der Absender bekannt ist: die aufgehobenen Stuecke
            for (id, body, link) in wait {
                let wh = Header { msg_id: id, ..*h };
                let _ = self.on_fragment(&wh, &body, link, now);
            }
            return Ok(());
        };
        self.groups_in.remove(&fh.group);
        // gleicher Kopf wie beim Verschluesseln (siehe send)
        let vh = Header::new(Kind::Data, prio, fh.group, self.node_id);
        if let Some(plain) = self.open_from(&o, &vh, &sealed, now) {
            let content = Content::decode(&plain)?;
            self.intro_to.remove(&o.from);
            self.group_last.insert(fh.group, h.msg_id);
            self.remember(fh.group, Some(link), &vh, &[], now);
            self.events.push(Event::Message {
                from: o.from,
                msg_id: fh.group,
                content,
                hops: h.hops + 1,
            });
        }
        Ok(())
    }

    /// Fragment an einen Kanal: sammeln, fertig als [`Event::Channel`] abgeben.
    fn on_channel_fragment(
        &mut self,
        h: &Header,
        body: &[u8],
        link: LinkId,
        now: u64,
    ) -> Result<()> {
        let (fh, _) = FragHead::decode(body)?;
        if self.group_last.contains_key(&fh.group) {
            return Ok(());
        }
        let g = self.group_in(fh.group, h, now);
        if g.parts.bytes() + body.len() > MAX_GROUP_BYTES {
            self.groups_in.remove(&fh.group);
            return Err(Error::Invalid("zu gross"));
        }
        let Some(whole) = g.parts.add(body)? else {
            return Ok(());
        };
        let prio = g.prio;
        self.groups_in.remove(&fh.group);
        self.group_last.insert(fh.group, h.msg_id);
        let vh = Header::new(Kind::Data, prio, fh.group, h.dst);
        self.remember(fh.group, Some(link), &vh, &[], now);
        self.events.push(Event::Channel {
            ch: h.dst,
            msg_id: fh.group,
            body: whole,
            hops: h.hops + 1,
        });
        Ok(())
    }

    fn remember(&mut self, id: [u8; 4], from: Option<LinkId>, h: &Header, body: &[u8], now: u64) {
        let life = if h.kind.store_and_forward() {
            h.ttl_ms()
        } else {
            10 * 60_000
        };
        self.seen.insert(
            id,
            Meta {
                from,
                dst: h.dst,
                kind: h.kind,
                expires: now + life.max(60_000),
                last: now,
                max: h.max_hops,
                lock: wire::lock_of(h.kind, body),
            },
        );
    }

    fn keep(&mut self, id: [u8; 4], frame: &[u8], expires: u64, prio: Prio) {
        self.store.insert(
            id,
            Stored {
                frame: frame.to_vec(),
                expires,
                prio,
            },
        );
        self.trim_store();
    }

    /// Speicher begrenzen: zuerst Gebremstes, dann niedrige Prioritaet, dann aelteste.
    fn trim_store(&mut self) {
        while self.store.bytes() > self.cfg.store_bytes {
            // zuerst weicht, was noch gebremst wartet, und zwar vom Nachbarn mit
            // den meisten: eine Flut verdraengt so nur sich selbst
            let flood = self.late.values_mut().max_by_key(|w| w.len());
            if let Some((_, _, id)) = flood.and_then(BTreeSet::pop_last) {
                self.store.remove(&id);
            } else if !self.store.drop_least() {
                break;
            }
        }
    }

    /// Fremden Rahmen weitergeben (und bei Daten/SOS speichern).
    fn relay(&mut self, h: &mut Header, body: &[u8], from: LinkId, rx: RxInfo, now: u64) {
        if !self.cfg.relay {
            return;
        }
        h.hops = h.hops.saturating_add(1).min(15);
        let expires = now + h.ttl_ms();
        let frame = wire::frame(h, body);
        // sendebremse je nachbar (notrufe ausgenommen)
        if h.prio != Prio::SOS && !self.brake_ok(from, now) {
            self.braked += 1;
            // Nicht vergessen, nur spaeter weitergeben: beim Treffen kommen leicht
            // tausend getragene Nachrichten auf einmal, und wir haben sie gerade
            // als gesehen gemerkt (der Nachbar bietet sie nie wieder an). Dafuer
            // muss aber nichts anderes aus dem Speicher weichen.
            let room = self.store.bytes() + frame.len() <= self.cfg.store_bytes;
            if h.kind.store_and_forward() && room {
                self.keep(h.msg_id, &frame, expires, h.prio);
                if self.late.values().all(BTreeSet::is_empty) {
                    self.late_at = now + LATE_EVERY_MS;
                }
                self.late.entry(from).or_default().insert((
                    h.prio,
                    std::cmp::Reverse(expires),
                    h.msg_id,
                ));
            }
            return;
        }
        if h.kind.store_and_forward() {
            self.keep(h.msg_id, &frame, expires, h.prio);
        }
        // am rand der reichweite: nur noch auf einem gelernten weg weiter
        if h.hops >= h.max_hops && self.route(h.dst, Some(from), now).is_none() {
            return;
        }
        self.dispatch(h.dst, frame, Some(from), Some(rx), now);
    }

    /// Gebremste Rahmen im erlaubten Takt weitergeben: das Wichtigste zuerst,
    /// dann das Neueste.
    fn release_late(&mut self, now: u64) {
        if now < self.late_at || self.late.is_empty() {
            return;
        }
        self.late_at = now + LATE_EVERY_MS;
        for (link, mut wait) in std::mem::take(&mut self.late) {
            while let Some((_, _, id)) = wait.first().copied() {
                // inzwischen zugestellt, abgelaufen oder verdraengt?
                let Some(st) = self.store.get(&id).filter(|s| s.expires > now) else {
                    wait.pop_first();
                    continue;
                };
                let mut frame = st.frame.clone();
                frame[9] = ttl_units(st.expires - now);
                if !self.brake_ok(link, now) {
                    break;
                }
                wait.pop_first();
                let Ok((h, _)) = Header::decode(&frame) else {
                    continue;
                };
                if self.cfg.relay
                    && (h.hops < h.max_hops || self.route(h.dst, Some(link), now).is_some())
                {
                    // zufaellige Pause wie sonst auch, sonst senden alle zugleich
                    let rx = RxInfo {
                        rssi: -80,
                        snr_q: 0,
                        transport: 0,
                    };
                    self.dispatch(h.dst, frame, Some(link), Some(rx), now);
                }
            }
            if !wait.is_empty() {
                self.late.insert(link, wait);
            }
        }
    }

    /// Vorrat des Nachbarn auffuellen und einen Rahmen abbuchen.
    fn brake_ok(&mut self, link: LinkId, now: u64) -> bool {
        let (rate, burst) = (self.cfg.relay_per_s as f64, self.cfg.relay_burst as f64);
        let b = self.brake.entry(link).or_insert((burst, now));
        b.0 = (b.0 + (now.saturating_sub(b.1)) as f64 * rate / 1000.0).min(burst);
        b.1 = now;
        if b.0 >= 1.0 {
            b.0 -= 1.0;
            true
        } else {
            false
        }
    }

    /// Gelernter Weg zu `dst`, falls gueltig und nicht zurueck zum Vorgaenger.
    fn route(&self, dst: NodeId, from: Option<LinkId>, now: u64) -> Option<LinkId> {
        let &(link, until) = self.routes.get(&dst)?;
        (until > now && Some(link) != from && self.links.contains(&link)).then_some(link)
    }

    fn dispatch(
        &mut self,
        dst: NodeId,
        frame: Vec<u8>,
        from: Option<LinkId>,
        rx: Option<RxInfo>,
        now: u64,
    ) {
        let id: [u8; 4] = frame[2..6].try_into().expect("kopf");
        if let Some(link) = self.route(dst, from, now) {
            self.forwarded += from.is_some() as u64;
            self.actions.push(Action::Send { link, frame });
            return;
        }
        match rx {
            None => self.actions.push(Action::Broadcast {
                frame,
                except: None,
            }),
            Some(rx) => {
                // starker empfang = nah am absender = laenger warten
                let strength = (rx.rssi as i64 + 130).clamp(0, 100) as u64;
                let delay = self.cfg.flood_base_ms
                    + strength * self.cfg.flood_span_ms / 100
                    + (self.rng.next_u32() as u64 % self.cfg.flood_jitter_ms.max(1));
                let prio_fast = frame[1] >> 6 == 0;
                let due = now + if prio_fast { delay / 3 } else { delay };
                self.pending.insert(
                    id,
                    Pending {
                        due,
                        frame,
                        except: from,
                        dups: 0,
                    },
                );
            }
        }
    }

    fn queue_ack(&mut self, link: LinkId, id: [u8; 4], proof: [u8; 8], now: u64) {
        if !self.cfg.send_acks {
            return;
        }
        let r = wire::ack_ref(id);
        let list = &mut self.acks.entry(link).or_insert((now, vec![])).1;
        // "gelesen" schliesst "angekommen" ein: eine Quittung reicht
        let got = crypto::step(id, proof);
        if let Some(e) = list.iter_mut().find(|e| **e == (r, got)) {
            e.1 = proof;
        } else if !list
            .iter()
            .any(|e| e.0 == r && (e.1 == proof || crypto::step(id, e.1) == proof))
        {
            list.push((r, proof));
        }
    }

    /// Quittungen auswerten. Es gilt nur, was zum Schloss einer Nachricht passt,
    /// die hier vorbeikam; alles andere ist erfunden und bewirkt nichts.
    fn on_acks(&mut self, from: LinkId, acks: &[Ack], now: u64) {
        for &(r, proof) in acks {
            let hits: Vec<([u8; 4], AckState, Option<LinkId>, NodeId)> = self
                .seen
                .iter()
                .filter(|(id, _)| wire::ack_ref(**id) == r)
                .filter_map(|(id, m)| {
                    let st = wire::check_ack(*id, m.lock?, proof)?;
                    Some((*id, st, m.from, m.dst))
                })
                .collect();
            for (id, st, back, dst) in hits {
                self.routes.insert(dst, (from, now + self.cfg.route_ttl_ms));
                self.store.remove(&id);
                self.pending.remove(&id);
                let Some(group) = self.outbox.get(&id).map(|o| o.group) else {
                    // fremde: nachweis merken und auf dem rueckweg weitergeben
                    if st == AckState::Read || !self.acked.contains_key(&id) {
                        self.acked.insert(id, proof);
                    }
                    if let Some(b) = back {
                        self.queue_ack(b, id, proof, now);
                    }
                    continue;
                };
                let whole = match group {
                    // Fragment: das Ganze ist zugestellt, wenn alle Teile quittiert sind
                    Some(g) => {
                        self.delivered.insert(id);
                        let Some(go) = self.groups_out.get_mut(&g) else {
                            continue;
                        };
                        go.open.remove(&id);
                        if !go.open.is_empty() && st != AckState::Read {
                            continue;
                        }
                        g
                    }
                    None => id,
                };
                if self.delivered.insert(whole) {
                    self.events.push(Event::Delivered { msg_id: whole });
                    // angekommen heisst: er hat mich ueber den Link angenommen
                    self.intro_to
                        .retain(|p, i| i.is_none() || p.node_id() != dst);
                }
                if st == AckState::Read && self.read.insert(whole) {
                    self.events.push(Event::Read { msg_id: whole });
                }
            }
        }
    }

    // ------------------------------------------------------------ zeit

    /// Zeitpunkt der naechsten Wiederholung nach `retries` bisherigen. `grow`:
    /// wachsende Pausen (alles, was ueber LoRa darf); sonst immer `retry_ms`
    /// (Fotos, Sprache, Skizzen: nur Bluetooth/WLAN, viele Stuecke).
    pub fn retry_at(&self, sent_at: u64, retries: u8, grow: bool) -> u64 {
        let mut t = sent_at;
        let mut step = self.cfg.retry_ms;
        for _ in 0..=retries {
            t += step;
            if grow {
                step = (step * 4).min(self.cfg.retry_ms * RETRY_GROWTH_MAX);
            }
        }
        t
    }

    fn retry_due(&self, id: &[u8; 4], o: &Outgoing) -> u64 {
        let grow = self
            .store
            .get(id)
            .is_none_or(|st| st.prio != Prio::BACKGROUND);
        self.retry_at(o.sent_at, o.retries, grow)
    }

    /// Wann [`Node::tick`] das naechste Mal etwas zu tun hat (ms, nie vor `now`):
    /// faellige Weiterleitung, gesammelte Quittungen, Wiederholung ohne
    /// Quittung, Sicherheitsmeldung auf Suche, erneuerte Lagekarte.
    /// Dazwischen darf die App schlafen, solange keine Daten kommen. `u64::MAX`:
    /// nichts zu tun. Aufraeumen ist keine Frist; es laeuft beim naechsten
    /// Aufwachen mit (hoechstens alle [`GC_EVERY_MS`]).
    pub fn next_due(&self, now: u64) -> u64 {
        let mut due = u64::MAX;
        if let Some(t) = self.pending.values().map(|p| p.due).min() {
            due = due.min(t);
        }
        if let Some(&t) = self.echo_due.values().min() {
            due = due.min(t);
        }
        if !self.late.is_empty() {
            due = due.min(self.late_at);
        }
        for (t, l) in self.acks.values() {
            due = due.min(if l.len() >= wire::ACKS_MAX {
                now
            } else {
                t + self.cfg.ack_delay_ms
            });
        }
        for (id, o) in &self.outbox {
            let max = if o.group.is_some() {
                MAX_RETRIES_FRAG
            } else {
                MAX_RETRIES
            };
            if o.retries < max && !self.delivered.contains(id) {
                due = due.min(self.retry_due(id, o));
            }
        }
        if let Some(t) = self
            .lasting
            .values()
            .map(|l| l.kept_until.min(l.until))
            .min()
        {
            due = due.min(t);
        }
        due.max(now)
    }

    pub fn tick(&mut self, now: u64) {
        self.release_late(now);
        // faellige weiterleitungen
        let due: Vec<[u8; 4]> = self
            .pending
            .iter()
            .filter(|(_, p)| p.due <= now)
            .map(|(k, _)| *k)
            .collect();
        for id in due {
            if let Some(p) = self.pending.remove(&id) {
                self.forwarded += 1;
                self.actions.push(Action::Broadcast {
                    frame: p.frame,
                    except: p.except,
                });
            }
        }
        // sicherheitsmeldungen auf eine suche hin erneut aussenden
        let echoes: Vec<(PublicId, u32)> = self
            .echo_due
            .iter()
            .filter(|(_, &t)| t <= now)
            .map(|(k, _)| *k)
            .collect();
        for k in echoes {
            self.echo_due.remove(&k);
            if let Some((s, _)) = self.safes.get(&k.0).filter(|(s, _)| s.time_s == k.1) {
                let s = s.clone();
                self.broadcast_safe(&s, now);
            }
        }
        // quittungen gesammelt senden
        let ready: Vec<LinkId> = self
            .acks
            .iter()
            .filter(|(_, (t, l))| now >= t + self.cfg.ack_delay_ms || l.len() >= wire::ACKS_MAX)
            .map(|(k, _)| *k)
            .collect();
        for link in ready {
            let (_, all) = self.acks.remove(&link).expect("da");
            for list in all.chunks(wire::ACKS_MAX) {
                let id = self.new_id();
                let mut h = Header::new(Kind::Ack, Prio::STATUS, id, NodeId::REVERSE);
                h.ttl_units = 1;
                self.remember(id, None, &h, &[], now);
                self.actions.push(Action::Send {
                    link,
                    frame: wire::frame(&h, &wire::encode_acks(list)),
                });
            }
        }
        // keine quittung? gelernten weg vergessen und mit derselben id an alle nachbarn
        // wiederholen. vorgaenger, die die nachricht noch gespeichert haben, leiten sie erneut
        // weiter; der empfaenger quittiert nur nochmal (keine doppelten nachrichten).
        let retry: Vec<[u8; 4]> = self
            .outbox
            .iter()
            .filter(|(id, o)| {
                o.retries
                    < if o.group.is_some() {
                        MAX_RETRIES_FRAG
                    } else {
                        MAX_RETRIES
                    }
                    && !self.delivered.contains(*id)
                    && now >= self.retry_due(id, o)
            })
            .map(|(k, _)| *k)
            .collect();
        for id in retry {
            let o = self.outbox.get_mut(&id).expect("da");
            o.retries += 1;
            let dst = o.dst;
            // ringe auf dem wasser: jede wiederholung streut weiter
            let reach = if o.retries == 1 { 11 } else { 15 };
            self.routes.remove(&dst);
            if let Some(m) = self.seen.get_mut(&id) {
                m.max = m.max.max(reach);
            }
            if let Some(st) = self.store.get(&id) {
                let mut f = st.frame.clone();
                f[9] = ttl_units(st.expires.saturating_sub(now));
                wire::set_reach(&mut f, reach);
                self.actions.push(Action::Broadcast {
                    frame: f,
                    except: None,
                });
            }
        }
        // langlebige Inhalte: ist die Kopie im Speicher abgelaufen, unter neuer ID
        // wieder hineinlegen (nicht senden) – neue Nachbarn bekommen sie beim Abgleich
        self.lasting.retain(|_, l| l.until > now);
        let gone: Vec<Vec<u8>> = self
            .lasting
            .iter()
            .filter(|(_, l)| now >= l.kept_until)
            .map(|(k, _)| k.clone())
            .collect();
        for k in gone {
            let id = self.new_id();
            let l = self.lasting.get_mut(&k).expect("da");
            let mut h = Header::new(l.kind, l.prio, id, NodeId::BROADCAST);
            h.ttl_units = ttl_units(l.until - now);
            l.kept_until = now + h.ttl_ms();
            let frame = wire::frame(&h, &l.body);
            self.remember(id, None, &h, &[], now);
            self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        }
        // aufraeumen: nur alle GC_EVERY_MS, das spart Akku bei vollem Speicher
        if now < self.gc_at {
            return;
        }
        self.gc_at = now + GC_EVERY_MS;
        self.chan_out.retain(|_, (_, t)| now < *t + 25 * 3_600_000);
        let (outbox, groups, chan) = (&self.outbox, &self.groups_out, &self.chan_out);
        self.handed.retain(|(id, _)| {
            outbox.contains_key(id)
                || groups.contains_key(id)
                || chan.values().any(|(w, _)| w == id)
        });
        self.founds
            .retain(|_, f| now < f.time_s as u64 * 1000 + FOUND_KEEP_MS);
        self.comings
            .retain(|_, c| now < c.time_s as u64 * 1000 + COMING_KEEP_MS);
        self.limit();
        self.marks.retain(|_, m| m.expires_ms() > now);
        let marks = &self.marks;
        self.my_marks.retain(|id| marks.contains_key(id));
        let marks = &self.marks;
        // Stimmen ohne Punkt hoechstens 3 Tage
        self.votes.retain(|id, vs| {
            marks.contains_key(id)
                || vs
                    .values()
                    .any(|(_, t)| *t as u64 * 1000 + 72 * 3_600_000 > now)
        });
        self.store.expire(now);
        self.safes.retain(|_, (_, t)| now < *t + SAFE_KEEP_MS);
        self.echoed.retain(|_, t| now < *t + ECHO_PAUSE_MS);
        self.seen.retain(|_, m| m.expires > now);
        let seen = &self.seen;
        self.proofs.retain(|id, _| seen.contains_key(id));
        self.routes.retain(|_, (_, t)| *t > now);
        let gap = self.cfg.sos_gap_ms;
        self.sos_last.retain(|_, t| now < *t + gap);
        let links = &self.links;
        let late = &self.late;
        self.brake
            .retain(|l, _| links.contains(l) || late.contains_key(l));
        self.outbox.retain(|_, o| now < o.sent_at + 25 * 3_600_000);
        self.groups_out
            .retain(|_, g| now < g.sent_at + 25 * 3_600_000);
        self.groups_in.retain(|_, g| g.expires > now);
        let (outbox, groups) = (&self.outbox, &self.groups_out);
        self.delivered
            .retain(|id| outbox.contains_key(id) || groups.contains_key(id));
        self.read
            .retain(|id| outbox.contains_key(id) || groups.contains_key(id));
        let seen = &self.seen;
        self.read_in.retain(|id| seen.contains_key(id));
        self.acked.retain(|id, _| seen.contains_key(id));
        self.group_last.retain(|id, _| seen.contains_key(id));
        // was nicht mehr im Speicher liegt, kann auch nicht doppelt hinausgehen
        let store = &self.store;
        self.sync_sent
            .values_mut()
            .for_each(|ids| ids.retain(|id| store.contains(id)));
    }

    /// Obergrenzen einhalten, falls jemand das Netz mit Meldungen flutet. Eigenes
    /// weicht dabei zuletzt.
    fn limit(&mut self) {
        let me = self.public;
        let help = |by: &PublicId, time_s: u32| (*by == me, time_s);
        let it = self.comings.iter().map(|(k, c)| (help(&k.1, c.time_s), *k));
        for k in surplus(HELP_MAX, self.comings.len(), it) {
            self.comings.remove(&k);
        }
        let it = self
            .founds
            .iter()
            .map(|(k, f)| (help(&f.finder, f.time_s), *k));
        for k in surplus(HELP_MAX, self.founds.len(), it) {
            self.founds.remove(&k);
        }
        // Stimmen zuerst, dann Punkte, dann Hilfe
        let rank = |l: &Lasting| {
            let mine = match l.kind {
                Kind::Mark => Mark::decode(&l.body).is_ok_and(|m| self.my_marks.contains(&m.id())),
                _ => l.body.windows(32).any(|w| w == me.0),
            };
            let kind = match l.kind {
                Kind::Vote => 0,
                Kind::Mark => 1,
                _ => 2,
            };
            (mine, kind, l.until)
        };
        let it = self.lasting.iter().map(|(k, l)| (rank(l), k.clone()));
        for k in surplus(LASTING_MAX, self.lasting.len(), it) {
            self.lasting.remove(&k);
        }
        // eigene, noch nicht zugestellte und getragene Nachrichten muessen bekannt
        // bleiben, sonst gingen sie beim naechsten Empfang noch einmal hinaus
        let it = self.seen.iter().map(|(id, m)| {
            let needed = self.outbox.contains_key(id)
                || self.groups_out.contains_key(id)
                || self.store.contains(id);
            ((needed, m.expires), *id)
        });
        for id in surplus(SEEN_MAX, self.seen.len(), it) {
            self.seen.remove(&id);
        }
    }
}

/// Welche Eintraege weg muessen, damit hoechstens `max` bleiben: die mit dem
/// kleinsten Rang. Nimmt gleich ein Zehntel mehr, damit eine Flut nicht bei
/// jedem Aufraeumen alles neu sortiert.
fn surplus<K, R: Ord>(max: usize, len: usize, all: impl Iterator<Item = (R, K)>) -> Vec<K> {
    if len <= max {
        return vec![];
    }
    let mut v: Vec<(R, K)> = all.collect();
    v.sort_unstable_by(|a, b| a.0.cmp(&b.0));
    v.truncate((len - max + max / 10).min(len));
    v.into_iter().map(|(_, k)| k).collect()
}

// ------------------------------------------------------------ abbild

/// Version des gespeicherten Abbilds (innen, nach dem Entschluesseln).
/// Schluessel eines "ich komme" unter den langlebigen Inhalten.
fn coming_key(c: &Coming) -> Vec<u8> {
    let mut k = vec![b'c'];
    k.extend_from_slice(&c.sos_sender.0);
    k.extend_from_slice(&c.helper.0);
    k
}

/// 1: bis Punkt 2; 2: dazu eigener und fremde Notrufe, Einfuehrungen;
/// 3: dazu der Zustand der Schicht darueber (Gruppen, [`Node::extra`]).
/// 4: Funkformat 2 (Schloss je Nachricht, Nachweise, unterschriebene Stimmen);
/// 5: dazu Kontakt-Links.
const STATE_VERSION: u8 = 5;

fn put_u64(v: &mut Vec<u8>, x: u64) {
    v.extend_from_slice(&x.to_be_bytes());
}

/// Pruefsumme ohne Version und Zeitpunkt (die ersten 9 Byte).
fn state_sum(plain: &[u8]) -> u64 {
    use std::hash::Hasher;
    let mut h = std::hash::DefaultHasher::new();
    h.write(&plain[9..]);
    h.finish()
}

fn get_u64(r: &mut crate::util::Reader) -> Result<u64> {
    Ok(u64::from_be_bytes(r.array::<8>()?))
}

fn put_len(v: &mut Vec<u8>, n: usize) {
    crate::util::put_varint(v, n as u32);
}

fn put_blob(v: &mut Vec<u8>, b: &[u8]) {
    put_len(v, b.len());
    v.extend_from_slice(b);
}

fn get_blob<'a>(r: &mut crate::util::Reader<'a>) -> Result<&'a [u8]> {
    let n = r.varint()? as usize;
    r.bytes(n)
}

fn put_ids<'a>(v: &mut Vec<u8>, ids: impl ExactSizeIterator<Item = &'a [u8; 4]>) {
    put_len(v, ids.len());
    for id in ids {
        v.extend_from_slice(id);
    }
}

fn get_ids(r: &mut crate::util::Reader) -> Result<Vec<[u8; 4]>> {
    let n = r.varint()?;
    (0..n).map(|_| r.array::<4>()).collect()
}

impl Node {
    /// Zustand, der einen Neustart der App ueberleben muss, verschluesselt mit
    /// dem eigenen Schluessel: getragene Nachrichten, eigene Warteschlange,
    /// gesehene IDs, Quittungen, langlebige Inhalte (Lagekarte, Stimmen,
    /// Gefunden) und Sicherheitsmeldungen. Nicht dabei: Verbindungen und Wege
    /// (gelten nach einem Neustart nicht mehr), halbe grosse Nachrichten.
    pub fn save_state(&mut self, now: u64) -> Vec<u8> {
        let v = self.plain_state(now);
        self.saved_sum = Some(state_sum(&v));
        self.seal(&v)
    }

    /// Wie [`Node::save_state`], aber `None`, wenn sich seit dem letzten Sichern
    /// nichts geaendert hat (spart Schreibvorgaenge).
    pub fn save_state_if_changed(&mut self, now: u64) -> Option<Vec<u8>> {
        let v = self.plain_state(now);
        let sum = Some(state_sum(&v));
        if sum == self.saved_sum {
            return None;
        }
        self.saved_sum = sum;
        Some(self.seal(&v))
    }

    fn seal(&mut self, plain: &[u8]) -> Vec<u8> {
        let mut nonce = [0u8; 12];
        self.rng.fill_bytes(&mut nonce);
        crypto::seal_state(&self.me, nonce, plain)
    }

    /// Zustand fuer die Sicherungsdatei: wie [`Node::save_state`], aber ohne die
    /// fremden Nachrichten, die dieses Handy nur weitertraegt.
    pub fn save_own_state(&mut self, now: u64) -> Vec<u8> {
        let v = self.plain(now, true);
        self.seal(&v)
    }

    fn plain_state(&self, now: u64) -> Vec<u8> {
        self.plain(now, false)
    }

    fn plain(&self, now: u64, own: bool) -> Vec<u8> {
        let mut v = vec![STATE_VERSION];
        put_u64(&mut v, now);

        let store: Vec<_> = self
            .store
            .iter()
            .filter(|(id, s)| s.expires > now && (!own || self.outbox.contains_key(*id)))
            .collect();
        put_len(&mut v, store.len());
        for (id, s) in store {
            v.extend_from_slice(id);
            put_u64(&mut v, s.expires);
            v.push(s.prio.0);
            put_blob(&mut v, &s.frame);
        }

        let seen: Vec<_> = self.seen.iter().filter(|(_, m)| m.expires > now).collect();
        put_len(&mut v, seen.len());
        for (id, m) in seen {
            v.extend_from_slice(id);
            v.extend_from_slice(&m.dst.0);
            v.push(m.kind as u8);
            put_u64(&mut v, m.expires);
            put_u64(&mut v, m.last);
            v.push(m.max);
            v.push(m.lock.is_some() as u8);
            v.extend_from_slice(m.lock.as_ref().map_or(&[][..], |l| l));
        }

        put_len(&mut v, self.outbox.len());
        for (id, o) in &self.outbox {
            v.extend_from_slice(id);
            v.extend_from_slice(&o.dst.0);
            put_u64(&mut v, o.sent_at);
            v.push(o.retries);
            match o.group {
                Some(g) => {
                    v.push(1);
                    v.extend_from_slice(&g);
                }
                None => v.push(0),
            }
        }

        put_len(&mut v, self.groups_out.len());
        for (id, g) in &self.groups_out {
            v.extend_from_slice(id);
            put_u64(&mut v, g.sent_at);
            put_ids(&mut v, g.open.iter());
        }

        put_ids(&mut v, self.delivered.iter());
        put_ids(&mut v, self.read.iter());
        put_ids(&mut v, self.read_in.iter());

        put_len(&mut v, self.acked.len());
        for (id, proof) in self.acked.iter() {
            v.extend_from_slice(id);
            v.extend_from_slice(proof);
        }

        put_len(&mut v, self.group_last.len());
        for (g, last) in &self.group_last {
            v.extend_from_slice(g);
            v.extend_from_slice(last);
        }

        let lasting: Vec<_> = self.lasting.iter().filter(|(_, l)| l.until > now).collect();
        put_len(&mut v, lasting.len());
        for (key, l) in lasting {
            put_blob(&mut v, key);
            v.push(l.kind as u8);
            v.push(l.prio.0);
            put_blob(&mut v, &l.body);
            put_u64(&mut v, l.until);
            put_u64(&mut v, l.kept_until);
        }
        put_ids(&mut v, self.my_marks.iter());

        put_len(&mut v, self.safes.len());
        for (s, t) in self.safes.values() {
            put_u64(&mut v, *t);
            put_blob(&mut v, &s.encode());
        }

        // ab Version 2: Notrufe und Einfuehrungen
        match &self.my_sos {
            Some(m) => {
                v.push(1);
                put_ids(&mut v, m.ids.iter());
                put_blob(&mut v, &m.sos.encode());
                v.extend_from_slice(&m.first_s.to_be_bytes());
                v.extend_from_slice(&m.count.to_be_bytes());
                put_u64(&mut v, m.at);
                put_len(&mut v, m.heard.len());
                for h in &m.heard {
                    v.extend_from_slice(h);
                }
            }
            None => v.push(0),
        }
        let soses: Vec<_> = self
            .soses
            .values()
            .filter(|e| now < e.at + SOS_KEEP_MS)
            .collect();
        put_len(&mut v, soses.len());
        for e in soses {
            v.extend_from_slice(&e.msg_id);
            put_blob(&mut v, &e.sos.encode());
            v.extend_from_slice(&e.first_s.to_be_bytes());
            v.extend_from_slice(&e.count.to_be_bytes());
            v.push(e.hops);
            put_u64(&mut v, e.at);
        }
        let (by_link, by_sos): (Vec<_>, Vec<_>) =
            self.intro_to.iter().partition(|(_, i)| i.is_some());
        put_len(&mut v, by_sos.len());
        for (p, _) in by_sos {
            v.extend_from_slice(&p.0);
        }
        // ab Version 3
        put_blob(&mut v, &self.extra);
        // ab Version 4
        put_len(&mut v, self.proofs.len());
        for (id, proof) in &self.proofs {
            v.extend_from_slice(id);
            v.extend_from_slice(proof);
        }
        // ab Version 5
        v.extend_from_slice(&self.invite_gen.to_be_bytes());
        put_len(&mut v, by_link.len());
        for (p, i) in by_link {
            v.extend_from_slice(&p.0);
            v.extend_from_slice(&i.unwrap_or_default());
        }
        v
    }

    /// Gespeichertes Abbild laden (direkt nach dem Start, vor den ersten
    /// Verbindungen). Abgelaufenes wird verworfen. Bei einer beschaedigten oder
    /// fremden Datei bleibt der Knoten unveraendert und es kommt ein Fehler.
    pub fn load_state(&mut self, data: &[u8], now: u64) -> Result<()> {
        let plain = crypto::open_state(&self.me, data)?;
        // erst vollstaendig lesen, dann uebernehmen: nie ein halber Zustand
        let s = SavedState::read(&plain)?;
        for (id, st) in s.store {
            if st.expires > now {
                self.store.insert(id, st);
            }
        }
        for (id, m) in s.seen {
            if m.expires > now {
                self.seen.entry(id).or_insert(m);
            }
        }
        for (id, o) in s.outbox {
            self.outbox.entry(id).or_insert(o);
        }
        for (id, g) in s.groups_out {
            self.groups_out.entry(id).or_insert(g);
        }
        self.delivered.extend(s.delivered);
        self.read.extend(s.read);
        self.read_in.extend(s.read_in);
        for (id, st) in s.acked {
            self.acked.entry(id).or_insert(st);
        }
        self.proofs.extend(s.proofs);
        self.group_last.extend(s.group_last);
        // langlebige Inhalte: Lagekarte, Stimmen und Gefunden daraus wieder aufbauen
        for (key, l) in s.lasting {
            if l.until <= now {
                continue;
            }
            match l.kind {
                Kind::Mark => {
                    if let Ok(m) = Mark::decode(&l.body) {
                        if m.expires_ms() > now {
                            self.marks.insert(m.id(), m);
                        }
                    }
                }
                Kind::Vote => {
                    if let Ok(vt) = Vote::decode(&l.body) {
                        self.vote_in(vt.mark, vt.voter, vt.yes, vt.time_s);
                    }
                }
                Kind::Found => {
                    if let Ok(f) = Found::decode(&l.body) {
                        self.founds.entry(f.found).or_insert(f);
                    }
                }
                Kind::SosHelp => {
                    if let Ok(SosHelp::Coming(c)) = SosHelp::decode(&l.body) {
                        self.comings.entry((c.sos_sender, c.helper)).or_insert(c);
                    }
                }
                _ => {}
            }
            self.lasting.entry(key).or_insert(l);
        }
        let marks = &self.marks;
        self.my_marks
            .extend(s.my_marks.into_iter().filter(|id| marks.contains_key(id)));
        for (sf, t) in s.safes {
            if now < t + SAFE_KEEP_MS {
                self.learn_safe(&sf, t);
            }
        }
        if self.my_sos.is_none() {
            self.my_sos = s.my_sos;
        }
        for e in s.soses {
            if now < e.at + SOS_KEEP_MS {
                self.soses.entry(e.sos.sender).or_insert(e);
            }
        }
        self.intro_to.extend(s.intro_to);
        self.invite_gen = self.invite_gen.max(s.invite_gen);
        if self.extra.is_empty() {
            self.extra = s.extra;
        }
        // Speichergrenze wie im Betrieb (falls sie kleiner geworden ist)
        self.trim_store();
        Ok(())
    }
}

/// Gelesenes Abbild, bevor es uebernommen wird.
struct SavedState {
    store: Vec<([u8; 4], Stored)>,
    seen: Vec<([u8; 4], Meta)>,
    outbox: Vec<([u8; 4], Outgoing)>,
    groups_out: Vec<([u8; 4], GroupOut)>,
    delivered: Vec<[u8; 4]>,
    read: Vec<[u8; 4]>,
    read_in: Vec<[u8; 4]>,
    acked: Vec<([u8; 4], [u8; 8])>,
    proofs: Vec<([u8; 4], [u8; 8])>,
    group_last: Vec<([u8; 4], [u8; 4])>,
    lasting: Vec<(Vec<u8>, Lasting)>,
    my_marks: Vec<[u8; 4]>,
    safes: Vec<(Safe, u64)>,
    my_sos: Option<MySos>,
    soses: Vec<SosSeen>,
    intro_to: Vec<(PublicId, Option<Invite>)>,
    invite_gen: u32,
    extra: Vec<u8>,
}

impl SavedState {
    fn read(plain: &[u8]) -> Result<Self> {
        let mut r = crate::util::Reader::new(plain);
        let ver = r.u8()?;
        if ver == 0 || ver > STATE_VERSION {
            return Err(Error::Unknown(ver));
        }
        let _saved_at = get_u64(&mut r)?;

        let n = r.varint()?;
        let mut store = Vec::new();
        for _ in 0..n {
            let id = r.array::<4>()?;
            let expires = get_u64(&mut r)?;
            let prio = Prio(r.u8()?);
            let frame = get_blob(&mut r)?.to_vec();
            store.push((
                id,
                Stored {
                    frame,
                    expires,
                    prio,
                },
            ));
        }

        let n = r.varint()?;
        let mut seen = Vec::new();
        for _ in 0..n {
            let id = r.array::<4>()?;
            let dst = NodeId(r.array::<3>()?);
            let kind = Kind::from_u8(r.u8()?)?;
            let expires = get_u64(&mut r)?;
            let last = get_u64(&mut r)?;
            let max = r.u8()?;
            let lock = if ver >= 4 && r.u8()? != 0 {
                Some(r.array()?)
            } else {
                None
            };
            // Verbindungen gelten nach dem Neustart nicht mehr
            seen.push((
                id,
                Meta {
                    from: None,
                    dst,
                    kind,
                    expires,
                    last,
                    max,
                    lock,
                },
            ));
        }

        let n = r.varint()?;
        let mut outbox = Vec::new();
        for _ in 0..n {
            let id = r.array::<4>()?;
            let dst = NodeId(r.array::<3>()?);
            let sent_at = get_u64(&mut r)?;
            let retries = r.u8()?;
            let group = match r.u8()? {
                0 => None,
                _ => Some(r.array::<4>()?),
            };
            outbox.push((
                id,
                Outgoing {
                    dst,
                    sent_at,
                    retries,
                    group,
                },
            ));
        }

        let n = r.varint()?;
        let mut groups_out = Vec::new();
        for _ in 0..n {
            let id = r.array::<4>()?;
            let sent_at = get_u64(&mut r)?;
            let open = get_ids(&mut r)?.into_iter().collect();
            groups_out.push((id, GroupOut { open, sent_at }));
        }

        let delivered = get_ids(&mut r)?;
        let read = get_ids(&mut r)?;
        let read_in = get_ids(&mut r)?;

        let n = r.varint()?;
        let mut acked = Vec::new();
        for _ in 0..n {
            let id = r.array::<4>()?;
            if ver >= 4 {
                acked.push((id, r.array()?));
            } else {
                r.u8()?;
            }
        }

        let n = r.varint()?;
        let mut group_last = Vec::new();
        for _ in 0..n {
            group_last.push((r.array::<4>()?, r.array::<4>()?));
        }

        let n = r.varint()?;
        let mut lasting = Vec::new();
        for _ in 0..n {
            let key = get_blob(&mut r)?.to_vec();
            let kind = Kind::from_u8(r.u8()?)?;
            let prio = Prio(r.u8()?);
            let body = get_blob(&mut r)?.to_vec();
            let until = get_u64(&mut r)?;
            let kept_until = get_u64(&mut r)?;
            lasting.push((
                key,
                Lasting {
                    kind,
                    prio,
                    body,
                    until,
                    kept_until,
                },
            ));
        }
        let my_marks = get_ids(&mut r)?;

        let n = r.varint()?;
        let mut safes = Vec::new();
        for _ in 0..n {
            let t = get_u64(&mut r)?;
            let s = Safe::decode(get_blob(&mut r)?)?;
            safes.push((s, t));
        }

        let mut my_sos = None;
        let mut soses = Vec::new();
        let mut intro_to = Vec::new();
        if ver >= 2 {
            if r.u8()? == 1 {
                let ids = get_ids(&mut r)?;
                let sos = Sos::decode(get_blob(&mut r)?)?;
                let first_s = u32::from_be_bytes(r.array()?);
                let count = u32::from_be_bytes(r.array()?);
                let at = get_u64(&mut r)?;
                let n = r.varint()?;
                let mut heard = BTreeSet::new();
                for _ in 0..n {
                    heard.insert(r.array::<3>()?);
                }
                my_sos = Some(MySos {
                    ids,
                    sos,
                    first_s,
                    count,
                    at,
                    heard,
                });
            }
            let n = r.varint()?;
            for _ in 0..n {
                let msg_id = r.array::<4>()?;
                let sos = Sos::decode(get_blob(&mut r)?)?;
                let first_s = u32::from_be_bytes(r.array()?);
                let count = u32::from_be_bytes(r.array()?);
                let hops = r.u8()?;
                let at = get_u64(&mut r)?;
                soses.push(SosSeen {
                    sos,
                    msg_id,
                    first_s,
                    count,
                    hops,
                    at,
                });
            }
            let n = r.varint()?;
            for _ in 0..n {
                intro_to.push((PublicId(r.array()?), None));
            }
        }
        let extra = if ver >= 3 {
            get_blob(&mut r)?.to_vec()
        } else {
            vec![]
        };
        let mut proofs = Vec::new();
        if ver >= 4 {
            for _ in 0..r.varint()? {
                proofs.push((r.array()?, r.array()?));
            }
        } else {
            // Rahmen im alten Format versteht niemand mehr: Nachrichten, die beim
            // Update noch unterwegs waren, und Stimmen ohne Unterschrift entfallen
            let old = |k: Kind| k.version() > 1;
            store.retain(|(_, s): &([u8; 4], Stored)| Header::decode(&s.frame).is_ok());
            seen.retain(|(_, m)| !old(m.kind));
            lasting.retain(|(_, l): &(_, Lasting)| !old(l.kind));
            outbox.clear();
            groups_out.clear();
        }
        let mut invite_gen = 0;
        if ver >= 5 {
            invite_gen = u32::from_be_bytes(r.array()?);
            for _ in 0..r.varint()? {
                intro_to.push((PublicId(r.array()?), Some(r.array()?)));
            }
        }
        r.finish()?;
        Ok(Self {
            store,
            seen,
            outbox,
            groups_out,
            delivered,
            read,
            read_in,
            acked,
            proofs,
            group_last,
            lasting,
            my_marks,
            safes,
            my_sos,
            soses,
            intro_to,
            invite_gen,
            extra,
        })
    }
}
