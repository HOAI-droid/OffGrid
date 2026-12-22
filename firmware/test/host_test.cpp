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

/// Nachweis "gelesen", den in diesen Tests jeder Empfaenger bildet.
static const uint8_t readProof[LOCK_LEN] = {0x5a, 0x13, 0xc4, 0x07, 0x99, 0xe1, 0x3b, 0x60};

static std::vector<uint8_t> frame(uint8_t kind, uint8_t prio, uint8_t hops, uint8_t reach, uint32_t id, size_t len = 40) {
  std::vector<uint8_t> f(len, 0xab);
  f[0] = (wireVersion(kind) << 4) | kind;
  f[1] = (prio << 6) | (hops << 2) | reach;
  f[2] = id >> 24; f[3] = id >> 16; f[4] = id >> 8; f[5] = id;
  // Nachrichten tragen vorn das Schloss zu [readProof]
  if (kind == K_DATA || kind == K_FRAG) {
    uint8_t got[LOCK_LEN];
    proofStep(&f[2], readProof, got);
    proofStep(&f[2], got, &f[HEADER_LEN]);
  }
  return f;
}

static uint32_t air(size_t n) { return loraAirMs(n, 9, 250.0f, 16); }  // EU868: SF9, 250 kHz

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
  CHECK(n == 2 + 32 + 2 + 1 + 1 + 9 + 4);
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
  CHECK(!r.fromAir(e2.data(), e2.size(), t + 1000, 0));  // zu frueh: schweigen
  CHECK(r.queued() == 0 && r.stats.slowed == 1);
  CHECK(r.fromAir(e2.data(), e2.size(), t + Relay::AGAIN_MS, 0));
  CHECK(r.queued() == 1);
  x = r.next(t + Relay::AGAIN_MS + 5000, air);
  CHECK(x && frameHops(x->data) == 7);
  r.sent(x, air(x->len));

  // andere haben es schon zweimal weitergefunkt: schweigen
  auto q = frame(K_MARK, 2, 1, 1, 555);
  t += Relay::AGAIN_MS;
  CHECK(r.fromAir(q.data(), q.size(), t, 0));
  r.fromAir(q.data(), q.size(), t + 10, 0);
  r.fromAir(q.data(), q.size(), t + 20, 0);
  CHECK(r.next(t + 9000, air) == nullptr);
  CHECK(r.stats.quiet == 1 && r.queued() == 0);
}

// Vorrang "SOS" im Kopf gilt nur fuer echte Notrufe.
void prio() {
  auto fake = frame(K_DATA, 0, 0, 2, 0x0101);
  auto real = frame(K_SOS, 3, 0, 2, 0x0102);
  auto ack = frame(K_ACK, 2, 0, 2, 0x0103);
  CHECK(framePrio(fake.data()) == 1);
  CHECK(framePrio(real.data()) == 0);
  CHECK(framePrio(ack.data()) == 2);
}

static void duty() {
  // 1 % von 3600 s = 36 s Sendezeit
  Relay r(0.01f);
  uint32_t t = 0;
  uint32_t a = air(200);
  CHECK(a > 450 && a < 750);  // SF9/250 kHz, 200 B ~ 0,6 s
  int bg = 0;
  for (uint32_t id = 1; id < 200; id++) {
    auto f = frame(K_VOTE, 3, 0, 1, id, 200);
    r.fromLocal(f.data(), f.size(), t);
    TxItem *x = r.next(t, air);
    if (!x) break;
    r.sent(x, air(x->len));
    bg++;
  }
  // Hintergrund nur bis 50 % Rest: ~18 s / 0,6 s
  CHECK(bg >= 26 && bg <= 34);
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
  CHECK(msg >= 17 && msg <= 25);  // Nachrichten bis 20 % Rest
  auto sos = frame(K_SOS, 0, 0, 2, 4242, 120);
  r.fromLocal(sos.data(), sos.size(), t);
  TxItem *x = r.next(t, air);
  CHECK(x && frameKind(x->data) == K_SOS);  // SOS geht noch
  if (x) r.sent(x, air(x->len));
  // nach einer Stunde ist der Eimer wieder voll
  auto later = frame(K_VOTE, 3, 0, 1, 77777, 200);
  r.fromLocal(later.data(), later.size(), t + 3600000);
  CHECK(r.next(t + 3600000, air) != nullptr);
}

