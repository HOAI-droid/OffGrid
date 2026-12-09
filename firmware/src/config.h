// Platine und Funkregion (beides beim Bauen festgelegt, siehe platformio.ini).
#pragma once
#include <Arduino.h>

// ------------------------------------------------------------------ Platinen

#if defined(OG_BOARD_HELTEC_V3)
// Heltec WiFi LoRa 32 V3 (ESP32-S3 + SX1262, OLED 128x64)
#define OG_BOARD_NAME "heltec v3"
#define LORA_NSS 8
#define LORA_SCK 9
#define LORA_MOSI 10
#define LORA_MISO 11
#define LORA_RST 12
#define LORA_BUSY 13
#define LORA_DIO1 14
#define LORA_RXEN RADIOLIB_NC
#define LORA_TCXO 1.8f
#define OG_HAS_OLED 1
#define OLED_SDA 17
#define OLED_SCL 18
#define OLED_RST 21
#define VEXT_PIN 36  // LOW = Strom fuer das OLED an
#define LED_PIN 35   // HIGH = an
#define LED_ON HIGH
#define BUTTON_PIN 0 // PRG

#elif defined(OG_BOARD_XIAO_S3_WIO)
// Seeed XIAO ESP32S3 + Wio-SX1262 (Kit fuer Meshtastic & LoRa), ohne Anzeige
#define OG_BOARD_NAME "xiao s3 + wio-sx1262"
#define LORA_NSS 41
#define LORA_SCK 7
#define LORA_MOSI 9
#define LORA_MISO 8
#define LORA_RST 42
#define LORA_BUSY 40
#define LORA_DIO1 39
#define LORA_RXEN 38
#define LORA_TCXO 1.8f
#define OG_HAS_OLED 0
#define LED_PIN 21   // LOW = an
#define LED_ON LOW
#define BUTTON_PIN 0 // BOOT

#else
#error "Platine fehlt: -DOG_BOARD_HELTEC_V3 oder -DOG_BOARD_XIAO_S3_WIO"
#endif

// ------------------------------------------------------------------ Regionen
//
// Ein fester Kanal je Region, abseits der Meshtastic-Standardkanaele.
// `duty` = erlaubter Anteil Sendezeit (gesetzlich oder, wo es keine Grenze
// gibt, freiwillig 10 %). Alle Knoten einer Region muessen gleich eingestellt
// sein, sonst hoeren sie sich nicht.

struct Region {
  const char *id;
  float mhz;
  float bw_khz;
  uint8_t sf;
  int8_t dbm;   // Sendeleistung am Chip (Antennengewinn beachten)
  float duty;   // 0.01 = 1 %
};

#if defined(OG_REGION_US915)
// 902-928 MHz, digitale Modulation mit 500 kHz: keine Verweilzeit-Grenze.
// Meshtastic-Standard (906,875) und TTN-Teilband 2 (903,9-905,3) ausgenommen.
static const Region REGION = {"US915", 913.5f, 500.0f, 9, 22, 0.10f};
#elif defined(OG_REGION_AU915)
// Australien, Neuseeland, Brasilien, Argentinien ... (915-928 MHz)
static const Region REGION = {"AU915", 921.5f, 500.0f, 9, 22, 0.10f};
#elif defined(OG_REGION_AS923)
// Japan, Singapur, Thailand, Malaysia, Philippinen, Vietnam, Taiwan ...
static const Region REGION = {"AS923", 923.4f, 125.0f, 9, 16, 0.01f};
#elif defined(OG_REGION_KR920)
static const Region REGION = {"KR920", 922.3f, 125.0f, 9, 14, 0.01f};
#elif defined(OG_REGION_IN865)
static const Region REGION = {"IN865", 866.0f, 125.0f, 9, 22, 0.10f};
#elif defined(OG_REGION_RU864)
static const Region REGION = {"RU864", 868.9f, 125.0f, 9, 14, 0.01f};
#else
// EU868 (auch Schweiz, Norwegen, Grossbritannien, Tuerkei ...): Teilband
// 869,7-870,0 MHz (ERC 70-03, h1.9): 25 mW ERP, 1 % Sendezeit. Mit 250 kHz
// belegt der Kanal 869,725-869,975 MHz (doppelt so viele Nachrichten pro
// Stunde wie mit 125 kHz, ~3 dB weniger Reichweite). Damit bleibt er weg von LoRaWAN
// (868,1/868,3/868,5 und TTN 867,1-867,9), von der LoRaWAN-Antwort bei 869,525,
// von Meshtastic (869,525) und von MeshCore (869,618, 62,5 kHz).
#define OG_REGION_EU868 1
static const Region REGION = {"EU868", 869.85f, 250.0f, 9, 14, 0.01f};
#endif

/// Eigenes Sync-Wort (Meshtastic 0x2B, LoRaWAN 0x12/0x34).
static const uint8_t OGL_SYNC = 0x4F;
static const uint16_t OGL_PREAMBLE = 16;
