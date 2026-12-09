// Verbindungsschicht wie im Kern (og-core/src/link.rs, PROTOKOLL.md 6.1.1):
// Stueck = [kopf 1 B][daten], Kopf = ende(1 bit) | folge(7 bit).
// Paket = [typ][...]: HELLO (0x01) oder FRAME (0x02, ein Mesh-Rahmen).
// Ohne Hardware-Bezug, damit es auf dem Rechner getestet werden kann.
#pragma once
#include <stddef.h>
#include <stdint.h>
#include <string.h>

namespace og {

static const uint8_t PKT_HELLO = 0x01;
static const uint8_t PKT_FRAME = 0x02;
static const uint8_t HELLO_VERSION = 1;
static const size_t MAX_RX = 600;   // HELLO ~80 B, Rahmen <= 201 B
static const uint16_t MIN_CHUNK = 20;
static const uint16_t MAX_CHUNK = 512;

/// HELLO des Moduls: Schluessel, Logo, Profil-Version, Name.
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
  return n + l;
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
