// Weiterleiten zwischen Funk (LoRa) und den Verbindungen vor Ort (Handys per
// Bluetooth, Browser-Gaeste im Notfall-WLAN). Das Modul liest nur den
// Mesh-Kopf (PROTOKOLL.md 4.1): Inhalte bleiben Ende-zu-Ende verschluesselt.
//
// Kopf (10 B): [version<<4 | art][prio 2 | spruenge 4 | reichweite 2]
//              [nachrichten-id 4][ziel 3][ttl]
//
// Ueber Funk haengt jedes Modul 4 B an (nur zwischen Modulen, die Handys sehen
// sie nie): [von 2][ueber 2]. "von" ist die Kennung des sendenden Moduls,
// "ueber" das Modul, das weiterfunken soll (0xffff = jedes, also fluten).
//
// * Doppelte (gleiche Art + ID) werden verworfen; kommt dieselbe Nachricht
//   mit groesserer Reichweite wieder (zweiter Versuch, 7 -> 11 -> 15), geht
//   sie noch einmal raus.
// * Funk -> Funk: mit Sprung + 1 und kurzer Zufallspause weiterfunken; wer
//   inzwischen zweimal dasselbe von anderen gehoert hat, schweigt (spart
//   Sendezeit). SOS immer.
// * Gelernte Wege (nach dem Vorbild von MeshCore): Jedes Modul merkt sich, von
//   welchem Modul es eine Nachricht zuerst gehoert hat. Die Quittung geht
//   genau diesen Weg zurueck (gerichtet an dieses Modul), und wer sie hoert,
//   lernt: das Ziel der Nachricht erreicht man ueber den Absender der
//   Quittung. Die naechste Nachricht an dieses Ziel wird nicht mehr geflutet,
//   sondern Schritt fuer Schritt gerichtet weitergegeben; nur das genannte
//   Modul funkt weiter. Sitzt das Ziel vor Ort (sein Handy hat hier
//   quittiert), geht nichts mehr in die Luft. Kommt eine Nachricht mit
//   groesserer Reichweite wieder (zweiter Versuch, also keine Quittung), wird
//   der Weg vergessen und wieder geflutet. Wege verfallen nach 30 min.
// * Sendezeit: Eimer pro Stunde nach Region. SOS darf den ganzen Eimer nehmen,
//   Nachrichten bis 20 % Rest, alles andere nur bis 50 % Rest.
// * Nicht in die Luft: Abgleich und alles mit Vorrang "Hintergrund" (Fotos,
//   Sprache, Skizzen, auch ihre Stuecke). Das bleibt bei Bluetooth und WLAN.
// * Wiederholung (gleiche Nachricht, groessere Reichweite) fruehestens 60 s
//   nach dem letzten Mal (ausser SOS).
// * Zwischenspeicher: Ist kein Handy verbunden, behaelt das Modul bis zu 32
//   Rahmen fuer seine Handys (an sie gerichtet, dazu SOS, Sicherheit, Suche,
//   gefunden, Hilfe zum Notruf) bis 6 h und gibt sie beim Verbinden ab.
//
// Ohne Hardware-Bezug, damit es auf dem Rechner getestet werden kann.
#pragma once
#include <stddef.h>
#include <stdint.h>
#include <math.h>
#include <string.h>

#include "blake2s.h"

