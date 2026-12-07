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
//! Weiterleiten bis 24 h mit Bloom-Abgleich, Traceroute, signierter SOS.
//!
//! Noch offen: Kanaele im Mesh, Fragmentierung auf dem Transport, Announce mit
//! Faehigkeiten, Quittungen ebenfalls speichern-und-weiterleiten.

use crate::content::{Content, Position};
use crate::crypto;
use crate::identity::{Identity, NodeId, PublicId};
use crate::wire::{self, AckState, Bloom, Header, Kind, Prio, Sos, Trace, TraceHop};
use crate::{Error, Result};
use rand_core::RngCore;
use std::collections::{BTreeMap, BTreeSet, HashMap};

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
        Self { rssi: -80, snr_q: 20, transport: 0 }
    }
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub enum Action {
    /// An genau einen Nachbarn senden.
    Send { link: LinkId, frame: Vec<u8> },
    /// An alle Nachbarn senden (ausser dem, von dem der Rahmen kam).
    Broadcast { frame: Vec<u8>, except: Option<LinkId> },
}

#[derive(Clone, Debug, PartialEq)]
pub enum Event {
    Message { from: PublicId, msg_id: [u8; 4], content: Content, hops: u8 },
    Delivered { msg_id: [u8; 4] },
    Read { msg_id: [u8; 4] },
    Trace { msg_id: [u8; 4], hops: Vec<TraceHop> },
    Sos { msg_id: [u8; 4], sos: Sos, hops: u8 },
}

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
            retry_ms: 20_000,
            route_ttl_ms: 30 * 60_000,
            read_receipts: true,
        }
    }
}

struct Meta {
    from: Option<LinkId>,
    dst: NodeId,
    kind: Kind,
    expires: u64,
    /// zuletzt weitergeleitet oder quittiert (fuer wiederholungen)
    last: u64,
}

struct Stored {
    frame: Vec<u8>,
    expires: u64,
    prio: Prio,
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
}

/// Wiederholungen ohne Quittung, im Abstand `retry_ms`.
const MAX_RETRIES: u8 = 3;

pub struct Node {
    me: Identity,
    public: PublicId,
    node_id: NodeId,
    contacts: Vec<PublicId>,
    pub cfg: Config,
    rng: Box<dyn RngCore + Send + Sync>,
    links: BTreeSet<LinkId>,
    seen: HashMap<[u8; 4], Meta>,
    store: BTreeMap<[u8; 4], Stored>,
    routes: HashMap<NodeId, (LinkId, u64)>,
    outbox: HashMap<[u8; 4], Outgoing>,
    delivered: BTreeSet<[u8; 4]>,
    read: BTreeSet<[u8; 4]>,
    /// empfangene nachrichten, die schon gelesen wurden
    read_in: BTreeSet<[u8; 4]>,
    /// fremde nachrichten, deren quittung hier durchkam (fuer verlorene quittungen)
    acked: BTreeMap<[u8; 4], AckState>,
    traces: BTreeSet<[u8; 4]>,
    pending: BTreeMap<[u8; 4], Pending>,
    acks: BTreeMap<LinkId, (u64, Vec<(u16, AckState)>)>,
    actions: Vec<Action>,
    events: Vec<Event>,
    /// Statistik
    pub forwarded: u64,
}

fn ttl_units(remaining_ms: u64) -> u8 {
    remaining_ms.div_ceil(wire::TTL_UNIT_MS).clamp(1, wire::TTL_MAX_UNITS as u64) as u8
}

impl Node {
    pub fn new(me: Identity, rng: Box<dyn RngCore + Send + Sync>, cfg: Config) -> Self {
        let public = me.public();
        Self {
            node_id: public.node_id(),
            public,
            me,
            contacts: vec![],
            cfg,
            rng,
            links: BTreeSet::new(),
            seen: HashMap::new(),
            store: BTreeMap::new(),
            routes: HashMap::new(),
            outbox: HashMap::new(),
            delivered: BTreeSet::new(),
            read: BTreeSet::new(),
            read_in: BTreeSet::new(),
            acked: BTreeMap::new(),
            traces: BTreeSet::new(),
            pending: BTreeMap::new(),
            acks: BTreeMap::new(),
            actions: vec![],
            events: vec![],
            forwarded: 0,
        }
    }

