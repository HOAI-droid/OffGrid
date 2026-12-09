# Fahrplan

Stand: 9. Dezember 2026. Grundlage ist die Gesamtanalyse vom selben Tag. Jeder Punkt wird
**vor dem Umsetzen einzeln besprochen**; erst nach dem OK wird gebaut.

## Arbeitsweise

- Neue Stände gehen auf den Arbeits-Branch und auf `main`.
- Sicherung des Stands vor dem Umbau: Branch `sicherung-2026-12-09` (Commit bb93739). Nicht mehr verändern.
- Kein Demo- und kein Vorführmodus. Nie erfundene Kontakte, Nachrichten oder Notrufe.

## Erledigt

| Nr. | Punkt | Commit |
|---|---|---|
| 1 | Demo-Modus entfernt, rote Funk-Leiste mit Abhilfe-Knopf, SOS zeigt ehrlich „wartet auf verbindung“ | ad262fa |
| 1b | Browser: Web Bluetooth zu OffGrid-Handys und LoRa-Modulen (Chrome/Edge), gelbe Leiste „verbinden“ | 43f4a2d |

## Offen, in vorgeschlagener Reihenfolge

### Stufe 1 – lebenswichtig

**2. Weitergetragene Nachrichten überleben keinen Neustart** (`app/rust/src/api/radio.rs`)
- Befund: Diese Daten liegen nur im Arbeitsspeicher und gehen verloren, wenn das System die App beendet:
  - der Speicher für fremde Nachrichten (bis 2 MB),
  - die eigene Warteschlange unbestätigter Nachrichten (auch ein wartendes SOS),
  - die gelernten Wege.
- Vorschlag:
  - Im Rust-Kern ein Anhänge-Protokoll auf der Platte, gelegentlich verdichtet und beim Start geladen.
  - Ebenso die Ausgangs-Warteschlange.
  - Im Browser die gleiche Ablage im IndexedDB/localStorage.
- Aufwand: mittel.

**3. SOS mit Rückkanal**
- Befund:
  - Wer ein SOS empfängt, kann nicht antworten, obwohl der Schlüssel im SOS steckt.
  - Wer sendet, erfährt nicht, ob es ankam.
- Vorschlag:
  - Absender sieht „empfangen von N Geräten“ und „jemand ist unterwegs (ca. X min)“.
  - Empfänger bekommt die Knöpfe „antworten“ (Chat auch ohne Kontakt) und „ich komme“ (ein Tipp, optional mit Zeit).
  - Ein laufendes SOS aktualisiert alle paar Minuten Position und Akku.
  - „SOS beenden“ sendet eine Entwarnung.
- Aufwand: mittel.

### Stufe 2 – Leistung, Datenrate, Akku

**4. Abgleich beim Treffen** (`core/og-core/src/mesh.rs`, `link_up` / SyncOffer)
- Befund:
  - Der Bloom-Filter hat 512 Bit und nur die 100 neuesten IDs; bei vollem Speicher geht bei jedem Treffen fast alles Ältere erneut raus.
  - Der Filter irrt in etwa 9 % der Fälle, sodass neue Nachrichten manchmal fehlen.
- Vorschlag:
  - Bereichsabgleich wie Negentropy (Prüfsummen über Zeitbereiche, nur Differenzen übertragen).
  - Feste Reihenfolge beim Senden: SOS → in Sicherheit → Quittungen → Text → Medien, jeweils das Neueste zuerst.
- Aufwand: mittel. Größter Hebel für die Datenmenge.

**5. Bluetooth-Tempo (Android)** (`OgBlePlugin.kt`)
- Befund: Schreiben ohne Antwort ist vorhanden. Es fehlen:
  - hohe Verbindungspriorität während Übertragungen,
  - 2M-PHY,
  - MTU 517 statt 247.
- Vorschlag:
  - Diese drei setzen, danach zurück auf sparsam.
  - Optional Coded PHY (Long Range) für Reichweite.
  - Den Browser mit größeren Stücken schreiben lassen als 20 B, z. B. Paketgröße über HELLO melden oder Prepared Writes in den Gegenstellen behandeln.
- Aufwand: klein bis mittel. Messen nur auf echten Geräten.

**6. Akku: Dauertakt** (`app/lib/backend/backend.dart`, ChatStore-Timer alle 100 ms)
- Vorschlag:
  - Der Kern meldet die nächste Fälligkeit, und die App schläft bis dahin oder bis Daten kommen.
  - Dazu ein „Durchhalte-Modus“: Scannen und Werben in Intervallen, Animationen aus, Ziel mehrere Tage.