namespace og {

static const size_t HEADER_LEN = 10;
static const size_t MAX_FRAME = 200;
static const uint8_t REACH[4] = {0, 7, 11, 15};

/// Anhang ueber Funk: [von 2][ueber 2].
static const size_t AIR_TAIL = 4;
static const size_t MAX_AIR = MAX_FRAME + AIR_TAIL;
/// "ueber" = jedes Modul (fluten).
static const uint16_t ANY = 0xffff;
/// Weg-Ziel bzw. Herkunft: vor Ort (Handy an diesem Modul).
static const uint16_t HERE = 0x0000;

enum Kind : uint8_t {
  K_DATA = 0, K_ACK = 1, K_ANNOUNCE = 2, K_ROUTE_REQ = 3, K_ROUTE_REP = 4, K_TRACE = 5, K_SOS = 6,
  K_SYNC_OFFER = 7, K_SYNC_REQ = 8, K_FRAG = 9, K_SAFE = 10, K_SEEK = 11, K_FOUND = 12, K_MARK = 13,
  K_VOTE = 14, K_SOS_HELP = 15, K_LAST = 15
};

/// Max. "gehoert" je Notruf, die dieses Modul zurueckgibt (wie og-core SOS_HEARD_FWD_MAX).
static const uint8_t HEARD_FWD_MAX = 20;

/// Version des Rahmens je Art (og-core wire::Kind::version): Nachrichten,
/// Quittungen und Stimmen haben seit Funkformat 2 einen anderen Aufbau.
inline uint8_t wireVersion(uint8_t kind) {
  return kind == K_DATA || kind == K_FRAG || kind == K_ACK || kind == K_VOTE ? 2 : 1;
}

inline bool validFrame(const uint8_t *f, size_t n) {
  if (n < HEADER_LEN || n > MAX_FRAME) return false;
  uint8_t kind = f[0] & 0x0f;
  return kind <= K_LAST && (f[0] >> 4) == wireVersion(kind);
}
inline uint8_t frameKind(const uint8_t *f) { return f[0] & 0x0f; }
/// Vorrang 0..3. Den Kopf setzt der Absender, deshalb gilt "SOS" (0, darf die
/// ganze Sendezeit nehmen) nur fuer die Art SOS, sonst hoechstens 1
/// (wie og-core Prio::allowed).
inline uint8_t framePrio(const uint8_t *f) {
  uint8_t p = f[1] >> 6;
  if (frameKind(f) == K_SOS) return 0;
  return p == 0 ? 1 : p;
}
inline uint8_t frameHops(const uint8_t *f) { return (f[1] >> 2) & 0x0f; }
inline uint8_t frameReach(const uint8_t *f) { return f[1] & 0x03; }

/// Ziel ist ein einzelner Knoten (nicht "alle" 0xffffff, nicht "Rueckweg" 0x000000).
inline bool unicastDst(const uint8_t *d) {
  bool all = d[0] == 0xff && d[1] == 0xff && d[2] == 0xff;
  bool back = d[0] == 0 && d[1] == 0 && d[2] == 0;
  return !all && !back;
}

/// Wird an ein bestimmtes Ziel gerichtet weitergegeben (gelernte Wege)?
inline bool routable(const uint8_t *f) {
  uint8_t k = f[0] & 0x0f;
  return (k == K_DATA || k == K_FRAG) && unicastDst(f + 6);
}

/// "Gehoert" zu einem Notruf (Art 15, Unterart 0: [0][notruf-id 4][node-id 3]).
/// Laeuft wie eine Quittung nur auf dem Rueckweg des Notrufs.
inline bool isHeard(const uint8_t *f, size_t n) {
  return (f[0] & 0x0f) == K_SOS_HELP && n >= HEADER_LEN + 8 && f[HEADER_LEN] == 0;
}

/// Quittungs-Bezug einer Nachricht (og-core wire::ack_ref: letzte 2 B der ID).
inline uint16_t ackRef(const uint8_t *id) { return (uint16_t)(id[2] << 8 | id[3]); }

/// Vorrang "Hintergrund" (Fotos, Sprache, Skizzen).
static const uint8_t PRIO_BACKGROUND = 3;

/// Ueber Funk sinnvoll? Abgleich gilt nur zwischen direkten Nachbarn und waere
/// ueber LoRa zu teuer; Fotos, Sprache und Skizzen (Vorrang "Hintergrund", auch
/// als Stuecke) brauchen ein Vielfaches der Sendezeit einer Stunde.
inline bool airworthy(const uint8_t *f) {
  uint8_t k = frameKind(f);
  if (k == K_SYNC_OFFER || k == K_SYNC_REQ) return false;
  return !((k == K_DATA || k == K_FRAG) && framePrio(f) >= PRIO_BACKGROUND);
}

/// Fuer die Handys dieses Moduls aufheben, auch wenn es nicht an sie gerichtet ist?
inline bool keepForAll(uint8_t kind) {
  return kind == K_SOS || kind == K_SAFE || kind == K_SEEK || kind == K_FOUND || kind == K_SOS_HELP;
}

/// Gerahmter Eintrag im Zwischenspeicher.
struct Held {
  bool used;
  uint32_t t;
  uint8_t len;
  uint8_t data[MAX_FRAME];
};

struct Seen {
  bool used;
  uint8_t kind;
  uint8_t id[4];
  uint8_t reach;
  uint8_t heard;  // wie oft danach noch ueber Funk gehoert
  uint8_t helped;  // Notruf: so viele "gehoert" zurueckgegeben
  uint32_t t;
  uint8_t dst[3];
  bool locked;    // Nachricht mit Schloss: nur ein passender Nachweis quittiert
  uint8_t lock[LOCK_LEN];
  uint16_t prev;  // von welchem Modul zuerst gehoert (HERE = von vor Ort)
};

/// Gelernter Weg: Ziel (3 B) ueber Modul [next] (HERE = vor Ort).
struct Route {
  bool used;
  uint8_t dst[3];
  uint16_t next;
  uint32_t until;
};

struct TxItem {
  bool used;
  bool relay;     // geflutet aus dem Funk weitergeleitet (darf schweigen)
  uint8_t prio;
  uint16_t via;   // wer weiterfunken soll (ANY = jedes)
  uint32_t due;
  uint32_t born;
  uint8_t len;
  uint8_t data[MAX_FRAME];
};

struct Stats {
  uint32_t rx = 0, tx = 0, local = 0, dup = 0, quiet = 0, dropped = 0, braked = 0;
  uint32_t routed = 0;   // gerichtet gesendet statt geflutet
  uint32_t learned = 0;  // Wege gelernt oder geaendert
  uint32_t skipped = 0;  // gehoert, aber an ein anderes Modul gerichtet / Ziel vor Ort
  uint32_t grounded = 0; // nicht in die Luft (Foto, Sprache, Skizze)
  uint32_t slowed = 0;   // Wiederholung zu frueh, nicht gefunkt
  uint32_t held = 0;     // fuer die Handys aufgehoben
};

class Relay {
 public:
  static const size_t SEEN = 256;
  static const size_t QUEUE = 24;
  static const size_t ROUTES = 64;
  static const uint32_t SEEN_MS = 30UL * 60 * 1000;
  static const uint32_t ROUTE_MS = 30UL * 60 * 1000;
  static const size_t HOLD = 32;
  static const uint32_t HOLD_MS = 6UL * 60 * 60 * 1000;
  static const size_t OWNERS = 4;
  /// Wiederholung derselben Nachricht fruehestens nach so vielen ms.
  static const uint32_t AGAIN_MS = 60000;

