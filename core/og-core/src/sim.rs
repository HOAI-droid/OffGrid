//! Mesh-Simulator: viele Knoten im Speicher, Verbindungen frei schaltbar,
//! Laufzeit und Verlust pro Verbindung. Fuer Tests und zum Ausprobieren
//! von Weiterleitungsregeln ohne Funk.

use crate::content::Content;
use crate::identity::Identity;
use crate::mesh::{Action, Config, Event, LinkId, Node, RxInfo};
use crate::util::TestRng;
use rand_core::RngCore;
use std::cmp::Reverse;
use std::collections::{BTreeMap, BinaryHeap};

#[derive(Clone, Copy, Debug)]
pub struct LinkParams {
    pub rssi: i16,
    pub latency_ms: u64,
    /// Millisekunden pro Byte (LoRa SF9 ~ 4.5, BLE ~ 0.01).
    pub ms_per_byte: f64,
    /// Verlust in Promille.
    pub loss_permille: u32,
}

impl Default for LinkParams {
    fn default() -> Self {
        Self {
            rssi: -90,
            latency_ms: 20,
            ms_per_byte: 4.5,
            loss_permille: 0,
        }
    }
}

/// (ankunft, reihenfolge, von, nach, rahmen)
type Flight = (u64, u64, usize, usize, Vec<u8>);

/// Wartender Funkspruch: (prioritaet, reihenfolge, ziele, rahmen)
type Waiting = (u8, u64, Vec<usize>, Vec<u8>);

/// Funk-Modell: ohne Sendezeit (Standard) oder mit einem Sender je Handy,
/// der einen Spruch nach dem anderen sendet.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Airtime {
    /// Alles sofort (nur Laufzeit je Verbindung).
    Off,
    /// Ein Sender je Handy, Warteschlange in Reihenfolge.
    Fifo,
    /// Ein Sender je Handy, Notrufe vor Nachrichten vor Status vor Hintergrund.
    Prio,
}

pub struct Sim {
    pub nodes: Vec<Node>,
    pub events: Vec<Vec<Event>>,
    /// (a, b) mit a < b
    links: BTreeMap<(usize, usize), LinkParams>,
    queue: BinaryHeap<Reverse<Flight>>,
    seq: u64,
    pub now: u64,
    rng: TestRng,
    /// gesendete Rahmen / Bytes (Funk-Last)
    pub tx_frames: u64,
    pub tx_bytes: u64,
    pub airtime: Airtime,
    /// je Handy: Warteschlange und "sendet bis"
    waiting: Vec<BinaryHeap<Reverse<Waiting>>>,
    busy: Vec<u64>,
    /// Wie die App seit Punkt 6: jeden Knoten nur wecken, wenn Daten kamen
    /// oder [`Node::next_due`] erreicht ist (statt alle 10 ms).
    pub lazy: bool,
    /// Aufrufe von [`Node::tick`] (alle Knoten zusammen)
    pub ticks: u64,
    woke: Vec<bool>,
}

impl Sim {
    /// `n` Knoten mit festen Schluesseln; Startzeit 2026-12-07.
    pub fn new(n: usize, seed: u64) -> Self {
        Self::with_config(n, seed, Config::default())
    }

    pub fn with_config(n: usize, seed: u64, cfg: Config) -> Self {
        let nodes = (0..n)
            .map(|i| {
                let mut s = [0u8; 32];
                s[..8].copy_from_slice(&(seed ^ ((i as u64 + 1) * 0x9E37_79B9)).to_le_bytes());
                s[8] = i as u8;
                Node::new(
                    Identity::from_secret(s),
                    Box::new(TestRng(seed + i as u64 * 7919)),
                    cfg.clone(),
                )
            })
            .collect();
        Self {
            nodes,
            events: vec![vec![]; n],
            links: BTreeMap::new(),
            queue: BinaryHeap::new(),
            seq: 0,
            now: 1_796_601_600_000,
            rng: TestRng(seed ^ 0xabcdef),
            tx_frames: 0,
            tx_bytes: 0,
            airtime: Airtime::Off,
            waiting: vec![BinaryHeap::new(); n],
            busy: vec![0; n],
            lazy: false,
            ticks: 0,
            woke: vec![false; n],
        }
    }

