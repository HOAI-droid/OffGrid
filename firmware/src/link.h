// Verbindungsschicht wie im Kern (og-core/src/link.rs, PROTOKOLL.md 6.1.1):
// Stueck = [kopf 1 B][daten], Kopf = ende(1 bit) | folge(7 bit).
// Paket = [typ][...]: HELLO (0x01), FRAME (0x02, ein Mesh-Rahmen) oder
// STATUS (0x03, nur vom Modul ans Handy: Sendezeit, Warteschlange, Speicher).
// Ohne Hardware-Bezug, damit es auf dem Rechner getestet werden kann.
#pragma once
#include <stddef.h>
#include <stdint.h>
#include <string.h>

#include "blake2s.h"

namespace og {

static const uint8_t PKT_HELLO = 0x01;
static const uint8_t PKT_FRAME = 0x02;
static const uint8_t PKT_STATUS = 0x03;
static const uint8_t HELLO_VERSION = 1;
/// Funkformat (og-core link::PROTO): steht hinten im HELLO, damit die App
/// Module mit aelterer Firmware erkennt.
static const uint8_t PROTO = 2;
static const uint8_t STATUS_VERSION = 1;
static const size_t MAX_RX = 600;   // HELLO ~80 B, Rahmen <= 201 B
static const uint16_t MIN_CHUNK = 20;
static const uint16_t MAX_CHUNK = 512;

/// HELLO des Moduls: Schluessel, Logo, Profil-Version, Name, dann
/// [max_write 2 = unbekannt][funkformat][flags 0 = weist sich nicht aus].
inline size_t encodeHello(uint8_t *out, const uint8_t key[32], uint8_t logoStyle, uint16_t logoVariant,
                          const char *name) {
  size_t n = 0;
  out[n++] = PKT_HELLO;
  out[n++] = HELLO_VERSION;
  memcpy(out + n, key, 32);
  n += 32;
  uint16_t logo = (uint16_t)(((logoStyle & 0x0f) << 12) | (logoVariant & 0x0fff));
  out[n++] = logo >> 8;
  out[n++] = logo & 0xff;
  out[n++] = 1;  // Profil-Version
  size_t l = strlen(name);
  if (l > 24) l = 24;
  out[n++] = (uint8_t)l;
  memcpy(out + n, name, l);
  n += l;
  out[n++] = 0;
  out[n++] = 0;
  out[n++] = PROTO;
  out[n++] = 0;
  return n;
}

/// STATUS des Moduls: [0x03][version][funkzeit % dieser Stunde][wartend][aufgehoben].
/// Aeltere Apps kennen den Typ nicht und ueberspringen das Paket.
inline size_t encodeStatus(uint8_t *out, float used, size_t queued, size_t held) {
  int pct = (int)(used * 100 + 0.5f);
  out[0] = PKT_STATUS;
  out[1] = STATUS_VERSION;
  out[2] = (uint8_t)(pct < 0 ? 0 : pct > 100 ? 100 : pct);
  out[3] = (uint8_t)(queued > 255 ? 255 : queued);
  out[4] = (uint8_t)(held > 255 ? 255 : held);
  return 5;
}

/// Knoten-ID aus dem HELLO eines Handys holen: Schluessel (32 B) ab Byte 2.
inline bool helloNodeId(const uint8_t *pkt, size_t n, uint8_t id[3]) {
  if (n < 2 + 32 || pkt[0] != PKT_HELLO) return false;
  uint8_t h[32];
  blake2s(pkt + 2, 32, h);
  id[0] = h[0];
  id[1] = h[1];
  id[2] = h[2];
  // wie og-core identity::node_id: die reservierten Werte nie
  bool all = id[0] == 0xff && id[1] == 0xff && id[2] == 0xff;
  bool back = id[0] == 0 && id[1] == 0 && id[2] == 0;
  if (all || back) id[2] ^= 0x01;
  return true;
}

/// Zerlegen und Zusammensetzen fuer eine Verbindung.
struct Codec {
  uint16_t chunk = MIN_CHUNK;
  uint8_t txSeq = 0;
  int rxSeq = -1;
  size_t rxLen = 0;
  uint8_t rx[MAX_RX];

  void setChunk(uint16_t c) { chunk = c < MIN_CHUNK ? MIN_CHUNK : c > MAX_CHUNK ? MAX_CHUNK : c; }

  /// Paket in Stuecke zerlegen; [emit] bekommt jedes Stueck.
  template <typename F>
  void split(const uint8_t *pkt, size_t len, F emit) {
    uint8_t seq = txSeq;
    txSeq = (txSeq + 1) & 0x7f;
    size_t room = chunk - 1;
    uint8_t buf[MAX_CHUNK];
    for (size_t off = 0; off < len || (off == 0 && len == 0); off += room) {
      size_t n = len - off < room ? len - off : room;
      bool last = off + n >= len;
      buf[0] = seq | (last ? 0x80 : 0);
      memcpy(buf + 1, pkt + off, n);
      emit(buf, n + 1);
      if (last) break;
    }
  }

  /// Ein Stueck aufnehmen. Gibt die Laenge des fertigen Pakets in [rx]
  /// zurueck, sonst 0 (noch nicht fertig oder kaputt).
  size_t push(const uint8_t *c, size_t len) {
    if (len < 1) return 0;
    uint8_t h = c[0];
    int seq = h & 0x7f;
    if (rxSeq != seq) {
      rxLen = 0;
      rxSeq = seq;
    }
    if (rxLen + len - 1 > MAX_RX) {
      rxLen = 0;
      rxSeq = -1;
      return 0;
    }
    memcpy(rx + rxLen, c + 1, len - 1);
    rxLen += len - 1;
    if (!(h & 0x80)) return 0;
    rxSeq = -1;
    size_t n = rxLen;
    rxLen = 0;
    return n;
  }
};

}  // namespace og