  explicit Relay(float duty, uint16_t id = 1)
      : budgetMs_(duty * 3600000.0f), tokensMs_(duty * 3600000.0f), duty_(duty) {
    setId(id);
  }

  Stats stats;

  /// Eigene Kennung ueber Funk (aus dem Schluessel; nie 0 oder 0xffff).
  void setId(uint16_t id) { id_ = (id == HERE || id == ANY) ? 1 : id; }
  uint16_t id() const { return id_; }

  /// Rahmen von einem Handy/Gast. true = neu (an die anderen vor Ort geben).
  bool fromLocal(const uint8_t *f, size_t n, uint32_t now) {
    if (!validFrame(f, n)) return false;
    stats.local++;
    bool again = false;
    if (!remember(f, n, now, HERE, &again)) return false;
    uint8_t kind = frameKind(f);
    uint16_t via = ANY;
    if (kind == K_ACK) {
      // das Ziel sitzt hier; die Quittung geht den Weg der Nachricht zurueck
      via = onAck(f, n, now, HERE);
    } else if (isHeard(f, n)) {
      // Handy hier hat einen Notruf angezeigt: nur zurueck, woher er kam
      via = onHeard(f, now);
      if (via == ANY) return true;
    } else if (routable(f)) {
      Route *w = route(f + 6, now);
      if (w && again) {
        w->used = false;  // zweiter Versuch: wieder fluten
        w = nullptr;
      }
      if (w) {
        if (w->next == HERE) return true;  // anderes Handy hier: nicht funken
        via = w->next;
      }
    }
    if (airworthy(f)) {
      enqueue(f, n, now, now, false, via);
    } else if (kind != K_SYNC_OFFER && kind != K_SYNC_REQ) {
      stats.grounded++;
    }
    return true;
  }

