// Weiterleiten zwischen Funk (LoRa) und den Verbindungen vor Ort (Handys per
// Bluetooth, Browser-Gaeste im Notfall-WLAN). Das Modul liest nur den
// Mesh-Kopf (PROTOKOLL.md 4.1): Inhalte bleiben Ende-zu-Ende verschluesselt.
//
// Kopf (10 B): [version<<4 | art][prio 2 | spruenge 4 | reichweite 2]
//              [nachrichten-id 4][ziel 3][ttl]
//
// * Doppelte (gleiche Art + ID) werden verworfen; kommt dieselbe Nachricht
//   mit groesserer Reichweite wieder (zweiter Versuch, 7 -> 11 -> 15), geht
//   sie noch einmal raus.
// * Funk -> Funk: mit Sprung + 1 und kurzer Zufallspause weiterfunken; wer
//   inzwischen zweimal dasselbe von anderen gehoert hat, schweigt (spart
//   Sendezeit). SOS immer.
// * Sendezeit: Eimer pro Stunde nach Region. SOS darf den ganzen Eimer nehmen,
//   Nachrichten bis 20 % Rest, alles andere nur bis 50 % Rest.
//
// Ohne Hardware-Bezug, damit es auf dem Rechner getestet werden kann.
#pragma once
#include <stddef.h>
#include <stdint.h>
#include <math.h>
#include <string.h>

namespace og {

static const uint8_t WIRE_VERSION = 1;
static const size_t HEADER_LEN = 10;
static const size_t MAX_FRAME = 200;
static const uint8_t REACH[4] = {0, 7, 11, 15};

enum Kind : uint8_t {
  K_DATA = 0, K_ACK = 1, K_ANNOUNCE = 2, K_ROUTE_REQ = 3, K_ROUTE_REP = 4, K_TRACE = 5, K_SOS = 6,
  K_SYNC_OFFER = 7, K_SYNC_REQ = 8, K_FRAG = 9, K_SAFE = 10, K_SEEK = 11, K_FOUND = 12, K_MARK = 13,
  K_VOTE = 14, K_LAST = 14
};

inline bool validFrame(const uint8_t *f, size_t n) {
  return n >= HEADER_LEN && n <= MAX_FRAME && (f[0] >> 4) == WIRE_VERSION && (f[0] & 0x0f) <= K_LAST;
}
inline uint8_t frameKind(const uint8_t *f) { return f[0] & 0x0f; }
inline uint8_t framePrio(const uint8_t *f) { return f[1] >> 6; }
inline uint8_t frameHops(const uint8_t *f) { return (f[1] >> 2) & 0x0f; }
inline uint8_t frameReach(const uint8_t *f) { return f[1] & 0x03; }

/// Ueber Funk sinnvoll? Abgleich (Bloom-Filter) gilt nur zwischen direkten
/// Nachbarn und waere ueber LoRa zu teuer.
inline bool airworthy(uint8_t kind) { return kind != K_SYNC_OFFER && kind != K_SYNC_REQ; }

struct Seen {
  bool used;
  uint8_t kind;
  uint8_t id[4];
  uint8_t reach;
  uint8_t heard;  // wie oft danach noch ueber Funk gehoert
  uint32_t t;
};

struct TxItem {
  bool used;
  bool relay;     // aus dem Funk weitergeleitet (darf schweigen)
  uint8_t prio;
  uint32_t due;
  uint32_t born;
  uint8_t len;
  uint8_t data[MAX_FRAME];
};

struct Stats {
  uint32_t rx = 0, tx = 0, local = 0, dup = 0, quiet = 0, dropped = 0, braked = 0;
};

class Relay {
 public:
  static const size_t SEEN = 256;
  static const size_t QUEUE = 24;
  static const uint32_t SEEN_MS = 30UL * 60 * 1000;

  explicit Relay(float duty) : budgetMs_(duty * 3600000.0f), tokensMs_(duty * 3600000.0f), duty_(duty) {}

  Stats stats;

  /// Rahmen von einem Handy/Gast. true = neu (an die anderen vor Ort geben).
  bool fromLocal(const uint8_t *f, size_t n, uint32_t now) {
    if (!validFrame(f, n)) return false;
    stats.local++;
    if (!remember(f, now, false)) return false;
    if (airworthy(frameKind(f))) enqueue(f, n, now, now, false);
    return true;
  }

  /// Rahmen aus dem Funk. true = neu (an alle vor Ort geben). [rnd]: Zufallszahl.
  bool fromAir(const uint8_t *f, size_t n, uint32_t now, uint32_t rnd) {
    if (!validFrame(f, n)) return false;
    stats.rx++;
    if (!remember(f, now, true)) {
      stats.dup++;
      return false;
    }
    uint8_t kind = frameKind(f);
    uint8_t hops = frameHops(f) + 1;
    if (hops > 15) hops = 15;
    if (airworthy(kind) && hops < REACH[frameReach(f)]) {
      uint8_t g[MAX_FRAME];
      memcpy(g, f, n);
      g[1] = (uint8_t)((g[1] & 0xc3) | (hops << 2));
      uint8_t prio = framePrio(f);
      // kurze Pause, damit nicht alle Relais gleichzeitig senden
      uint32_t wait = prio == 0 ? 100 + rnd % 400 : (300 + rnd % 1200) * (1 + prio);
      enqueue(g, n, now + wait, now, true);
    }
    return true;
  }

  /// Naechster Rahmen, der jetzt raus darf (oder nullptr). [airMs] schaetzt
  /// die Sendezeit eines Rahmens der Laenge n.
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
    float need = (float)airMs(best->len);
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
  }

  /// Anteil der verbrauchten Sendezeit (0..1) im laufenden Eimer.
  float used() const { return budgetMs_ <= 0 ? 0 : 1.0f - tokensMs_ / budgetMs_; }
  size_t queued() const {
    size_t n = 0;
    for (auto &q : q_) n += q.used;
    return n;
  }

 private:
  Seen seen_[SEEN] = {};
  TxItem q_[QUEUE] = {};
  float budgetMs_, tokensMs_, duty_;
  uint32_t last_ = 0;
  bool started_ = false;

  Seen *find(const uint8_t *f) {
    uint8_t kind = frameKind(f);
    for (auto &s : seen_)
      if (s.used && s.kind == kind && memcmp(s.id, f + 2, 4) == 0) return &s;
    return nullptr;
  }

  /// Merken; false = schon bekannt (bei groesserer Reichweite: true).
  bool remember(const uint8_t *f, uint32_t now, bool air) {
    Seen *s = find(f);
    if (s && now - s->t < SEEN_MS) {
      if (frameReach(f) > s->reach) {
        s->reach = frameReach(f);
        s->heard = 0;
        s->t = now;
        return true;
      }
      if (air && s->heard < 255) s->heard++;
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
    s->t = now;
    return true;
  }

  void enqueue(const uint8_t *f, size_t n, uint32_t due, uint32_t now, bool relay) {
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