static void queueFull() {
  Relay r(0.0f);  // kein Eimer: nichts geht raus, Schlange laeuft voll
  for (uint32_t id = 1; id <= Relay::QUEUE + 5; id++) {
    auto f = frame(K_VOTE, 3, 0, 1, id);
    r.fromLocal(f.data(), f.size(), 0);
  }
  CHECK(r.queued() == Relay::QUEUE);
  auto sos = frame(K_SOS, 0, 0, 2, 9999);
  r.fromLocal(sos.data(), sos.size(), 0);  // verdraengt Hintergrund
  CHECK(r.queued() == Relay::QUEUE);
  CHECK(r.stats.dropped == 6);
}

static std::vector<uint8_t> toDst(std::vector<uint8_t> f, uint8_t a, uint8_t b, uint8_t c) {
  f[6] = a; f[7] = b; f[8] = c;
  return f;
}

/// Quittung (Rueckweg) "angekommen" fuer Nachricht [msg]; [read]: "gelesen".
static std::vector<uint8_t> ackFor(uint32_t msg, uint32_t id, bool read = false) {
  auto f = toDst(frame(K_ACK, 2, 0, 1, id, HEADER_LEN + 1 + 2 + LOCK_LEN), 0, 0, 0);
  const uint8_t m[4] = {(uint8_t)(msg >> 24), (uint8_t)(msg >> 16), (uint8_t)(msg >> 8), (uint8_t)msg};
  f[10] = 1;
  uint16_t ref = ackRef(m);
  f[11] = (uint8_t)(ref >> 8);
  f[12] = (uint8_t)ref;
  if (read) {
    memcpy(&f[13], readProof, LOCK_LEN);
  } else {
    proofStep(m, readProof, &f[13]);
  }
  return f;
}

/// Quittungen kann nur der Empfaenger bilden: erfundene lehren keinen Weg.
static void proofs() {
  // RFC 7693, Anhang B: BLAKE2s-256("abc")
  uint8_t h[32];
  blake2s((const uint8_t *)"abc", 3, h);
  const uint8_t want[8] = {0x50, 0x8c, 0x5e, 0x8c, 0x32, 0x7c, 0x14, 0xe2};
  CHECK(memcmp(h, want, 8) == 0 && h[31] == 0x82);
  // gleiche Kette wie im Kern (crypto.rs, step_matches_the_firmware)
  const uint8_t id[4] = {1, 2, 3, 4}, x[8] = {8, 7, 6, 5, 4, 3, 2, 1};
  const uint8_t y[8] = {14, 204, 18, 227, 70, 17, 72, 142};
  uint8_t o[8];
  proofStep(id, x, o);
  CHECK(memcmp(o, y, 8) == 0);

  const uint8_t D[3] = {0x12, 0x34, 0x56};
  Relay r(0.01f, 0x0002);
  auto m = toDst(frame(K_DATA, 1, 1, 1, 0x0101), D[0], D[1], D[2]);
  CHECK(r.fromAir(m.data(), m.size(), 1000, 0, 0x0001, ANY));
  uint32_t aid = 0x9100;
  // jeder erfundene Nachweis, auch das mitgehoerte Schloss selbst
  for (int k = 0; k < 30; k++) {
    auto bad = ackFor(0x0101, aid++);
    for (size_t i = 0; i < LOCK_LEN; i++) bad[13 + i] = k ? (uint8_t)(k * (i + 1)) : m[HEADER_LEN + i];
    r.fromAir(bad.data(), bad.size(), 2000, 0, 0x0003, 0x0002);
  }
  CHECK(r.routeTo(D, 2000) == nullptr && r.stats.learned == 0);
  // altes Format (3 B je Eintrag, Version 1): gar nicht erst angenommen
  auto v1 = ackFor(0x0101, aid++);
  v1[0] = (1 << 4) | K_ACK;
  CHECK(!r.fromAir(v1.data(), v1.size(), 2000, 0, 0x0003, 0x0002));
  auto d1 = toDst(frame(K_DATA, 1, 1, 1, 0x0102), D[0], D[1], D[2]);
  d1[0] = (1 << 4) | K_DATA;
  CHECK(!r.fromAir(d1.data(), d1.size(), 2000, 0, 0x0001, ANY));
  // Notruf bleibt in Version 1, alte und neue verstehen sich
  auto s1 = frame(K_SOS, 0, 0, 2, 0x0103);
  CHECK((s1[0] >> 4) == 1 && validFrame(s1.data(), s1.size()));
  // "gelesen" und "angekommen" vom echten Empfaenger lehren den Weg
  auto rd = ackFor(0x0101, aid++, true);
  r.fromAir(rd.data(), rd.size(), 3000, 0, 0x0003, 0x0002);
  CHECK(r.routeTo(D, 3000) && r.routeTo(D, 3000)->next == 0x0003);
}