    /// Jeder kennt jeden (Kontakte gegenseitig verifiziert).
    pub fn all_contacts(&mut self) {
        let pubs: Vec<_> = self.nodes.iter().map(|n| n.public()).collect();
        for n in &mut self.nodes {
            for p in &pubs {
                if *p != n.public() {
                    n.add_contact(*p);
                }
            }
        }
    }

    pub fn connect(&mut self, a: usize, b: usize, p: LinkParams) {
        let k = (a.min(b), a.max(b));
        if self.links.insert(k, p).is_none() {
            let now = self.now;
            self.nodes[a].link_up(b as LinkId, now);
            self.nodes[b].link_up(a as LinkId, now);
            self.pump(a);
            self.pump(b);
        }
    }

    pub fn disconnect(&mut self, a: usize, b: usize) {
        if self.links.remove(&(a.min(b), a.max(b))).is_some() {
            self.nodes[a].link_down(b as LinkId);
            self.nodes[b].link_down(a as LinkId);
        }
    }

    pub fn neighbors(&self, a: usize) -> Vec<(usize, LinkParams)> {
        self.links
            .iter()
            .filter_map(|(&(x, y), p)| {
                if x == a {
                    Some((y, *p))
                } else if y == a {
                    Some((x, *p))
                } else {
                    None
                }
            })
            .collect()
    }

    fn transmit(&mut self, from: usize, to: usize, p: LinkParams, frame: &[u8]) {
        if self.rng.next_u32() % 1000 < p.loss_permille {
            return;
        }
        let at = self.now + p.latency_ms + (frame.len() as f64 * p.ms_per_byte) as u64;
        self.seq += 1;
        self.queue
            .push(Reverse((at, self.seq, from, to, frame.to_vec())));
    }

    /// Aktionen und Ereignisse eines Knotens abholen.
    pub fn pump(&mut self, i: usize) {
        for a in self.nodes[i].take_actions() {
            match a {
                Action::Send { link, frame } => {
                    let to = link as usize;
                    if self.links.contains_key(&(i.min(to), i.max(to))) {
                        self.queue_tx(i, vec![to], frame);
                    }
                }
                Action::Broadcast { frame, except } => {
                    // ein funkspruch erreicht alle nachbarn auf einmal
                    let to: Vec<usize> = self
                        .neighbors(i)
                        .into_iter()
                        .map(|(t, _)| t)
                        .filter(|&t| Some(t as LinkId) != except)
                        .collect();
                    self.queue_tx(i, to, frame);
                }
            }
        }
        let ev = self.nodes[i].take_events();
        self.events[i].extend(ev);
    }

    fn queue_tx(&mut self, i: usize, to: Vec<usize>, frame: Vec<u8>) {
        if self.airtime == Airtime::Off {
            self.air(i, &to, &frame);
            return;
        }
        let prio = if self.airtime == Airtime::Prio {
            frame[1] >> 6
        } else {
            0
        };
        self.seq += 1;
        self.waiting[i].push(Reverse((prio, self.seq, to, frame)));
        self.drain(i);
    }

    /// Naechste wartende Sprueche senden, sobald der Sender frei ist.
    fn drain(&mut self, i: usize) {
        while self.busy[i] <= self.now {
            let Some(Reverse((_, _, to, frame))) = self.waiting[i].pop() else {
                break;
            };
            let ms = to
                .iter()
                .filter_map(|&t| self.links.get(&(i.min(t), i.max(t))))
                .map(|p| (frame.len() as f64 * p.ms_per_byte) as u64)
                .max()
                .unwrap_or(0);
            self.busy[i] = self.now + ms.max(1);
            self.air(i, &to, &frame);
        }
    }