  /// Funkpaket (Rahmen + Anhang). [frameLen] bekommt die Laenge des Rahmens
  /// (fuer die Handys). true = neu (an alle vor Ort geben).
  bool fromAirPacket(const uint8_t *p, size_t n, uint32_t now, uint32_t rnd, size_t *frameLen) {
    if (n < HEADER_LEN + AIR_TAIL) return false;
    size_t m = n - AIR_TAIL;
    uint16_t from = (uint16_t)(p[m] << 8 | p[m + 1]);
    uint16_t via = (uint16_t)(p[m + 2] << 8 | p[m + 3]);
    if (frameLen) *frameLen = m;
    if (from == HERE || from == ANY) return false;
    return fromAir(p, m, now, rnd, from, via);
  }

  /// Rahmen aus dem Funk, gesendet von Modul [from], gerichtet an [via].
  bool fromAir(const uint8_t *f, size_t n, uint32_t now, uint32_t rnd, uint16_t from = 0x7fff, uint16_t via = ANY) {
    if (!validFrame(f, n) || from == id_) return false;
    stats.rx++;
    bool again = false;
    if (!remember(f, n, now, from, &again)) {
      stats.dup++;
      return false;
    }
    uint8_t kind = frameKind(f);
    // Quittungen immer auswerten (Wege lernen), auch wenn wir sie nicht weitergeben
    uint16_t back = kind == K_ACK ? onAck(f, n, now, from) : ANY;
    bool heardBack = isHeard(f, n);
    uint8_t hops = frameHops(f) + 1;
    if (hops > 15) hops = 15;
    if (!airworthy(f)) {
      if (kind != K_SYNC_OFFER && kind != K_SYNC_REQ) stats.grounded++;
      return true;
    }
    if (hops >= REACH[frameReach(f)]) return true;
    // an ein anderes Modul gerichtet: nur zuhoeren (ein zweiter Versuch flutet)
    if (via != ANY && via != id_) {
      stats.skipped++;
      return true;
    }
    uint8_t prio = framePrio(f);
    // kurze Pause, damit nicht alle Relais gleichzeitig senden
    uint32_t wait = prio == 0 ? 100 + rnd % 400 : (300 + rnd % 1200) * (1 + prio);
    uint16_t onward = ANY;
    if (kind == K_ACK) {
      // Quittungen nur auf dem Rueckweg: wer die Nachricht nicht weitergegeben
      // hat (oder deren Absender hier sitzt), funkt sie nicht weiter
      if (back == ANY) {
        stats.skipped++;
        return true;
      }
      onward = back;
    } else if (heardBack) {
      // "gehoert" nur dorthin, woher wir den Notruf hatten (Absender hier: nur ans Handy)
      onward = onHeard(f, now);
      if (onward == ANY) {
        stats.skipped++;
        return true;
      }
    } else if (routable(f)) {
      Route *w = route(f + 6, now);
      if (w && again) {
        w->used = false;  // zweiter Versuch: Weg taugt nicht, wieder fluten
        w = nullptr;
      }
      if (w && w->next == HERE) {
        stats.skipped++;  // Ziel sitzt hier: nur ans Handy
        return true;
      }
      if (w) onward = w->next;
    }
    // gerichtet: nur wir sind gemeint, also ohne lange Pause
    if (via == id_ || onward != ANY) wait = 30 + rnd % 120;
    uint8_t g[MAX_FRAME];
    memcpy(g, f, n);
    g[1] = (uint8_t)((g[1] & 0xc3) | (hops << 2));
    enqueue(g, n, now + wait, now, via == ANY && onward == ANY, onward);
    return true;
  }

  /// Funkpaket fuer [item] bauen: Rahmen + [von][ueber]. Gibt die Laenge zurueck.
  size_t airPacket(const TxItem *item, uint8_t *out) const {
    memcpy(out, item->data, item->len);
    out[item->len] = (uint8_t)(id_ >> 8);
    out[item->len + 1] = (uint8_t)(id_ & 0xff);
    out[item->len + 2] = (uint8_t)(item->via >> 8);
    out[item->len + 3] = (uint8_t)(item->via & 0xff);
    return item->len + AIR_TAIL;
  }

