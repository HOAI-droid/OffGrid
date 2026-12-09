// OffGrid LoRa-Begleiter (PROTOKOLL.md 6.3).
//
// * Handys verbinden sich per Bluetooth wie mit einem anderen Handy (Dienst OG,
//   Werbe-Name `ogff....`, damit immer das Handy verbindet). Das Modul stellt
//   sich mit HELLO als `lora-xxxx` vor.
// * Jeder Mesh-Rahmen von einem Handy geht an die anderen Handys/Gaeste vor
//   Ort und per LoRa hinaus; was per LoRa kommt, geht an alle vor Ort und
//   wird (mit Sprung + 1) weitergefunkt. So arbeitet das Modul auch allein als
//   Relais, z. B. auf einem Dach.
// * Notfall-WLAN `OffGrid SOS ....` (offen): wer sich verbindet, bekommt die
//   Notfall-Seite (Nachrichten, SOS, "ich bin in Sicherheit", Personensuche),
//   der Browser ist dann selbst ein Knoten im Mesh.
// * Taste: kurz = Anzeige an/aus, 2 s = Notfall-WLAN an/aus.
#include <Arduino.h>
#include <BLAKE2s.h>
#include <AsyncTCP.h>
#include <DNSServer.h>
#include <ESPAsyncWebServer.h>
#include <Ed25519.h>
#include <LittleFS.h>
#include <NimBLEDevice.h>
#include <Preferences.h>
#include <RadioLib.h>
#include <SPI.h>
#include <WiFi.h>
#include <esp_random.h>

#include "config.h"
#include "link.h"
#include "relay.h"

#if OG_HAS_OLED
#include <SSD1306Wire.h>
#include <Wire.h>
static SSD1306Wire oled(0x3c, OLED_SDA, OLED_SCL);
#endif

using namespace og;

static const char *SVC_UUID = "4F470001-2C7A-4B8E-9F3D-6F6666677264";
static const char *RX_UUID = "4F470002-2C7A-4B8E-9F3D-6F6666677264";
static const char *TX_UUID = "4F470003-2C7A-4B8E-9F3D-6F6666677264";

// ---------------------------------------------------------------- Zustand

static uint8_t pubKey[32];
static char advName[9];     // ogffxxxx
static char helloName[10];  // lora-xxxx
static uint8_t helloPkt[80];
static size_t helloLen = 0;

static Relay relay(REGION.duty);

enum LinkType : uint8_t { L_FREE = 0, L_BLE, L_WS };
struct Local {
  LinkType type;
  uint16_t conn;
  uint32_t ws;
  bool ready;
  Codec codec;
};
static const int MAX_LOCAL = 10;
static Local locals[MAX_LOCAL];

// Ereignisse aus den Bluetooth- und Web-Aufgaben an die Hauptschleife
enum EvKind : uint8_t { EV_UP, EV_READY, EV_DOWN, EV_DATA, EV_CHUNK };
struct Ev {
  uint8_t kind;
  uint8_t type;
  uint16_t conn;
  uint32_t ws;
  uint16_t len;
  uint8_t data[MAX_CHUNK];
};
static QueueHandle_t evq;

/// Aus jeder Aufgabe aufrufbar; die Warteschlange kopiert das Ereignis.
static void post(uint8_t kind, uint8_t type, uint16_t conn, uint32_t ws, const uint8_t *d, size_t n) {
  Ev e;
  e.kind = kind;
  e.type = type;
  e.conn = conn;
  e.ws = ws;
  e.len = (uint16_t)(n > MAX_CHUNK ? MAX_CHUNK : n);
  if (d && e.len) memcpy(e.data, d, e.len);
  xQueueSend(evq, &e, 0);
}

static SPIClass loraSpi(HSPI);
static SX1262 radio = new Module(LORA_NSS, LORA_DIO1, LORA_RST, LORA_BUSY, loraSpi);
static volatile bool rxFlag = false;
static bool radioOk = false;
static uint32_t nextTxOk = 0;
static int lastRssi = 0;

static NimBLECharacteristic *txChar = nullptr;
static AsyncWebServer web(80);
static AsyncWebSocket wsock("/mesh");
static DNSServer dns;
static bool wifiOn = false;
static bool fsOk = false;
static bool displayOn = true;

static void say(const char *fmt, ...) {
  char b[160];
  va_list a;
  va_start(a, fmt);
  vsnprintf(b, sizeof b, fmt, a);
  va_end(a);
  Serial.println(b);
}