/// Was steht gerade in der Schlange (das einzige Element)?
static TxItem *only(Relay &r, uint32_t t) {
  CHECK(r.queued() == 1);
  return r.next(t + 60000, air);
}

static void routes() {
  const uint32_t A = Relay::AGAIN_MS;  // Wiederholung erst nach dieser Pause
  Relay r(0.01f, 0x0002);
  uint32_t t = 1000;
  const uint8_t D[3] = {0x12, 0x34, 0x56};

  // ohne Wissen: fluten
  auto m = toDst(frame(K_DATA, 1, 1, 1, 0x0101), D[0], D[1], D[2]);
  CHECK(r.fromAir(m.data(), m.size(), t, 0, 0x0001, ANY));
  TxItem *x = only(r, t);
  CHECK(x && x->via == ANY);
  r.sent(x, 100);

  // Quittung von Modul 3, gerichtet an uns: Weg lernen, zurueck an Modul 1
  auto q = ackFor(0x0101, 0x9001);
  CHECK(r.fromAir(q.data(), q.size(), t + 1000, 0, 0x0003, 0x0002));
  const Route *w = r.routeTo(D, t + 1000);
  CHECK(w && w->next == 0x0003 && r.stats.learned == 1);
  x = only(r, t);
  CHECK(x && x->via == 0x0001 && frameKind(x->data) == K_ACK);
  r.sent(x, 100);

  // naechste Nachricht ans selbe Ziel: gerichtet an Modul 3, ohne lange Pause
  auto m2 = toDst(frame(K_DATA, 1, 1, 1, 0x0202), D[0], D[1], D[2]);
  CHECK(r.fromAir(m2.data(), m2.size(), t + 2000, 0, 0x0001, ANY));
  CHECK(r.next(t + 2000 + 160, air) != nullptr);
  x = r.next(t + 2200, air);
  CHECK(x && x->via == 0x0003 && frameHops(x->data) == 2);
  r.sent(x, 100);
  CHECK(r.stats.routed == 2);

  // an ein anderes Modul gerichtet: nur zuhoeren, aber ans Handy geben
  auto m3 = toDst(frame(K_DATA, 1, 2, 1, 0x0303), D[0], D[1], D[2]);
  CHECK(r.fromAir(m3.data(), m3.size(), t + 3000, 0, 0x0005, 0x0009));
  CHECK(r.queued() == 0 && r.stats.skipped == 1);
  // zweiter Versuch (mehr Reichweite, geflutet): Weg vergessen, mitfluten
  auto m3b = toDst(frame(K_DATA, 1, 2, 2, 0x0303), D[0], D[1], D[2]);
  CHECK(r.fromAir(m3b.data(), m3b.size(), t + A + 4000, 0, 0x0005, ANY));
  x = only(r, t + A + 4000);
  CHECK(x && x->via == ANY && r.routeTo(D, t + A + 4000) == nullptr);
  r.sent(x, 100);

  // Quittung fuer etwas, das wir nie weitergegeben haben: nicht zurueck
  auto other = ackFor(0x7777, 0x9002);
  CHECK(r.fromAir(other.data(), other.size(), t + A + 5000, 0, 0x0003, ANY));
  CHECK(r.queued() == 0);

  // Ziel sitzt hier (sein Handy quittiert hier): nichts mehr in die Luft
  const uint8_t H[3] = {0xaa, 0xbb, 0xcc};
  auto d = toDst(frame(K_DATA, 1, 2, 1, 0x0404), H[0], H[1], H[2]);
  CHECK(r.fromAir(d.data(), d.size(), t + A + 6000, 0, 0x0007, ANY));
  r.sent(only(r, t + A + 6000), 100);
  auto la = ackFor(0x0404, 0x9003);
  CHECK(r.fromLocal(la.data(), la.size(), t + A + 7000));
  x = only(r, t + A + 7000);
  CHECK(x && x->via == 0x0007);  // Quittung gerichtet zurueck
  r.sent(x, 100);
  w = r.routeTo(H, t + A + 7000);
  CHECK(w && w->next == HERE);
  auto d2 = toDst(frame(K_DATA, 1, 2, 1, 0x0505), H[0], H[1], H[2]);
  CHECK(r.fromAir(d2.data(), d2.size(), t + A + 8000, 0, 0x0007, ANY));  // ans Handy: ja
  CHECK(r.queued() == 0);                                              // in die Luft: nein

  // SOS und Rundsendungen: geflutet wie bisher, auch wenn an andere gerichtet waere
  auto sos = toDst(frame(K_SOS, 0, 1, 2, 0x0606), 0xff, 0xff, 0xff);
  CHECK(r.fromAir(sos.data(), sos.size(), t + A + 9000, 0, 0x0007, ANY));
  x = only(r, t + A + 9000);
  CHECK(x && x->via == ANY);
  r.sent(x, 100);

  // Funkpaket: Rahmen + [von][ueber], die Gegenseite liest es
  auto m4 = toDst(frame(K_DATA, 1, 0, 1, 0x0808, 50), 0x21, 0x22, 0x23);
  r.fromLocal(m4.data(), m4.size(), t + A + 10000);
  x = r.next(t + A + 10000, air);
  uint8_t pkt[MAX_AIR];
  size_t pn = r.airPacket(x, pkt);
  CHECK(pn == 54 && pkt[50] == 0x00 && pkt[51] == 0x02 && pkt[52] == 0xff && pkt[53] == 0xff);
  Relay o(0.01f, 0x0009);
  size_t fl = 0;
  CHECK(o.fromAirPacket(pkt, pn, t + A + 10000, 0, &fl) && fl == 50);
  CHECK(!o.fromAirPacket(pkt, 9, t + A + 10000, 0, &fl));  // zu kurz
  // eigenes Echo wird nicht wieder aufgenommen
  CHECK(!r.fromAirPacket(pkt, pn, t + A + 10000, 0, &fl));

  // Wege verfallen nach 30 min
  CHECK(r.routeTo(H, t + A + 7000 + Relay::ROUTE_MS) == nullptr);
}