  /// Gelernter Weg zu [dst] (3 B), falls frisch.
  const Route *routeTo(const uint8_t *dst, uint32_t now) { return route(dst, now); }

  /// Naechster Rahmen, der jetzt raus darf (oder nullptr). [airMs] schaetzt
  /// die Sendezeit eines Funkpakets der Laenge n.
  template <typename A>
  TxItem *next(uint32_t now, A airMs) {
    refill(now);
    expire(now);
    TxItem *best = nullptr;
    for (auto &q : q_) {
      if (!q.used || (int32_t)(now - q.due) < 0) continue;
      if (!best || q.prio < best->prio || (q.prio == best->prio && (int32_t)(q.due - best->due) < 0)) best = &q;
    }
    if (!best) return nullptr;
    // inzwischen von anderen gehoert: schweigen (nicht bei SOS)
    if (best->relay && best->prio > 0) {
      Seen *s = find(best->data);
      if (s && s->heard >= 2) {
        best->used = false;
        stats.quiet++;
        return next(now, airMs);
      }
    }
    float need = (float)airMs(best->len + AIR_TAIL);
    float floor = best->prio == 0 ? 0.0f : best->prio == 1 ? 0.2f * budgetMs_ : 0.5f * budgetMs_;
    if (tokensMs_ - need < floor) {
      stats.braked++;
      return nullptr;
    }
    return best;
  }

  /// [item] ist raus; Sendezeit abziehen.
  void sent(TxItem *item, uint32_t airMs) {
    item->used = false;
    tokensMs_ -= (float)airMs;
    stats.tx++;
    if (item->via != ANY) stats.routed++;
  }

  /// Anteil der verbrauchten Sendezeit (0..1) im laufenden Eimer.
  float used() const { return budgetMs_ <= 0 ? 0 : 1.0f - tokensMs_ / budgetMs_; }
  size_t queued() const {
    size_t n = 0;
    for (auto &q : q_) n += q.used;
    return n;
  }
  size_t routes() const {
    size_t n = 0;
    for (auto &w : routes_) n += w.used;
    return n;
  }

  /// Ein Handy dieses Moduls (Knoten-ID aus seinem HELLO) merken.
  void owner(const uint8_t id[3], uint32_t now) {
    Owner *o = nullptr;
    for (auto &x : owners_)
      if (x.used && memcmp(x.id, id, 3) == 0) o = &x;
    for (auto &x : owners_)
      if (!o && !x.used) o = &x;
    if (!o) {
      o = &owners_[0];
      for (auto &x : owners_)
        if ((int32_t)(x.t - o->t) < 0) o = &x;
    }
    o->used = true;
    memcpy(o->id, id, 3);
    o->t = now;
  }

  /// Rahmen aus dem Funk, waehrend kein Handy verbunden ist: aufheben, wenn er
  /// fuer die Handys dieses Moduls wichtig ist. true = aufgehoben.
  bool hold(const uint8_t *f, size_t n, uint32_t now) {
    if (!validFrame(f, n)) return false;
    uint8_t kind = frameKind(f);
    bool mine = false;
    if (keepForAll(kind)) {
      mine = true;
    } else if (kind == K_DATA || kind == K_FRAG) {
      for (auto &o : owners_)
        if (o.used && memcmp(o.id, f + 6, 3) == 0) mine = true;
      Route *w = route(f + 6, now);
      if (w && w->next == HERE) mine = true;
    }
    if (!mine) return false;
    // voll: den aeltesten ersetzen
    Held *h = &held_[0];
    for (auto &x : held_) {
      if (!x.used || now - x.t >= HOLD_MS) { h = &x; break; }
      if ((int32_t)(x.t - h->t) < 0) h = &x;
    }
    h->used = true;
    h->t = now;
    h->len = (uint8_t)n;
    memcpy(h->data, f, n);
    stats.held++;
    return true;
  }

