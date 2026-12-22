//! Speicher fuer getragene Rahmen. Fuehrt die Summe der Bytes und die
//! Reihenfolge beim Verdraengen mit, statt bei jeder neuen Nachricht alles
//! durchzuzaehlen (bei 12 000 Nachrichten der groesste Posten im ganzen Kern).
use crate::wire::Prio;
use std::cmp::Reverse;
use std::collections::{BTreeMap, BTreeSet};

type Id = [u8; 4];

pub struct Stored {
    pub frame: Vec<u8>,
    pub expires: u64,
    pub prio: Prio,
}

/// Was zuerst weicht, steht hinten: niedriger Vorrang, dann was frueher ablaeuft.
type Rank = (Prio, Reverse<u64>, Id);

#[derive(Default)]
pub struct Store {
    map: BTreeMap<Id, Stored>,
    rank: BTreeSet<Rank>,
    bytes: usize,
}

impl Store {
    pub fn len(&self) -> usize {
        self.map.len()
    }

    /// Summe aller Rahmen in Bytes.
    pub fn bytes(&self) -> usize {
        self.bytes
    }

    pub fn get(&self, id: &Id) -> Option<&Stored> {
        self.map.get(id)
    }

    pub fn contains(&self, id: &Id) -> bool {
        self.map.contains_key(id)
    }

    pub fn iter(&self) -> impl Iterator<Item = (&Id, &Stored)> {
        self.map.iter()
    }

    pub fn insert(&mut self, id: Id, s: Stored) {
        self.remove(&id);
        self.bytes += s.frame.len();
        self.rank.insert((s.prio, Reverse(s.expires), id));
        self.map.insert(id, s);
    }

    pub fn remove(&mut self, id: &Id) {
        if let Some(s) = self.map.remove(id) {
            self.bytes -= s.frame.len();
            self.rank.remove(&(s.prio, Reverse(s.expires), *id));
        }
    }

    /// Den unwichtigsten Rahmen wegwerfen. `false`: nichts mehr da.
    pub fn drop_least(&mut self) -> bool {
        let id = self.rank.last().map(|r| r.2);
        id.inspect(|id| self.remove(id)).is_some()
    }

    /// Abgelaufenes wegwerfen.
    pub fn expire(&mut self, now: u64) {
        let old = |(_, s): &(&Id, &Stored)| s.expires <= now;
        let gone: Vec<Id> = self.map.iter().filter(old).map(|(id, _)| *id).collect();
        for id in &gone {
            self.remove(id);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use rand_core::RngCore;

    /// Gleiches Verhalten wie der einfache Weg: alles zaehlen, alles durchsuchen.
    #[test]
    fn counts_and_order_match_a_full_scan() {
        let mut rng = crate::util::TestRng(7);
        let mut s = Store::default();
        let mut plain: BTreeMap<Id, (usize, u64, Prio)> = BTreeMap::new();
        for step in 0..4000u32 {
            let r = rng.next_u32();
            let id = [0, 0, 0, r as u8];
            match r >> 8 & 7 {
                0 => {
                    s.remove(&id);
                    plain.remove(&id);
                }
                1 => {
                    let least = plain
                        .iter()
                        .max_by_key(|(id, (_, e, p))| (*p, Reverse(*e), **id))
                        .map(|(id, _)| *id);
                    assert_eq!(s.drop_least(), least.is_some());
                    least.and_then(|id| plain.remove(&id));
                }
                2 if step % 16 == 0 => {
                    s.expire(300);
                    plain.retain(|_, (_, e, _)| *e > 300);
                }
                _ => {
                    // auch dieselbe ID mit anderem Inhalt
                    let (n, e, p) = (
                        (r >> 11 & 0xff) as usize,
                        (r >> 19 & 0x3ff) as u64,
                        Prio((r >> 29 & 3) as u8),
                    );
                    s.insert(
                        id,
                        Stored {
                            frame: vec![0; n],
                            expires: e,
                            prio: p,
                        },
                    );
                    plain.insert(id, (n, e, p));
                }
            }
            assert_eq!(s.bytes(), plain.values().map(|x| x.0).sum::<usize>());
            assert!(s.map.keys().eq(plain.keys()));
            assert_eq!(s.rank.len(), s.map.len());
        }
        assert!(s.len() > 50);
    }
}