// ---------------------------------------------------------------- Identitaet

static void loadIdentity() {
  Preferences p;
  p.begin("og", false);
  uint8_t sk[32];
  if (p.getBytes("sk", sk, 32) != 32) {
    esp_fill_random(sk, 32);
    p.putBytes("sk", sk, 32);
  }
  wifiOn = p.getBool("wifi", true);
  p.end();
  Ed25519::derivePublicKey(pubKey, sk);
  memset(sk, 0, sizeof sk);
  snprintf(advName, sizeof advName, "ogff%02x%02x", pubKey[0], pubKey[1]);
  snprintf(helloName, sizeof helloName, "lora-%02x%02x", pubKey[0], pubKey[1]);
  uint16_t variant = (uint16_t)((pubKey[2] << 8 | pubKey[3]) & 0x0fff);
  helloLen = encodeHello(helloPkt, pubKey, pubKey[4] % 12, variant, helloName);
  // Kennung ueber Funk (fuer gelernte Wege), dieselben 2 B wie im Namen
  relay.setId((uint16_t)(pubKey[0] << 8 | pubKey[1]));
}

// ---------------------------------------------------------------- Vor Ort

static Local *findLocal(uint8_t type, uint16_t conn, uint32_t ws) {
  for (auto &l : locals)
    if (l.type == type && (type == L_BLE ? l.conn == conn : l.ws == ws)) return &l;
  return nullptr;
}

static void sendPacket(Local &l, const uint8_t *pkt, size_t n) {
  l.codec.split(pkt, n, [&](const uint8_t *c, size_t len) {
    if (l.type == L_BLE) {
      for (int i = 0; i < 40 && txChar && !txChar->notify(c, len, l.conn); i++) delay(5);
    } else if (l.type == L_WS) {
      wsock.binary(l.ws, c, len);
    }
  });
}

/// Rahmen an alle vor Ort, ausser an [except].
static void toLocals(const uint8_t *f, size_t n, const Local *except) {
  static uint8_t pkt[MAX_FRAME + 1];
  pkt[0] = PKT_FRAME;
  memcpy(pkt + 1, f, n);
  for (auto &l : locals)
    if (l.type != L_FREE && l.ready && &l != except) sendPacket(l, pkt, n + 1);
}

static int count(LinkType t) {
  int n = 0;
  for (auto &l : locals) n += l.type == t && l.ready;
  return n;
}

/// Stand ans Handy: Sendezeit, Warteschlange, Zwischenspeicher.
static void sendStatus(Local &l) {
  uint8_t pkt[8];
  size_t n = encodeStatus(pkt, relay.used(), relay.queued(), relay.holding(millis()));
  sendPacket(l, pkt, n);
}

/// Neu bereit: HELLO, Stand und alles, was fuer die Handys aufgehoben wurde.
static void greet(Local &l) {
  sendPacket(l, helloPkt, helloLen);
  sendStatus(l);
  static uint8_t pkt[MAX_FRAME + 1];
  relay.release(millis(), [&](const uint8_t *f, size_t n) {
    pkt[0] = PKT_FRAME;
    memcpy(pkt + 1, f, n);
    sendPacket(l, pkt, n + 1);
  });
}

static void blake2s(const uint8_t *key, uint8_t out[32]) {
  BLAKE2s b;
  b.update(key, 32);
  b.finalize(out, 32);
}

static void handle(const Ev &e) {
  Local *l = findLocal(e.type, e.conn, e.ws);
  switch (e.kind) {
    case EV_UP:
      if (!l) {
        for (auto &x : locals)
          if (x.type == L_FREE) { l = &x; break; }
      }
      if (!l) return;
      l->type = (LinkType)e.type;
      l->conn = e.conn;
      l->ws = e.ws;
      l->codec = Codec();
      l->codec.setChunk(e.len);
      // Browser: sofort; Bluetooth: erst wenn das Handy die Benachrichtigungen abonniert hat
      l->ready = e.type == L_WS;
      if (l->ready) greet(*l);
      say("verbunden: %s %u", e.type == L_BLE ? "handy" : "gast", e.type == L_BLE ? e.conn : (unsigned)e.ws);
      break;
    case EV_READY:
      if (l && !l->ready) {
        l->ready = true;
        greet(*l);
      }
      break;
    case EV_CHUNK:
      if (l) l->codec.setChunk(e.len);
      break;
    case EV_DOWN:
      if (l) {
        l->type = L_FREE;
        l->ready = false;
      }
      break;
    case EV_DATA: {
      if (!l) return;
      size_t n = l->codec.push(e.data, e.len);
      if (n > 1 && l->codec.rx[0] == PKT_FRAME) {
        const uint8_t *f = l->codec.rx + 1;
        if (relay.fromLocal(f, n - 1, millis())) toLocals(f, n - 1, l);
      } else if (n > 1 && l->codec.rx[0] == PKT_HELLO) {
        // Handy dieses Moduls: an es gerichtete Rahmen aufheben, solange es weg ist
        uint8_t id[3];
        if (helloNodeId(l->codec.rx, n, blake2s, id)) relay.owner(id, millis());
      }
      break;
    }
  }
}