- Aufwand: klein bis mittel.

**7. LoRa-Sendezeit bewusst verteilen**
- Befund: Bei 1 % Sendezeit, SF9 und 250 kHz passen etwa 70 volle Rahmen pro Stunde und Modul.
- Vorschlag:
  - Über LoRa nur SOS, Sicherheit, kurze Texte und Quittungen, nie Bilder oder Sprache. Vorher prüfen, ob das heute überall gilt.
  - Wiederholungen mit wachsendem Abstand.
  - Kurzes Zwischenspeichern auf dem Modul.
  - Später LBT+AFA für mehr Sendezeit.
- Aufwand: mittel.

### Stufe 3 – Bedienung und Optik

**11. Lesbarkeit**
- Befund: Viele Schriften sind 10–12 px, der Kontrast ist schwach, alles ist kleingeschrieben.
- Vorschlag:
  - Fließtext mindestens 16, Tippflächen mindestens 48 dp, Kontrast mindestens 4,5:1.
  - Systemschriftgröße testen.
  - ASCII-Stil als Erkennungszeichen behalten; SOS, Sicherheit und Chats schlicht und groß.

**12. Sprache ohne Fachbegriffe**
- Befund: Begriffe wie hops, e2e, bytes, mesh.
- Vorschlag: Alltagssprache verwenden, Technik in einen eigenen Bereich.

**13. Zustellstatus, den jeder versteht**
- Vorschlag: wartet → unterwegs → angekommen → gelesen, mit Symbol und Wort. Bei „wartet“ ein Satz, was hilft.

**14. Startseite als Lagebild**
- Vorschlag:
  - Sofort drei Antworten: Bin ich verbunden? Gibt es ein SOS in der Nähe? Geht es meinen Leuten gut?
  - Dazu groß „ich bin in sicherheit“ und SOS.

**15. Einrichtung in 30 Sekunden**
- Befund: Am Anfang steht ein großer Kartendownload (~124 MB).
- Vorschlag:
  - Name eingeben, fertig.
  - Die Karte später und kleiner, nur für die Umgebung.
  - Eine Liste „Vorbereiten“, solange Internet da ist: Kontakte, Karte, Gruppe, Testnachricht.

### Stufe 4 – mehr Menschen erreichen

**9. Kontakt per Code/QR ohne Nähe**
- Vorschlag: Den Schlüssel vorher über jeden Messenger teilen können. Aufwand: klein.

**10. Gruppen und offener Lagekanal**
- Vorschlag:
  - Kleine Gruppen (Familie, Nachbarschaft) mit einem gemeinsamen Schlüssel, verteilt über die 1:1-Chats.
  - Ein offener, signierter Kanal für die Umgebung mit Mengenbegrenzung.
- Aufwand: mittel bis groß.

**8. iPhone**
- Befund:
  - Der Swift-Teil wurde nie gebaut.
  - Im Hintergrund finden sich iPhones kaum.
  - Die Wiederherstellung von Bluetooth-Verbindungen fehlt.
- Vorschlag:
  - iOS-Build in die CI (macOS-Runner).
  - CoreBluetooth-Wiederherstellung einbauen.
  - Verbindungen halten.
  - Ehrlicher Hinweis „App offen lassen“.
- Aufwand: mittel.

**Meshtastic im Browser**
- Den Meshtastic-Weg zusätzlich über Web Bluetooth anbieten. Die Handys können es schon.

### Laufend

**16. Barrierefreiheit**
- Beschriftungen für Bildschirmleser.
- Vibration beim SOS.
- Sprachnachrichten weiter nach vorn.

**17. Feldtest mit Messwerten**
- Ein Testmodus protokolliert:
  - Zeit bis zur Zustellung,
  - Datenmenge beim Abgleich,
  - Akku pro Stunde,
  - Reichweite.
- Dazu ein festes Protokoll mit 3–5 Handys und 1–2 Modulen.

**Weiterhin geplant (aus früheren Absprachen)**
- MeshCore-Weg, analog zum Meshtastic-Weg.
- Test auf echter Hardware: Handys, Heltec V3, XIAO S3 + Wio-SX1262, Meshtastic-Gerät.

## Nächster Schritt

Punkt 2 besprechen.