    /// Wartende Sprueche aller Handys (Funk-Modell mit Sendezeit).
    pub fn backlog(&self) -> usize {
        self.waiting.iter().map(|w| w.len()).sum()
    }

    fn air(&mut self, i: usize, to: &[usize], frame: &[u8]) {
        self.tx_frames += 1;
        self.tx_bytes += frame.len() as u64;
        for &t in to {
            if let Some(p) = self.links.get(&(i.min(t), i.max(t))).copied() {
                self.transmit(i, t, p, frame);
            }
        }
    }

    pub fn send(&mut self, from: usize, to: usize, c: &Content) -> [u8; 4] {
        let p = self.nodes[to].public();
        let id = self.nodes[from].send(&p, c, self.now).expect("senden");
        self.pump(from);
        id
    }

    /// "Ich bin in Sicherheit" von `from` an alle.
    pub fn send_safe(&mut self, from: usize, status: u8, people: u8, name: &str) -> [u8; 4] {
        let now = self.now;
        let id = self.nodes[from].send_safe(status, people, None, name, now);
        self.pump(from);
        id
    }

    /// Personensuche von `from`.
    pub fn seek(&mut self, from: usize, query: &str) -> [u8; 4] {
        let now = self.now;
        let id = self.nodes[from].send_seek(query, now).expect("suche");
        self.pump(from);
        id
    }

    /// Notruf von `from` (Position Frankfurt).
    pub fn sos(&mut self, from: usize, code: u8) -> [u8; 4] {
        let now = self.now;
        let pos = crate::content::Position::from_degrees(50.11, 8.68, 10.0, 0);
        let id = self.nodes[from].send_sos(pos, code, None, now);
        self.pump(from);
        id
    }

    /// Notruf mit Akkustand (eine weitere Fassung derselben Reihe).
    pub fn sos_battery(&mut self, from: usize, code: u8, battery: u8, lat: f64) -> [u8; 4] {
        let now = self.now;
        let pos = crate::content::Position::from_degrees(lat, 8.68, 10.0, 0);
        let id = self.nodes[from].send_sos(pos, code, Some(battery), now);
        self.pump(from);
        id
    }

    /// Helfer `from` ist zum Notruf von `to` unterwegs.
    pub fn coming(&mut self, from: usize, to: usize, eta_min: u8) -> [u8; 4] {
        let (now, p) = (self.now, self.nodes[to].public());
        let id = self.nodes[from].send_coming(p, eta_min, None, "helfer", now);
        self.pump(from);
        id
    }

    /// Helfer `from` antwortet auf den Notruf von `to` (ohne Kontakt zu sein).
    pub fn reply_sos(&mut self, from: usize, to: usize, c: &Content) -> [u8; 4] {
        let p = self.nodes[to].public();
        self.nodes[from].sos_contact(p);
        self.send(from, to, c)
    }

    /// Retter `from` meldet Knoten `who` als gefunden.
    pub fn found(&mut self, from: usize, who: usize) -> [u8; 4] {
        let (now, p) = (self.now, self.nodes[who].public());
        let id = self.nodes[from].send_found(p, now);
        self.pump(from);
        id
    }

    /// Punkt auf die Lagekarte setzen.
    pub fn mark(&mut self, from: usize, kind: u8, lat: f64, lon: f64) -> [u8; 4] {
        let now = self.now;
        let pos = crate::content::Position::from_degrees(lat, lon, 20.0, 0);
        let id = self.nodes[from].send_mark(kind, pos, now).expect("punkt");
        self.pump(from);
        id
    }

    /// Stimme zu einem Punkt.
    pub fn vote(&mut self, from: usize, mark: [u8; 4], yes: bool) {
        let now = self.now;
        self.nodes[from].vote(mark, yes, now).expect("stimme");
        self.pump(from);
    }