/// Kleines Funknetz: zwei Wege von Modul 0 nach Modul 4, kurz ueber 1-2,
/// lang ueber 3-5-6. Die erste Nachricht flutet, danach geht es nur noch
/// gerichtet den gelernten Weg. Zaehlt Aussendungen.
static void mesh() {
  const int N = 7;
  bool link[N][N] = {};
  auto join = [&](int a, int b) { link[a][b] = link[b][a] = true; };
  join(0, 1); join(1, 2); join(2, 4);
  join(0, 3); join(3, 5); join(5, 6); join(6, 4);
  std::vector<Relay> m;
  for (int i = 0; i < N; i++) m.emplace_back(0.10f, (uint16_t)(0x0100 + i));
  uint32_t seed = 12345;
  auto rnd = [&]() { return seed = seed * 1103515245u + 12345u; };
  uint32_t ackId = 0x8000;

  struct Run { int tx; bool got, acked; int txBy[N]; };
  auto send = [&](uint32_t id, uint32_t t0) {
    Run res{0, false, false, {}};
    auto f = toDst(frame(K_DATA, 1, 0, 1, id, 60), 0x0b, 0x0b, 0x0b);
    m[0].fromLocal(f.data(), f.size(), t0);
    for (uint32_t t = t0; t < t0 + 60000; t += 10) {
      for (int i = 0; i < N; i++) {
        TxItem *x = m[i].next(t, air);
        if (!x) continue;
        uint8_t pkt[MAX_AIR];
        size_t pn = m[i].airPacket(x, pkt);
        m[i].sent(x, air(pn));
        res.tx++;
        res.txBy[i]++;
        for (int j = 0; j < N; j++) {
          if (!link[i][j]) continue;
          size_t fl = 0;
          if (!m[j].fromAirPacket(pkt, pn, t, rnd(), &fl)) continue;
          // Handy an Modul 4 bekommt die Nachricht und quittiert
          if (j == 4 && frameKind(pkt) == K_DATA && !res.got) {
            res.got = true;
            auto a = ackFor(id, ackId++);
            m[4].fromLocal(a.data(), a.size(), t);
          }
          // Handy an Modul 0 bekommt die Quittung
          if (j == 0 && frameKind(pkt) == K_ACK) res.acked = true;
        }
      }
    }
    return res;
  };

  Run a = send(0x00010001, 0);
  Run b = send(0x00020002, 100000);
  std::printf("netz: erste nachricht %d aussendungen (mit quittung), zweite %d\n", a.tx, b.tx);
  CHECK(a.got && a.acked);
  CHECK(b.got && b.acked);
  CHECK(b.tx < a.tx);
  // der Umweg schweigt beim zweiten Mal ganz
  CHECK(b.txBy[3] == 0 && b.txBy[5] == 0 && b.txBy[6] == 0);
  // gerichtet: 0 -> 1 -> 2 -> 4 und zurueck 4 -> 2 -> 1
  CHECK(b.tx == 6);
}