  /// Aufgehobene Rahmen abgeben (aeltester zuerst) und vergessen.
  template <typename F>
  void release(uint32_t now, F emit) {
    for (;;) {
      Held *best = nullptr;
      for (auto &x : held_) {
        if (!x.used) continue;
        if (now - x.t >= HOLD_MS) {
          x.used = false;
          continue;
        }
        if (!best || (int32_t)(x.t - best->t) < 0) best = &x;
      }
      if (!best) return;
      best->used = false;
      emit(best->data, (size_t)best->len);
    }
  }

  size_t holding(uint32_t now) const {
    size_t n = 0;
    for (auto &x : held_) n += x.used && now - x.t < HOLD_MS;
    return n;
  }

 private:
  Seen seen_[SEEN] = {};
  TxItem q_[QUEUE] = {};
  Route routes_[ROUTES] = {};
  Held held_[HOLD] = {};
  struct Owner {
    bool used;
    uint8_t id[3];
    uint32_t t;
  } owners_[OWNERS] = {};
  float budgetMs_, tokensMs_, duty_;
  uint32_t last_ = 0;
  bool started_ = false;
  uint16_t id_ = 1;

  Seen *find(const uint8_t *f) {
    uint8_t kind = frameKind(f);
    for (auto &s : seen_)
      if (s.used && s.kind == kind && memcmp(s.id, f + 2, 4) == 0) return &s;
    return nullptr;
  }

  Route *route(const uint8_t *dst, uint32_t now) {
    for (auto &w : routes_)
      if (w.used && memcmp(w.dst, dst, 3) == 0) {
        if ((int32_t)(now - w.until) >= 0) {
          w.used = false;
          return nullptr;
        }
        return &w;
      }
    return nullptr;
  }

  void learn(const uint8_t *dst, uint16_t next, uint32_t now) {
    Route *w = route(dst, now);
    if (!w) {
      w = &routes_[0];
      for (auto &x : routes_) {
        if (!x.used) { w = &x; break; }
        if ((int32_t)(x.until - w->until) < 0) w = &x;
      }
      w->used = true;
      memcpy(w->dst, dst, 3);
      w->next = next;
      stats.learned++;
    } else if (w->next != next) {
      w->next = next;
      stats.learned++;
    }
    w->until = now + ROUTE_MS;
  }

  /// Quittung von [from] auswerten: Ziel jeder quittierten Nachricht ist ueber
  /// [from] erreichbar (HERE = vor Ort). Gibt zurueck, an wen die Quittung
  /// weiter soll (das Modul, von dem wir die Nachricht zuerst hatten), sonst ANY.
  /// Aufbau: [anzahl][bezug 2, nachweis 8]...; erfundene Quittungen bewirken nichts.
  uint16_t onAck(const uint8_t *f, size_t n, uint32_t now, uint16_t from) {
    if (n < HEADER_LEN + 1) return ANY;
    size_t cnt = f[HEADER_LEN];
    const size_t one = 2 + LOCK_LEN;
    if (HEADER_LEN + 1 + cnt * one > n) cnt = (n - HEADER_LEN - 1) / one;
    uint16_t back = ANY;
    for (size_t i = 0; i < cnt; i++) {
      const uint8_t *e = f + HEADER_LEN + 1 + i * one;
      uint16_t ref = (uint16_t)(e[0] << 8 | e[1]);
      for (auto &s : seen_) {
        if (!s.used || !s.locked || ackRef(s.id) != ref) continue;
        if (now - s.t >= SEEN_MS || !proofFits(s.id, s.lock, e + 2)) continue;
        // die Nachricht kam selbst von hier: der Weg zum Ziel fuehrt nicht ueber uns zurueck
        if (s.prev == HERE && from == HERE) continue;
        if (unicastDst(s.dst)) learn(s.dst, from, now);
        if (back == ANY && s.prev != HERE) back = s.prev;
      }
    }
    return back;
  }

  /// "Gehoert" zu einem Notruf: an das Modul, von dem wir den Notruf zuerst
  /// hatten. ANY = nicht funken (unbekannt, Absender sitzt hier, Deckel voll).
  uint16_t onHeard(const uint8_t *f, uint32_t now) {
    const uint8_t *id = f + HEADER_LEN + 1;
    for (auto &s : seen_) {
      if (!s.used || s.kind != K_SOS || memcmp(s.id, id, 4) != 0) continue;
      if (now - s.t >= SEEN_MS || s.prev == HERE) return ANY;
      if (s.helped >= HEARD_FWD_MAX) {
        stats.braked++;
        return ANY;
      }
      s.helped++;
      return s.prev;
    }
    return ANY;
  }