// ---------------------------------------------------------------- Bluetooth

class ServerCb : public NimBLEServerCallbacks {
  void onConnect(NimBLEServer *s, NimBLEConnInfo &info) override {
    post(EV_UP, L_BLE, info.getConnHandle(), 0, nullptr, 20);
    NimBLEDevice::startAdvertising();  // weitere Handys duerfen kommen
  }
  void onDisconnect(NimBLEServer *s, NimBLEConnInfo &info, int reason) override {
    post(EV_DOWN, L_BLE, info.getConnHandle(), 0, nullptr, 0);
    NimBLEDevice::startAdvertising();
  }
  void onMTUChange(uint16_t mtu, NimBLEConnInfo &info) override {
    post(EV_CHUNK, L_BLE, info.getConnHandle(), 0, nullptr, mtu > 3 ? mtu - 3 : 20);
  }
};

class RxCb : public NimBLECharacteristicCallbacks {
  void onWrite(NimBLECharacteristic *c, NimBLEConnInfo &info) override {
    NimBLEAttValue v = c->getValue();
    post(EV_DATA, L_BLE, info.getConnHandle(), 0, v.data(), v.length());
  }
};

class TxCb : public NimBLECharacteristicCallbacks {
  void onSubscribe(NimBLECharacteristic *c, NimBLEConnInfo &info, uint16_t subValue) override {
    if (subValue) post(EV_READY, L_BLE, info.getConnHandle(), 0, nullptr, 0);
  }
};

static void startBle() {
  NimBLEDevice::init(advName);
  NimBLEDevice::setMTU(517);
  NimBLEServer *srv = NimBLEDevice::createServer();
  srv->setCallbacks(new ServerCb());
  NimBLEService *svc = srv->createService(SVC_UUID);
  NimBLECharacteristic *rx = svc->createCharacteristic(RX_UUID, NIMBLE_PROPERTY::WRITE | NIMBLE_PROPERTY::WRITE_NR);
  rx->setCallbacks(new RxCb());
  txChar = svc->createCharacteristic(TX_UUID, NIMBLE_PROPERTY::NOTIFY);
  txChar->setCallbacks(new TxCb());
  srv->start();

  NimBLEAdvertising *adv = NimBLEDevice::getAdvertising();
  NimBLEAdvertisementData ad, sr;
  ad.setFlags(BLE_HS_ADV_F_DISC_GEN | BLE_HS_ADV_F_BREDR_UNSUP);
  ad.addServiceUUID(NimBLEUUID(SVC_UUID));
  sr.setName(advName);
  // wie Android: Name auch in den Herstellerdaten (Testkennung 0xFFFF)
  std::string md("\xff\xff", 2);
  md += advName;
  sr.setManufacturerData(md);
  adv->setAdvertisementData(ad);
  adv->setScanResponseData(sr);
  adv->start();
  say("bluetooth: wirbt als %s", advName);
}

// ---------------------------------------------------------------- Notfall-WLAN

static void onWs(AsyncWebSocket *s, AsyncWebSocketClient *c, AwsEventType t, void *arg, uint8_t *data, size_t len) {
  switch (t) {
    case WS_EVT_CONNECT:
      post(EV_UP, L_WS, 0, c->id(), nullptr, MAX_CHUNK);
      break;
    case WS_EVT_DISCONNECT:
      post(EV_DOWN, L_WS, 0, c->id(), nullptr, 0);
      break;
    case WS_EVT_DATA: {
      AwsFrameInfo *i = (AwsFrameInfo *)arg;
      if (i->final && i->index == 0 && i->len == len && i->opcode == WS_BINARY && len <= MAX_CHUNK)
        post(EV_DATA, L_WS, 0, c->id(), data, len);
      break;
    }
    default:
      break;
  }
}