    pub fn mark_read(&mut self, node: usize, msg_id: [u8; 4]) {
        let now = self.now;
        self.nodes[node].mark_read(msg_id, now);
        self.pump(node);
    }

    /// Simulation um `ms` Millisekunden weiterlaufen lassen (Schritte von 10 ms).
    pub fn run(&mut self, ms: u64) {
        let end = self.now + ms;
        while self.now < end {
            self.now += 10;
            while let Some(Reverse((at, ..))) = self.queue.peek() {
                if *at > self.now {
                    break;
                }
                let Reverse((_, _, from, to, frame)) = self.queue.pop().expect("da");
                // verbindung inzwischen getrennt?
                let Some(p) = self.links.get(&(from.min(to), from.max(to))).copied() else {
                    continue;
                };
                let rx = RxInfo {
                    rssi: p.rssi,
                    snr_q: 20,
                    transport: 2,
                };
                let now = self.now;
                let _ = self.nodes[to].on_frame(from as LinkId, &frame, rx, now);
                self.woke[to] = true;
                self.pump(to);
            }
            for i in 0..self.nodes.len() {
                let now = self.now;
                if !self.lazy || self.woke[i] || self.nodes[i].next_due(now) <= now {
                    self.woke[i] = false;
                    self.ticks += 1;
                    self.nodes[i].tick(now);
                    self.pump(i);
                }
                self.drain(i);
            }
        }
    }

    /// Schneller Sprung ohne Funkverkehr (z. B. "25 Stunden spaeter").
    pub fn skip(&mut self, ms: u64) {
        self.now += ms;
        for i in 0..self.nodes.len() {
            let now = self.now;
            self.nodes[i].tick(now);
            self.pump(i);
        }
    }

    /// Kette 0 - 1 - 2 - ... - (n-1)
    pub fn chain(n: usize, seed: u64, p: LinkParams) -> Self {
        let mut s = Self::new(n, seed);
        s.all_contacts();
        for i in 0..n - 1 {
            s.connect(i, i + 1, p);
        }
        s.run(500);
        s
    }

    /// Gitter w x h, Nachbarn waagerecht/senkrecht.
    pub fn grid(w: usize, h: usize, seed: u64, p: LinkParams) -> Self {
        let mut s = Self::new(w * h, seed);
        s.all_contacts();
        for y in 0..h {
            for x in 0..w {
                let i = y * w + x;
                if x + 1 < w {
                    s.connect(i, i + 1, p);
                }
                if y + 1 < h {
                    s.connect(i, i + w, p);
                }
            }
        }
        s.run(500);
        s
    }

    /// App von Knoten `i` neu starten: Zustand speichern, Knoten neu anlegen,
    /// Zustand laden, bestehende Verbindungen wieder melden.
    pub fn restart(&mut self, i: usize) {
        let now = self.now;
        let blob = self.nodes[i].save_state(now);
        self.restart_with(i, Some(&blob));
    }

    /// Neustart mit einem beliebigen (oder keinem) gespeicherten Abbild.
    /// Gibt zurueck, ob das Laden geklappt hat.
    pub fn restart_with(&mut self, i: usize, blob: Option<&[u8]>) -> bool {
        let now = self.now;
        self.seq += 1;
        let mut n = self.nodes[i].fresh(Box::new(TestRng(self.seq ^ 0x5eed ^ i as u64)));
        let ok = blob.map(|b| n.load_state(b, now).is_ok()).unwrap_or(false);
        self.nodes[i] = n;
        for (j, _) in self.neighbors(i) {
            self.nodes[i].link_up(j as LinkId, now);
            self.nodes[j].link_down(i as LinkId);
            self.nodes[j].link_up(i as LinkId, now);
            self.pump(j);
        }
        self.pump(i);
        ok
    }

    pub fn messages(&self, node: usize) -> Vec<&Event> {
        self.events[node]
            .iter()
            .filter(|e| matches!(e, Event::Message { .. }))
            .collect()
    }
}