/// Notruf: "gehoert" geht nur den Rueckweg, gedeckelt; "ich komme" wird geflutet.
static void sosHelp() {
  Relay r(0.10f, 0x0002);
  uint32_t t = 1000;
  auto sos = toDst(frame(K_SOS, 0, 1, 2, 0x0a0b0c0d), 0xff, 0xff, 0xff);
  CHECK(r.fromAir(sos.data(), sos.size(), t, 0, 0x0001, ANY));
  r.sent(only(r, t), 100);
  auto heard = [&](uint32_t id, uint32_t sosId) {
    auto h = toDst(frame(K_SOS_HELP, 2, 0, 3, id, HEADER_LEN + 8), 0, 0, 0);
    h[HEADER_LEN] = 0;
    h[HEADER_LEN + 1] = sosId >> 24; h[HEADER_LEN + 2] = sosId >> 16;
    h[HEADER_LEN + 3] = sosId >> 8; h[HEADER_LEN + 4] = sosId;
    return h;
  };
  // Handy hier hat ihn angezeigt: gerichtet zurueck an Modul 1
  auto h1 = heard(0x0001, 0x0a0b0c0d);
  CHECK(r.fromLocal(h1.data(), h1.size(), t + 10));
  TxItem *x = only(r, t + 10);
  CHECK(x && x->via == 0x0001);
  r.sent(x, 50);
  // aus der Luft, an uns gerichtet: ebenso zurueck
  auto h2 = heard(0x0002, 0x0a0b0c0d);
  CHECK(r.fromAir(h2.data(), h2.size(), t + 20, 0, 0x0005, 0x0002));
  x = only(r, t + 20);
  CHECK(x && x->via == 0x0001);
  r.sent(x, 50);
  // unbekannter Notruf: nicht funken
  auto h3 = heard(0x0003, 0x01020304);
  CHECK(r.fromAir(h3.data(), h3.size(), t + 30, 0, 0x0005, 0x0002));
  CHECK(r.queued() == 0);
  // Deckel: insgesamt hoechstens HEARD_FWD_MAX
  int out = 2;
  for (uint32_t i = 0; i < 40; i++) {
    auto h = heard(0x1000 + i, 0x0a0b0c0d);
    r.fromAir(h.data(), h.size(), t + 100 + i, 0, 0x0005, 0x0002);
    if (TxItem *y = r.next(t + 2000 + i, air)) {
      r.sent(y, 10);
      out++;
    }
  }
  CHECK(out == HEARD_FWD_MAX);
  // Notruf kam vom Handy hier: "gehoert" geht nur ans Handy, nicht in die Luft
  auto mine = toDst(frame(K_SOS, 0, 0, 2, 0x0e0e0e0e), 0xff, 0xff, 0xff);
  CHECK(r.fromLocal(mine.data(), mine.size(), t + 5000));
  r.sent(only(r, t + 5000), 100);
  auto h4 = heard(0x0004, 0x0e0e0e0e);
  CHECK(r.fromAir(h4.data(), h4.size(), t + 5100, 0, 0x0005, ANY));
  CHECK(r.queued() == 0);
  // "ich komme" (Unterart 1): an alle
  auto c = toDst(frame(K_SOS_HELP, 1, 1, 1, 0x0005, 170), 0xff, 0xff, 0xff);
  c[HEADER_LEN] = 1;
  CHECK(r.fromAir(c.data(), c.size(), t + 6000, 0, 0x0005, ANY));
  x = only(r, t + 6000);
  CHECK(x && x->via == ANY);
}