static void startWifi() {
  if (!fsOk) {
    say("notfall-wlan: keine seite im speicher (littlefs leer)");
  }
  IPAddress ip(192, 168, 4, 1);
  WiFi.mode(WIFI_AP);
  WiFi.softAPConfig(ip, ip, IPAddress(255, 255, 255, 0));
  char ssid[24];
  snprintf(ssid, sizeof ssid, "OffGrid SOS %02x%02x", pubKey[0], pubKey[1]);
  WiFi.softAP(ssid, nullptr, 6, 0, 8);  // offen, bis 8 Gaeste
  dns.start(53, "*", ip);               // jede Adresse -> hierher (Anmeldeseite)
  say("notfall-wlan: %s", ssid);
}

static void stopWifi() {
  dns.stop();
  wsock.closeAll();
  WiFi.softAPdisconnect(true);
  WiFi.mode(WIFI_OFF);
  say("notfall-wlan: aus");
}

static void setupWeb() {
  wsock.onEvent(onWs);
  web.addHandler(&wsock);
  web.on("/og_web_bg.wasm", HTTP_GET, [](AsyncWebServerRequest *r) {
    r->send(LittleFS, "/og_web_bg.wasm", "application/wasm");
  });
  web.serveStatic("/", LittleFS, "/").setDefaultFile("index.html").setCacheControl("max-age=86400");
  // alles andere (Pruefadressen von Android/iOS/Windows) -> Anmeldeseite
  web.onNotFound([](AsyncWebServerRequest *r) { r->redirect("http://192.168.4.1/"); });
  web.begin();
}

// ---------------------------------------------------------------- LoRa

static void IRAM_ATTR onRadio() { rxFlag = true; }

static uint32_t airMs(size_t n) { return loraAirMs(n, REGION.sf, REGION.bw_khz, OGL_PREAMBLE); }

static void startRadio() {
  loraSpi.begin(LORA_SCK, LORA_MISO, LORA_MOSI, LORA_NSS);
  int st = radio.begin(REGION.mhz, REGION.bw_khz, REGION.sf, 5, OGL_SYNC, REGION.dbm, OGL_PREAMBLE, LORA_TCXO, false);
  if (st != RADIOLIB_ERR_NONE) {
    say("lora: start fehlgeschlagen (%d)", st);
    return;
  }
  radio.setDio2AsRfSwitch(true);
  if (LORA_RXEN != RADIOLIB_NC) radio.setRfSwitchPins(LORA_RXEN, RADIOLIB_NC);
  radio.setCRC(2);
  radio.setPacketReceivedAction(onRadio);
  radio.startReceive();
  radioOk = true;
  say("lora: %s %.3f MHz, SF%u, %.0f kHz, %d dBm, %.0f %% sendezeit", REGION.id, REGION.mhz, REGION.sf,
      REGION.bw_khz, REGION.dbm, REGION.duty * 100);
}

static void radioLoop() {
  if (!radioOk) return;
  if (rxFlag) {
    rxFlag = false;
    uint8_t b[256];
    size_t n = radio.getPacketLength();
    int st = n <= sizeof b ? radio.readData(b, n) : RADIOLIB_ERR_PACKET_TOO_LONG;
    lastRssi = (int)radio.getRSSI();
    radio.startReceive();
    // Funkpaket = Rahmen + [von][ueber]; die Handys bekommen nur den Rahmen
    size_t fl = 0;
    if (st == RADIOLIB_ERR_NONE && relay.fromAirPacket(b, n, millis(), esp_random(), &fl)) {
      // kein Handy da: Wichtiges fuer spaeter aufheben
      if (count(L_BLE) + count(L_WS) == 0) relay.hold(b, fl, millis());
      else toLocals(b, fl, nullptr);
    }
  }
  uint32_t now = millis();
  if ((int32_t)(now - nextTxOk) < 0) return;
  TxItem *x = relay.next(now, airMs);
  if (!x) return;
  // erst hoeren, dann senden
  int cad = radio.scanChannel();
  if (cad == RADIOLIB_LORA_DETECTED) {
    nextTxOk = now + 100 + esp_random() % 900;
    rxFlag = false;
    radio.startReceive();
    return;
  }
  digitalWrite(LED_PIN, LED_ON);
  uint32_t t0 = millis();
  uint8_t pkt[MAX_AIR];
  size_t pn = relay.airPacket(x, pkt);
  radio.transmit(pkt, pn);
  uint32_t took = millis() - t0;
  digitalWrite(LED_PIN, !LED_ON);
  relay.sent(x, took > airMs(pn) ? took : airMs(pn));
  rxFlag = false;  // TX-fertig meldet sich auf derselben Leitung
  radio.startReceive();
  nextTxOk = millis() + 20 + esp_random() % 80;
}

