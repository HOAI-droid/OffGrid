// Tests fuer Verbindungsschicht und Weiterleitung, auf dem Rechner:
//   g++ -std=c++17 -Wall -Wextra -I src test/host_test.cpp -o /tmp/og_fw_test && /tmp/og_fw_test
#include <cassert>
#include <cstdio>
#include <vector>

#include "link.h"
#include "relay.h"

using namespace og;

static int fails = 0;
#define CHECK(c)                                                  \
  do {                                                            \
    if (!(c)) {                                                   \
      std::printf("FEHLER %s:%d: %s\n", __FILE__, __LINE__, #c); \
      fails++;                                                    \
    }                                                             \
  } while (0)

static std::vector<uint8_t> frame(uint8_t kind, uint8_t prio, uint8_t hops, uint8_t reach, uint32_t id, size_t len = 40) {
  std::vector<uint8_t> f(len, 0xab);
  f[0] = (WIRE_VERSION << 4) | kind;
  f[1] = (prio << 6) | (hops << 2) | reach;
  f[2] = id >> 24; f[3] = id >> 16; f[4] = id >> 8; f[5] = id;
  return f;
}

static uint32_t air(size_t n) { return loraAirMs(n, 9, 125.0f, 16); }

static void codec() {
  Codec a, b;
  a.setChunk(20);
  std::vector<uint8_t> pkt(201);
  for (size_t i = 0; i < pkt.size(); i++) pkt[i] = (uint8_t)i;
  pkt[0] = PKT_FRAME;
  size_t got = 0, pieces = 0;
  a.split(pkt.data(), pkt.size(), [&](const uint8_t *c, size_t n) {
    CHECK(n <= 20);
    pieces++;
    size_t r = b.push(c, n);
    if (r) got = r;
  });
  CHECK(pieces == 11);  // 201 / 19 aufgerundet
  CHECK(got == 201);
  CHECK(memcmp(b.rx, pkt.data(), 201) == 0);
  // neue Folgenummer verwirft ein halbes Paket
  uint8_t half[3] = {0x05, 1, 2}, whole[3] = {0x86, 9, 9};
  CHECK(b.push(half, 3) == 0);
  CHECK(b.push(whole, 3) == 2 && b.rx[0] == 9);
}

static void hello() {
  uint8_t key[32];
  for (int i = 0; i < 32; i++) key[i] = (uint8_t)i;
  uint8_t out[80];
  size_t n = encodeHello(out, key, 3, 0x123, "lora-ab12");
  CHECK(n == 2 + 32 + 2 + 1 + 1 + 9);
  CHECK(out[0] == PKT_HELLO && out[1] == 1 && out[2] == 0 && out[33] == 31);
  CHECK(out[34] == 0x31 && out[35] == 0x23 && out[36] == 1 && out[37] == 9);
  CHECK(memcmp(out + 38, "lora-ab12", 9) == 0);
}

static void relay() {
  Relay r(0.01f);
  uint32_t t = 1000;
  auto f = frame(K_DATA, 1, 0, 1, 42);
  CHECK(r.fromLocal(f.data(), f.size(), t));
  CHECK(!r.fromLocal(f.data(), f.size(), t));  // doppelt
  CHECK(r.queued() == 1);
  TxItem *x = r.next(t, air);
  CHECK(x && x->len == f.size() && x->data[1] == f[1]);  // eigenes: unveraendert
  r.sent(x, air(x->len));
  CHECK(r.queued() == 0);

  // Abgleich geht nicht ueber Funk
  auto s = frame(K_SYNC_OFFER, 3, 0, 1, 7);
  CHECK(r.fromLocal(s.data(), s.size(), t));
  CHECK(r.queued() == 0);

  // Funk -> Funk: Sprung + 1, erst nach einer Pause
  auto g = frame(K_DATA, 1, 2, 1, 99);
  CHECK(r.fromAir(g.data(), g.size(), t, 0));
  CHECK(!r.fromAir(g.data(), g.size(), t, 0));
  CHECK(r.next(t, air) == nullptr);
  x = r.next(t + 5000, air);
  CHECK(x && frameHops(x->data) == 3 && frameReach(x->data) == 1 && framePrio(x->data) == 1);
  r.sent(x, air(x->len));

  // am Ende der Reichweite: nur noch an die Handys, nicht mehr funken
  auto e = frame(K_DATA, 1, 6, 1, 100);
  CHECK(r.fromAir(e.data(), e.size(), t, 0));
  CHECK(r.queued() == 0);
  // zweiter Versuch mit groesserer Reichweite: geht wieder raus
  auto e2 = frame(K_DATA, 1, 6, 2, 100);
  CHECK(r.fromAir(e2.data(), e2.size(), t, 0));
  CHECK(r.queued() == 1);
  x = r.next(t + 5000, air);
  CHECK(x && frameHops(x->data) == 7);
  r.sent(x, air(x->len));

  // andere haben es schon zweimal weitergefunkt: schweigen
  auto q = frame(K_MARK, 2, 1, 1, 555);
  CHECK(r.fromAir(q.data(), q.size(), t, 0));
  r.fromAir(q.data(), q.size(), t + 10, 0);
  r.fromAir(q.data(), q.size(), t + 20, 0);
  CHECK(r.next(t + 9000, air) == nullptr);
  CHECK(r.stats.quiet == 1 && r.queued() == 0);
}

static void duty() {
  // 1 % von 3600 s = 36 s Sendezeit
  Relay r(0.01f);
  uint32_t t = 0;
  uint32_t a = air(200);
  CHECK(a > 900 && a < 1500);  // SF9/125 kHz, 200 B ~ 1,2 s
  int bg = 0;
  for (uint32_t id = 1; id < 200; id++) {
    auto f = frame(K_DATA, 3, 0, 1, id, 200);
    r.fromLocal(f.data(), f.size(), t);
    TxItem *x = r.next(t, air);
    if (!x) break;
    r.sent(x, air(x->len));
    bg++;
  }
  // Hintergrund nur bis 50 % Rest: ~18 s / 1,2 s
  CHECK(bg >= 12 && bg <= 17);
  CHECK(r.used() > 0.45f && r.used() < 0.55f);
  int msg = 0;
  for (; msg < 100; msg++) {
    auto n = frame(K_DATA, 1, 0, 1, 1000 + msg, 200);
    r.fromLocal(n.data(), n.size(), t);
    TxItem *x = r.next(t, air);
    if (!x) break;
    r.sent(x, air(x->len));
  }
  std::printf("hintergrund %d, nachrichten %d\n", bg, msg);
  CHECK(msg >= 8 && msg <= 13);  // Nachrichten bis 20 % Rest
  auto sos = frame(K_SOS, 0, 0, 2, 4242, 120);
  r.fromLocal(sos.data(), sos.size(), t);
  TxItem *x = r.next(t, air);
  CHECK(x && frameKind(x->data) == K_SOS);  // SOS geht noch
  if (x) r.sent(x, air(x->len));
  // nach einer Stunde ist der Eimer wieder voll
  auto later = frame(K_DATA, 3, 0, 1, 77777, 200);
  r.fromLocal(later.data(), later.size(), t + 3600000);
  CHECK(r.next(t + 3600000, air) != nullptr);
}

static void queueFull() {
  Relay r(0.0f);  // kein Eimer: nichts geht raus, Schlange laeuft voll
  for (uint32_t id = 1; id <= Relay::QUEUE + 5; id++) {
    auto f = frame(K_DATA, 3, 0, 1, id);
    r.fromLocal(f.data(), f.size(), 0);
  }
  CHECK(r.queued() == Relay::QUEUE);
  auto sos = frame(K_SOS, 0, 0, 2, 9999);
  r.fromLocal(sos.data(), sos.size(), 0);  // verdraengt Hintergrund
  CHECK(r.queued() == Relay::QUEUE);
  CHECK(r.stats.dropped == 6);
}

int main() {
  codec();
  hello();
  relay();
  duty();
  queueFull();
  std::printf(fails ? "%d fehler\n" : "alles gut\n", fails);
  return fails ? 1 : 0;
}
