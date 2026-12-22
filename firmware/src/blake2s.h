// BLAKE2s-256 ohne Schluessel (RFC 7693), wie im Kern. Fuer Eingaben bis 64 B
// (ein Block), mehr braucht das Modul nicht: Knoten-ID (32 B) und ein Schritt
// der Nachweis-Kette (21 B). Ohne Hardware-Bezug, auf dem Rechner getestet.
#pragma once
#include <stddef.h>
#include <stdint.h>
#include <string.h>

namespace og {

inline void blake2s(const uint8_t *in, size_t n, uint8_t out[32]) {
  static const uint32_t IV[8] = {0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a,
                                 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19};
  static const uint8_t S[10][16] = {
      {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15}, {14, 10, 4, 8, 9, 15, 13, 6, 1, 12, 0, 2, 11, 7, 5, 3},
      {11, 8, 12, 0, 5, 2, 15, 13, 10, 14, 3, 6, 7, 1, 9, 4}, {7, 9, 3, 1, 13, 12, 11, 14, 2, 6, 5, 10, 4, 0, 15, 8},
      {9, 0, 5, 7, 2, 4, 10, 15, 14, 1, 11, 12, 6, 8, 3, 13}, {2, 12, 6, 10, 0, 11, 8, 3, 4, 13, 7, 5, 15, 14, 1, 9},
      {12, 5, 1, 15, 14, 13, 4, 10, 0, 7, 6, 3, 9, 2, 8, 11}, {13, 11, 7, 14, 12, 1, 3, 9, 5, 0, 15, 4, 8, 6, 2, 10},
      {6, 15, 14, 9, 11, 3, 0, 8, 12, 2, 13, 7, 1, 4, 10, 5}, {10, 2, 8, 4, 7, 6, 1, 5, 15, 11, 9, 14, 3, 12, 13, 0}};
  if (n > 64) n = 64;
  uint8_t block[64] = {0};
  memcpy(block, in, n);
  uint32_t m[16], h[8], v[16];
  for (int i = 0; i < 16; i++)
    m[i] = (uint32_t)block[4 * i] | (uint32_t)block[4 * i + 1] << 8 | (uint32_t)block[4 * i + 2] << 16 |
           (uint32_t)block[4 * i + 3] << 24;
  for (int i = 0; i < 8; i++) h[i] = IV[i];
  h[0] ^= 0x01010000 ^ 32;  // 32 B Ausgabe, kein Schluessel
  for (int i = 0; i < 8; i++) {
    v[i] = h[i];
    v[i + 8] = IV[i];
  }
  v[12] ^= (uint32_t)n;
  v[14] = ~v[14];  // letzter (einziger) Block
  auto rot = [](uint32_t x, int r) { return (x >> r) | (x << (32 - r)); };
  auto g = [&](int a, int b, int c, int d, uint32_t x, uint32_t y) {
    v[a] += v[b] + x;
    v[d] = rot(v[d] ^ v[a], 16);
    v[c] += v[d];
    v[b] = rot(v[b] ^ v[c], 12);
    v[a] += v[b] + y;
    v[d] = rot(v[d] ^ v[a], 8);
    v[c] += v[d];
    v[b] = rot(v[b] ^ v[c], 7);
  };
  for (int r = 0; r < 10; r++) {
    const uint8_t *s = S[r];
    g(0, 4, 8, 12, m[s[0]], m[s[1]]);
    g(1, 5, 9, 13, m[s[2]], m[s[3]]);
    g(2, 6, 10, 14, m[s[4]], m[s[5]]);
    g(3, 7, 11, 15, m[s[6]], m[s[7]]);
    g(0, 5, 10, 15, m[s[8]], m[s[9]]);
    g(1, 6, 11, 12, m[s[10]], m[s[11]]);
    g(2, 7, 8, 13, m[s[12]], m[s[13]]);
    g(3, 4, 9, 14, m[s[14]], m[s[15]]);
  }
  for (int i = 0; i < 8; i++) {
    uint32_t x = h[i] ^ v[i] ^ v[i + 8];
    out[4 * i] = (uint8_t)x;
    out[4 * i + 1] = (uint8_t)(x >> 8);
    out[4 * i + 2] = (uint8_t)(x >> 16);
    out[4 * i + 3] = (uint8_t)(x >> 24);
  }
}

/// Laenge von Schloss und Nachweis.
static const size_t LOCK_LEN = 8;

/// Ein Schritt der Nachweis-Kette (og-core crypto::step).
inline void proofStep(const uint8_t id[4], const uint8_t x[LOCK_LEN], uint8_t out[LOCK_LEN]) {
  uint8_t in[9 + 4 + LOCK_LEN], h[32];
  memcpy(in, "og/2/step", 9);
  memcpy(in + 9, id, 4);
  memcpy(in + 13, x, LOCK_LEN);
  blake2s(in, sizeof in, h);
  memcpy(out, h, LOCK_LEN);
}

/// Passt der Nachweis zum Schloss dieser Nachricht (angekommen oder gelesen)?
inline bool proofFits(const uint8_t id[4], const uint8_t lock[LOCK_LEN], const uint8_t proof[LOCK_LEN]) {
  uint8_t a[LOCK_LEN], b[LOCK_LEN];
  proofStep(id, proof, a);
  if (memcmp(a, lock, LOCK_LEN) == 0) return true;
  proofStep(id, a, b);
  return memcmp(b, lock, LOCK_LEN) == 0;
}

}  // namespace og