    pub fn public(&self) -> PublicId {
        self.public
    }
    pub fn node_id(&self) -> NodeId {
        self.node_id
    }
    pub fn add_contact(&mut self, p: PublicId) {
        if !self.contacts.contains(&p) {
            self.contacts.push(p);
        }
    }
    pub fn take_actions(&mut self) -> Vec<Action> {
        std::mem::take(&mut self.actions)
    }
    pub fn take_events(&mut self) -> Vec<Event> {
        std::mem::take(&mut self.events)
    }
    /// Anzahl gespeicherter (noch nicht zugestellter) Nachrichten.
    pub fn stored(&self) -> usize {
        self.store.len()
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

    pub fn link_up(&mut self, link: LinkId, now: u64) {
        self.links.insert(link);
        // "das habe ich schon" – der andere schickt uns, was fehlt
        let mut bloom = Bloom::default();
        let mut recent: Vec<(&[u8; 4], &Meta)> =
            self.seen.iter().filter(|(_, m)| m.kind.store_and_forward()).collect();
        recent.sort_by_key(|(_, m)| std::cmp::Reverse(m.expires));
        for (id, _) in recent.into_iter().take(100) {
            bloom.insert(*id);
        }
        let mut h = Header::new(Kind::SyncOffer, Prio::BACKGROUND, self.new_id(), NodeId::REVERSE);
        h.max_hops = 0;
        let _ = now;
        self.actions.push(Action::Send { link, frame: wire::frame(&h, &bloom.0) });
    }

    pub fn link_down(&mut self, link: LinkId) {
        self.links.remove(&link);
        self.routes.retain(|_, (l, _)| *l != link);
        self.acks.remove(&link);
    }

    // ------------------------------------------------------------ senden

    /// Verschluesselte Nachricht an einen Kontakt. Liefert die Nachrichten-ID.
    pub fn send(&mut self, to: &PublicId, content: &Content, now: u64) -> Result<[u8; 4]> {
        let id = self.new_id();
        let mut h = Header::new(Kind::Data, Prio::MESSAGE, id, to.node_id());
        if matches!(content, Content::Status(_) | Content::Sticker(_) | Content::Reaction { .. }) {
            h.prio = Prio::STATUS;
        }
        let body = crypto::seal(&self.me, to, crypto::epoch_day(now), id, &h.aad(), &content.encode())?;
        let frame = wire::frame(&h, &body);
        self.remember(id, None, &h, now);
        self.outbox.insert(id, Outgoing { dst: h.dst, sent_at: now, retries: 0 });
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.dispatch(h.dst, frame, None, None, now);
        Ok(id)
    }

    /// Signierter Notruf an alle.
    pub fn send_sos(&mut self, position: Position, code: u8, now: u64) -> [u8; 4] {
        let id = self.new_id();
        let sos = Sos::new(&self.me, id, position, code, (now / 1000) as u32);
        let h = Header::new(Kind::Sos, Prio::SOS, id, NodeId::BROADCAST);
        let frame = wire::frame(&h, &sos.encode());
        self.remember(id, None, &h, now);
        self.keep(id, &frame, now + h.ttl_ms(), h.prio);
        self.actions.push(Action::Broadcast { frame, except: None });
        id
    }

    /// Ping / Traceroute zu einem Knoten.
    pub fn send_trace(&mut self, to: NodeId, now: u64) -> [u8; 4] {
        let id = self.new_id();
        let mut h = Header::new(Kind::Trace, Prio::STATUS, id, to);
        h.ttl_units = 1;
        let t = Trace { reply: false, reference: id, hops: vec![] };
        self.remember(id, None, &h, now);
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
        if let Some(link) = self.seen.get(&msg_id).and_then(|m| m.from) {
            self.queue_ack(link, wire::ack_ref(msg_id), AckState::Read, now);
        }
    }

    // ------------------------------------------------------------ empfang

    pub fn on_frame(&mut self, link: LinkId, bytes: &[u8], rx: RxInfo, now: u64) -> Result<()> {
        let (mut h, body) = Header::decode(bytes)?;
        if h.kind != Kind::SyncOffer && h.hops >= h.max_hops {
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
        if let Some(m) = self.seen.get(&h.msg_id) {
            // wiederholung vom selben vorgaenger = die quittung ist nicht angekommen
            let again = h.kind == Kind::Data
                && m.from == Some(link)
                && now >= m.last + self.cfg.retry_ms / 2;
            if again {
                self.seen.get_mut(&h.msg_id).expect("da").last = now;
                let r = wire::ack_ref(h.msg_id);
                if h.dst == self.node_id && !self.store.contains_key(&h.msg_id) {
                    let st = if self.read_in.contains(&h.msg_id) { AckState::Read } else { AckState::Delivered };
                    self.queue_ack(link, r, st, now);
                } else if let Some(&st) = self.acked.get(&h.msg_id) {
                    // quittung kam hier schon durch, ging aber dahinter verloren
                    self.queue_ack(link, r, st, now);
                } else if let Some(stored) = self.store.get(&h.msg_id).filter(|st| ((st.frame[1] >> 3) & 7) < (st.frame[1] & 7)) {
                    let frame = stored.frame.clone();
                    let dst = h.dst;
                    self.forwarded += 1;
                    self.routes.remove(&dst);
                    self.actions.push(Action::Broadcast { frame, except: Some(link) });
                }
            }
            return Ok(());
        }
        if h.kind != Kind::SyncOffer {
            self.remember(h.msg_id, Some(link), &h, now);
        }

        match h.kind {
            Kind::Data => {
                if h.dst == self.node_id {
                    let day = crypto::epoch_day(now);
                    if let Some((i, plain)) =
                        crypto::open(&self.me, &self.contacts, day, h.msg_id, &h.aad(), body)
                    {
                        let content = Content::decode(&plain)?;
                        self.events.push(Event::Message {
                            from: self.contacts[i],
                            msg_id: h.msg_id,
                            content,
                            hops: h.hops + 1,
                        });
                        self.queue_ack(link, wire::ack_ref(h.msg_id), AckState::Delivered, now);
                        return Ok(());
                    }
                    // ID-Kollision oder unbekannter absender: wie fremde nachricht behandeln
                }
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Sos => {
                let sos = Sos::decode(body)?;
                sos.verify(h.msg_id)?;
                self.events.push(Event::Sos { msg_id: h.msg_id, sos, hops: h.hops + 1 });
                self.relay(&mut h, body, link, rx, now);
            }
            Kind::Ack => self.on_acks(link, &wire::decode_acks(body)?, now),
            Kind::Trace => {
                let mut t = Trace::decode(body)?;
                if t.reply {
                    if self.traces.remove(&t.reference) {
                        self.events.push(Event::Trace { msg_id: t.reference, hops: t.hops });
                    } else if let Some(back) = self.seen.get(&t.reference).and_then(|m| m.from) {
                        self.actions.push(Action::Send { link: back, frame: bytes.to_vec() });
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
                    let reply = Trace { reply: true, reference: t.reference, hops: t.hops };
                    self.remember(rid, None, &rh, now);
                    self.actions.push(Action::Send { link, frame: wire::frame(&rh, &reply.encode()) });
                } else {
                    let body = t.encode();
                    self.relay(&mut h, &body, link, rx, now);
                }
            }
            Kind::SyncOffer => {
                let bloom = Bloom(body.try_into().map_err(|_| Error::Truncated)?);
                let missing: Vec<Vec<u8>> = self
                    .store
                    .iter()
                    .filter(|(id, s)| s.expires > now && !bloom.contains(**id))
                    .map(|(_, s)| {
                        let mut f = s.frame.clone();
                        f[9] = ttl_units(s.expires - now);
                        f
                    })
                    .collect();
                for frame in missing {
                    self.actions.push(Action::Send { link, frame });
                }
            }
            // reserviert / noch nicht umgesetzt
            Kind::Announce | Kind::RouteReq | Kind::RouteRep | Kind::SyncReq | Kind::Frag => {}
        }
        Ok(())
    }

    fn remember(&mut self, id: [u8; 4], from: Option<LinkId>, h: &Header, now: u64) {
        let life = if h.kind.store_and_forward() { h.ttl_ms() } else { 10 * 60_000 };
        self.seen.insert(id, Meta { from, dst: h.dst, kind: h.kind, expires: now + life.max(60_000), last: now });
    }

    fn keep(&mut self, id: [u8; 4], frame: &[u8], expires: u64, prio: Prio) {
        self.store.insert(id, Stored { frame: frame.to_vec(), expires, prio });
        // speicher begrenzen: zuerst niedrige prioritaet, dann aelteste
        let mut total: usize = self.store.values().map(|s| s.frame.len()).sum();
        while total > self.cfg.store_bytes {
            let victim = self
                .store
                .iter()
                .max_by_key(|(_, s)| (s.prio, std::cmp::Reverse(s.expires)))
                .map(|(k, _)| *k);
            match victim {
                Some(k) => total -= self.store.remove(&k).map(|s| s.frame.len()).unwrap_or(0),
                None => break,
            }
        }
    }

    /// Fremden Rahmen weitergeben (und bei Daten/SOS speichern).
    fn relay(&mut self, h: &mut Header, body: &[u8], from: LinkId, rx: RxInfo, now: u64) {
        h.hops = h.hops.saturating_add(1);
        let expires = now + h.ttl_ms();
        let frame = wire::frame(h, body);
        if h.kind.store_and_forward() {
            self.keep(h.msg_id, &frame, expires, h.prio);
        }
        if h.hops >= h.max_hops {
            return;
        }
        self.dispatch(h.dst, frame, Some(from), Some(rx), now);
    }

    fn dispatch(&mut self, dst: NodeId, frame: Vec<u8>, from: Option<LinkId>, rx: Option<RxInfo>, now: u64) {
        let id: [u8; 4] = frame[2..6].try_into().expect("kopf");
        if let Some(&(link, until)) = self.routes.get(&dst) {
            if until > now && Some(link) != from && self.links.contains(&link) {
                self.forwarded += from.is_some() as u64;
                self.actions.push(Action::Send { link, frame });
                return;
            }
        }
        match rx {
            None => self.actions.push(Action::Broadcast { frame, except: None }),
            Some(rx) => {
                // starker empfang = nah am absender = laenger warten
                let strength = (rx.rssi as i64 + 130).clamp(0, 100) as u64;
                let delay = self.cfg.flood_base_ms
                    + strength * self.cfg.flood_span_ms / 100
                    + (self.rng.next_u32() as u64 % self.cfg.flood_jitter_ms.max(1));
                let prio_fast = frame[1] >> 6 == 0;
                let due = now + if prio_fast { delay / 3 } else { delay };
                self.pending.insert(id, Pending { due, frame, except: from, dups: 0 });
            }
        }
    }

    fn queue_ack(&mut self, link: LinkId, r: u16, s: AckState, now: u64) {
        let e = self.acks.entry(link).or_insert((now, vec![]));
        if !e.1.contains(&(r, s)) {
            e.1.push((r, s));
        }
    }

    fn on_acks(&mut self, from: LinkId, acks: &[(u16, AckState)], now: u64) {
        let mut onward: BTreeMap<LinkId, Vec<(u16, AckState)>> = BTreeMap::new();
        for &(r, s) in acks {
            // eigene nachricht?
            let mine: Vec<[u8; 4]> =
                self.outbox.keys().filter(|id| wire::ack_ref(**id) == r).copied().collect();
            if !mine.is_empty() {
                for id in mine {
                    let dst = self.outbox[&id].dst;
                    if matches!(s, AckState::Delivered | AckState::Read) && self.delivered.insert(id) {
                        self.events.push(Event::Delivered { msg_id: id });
                    }
                    if s == AckState::Read && self.read.insert(id) {
                        self.events.push(Event::Read { msg_id: id });
                    }
                    self.routes.insert(dst, (from, now + self.cfg.route_ttl_ms));
                    self.store.remove(&id);
                }
                continue;
            }
            // fremde: rueckweg suchen, weg zum ziel lernen, gespeicherte kopie loeschen
            let hits: Vec<([u8; 4], Option<LinkId>, NodeId)> = self
                .seen
                .iter()
                .filter(|(id, m)| wire::ack_ref(**id) == r && m.kind == Kind::Data)
                .map(|(id, m)| (*id, m.from, m.dst))
                .collect();
            for (id, back, dst) in hits {
                let best = match self.acked.get(&id) {
                    Some(AckState::Read) => AckState::Read,
                    _ => s,
                };
                self.acked.insert(id, best);
                self.routes.insert(dst, (from, now + self.cfg.route_ttl_ms));
                self.store.remove(&id);
                self.pending.remove(&id);
                if let Some(b) = back {
                    onward.entry(b).or_default().push((r, s));
                }
            }
        }
        for (link, list) in onward {
            for (r, s) in list {
                self.queue_ack(link, r, s, now);
            }
        }
    }

    // ------------------------------------------------------------ zeit

    pub fn tick(&mut self, now: u64) {
        // faellige weiterleitungen
        let due: Vec<[u8; 4]> =
            self.pending.iter().filter(|(_, p)| p.due <= now).map(|(k, _)| *k).collect();
        for id in due {
            if let Some(p) = self.pending.remove(&id) {
                self.forwarded += 1;
                self.actions.push(Action::Broadcast { frame: p.frame, except: p.except });
            }
        }
        // quittungen gesammelt senden
        let ready: Vec<LinkId> = self
            .acks
            .iter()
            .filter(|(_, (t, l))| now >= t + self.cfg.ack_delay_ms || l.len() >= 20)
            .map(|(k, _)| *k)
            .collect();
        for link in ready {
            if let Some((_, list)) = self.acks.remove(&link) {
                let id = self.new_id();
                let mut h = Header::new(Kind::Ack, Prio::STATUS, id, NodeId::REVERSE);
                h.ttl_units = 1;
                self.remember(id, None, &h, now);
                self.actions.push(Action::Send { link, frame: wire::frame(&h, &wire::encode_acks(&list)) });
            }
        }
        // keine quittung? gelernten weg vergessen und mit derselben id an alle nachbarn
        // wiederholen. vorgaenger, die die nachricht noch gespeichert haben, leiten sie erneut
        // weiter; der empfaenger quittiert nur nochmal (keine doppelten nachrichten).
        let retry: Vec<[u8; 4]> = self
            .outbox
            .iter()
            .filter(|(id, o)| {
                o.retries < MAX_RETRIES
                    && !self.delivered.contains(*id)
                    && now >= o.sent_at + self.cfg.retry_ms * (o.retries as u64 + 1)
            })
            .map(|(k, _)| *k)
            .collect();
        for id in retry {
            let o = self.outbox.get_mut(&id).expect("da");
            o.retries += 1;
            let dst = o.dst;
            self.routes.remove(&dst);
            if let Some(st) = self.store.get(&id) {
                let mut f = st.frame.clone();
                f[9] = ttl_units(st.expires.saturating_sub(now));
                self.actions.push(Action::Broadcast { frame: f, except: None });
            }
        }
        // aufraeumen
        self.store.retain(|_, s| s.expires > now);
        self.seen.retain(|_, m| m.expires > now);
        self.routes.retain(|_, (_, t)| *t > now);
        self.outbox.retain(|_, o| now < o.sent_at + 25 * 3_600_000);
        let outbox = &self.outbox;
        self.delivered.retain(|id| outbox.contains_key(id));
        self.read.retain(|id| outbox.contains_key(id));
        let seen = &self.seen;
        self.read_in.retain(|id| seen.contains_key(id));
        self.acked.retain(|id, _| seen.contains_key(id));
    }
}