  /// Merken; false = schon bekannt (bei groesserer Reichweite: true, [again]).
  bool remember(const uint8_t *f, size_t n, uint32_t now, uint16_t from, bool *again = nullptr) {
    Seen *s = find(f);
    if (s && now - s->t < SEEN_MS) {
      if (frameReach(f) > s->reach) {
        // zu frueh wiederholt: diesmal nicht (die naechste Wiederholung kommt durch)
        if (framePrio(f) > 0 && now - s->t < AGAIN_MS) {
          stats.slowed++;
          return false;
        }
        s->reach = frameReach(f);
        s->heard = 0;
        s->t = now;
        s->prev = from;
        if (again) *again = true;
        return true;
      }
      if (from != HERE && s->heard < 255) s->heard++;
      return false;
    }
    if (!s) {
      s = &seen_[0];
      for (auto &x : seen_) {
        if (!x.used) { s = &x; break; }
        if ((int32_t)(x.t - s->t) < 0) s = &x;
      }
    }
    s->used = true;
    s->kind = frameKind(f);
    memcpy(s->id, f + 2, 4);
    s->reach = frameReach(f);
    s->heard = 0;
    s->helped = 0;
    s->t = now;
    memcpy(s->dst, f + 6, 3);
    s->locked = (s->kind == K_DATA || s->kind == K_FRAG) && n >= HEADER_LEN + LOCK_LEN;
    if (s->locked) memcpy(s->lock, f + HEADER_LEN, LOCK_LEN);
    s->prev = from;
    return true;
  }

  void enqueue(const uint8_t *f, size_t n, uint32_t due, uint32_t now, bool relay, uint16_t via) {
    TxItem *slot = nullptr;
    for (auto &q : q_)
      if (!q.used) { slot = &q; break; }
    uint8_t prio = framePrio(f);
    if (!slot) {
      // voll: das unwichtigste (und dann aelteste) ersetzen, wenn das neue wichtiger ist
      TxItem *worst = &q_[0];
      for (auto &q : q_)
        if (q.prio > worst->prio || (q.prio == worst->prio && (int32_t)(q.born - worst->born) < 0)) worst = &q;
      if (worst->prio <= prio) {
        stats.dropped++;
        return;
      }
      slot = worst;
      stats.dropped++;
    }
    slot->used = true;
    slot->relay = relay;
    slot->prio = prio;
    slot->via = via;
    slot->due = due;
    slot->born = now;
    slot->len = (uint8_t)n;
    memcpy(slot->data, f, n);
  }

  void refill(uint32_t now) {
    if (!started_) {
      started_ = true;
      last_ = now;
      return;
    }
    tokensMs_ += (float)(now - last_) * duty_;
    if (tokensMs_ > budgetMs_) tokensMs_ = budgetMs_;
    last_ = now;
  }

  /// Zu alt: SOS nach 10 min, alles andere nach 2 min aus der Schlange.
  void expire(uint32_t now) {
    for (auto &q : q_) {
      if (!q.used) continue;
      uint32_t max = q.prio == 0 ? 600000 : 120000;
      if (now - q.born > max) {
        q.used = false;
        stats.dropped++;
      }
    }
  }
};

/// Sendezeit eines LoRa-Pakets in ms (Semtech-Formel, expliziter Kopf, CRC an,
/// Kodierrate 4/5).
inline uint32_t loraAirMs(size_t len, uint8_t sf, float bwKhz, uint16_t preamble) {
  float tsym = (float)(1UL << sf) / bwKhz;  // ms
  bool lowDr = tsym > 16.0f;
  float num = 8.0f * len - 4.0f * sf + 28 + 16;
  float den = 4.0f * (sf - (lowDr ? 2 : 0));
  int n = (int)ceilf(num / den);
  if (n < 0) n = 0;
  float payload = 8 + n * 5;
  return (uint32_t)((preamble + 4.25f + payload) * tsym + 0.5f);
}

}  // namespace og