/// Punkt 7: was in die Luft darf, Zwischenspeicher, Stand ans Handy.
static void airtime() {
  Relay r(0.01f, 0x0002);
  uint32_t t = 1000;
  // Foto (Hintergrund) und seine Stuecke: nur vor Ort, nie in die Luft
  auto photo = frame(K_DATA, 3, 0, 1, 0x1001, 200);
  auto piece = frame(K_FRAG, 3, 0, 1, 0x1002, 200);
  CHECK(r.fromLocal(photo.data(), photo.size(), t));  // an andere Handys hier: ja
  CHECK(r.fromLocal(piece.data(), piece.size(), t));
  CHECK(r.queued() == 0 && r.stats.grounded == 2);
  auto airPiece = frame(K_FRAG, 3, 1, 1, 0x1003, 200);  // aeltere Module funken es noch
  CHECK(r.fromAir(airPiece.data(), airPiece.size(), t, 0, 0x0005, ANY));
  CHECK(r.queued() == 0 && r.stats.grounded == 3);
  // langer Text als Stuecke (Vorrang Nachricht), Stimmen (klein): ja
  auto text = frame(K_FRAG, 1, 0, 1, 0x1004, 200);
  auto vote = frame(K_VOTE, 3, 0, 1, 0x1005, 40);
  CHECK(r.fromLocal(text.data(), text.size(), t));
  CHECK(r.fromLocal(vote.data(), vote.size(), t));
  CHECK(r.queued() == 2);

  // Wiederholung fruehestens nach 60 s, SOS immer
  Relay w(0.01f, 0x0002);
  auto m = frame(K_DATA, 1, 0, 1, 0x2001);
  auto m2 = frame(K_DATA, 1, 0, 2, 0x2001), m3 = frame(K_DATA, 1, 0, 3, 0x2001);
  CHECK(w.fromLocal(m.data(), m.size(), t));
  CHECK(!w.fromLocal(m2.data(), m2.size(), t + 20000));  // altes Handy: nach 20 s
  CHECK(w.stats.slowed == 1);
  CHECK(w.fromLocal(m3.data(), m3.size(), t + 61000));
  auto s1 = frame(K_SOS, 0, 0, 1, 0x2002), s2 = frame(K_SOS, 0, 0, 2, 0x2002);
  CHECK(w.fromLocal(s1.data(), s1.size(), t));
  CHECK(w.fromLocal(s2.data(), s2.size(), t + 1000));

  // Zwischenspeicher: an mein Handy gerichtet, SOS, Sicherheit; fremdes nicht
  Relay h(0.01f, 0x0002);
  const uint8_t me[3] = {0x12, 0x34, 0x56};
  h.owner(me, t);
  auto forMe = toDst(frame(K_DATA, 1, 1, 1, 0x3001), me[0], me[1], me[2]);
  auto forOther = toDst(frame(K_DATA, 1, 1, 1, 0x3002), 0x99, 0x99, 0x99);
  auto sos = toDst(frame(K_SOS, 0, 1, 2, 0x3003), 0xff, 0xff, 0xff);
  auto safe = toDst(frame(K_SAFE, 1, 1, 1, 0x3004), 0xff, 0xff, 0xff);
  auto mark = toDst(frame(K_MARK, 2, 1, 1, 0x3005), 0xff, 0xff, 0xff);
  CHECK(h.hold(forMe.data(), forMe.size(), t));
  CHECK(!h.hold(forOther.data(), forOther.size(), t));
  CHECK(h.hold(sos.data(), sos.size(), t + 1));
  CHECK(h.hold(safe.data(), safe.size(), t + 2));
  CHECK(!h.hold(mark.data(), mark.size(), t));
  CHECK(h.holding(t + 2) == 3);
  std::vector<uint32_t> got;
  h.release(t + 10, [&](const uint8_t *f, size_t n) {
    CHECK(n == 40);
    got.push_back((uint32_t)f[4] << 8 | f[5]);
  });
  CHECK(got.size() == 3 && got[0] == 0x3001 && got[1] == 0x3003 && got[2] == 0x3004);  // aeltester zuerst
  CHECK(h.holding(t) == 0);
  // voll: der aelteste faellt raus; nach 6 h verfallen
  for (uint32_t i = 0; i < Relay::HOLD + 3; i++) {
    auto f = toDst(frame(K_SOS, 0, 1, 2, 0x4000 + i), 0xff, 0xff, 0xff);
    h.hold(f.data(), f.size(), t + i);
  }
  CHECK(h.holding(t + 100) == Relay::HOLD);
  uint32_t first = 0;
  h.release(t + 100, [&](const uint8_t *f, size_t) {
    if (!first) first = (uint32_t)f[4] << 8 | f[5];
  });
  CHECK(first == 0x4003);
  auto old = toDst(frame(K_SOS, 0, 1, 2, 0x5000), 0xff, 0xff, 0xff);
  h.hold(old.data(), old.size(), t);
  CHECK(h.holding(t + Relay::HOLD_MS) == 0);
  int n = 0;
  h.release(t + Relay::HOLD_MS, [&](const uint8_t *, size_t) { n++; });
  CHECK(n == 0);
  // Weg gelernt (Handy hat hier quittiert): auch ohne HELLO aufheben
  Relay q(0.01f, 0x0002);
  const uint8_t H[3] = {0xaa, 0xbb, 0xcc};
  auto d = toDst(frame(K_DATA, 1, 2, 1, 0x0404), H[0], H[1], H[2]);
  CHECK(q.fromAir(d.data(), d.size(), t, 0, 0x0007, ANY));
  auto la = ackFor(0x0404, 0x9003);
  CHECK(q.fromLocal(la.data(), la.size(), t + 1000));
  auto d2 = toDst(frame(K_DATA, 1, 2, 1, 0x0505), H[0], H[1], H[2]);
  CHECK(q.hold(d2.data(), d2.size(), t + 2000));

  // Stand ans Handy
  uint8_t st[8];
  CHECK(encodeStatus(st, 0.234f, 2, 300) == 5);
  CHECK(st[0] == PKT_STATUS && st[1] == 1 && st[2] == 23 && st[3] == 2 && st[4] == 255);
  CHECK(encodeStatus(st, 1.7f, 0, 0) == 5 && st[2] == 100);

  // Knoten-ID aus dem HELLO: BLAKE2s des Schluessels, wie im Kern
  uint8_t key[32], hp[80], id[3];
  for (int i = 0; i < 32; i++) key[i] = (uint8_t)i;
  size_t hn = encodeHello(hp, key, 0, 0, "x");
  uint8_t kh[32];
  blake2s(key, 32, kh);
  CHECK(helloNodeId(hp, hn, id) && memcmp(id, kh, 3) == 0);
  CHECK(!helloNodeId(hp, 20, id));
  // hinten das Funkformat, laengster Name passt in den Puffer
  CHECK(hp[hn - 2] == PROTO && hp[hn - 1] == 0);
  CHECK(encodeHello(hp, key, 0, 0, "abcdefghijklmnopqrstuvwxyzabcdefghijklmnopqrstuvwxyz") <= sizeof hp);
}

int main() {
  prio();
  codec();
  hello();
  relay();
  sosHelp();
  duty();
  queueFull();
  proofs();
  routes();
  mesh();
  airtime();
  std::printf(fails ? "%d fehler\n" : "alles gut\n", fails);
  return fails ? 1 : 0;
}