// ---------------------------------------------------------------- Anzeige, Taste

static void drawStatus() {
#if OG_HAS_OLED
  if (!displayOn) return;
  char l[32];
  oled.clear();
  oled.setFont(ArialMT_Plain_10);
  snprintf(l, sizeof l, "OffGrid LoRa  %s", REGION.id);
  oled.drawString(0, 0, l);
  snprintf(l, sizeof l, "%s  wege %u", helloName, (unsigned)relay.routes());
  oled.drawString(0, 12, l);
  snprintf(l, sizeof l, "handys %d  gaeste %d", count(L_BLE), count(L_WS));
  oled.drawString(0, 24, l);
  snprintf(l, sizeof l, "rx %lu tx %lu  %d dBm", (unsigned long)relay.stats.rx, (unsigned long)relay.stats.tx, lastRssi);
  oled.drawString(0, 36, l);
  snprintf(l, sizeof l, "funkzeit %d%%  wlan %s", (int)(relay.used() * 100 + 0.5f), wifiOn ? "an" : "aus");
  oled.drawString(0, 48, l);
  oled.display();
#endif
}

static void setDisplay(bool on) {
  displayOn = on;
#if OG_HAS_OLED
  if (on) {
    oled.displayOn();
    drawStatus();
  } else {
    oled.displayOff();
  }
#endif
}

static void buttonLoop() {
  static uint32_t down = 0;
  static bool longDone = false;
  bool pressed = digitalRead(BUTTON_PIN) == LOW;
  uint32_t now = millis();
  if (pressed && !down) {
    down = now;
    longDone = false;
  } else if (pressed && !longDone && now - down > 2000) {
    longDone = true;
    wifiOn = !wifiOn;
    Preferences p;
    p.begin("og", false);
    p.putBool("wifi", wifiOn);
    p.end();
    if (wifiOn) startWifi(); else stopWifi();
    drawStatus();
  } else if (!pressed && down) {
    if (!longDone && now - down > 30) setDisplay(!displayOn);
    down = 0;
  }
}

// ---------------------------------------------------------------- Start

void setup() {
  Serial.begin(115200);
  pinMode(LED_PIN, OUTPUT);
  digitalWrite(LED_PIN, !LED_ON);
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  evq = xQueueCreate(24, sizeof(Ev));
#if OG_HAS_OLED
  pinMode(VEXT_PIN, OUTPUT);
  digitalWrite(VEXT_PIN, LOW);
  delay(50);
  pinMode(OLED_RST, OUTPUT);
  digitalWrite(OLED_RST, LOW);
  delay(20);
  digitalWrite(OLED_RST, HIGH);
  oled.init();
  oled.flipScreenVertically();
#endif
  loadIdentity();
  say("offgrid lora-begleiter · %s · %s · %s", OG_BOARD_NAME, REGION.id, helloName);
  fsOk = LittleFS.begin(false);
  startRadio();
  startBle();
  setupWeb();
  if (wifiOn) startWifi();
  drawStatus();
}

void loop() {
  Ev e;
  for (int i = 0; i < 16 && xQueueReceive(evq, &e, 0) == pdTRUE; i++) handle(e);
  radioLoop();
  if (wifiOn) dns.processNextRequest();
  buttonLoop();
  static uint32_t lastDraw = 0, lastClean = 0, lastStatus = 0;
  uint32_t now = millis();
  if (now - lastStatus > 30000) {
    lastStatus = now;
    for (auto &l : locals)
      if (l.type == L_BLE && l.ready) sendStatus(l);
  }
  if (now - lastDraw > 1000) {
    lastDraw = now;
    drawStatus();
  }
  if (now - lastClean > 5000) {
    lastClean = now;
    wsock.cleanupClients();
  }
  delay(2);
}
