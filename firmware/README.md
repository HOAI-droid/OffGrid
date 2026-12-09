# OffGrid LoRa-Begleiter

Firmware für kleine LoRa-Funkmodule. Damit reichen OffGrid-Nachrichten
kilometerweit statt nur ein paar Dutzend Meter.

Unterstützte Platinen:

| Platine | Anzeige | Hinweis |
|---|---|---|
| **Heltec WiFi LoRa 32 V3** | OLED | Taste *PRG* |
| **Seeed XIAO ESP32S3 + Wio-SX1262** (Kit für Meshtastic & LoRa) | – | Taste *BOOT* |

## Aufspielen

Am einfachsten über die Flash-Seite im Browser (Chrome oder Edge am Rechner, USB-Kabel):
**[hoai-droid.github.io/OffGrid/flash/](https://hoai-droid.github.io/OffGrid/flash/)**

1. Platine wählen.
2. **Land wählen.** Daraus folgt die Funkregion. Jede Region hat eine eigene
   Firmware mit festem Kanal, fester Sendeleistung und Sendezeit-Grenze.
3. *Aufspielen*, Anschluss wählen, beim ersten Mal alles löschen lassen.

**Antenne immer anschließen, bevor das Modul Strom bekommt.**

| Region | Länder (Auswahl) | Kanal | Leistung | Sendezeit |
|---|---|---|---|---|
| EU868 | EU, Schweiz, Norwegen, Großbritannien, Türkei, Ukraine, Südafrika … | 869,85 MHz, 250 kHz | 25 mW | 1 % |
| US915 | USA, Kanada, Mexiko | 913,5 MHz, 500 kHz | 158 mW | 10 % (freiwillig) |
| AU915 | Australien, Neuseeland, Brasilien, Argentinien, Chile, Uruguay | 921,5 MHz, 500 kHz | 158 mW | 10 % (freiwillig) |
| AS923 | Japan, Singapur, Thailand, Malaysia, Taiwan, Hongkong … | 923,4 MHz, 125 kHz | 40 mW | 1 % |
| KR920 | Südkorea | 922,3 MHz, 125 kHz | 25 mW | 1 % |
| IN865 | Indien | 866,0 MHz, 125 kHz | 158 mW | 10 % (freiwillig) |
| RU864 | Russland, Belarus, Kasachstan | 868,9 MHz, 125 kHz | 25 mW | 1 % |

Alle Regionen funken mit SF9 und dem eigenen Sync-Wort `0x4F`, abseits der
Meshtastic-Standardkanäle. In Europa liegt der Kanal im Teilband 869,7–870 MHz
und damit auch abseits der LoRaWAN-Kanäle (868,1/868,3/868,5, TTN 867,1–867,9,
Antwortkanal 869,525) und des MeshCore-Kanals (869,618). Module verschiedener Regionen hören sich nicht.
Du bist dafür verantwortlich, dass Frequenz, Leistung und Antenne in deinem
Land erlaubt sind.

Von Hand (PlatformIO):

```bash
cd firmware
tools/prepare_data.sh                    # Notfall-Seite nach data/ (braucht Rust + Flutter)
OG_REGION=EU868 pio run -e heltec_v3 -t upload
OG_REGION=EU868 pio run -e heltec_v3 -t uploadfs
```

Für den XIAO heißt die Umgebung `xiao_s3_wio`.

## Was das Modul tut

- **Brücke für Handys:** Handys verbinden sich per Bluetooth wie mit einem
  anderen Handy. Unter *3 mesh → in der Nähe* steht das Modul als `lora-xxxx`.
  Jede Nachricht geht dann zusätzlich per LoRa hinaus. Was per LoRa ankommt,
  bekommen alle verbundenen Handys.
- **Relais allein:** Ohne Handy (z. B. auf einem Dach oder Baum) funkt es weiter,
  was es hört. Dabei zählt es einen Sprung dazu und wartet kurz zufällig. Haben
  schon zwei andere dieselbe Nachricht weitergefunkt, schweigt es. SOS geht immer.
  „Gehört“-Meldungen zu einem SOS gehen nur den Weg zurück, auf dem das SOS kam
  (je SOS höchstens 20), „ich komme“ geht an alle.
- **Gelernte Wege (wie bei MeshCore):** Die erste Nachricht an jemanden wird
  geflutet. Ihre Quittung läuft genau den Weg zurück, den die Nachricht gekommen
  ist, und jedes Modul unterwegs merkt sich dabei, über welches Nachbarmodul das
  Ziel erreichbar ist. Ab dann geht jede Nachricht an dieses Ziel gerichtet von
  Modul zu Modul; nur das genannte Modul funkt weiter, alle anderen hören nur zu.
  Sitzt das Ziel am eigenen Modul, geht gar nichts mehr in die Luft. Kommt keine
  Quittung (das Handy versucht es dann mit mehr Reichweite), wird der Weg
  vergessen und wieder geflutet. Wege verfallen nach 30 Minuten. Dafür hängt
  jedes Modul an seine Funkpakete 4 Byte an: von wem, an wen (Handys sehen das nicht).
- **Notfall-WLAN:** Das offene WLAN heißt `OffGrid SOS xxxx`. Wer sich verbindet,
  bekommt die Notfall-Seite angezeigt wie im Hotel-WLAN: Nachrichten,
  Notfallbausteine, SOS, „ich bin in Sicherheit“ und Personensuche, ohne App.
  Die Seite wählt die Sprache des Browsers (6 Sprachen). Der Browser ist selbst
  ein Knoten im Mesh; das Modul gibt seine Nachrichten per LoRa weiter.
- **Sendezeit:** Das Modul führt pro Stunde Buch, wie lange es gesendet hat
  (Sendezeit nach Region). SOS darf die ganze Sendezeit nutzen, normale
  Nachrichten bis auf 20 % Rest, alles andere nur bis 50 % Rest. Vor dem Senden
  hört es auf den Kanal (CAD) und wartet, wenn jemand sendet.
- **Taste:** kurz = Anzeige an/aus, 2 s halten = Notfall-WLAN an/aus (bleibt gespeichert).

Das Modul liest nur den Kopf der Mesh-Rahmen (Art, Priorität, Sprünge,
Nachrichten-ID). Die Inhalte bleiben Ende-zu-Ende verschlüsselt.

## Grenzen (Stand jetzt)

- Noch nicht auf echter Hardware ausprobiert.
- Ein Rahmen ist höchstens 200 B groß, also ein LoRa-Paket. Fotos und Sprache
  bestehen aus vielen Fragmenten und brauchen in EU868 viel Sendezeit; Text, SOS
  und Lagekarte passen gut.
- Das Modul speichert nichts zum späteren Weitergeben, das machen die Handys.
  Den Abgleich zwischen Nachbarn (Bloom-Filter) gibt es nur zwischen Handys,
  nicht über LoRa.
- Das Notfall-WLAN kostet Strom (~100 mA). Bei Akkubetrieb besser aus, wenn
  niemand es braucht.

## Aufbau

| Datei | Inhalt |
|---|---|
| `src/config.h` | Platinen (Pins) und Funkregionen |
| `src/link.h` | Verbindungsschicht wie im Kern (Stücke, HELLO) |
| `src/relay.h` | Weiterleiten, Doppelte, Sendezeit-Buch, Warteschlange nach Priorität |
| `src/main.cpp` | LoRa (RadioLib), Bluetooth (NimBLE), Notfall-WLAN, Anzeige, Taste |
| `test/host_test.cpp` | Tests für `link.h` und `relay.h` auf dem Rechner |
| `flash/index.html` | Flash-Seite mit Länderwahl (ESP Web Tools) |
| `tools/` | Notfall-Seite vorbereiten, Abbild + Manifest bauen |

Tests auf dem Rechner:

```bash
g++ -std=c++17 -Wall -Wextra -I src test/host_test.cpp -o host_test && ./host_test
```
