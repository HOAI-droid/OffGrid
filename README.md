<p align="center">
  <img src="docs/img/banner.png" alt="OffGrid – Messenger ohne Netz" width="100%">
</p>

<p align="center">
  <b>Deutsch</b> · <a href="README.en.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.pt.md">Português</a> · <a href="README.tr.md">Türkçe</a>
</p>

<p align="center">
  <b>Schreiben, wenn kein Netz da ist.</b><br>
  Handy zu Handy über Bluetooth, WLAN und LoRa – verschlüsselt, über viele Geräte hinweg.
</p>

<p align="center">
  <a href="https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk"><b>⬇&nbsp;Android-APK</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa"><b>⬇&nbsp;iPhone-IPA</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/"><b>Im Browser ausprobieren</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/flash/">LoRa-Modul flashen</a>
  &nbsp;·&nbsp;
  <a href="docs/PROTOKOLL.md">Protokoll</a>
  &nbsp;·&nbsp;
  <a href="#fahrplan">Fahrplan</a>
</p>

> **Stand:** frühe Entwicklung. Für Android gibt es eine Test-APK unter dem Download-Link
> (bei jedem Stand automatisch gebaut, noch nicht auf echten Geräten erprobt). Die
> Browser-Version läuft mit dem echten Kern und verbindet sich per Bluetooth mit einem OffGrid-Handy oder LoRa-Modul (Chrome/Edge).
> Für das iPhone gibt es eine unsignierte IPA zum Selbst-Signieren (siehe unten); TestFlight folgt später.


## Herunterladen und installieren

| Gerät | Datei |
|---|---|
| Android (ab Android 7) | [**OffGrid.apk**](https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk) |
| iPhone (ab iOS 15) | [**OffGrid-iOS.ipa**](https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa) (unsigniert) |

Beide Dateien baut GitHub bei jedem Stand automatisch neu. Es sind Testversionen, nicht für den Ernstfall.

**Android**
1. Auf dem Handy den Link zu `OffGrid.apk` öffnen und die Datei herunterladen.
2. Die Datei antippen. Fragt Android nach „Installation aus unbekannten Quellen“: für den Browser
   (bzw. die Dateien-App) erlauben, zurück, „Installieren“.
3. Warnt Google Play Protect („unbekannte App“): „Trotzdem installieren“.
4. App öffnen, Name eingeben, Bluetooth, Standort (nötig für Bluetooth-Suche) und Mitteilungen erlauben.
5. Update: neue APK genauso installieren. Meldet Android „App nicht installiert“ (anderer Schlüssel),
   die alte App vorher deinstallieren – dabei gehen Kontakte und Chats verloren.
   **Dezember 2026:** neues Funkformat. Bitte alle Handys aktualisieren und LoRa-Module neu flashen. Alte und neue
   Versionen verstehen sich nur noch bei Notrufen und „Ich bin in Sicherheit“, nicht bei normalen Nachrichten.

**iPhone** (ohne App Store; Apple erlaubt das nur mit eigener Signatur)
1. Am PC oder Mac [Sideloadly](https://sideloadly.io) installieren (Windows: dazu iTunes und iCloud von
   apple.com, nicht aus dem Microsoft Store).
2. `OffGrid-iOS.ipa` herunterladen, iPhone per Kabel anschließen, am iPhone „Vertrauen“ tippen.
3. In Sideloadly die IPA hineinziehen, eine Apple-ID eintragen (eine kostenlose reicht; gern eine
   eigene nur dafür), „Start“. Die App wird mit dieser Apple-ID signiert und aufs iPhone gespielt.
4. Am iPhone: *Einstellungen → Allgemein → VPN & Geräteverwaltung* → Apple-ID → „Vertrauen“.
   Ab iOS 16 zusätzlich *Einstellungen → Datenschutz & Sicherheit → Entwicklermodus* an (Neustart).
5. App öffnen, Bluetooth und Mitteilungen erlauben. Die App offen lassen: Im Hintergrund finden sich
   iPhones kaum.
6. Mit kostenloser Apple-ID läuft die App **7 Tage**; danach Schritt 3 wiederholen (Daten bleiben).
   Wer einen Mac mit Xcode hat, kann stattdessen selbst bauen (siehe „Für Entwickler“).

---

## Worum geht es?

**OffGrid** ist ein Messenger für Orte und Momente ohne Mobilfunk: Festival, Wandern,
Camping, Stromausfall, Katastrophenfall.

- **Ohne Netz:** Handys sprechen direkt miteinander, per Bluetooth und WLAN.
  Später kommt LoRa über kleine Funkmodule dazu, mit Reichweiten im Kilometerbereich.
- **Mesh:** Ist der Empfänger zu weit weg, reichen andere OffGrid-Handys die Nachricht
  weiter. Sie können sie dabei nicht lesen.
- **Wartet geduldig:** Ist der Empfänger gerade nicht erreichbar, bleibt die Nachricht
  bis zu 24 h im Netz und kommt an, sobald ein Weg frei wird.
- **Ende-zu-Ende verschlüsselt:** X25519 + ChaCha20-Poly1305, Signaturen mit Ed25519.
  Kontakte werden persönlich per Fingerabdruck bestätigt.
- **Winzige Nachrichten:** Ein eigener Text-Codec spart ca. 60 % der Bytes. Sticker und
  Profil-Logos sind in jeder App eingebaut und kosten 1 bzw. 2 Byte.
- **Für den Notfall gebaut:** Notruf mit Position, Verschüttet-Modus mit tagelangem
  Lebenszeichen, Suchmodus für Retter, „ich bin in Sicherheit“ und Personensuche,
  eine gemeinsame Lagekarte (Wasser, Gefahr, Sammelpunkt …) und fertige Notfallsätze,
  die jeder in seiner Sprache liest.
- **Schutz für Menschen in Gefahr:** leise oder unsichtbar funken, alles mit einem Griff löschen.
- **Weitergeben ohne Internet:** Ein Handy verteilt die App per eigenem WLAN; wer sie nicht
  installieren kann, macht im Browser mit.
- **Alles in ASCII:** Die Oberfläche besteht komplett aus animiertem Text, wie ein
  Terminal, aber bunt.

## Screenshots

Echte Bildschirme der App (automatisch aus den Tests erzeugt):

| Chats | Chat | Umfrage, Treffpunkt | Foto als ASCII |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/chats.png" width="190"> | <img src="app/test/goldens/chat.png" width="190"> | <img src="app/test/goldens/attach_poll.png" width="190"> | <img src="app/test/goldens/attach.png" width="190"> |

| Notruf | Ich bin in Sicherheit | Personensuche | Notfallbausteine |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/sos.png" width="190"> | <img src="app/test/goldens/safe.png" width="190"> | <img src="app/test/goldens/people.png" width="190"> | <img src="app/test/goldens/phrases.png" width="190"> |

| Karte | Karte (Stadt) | Lagekarte | Ich | Einstellungen |
|:---:|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/map_europe.png" width="190"> | <img src="app/test/goldens/map_city.png" width="190"> | <img src="app/test/goldens/map_points.png" width="190"> | <img src="app/test/goldens/me.png" width="190"> | <img src="app/test/goldens/settings.png" width="190"> |

| Verschüttet | Suchmodus für Retter | Schutzmodus | Taschenrechner-Modus |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/buried.png" width="190"> | <img src="app/test/goldens/search.png" width="190"> | <img src="app/test/goldens/protect.png" width="190"> | <img src="app/test/goldens/calc.png" width="190"> |

## Was schon drin ist

**Kern (Rust, `core/og-core`)**
- ✅ Identität: Schlüsselpaar, Handle `name#7f3a`, Fingerabdruck, Profil-Logo in 2 Byte
- ✅ Verschlüsselung mit täglich wechselndem Schlüssel; der Absender bleibt für Weiterleiter verborgen
- ✅ Mesh: gesteuertes Fluten, gelernte Wege, Wiederholung bei Verlust
- ✅ Lastfest: Reichweite wächst mit jeder Wiederholung (7 → 11 → 15 Sprünge), auf gelernten Wegen auch darüber hinaus;
  Notrufe haben Vorrang in der Warteschlange; Sendebremse je Nachbar gegen Handys, die das Netz fluten
- ✅ Schutzmodus im Kern: weiterleiten, quittieren, auf Suchen antworten einzeln abschaltbar
- ✅ Gefunden-Meldungen, Lagekarte mit Punkten und Abstimmung, die länger als 24 h im Netz bleiben
- ✅ Quittungen: *zugestellt* und *gelesen*
- ✅ Speichern und Weiterleiten bis 24 h, Abgleich beim Treffen (Bloom-Filter)
- ✅ Große Inhalte (Fotos, Sprache) in Fragmente geteilt; nur fehlende Stücke werden wiederholt
- ✅ Notruf (SOS) signiert an alle, Traceroute
- ✅ „Ich bin in Sicherheit“ signiert an alle, Personensuche nach Namen mit gebremsten Antworten
- ✅ Inhalte: Text, Status, Sticker, Position, Treffpunkt, Kontakt, Umfrage, Sensor, Bild, Sprache, Profil
- ✅ Text-Codec `og-pack` (Kontext-Mischung, ca. 3,1 Bit pro Zeichen)
- ✅ Foto → ASCII mit eigenem Bild-Codec (64 Zeichen breit in Farbe: meist unter 1 kB)
- ✅ Bluetooth-Verbindungsschicht: Zerlegen in BLE-Pakete, HELLO mit Profil;
  Notfall-Kennzeichen im Werbe-Namen (Verschüttete werden von jedem Handy angefunkt)
- ✅ `og-web`: schlanker Kern für Browser-Gäste (WebAssembly, ohne Threads, ~190 kB komprimiert)
- ✅ Simulator für Netze mit vielen Knoten, Last-Test `cargo run --release --example load`

**App (Flutter, iOS und Android)**
- ✅ ASCII-Engine: animierte Text-Ebenen, Entschlüsselungs-Effekt, Scanlines, Akzentfarben
- ✅ Einrichtung: Sprache, Name und (überspringbar) eine Offline-Karte für die eigene Gegend
- ✅ Chats mit Quittungen `~ > >> >>>`, Byte-Anzeige beim Tippen, Lesebestätigungen abschaltbar
- ✅ 36 animierte Sticker, 12 animierte Profil-Logos
- ✅ **Bluetooth Handy zu Handy:** Geräte in der Nähe finden, Kontakt per Fingerabdruck
  hinzufügen, Nachrichten auch über andere Handys weiterleiten lassen
- ✅ **Anhänge im Chat:** Position, Treffpunkt mit Uhrzeit, Umfragen mit Abstimmung,
  Sensoren (Akku, Luftdruck, Höhe), Foto als Punktbild oder ASCII (48–96 Zeichen, Farbe, Kontrast und Helligkeit einstellbar), Sprachnachrichten
  mit Codec2 (150 Byte pro Sekunde)
- ✅ **Notfallbausteine:** fertige Sätze wie „wir sind 4 personen“, „brauchen wasser“, „straße gesperrt“
  antippen (unter `+` → `! notfall`). Jeder Satz kostet 1 Byte, und der Empfänger liest ihn in **seiner** Sprache
- ✅ **Notruf:** lange drücken, Art wählen, geht signiert mit GPS-Position an alle; Empfänger
  sehen einen roten Balken mit Entfernung und Richtung
- ✅ **Verschüttet-Modus:** Der Bildschirm wird schwarz und zeigt nur noch das Nötigste. Das Handy wirbt über Bluetooth
  sparsam mit einem Notfall-Kennzeichen, das jedes OffGrid-Handy in der Nähe sofort erkennt und anfunkt. Der Notruf
  wiederholt sich, erst alle 10, später alle 30 Minuten. Die App schätzt, wie lange der Akku reicht (zuerst geschätzt,
  dann gemessen), und gibt kurze Tipps wie „klopfen statt rufen“
- ✅ **Suchmodus für Retter** (Notfall → *orten*): verschüttete Handys in der Nähe nach Signalstärke, geglättet,
  mit Verlauf und „wärmer / kälter“ wie ein Lawinensuchgerät, auf Wunsch mit Ton. Mehrere Verschüttete getrennt,
  mit Name und Notruf. „Gefunden“ sehen alle anderen Retter
- ✅ **Lagekarte:** lange auf die Karte drücken und einen Punkt setzen: Wasser, Essen, Unterkunft, Arzt, Strom, Netz,
  Sammelpunkt, Gefahr, gesperrt, Feuer, Überflutung, Einsturz (16 Byte). Andere bestätigen mit „stimmt“ oder
  „stimmt nicht mehr“; die Karte zeigt „von 7 bestätigt · zuletzt vor 40 min“, alte und bestrittene Punkte
  verblassen, Gefahren bekommen eine gepunktete Fläche
- ✅ **Schutzmodus** (unter *ich*): normal, leise (wirbt nicht, leitet weiter) oder unsichtbar (nur empfangen).
  Wahlweise „alle 60 s kurz sichtbar“ unter zufälligem Namen, damit sich zwei leise Handys finden.
  Schnell-Löschen mit langem Druck oder 5× Schütteln
- ✅ **Taschenrechner-Modus:** Die App sieht aus wie ein gewöhnlicher Taschenrechner (der wirklich rechnet) und
  funkt darunter weiter. Zurück nur mit dem selbst gewählten Code und `=`; der Rechner bleibt auch nach einem Neustart
- ✅ **Im Hintergrund weiterfunken (Android):** ein Vordergrund-Dienst mit dauerhafter, leiser Benachrichtigung
  („funkt im hintergrund · 3 in der nähe“) hält Mesh und Verschüttet-Modus am Leben, auch wenn die App zu ist
- ✅ **Ich bin in Sicherheit / Personensuche:** Zustand (sicher, leicht verletzt, Unterkunft …),
  Anzahl Personen und auf Wunsch eine ungefähre Position (~1 km) offen an alle. Andere finden
  dich über deinen Namen, auch Tage später: Handys, die deine Meldung kennen, antworten auf
  die Suche. Sucht jemand nach dir, erscheint ein gelber Balken; ein Tippen, und die Antwort ist raus
- ✅ **Offline-Karte:** eingebaute Grundkarte (Küsten, Grenzen, Bundesländer, Flüsse, ~7 300 Orte), zoombar;
  zeigt dich, geteilte Positionen, Treffpunkte und Notrufe. Aus jeder Positions- oder Treffpunkt-Blase geht es per
  Antippen direkt auf die Karte
- ✅ **Offline-Karten zum Laden:** die App erkennt den Ort (z. B. Darmstadt → Hessen → Deutschland → Europa)
  und bietet gestaffelt an: Umgebung mit Häusern, Straßennamen, Geschäften und Haltestellen (~11 MB), Bundesland,
  das eigene Land mit allen Straßen (Deutschland ~97 MB auf dem Handy, ~245 MB laden), andere Länder grob oder genau.
  Mit Legende. Quelle OpenStreetMap über OpenFreeMap, nur im WLAN (Mobilfunk per Schalter), fortsetzbar.
  Geladene Karten gehen per WLAN oder Hotspot an Handys in der Nähe (nicht über Bluetooth: zu groß)
- ✅ **Kartensuche ohne Netz:** Orte, Straßen und Stellen wie „Apotheke“ in den geladenen Karten, auch „Rheinstraße Mainz“;
  „in der Nähe“ zeigt Krankenhaus, Apotheke, Trinkwasser, Toilette und mehr mit Entfernung. Treffer gehen per Tipp an einen Kontakt
- ✅ **Standort für eine Weile teilen:** 15 min bis 8 h mit einem Kontakt oder einer Gruppe, auch mit dem Handy in der Tasche.
  Die anderen sehen nur die neueste Position auf der Karte, nie einen Weg. Endet von selbst oder mit einem Tipp
- ✅ **WLAN Handy zu Handy:** im selben WLAN oder Hotspot finden sich die Handys von selbst
  (Bonjour), sonst Adresse eingeben. Fotos und Sprache gehen dort in Sekundenbruchteilen;
  Bluetooth und WLAN laufen gleichzeitig
- ✅ **WLAN ohne gemeinsames Netz:** ganz ohne Router oder Hotspot verbinden sich Handys direkt per WLAN:
  Android mit Wi-Fi Aware (sonst Wi-Fi Direct), iPhones mit Multipeer. Unter *3 mesh* steht dann *wlan direkt*
- ✅ **LoRa-Funkmodule** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): eigene Firmware, Aufspielen im Browser mit Länderwahl
  ([Flash-Seite](https://hoai-droid.github.io/OffGrid/flash/)). Handys verbinden sich per Bluetooth, Nachrichten gehen kilometerweit per LoRa.
  Allein arbeitet das Modul als Relais. Dazu ein offenes **Notfall-WLAN**: Wer sich verbindet, bekommt die Notfall-Seite, ohne App
- ✅ **Meshtastic-Geräte mitnutzen:** Ein vorhandenes Meshtastic-Funkgerät lässt sich unter *einstellungen → lora & meshtastic* koppeln. SOS,
  „ich bin in Sicherheit“, Personensuche und kurze Nachrichten gehen dann auch über das Meshtastic-Netz, in einem
  eigenen Kanal „OffGrid“, gebremst und ohne Fotos, damit das fremde Netz nicht leidet. MeshCore folgt
- ✅ **App weitergeben ohne Internet:** Das Handy startet ein eigenes WLAN und zeigt zwei QR-Codes
  (WLAN und Adresse). Android-Handys laden dort die ganze App. iPhones und alle anderen machen
  sofort im Browser mit: eine schlanke Notfall-Seite (~250 kB) mit Nachrichten, Notfallbausteinen,
  Notruf, „ich bin in Sicherheit“ und Personensuche. Der Browser ist dabei ein eigener Knoten im Mesh
- ✅ **Browser-Version** (echter Rust-Kern als WebAssembly). Per **Web Bluetooth** (Chrome/Edge auf Android,
  Windows, macOS, Linux) verbindet sich der Browser mit einem OffGrid-Handy oder LoRa-Modul in der Nähe
  und ist dann ein voller Knoten im Mesh. Safari/iPhone und Firefox können kein Web Bluetooth; dort hilft
  das WLAN eines OffGrid-Handys. Zum Ausprobieren:
  [hoai-droid.github.io/OffGrid](https://hoai-droid.github.io/OffGrid/)
- ✅ **Sechs Sprachen:** Deutsch, English, Español, Français, Português, Türkçe. Die App nimmt
  die Sprache des Handys (sonst Englisch); umstellen bei der Einrichtung oder unter *einstellungen*.
  Notrufe und Quittungen gehen als Code über den Funk, jeder liest sie in seiner Sprache
- ✅ Kein Demo-Modus: nie erfundene Kontakte oder Notrufe. Kann der Funk nicht senden (Bluetooth aus,
  keine Berechtigung, Browser), sagt ein roter Balken oben auf jeder Seite warum, mit Knopf zur Abhilfe.
  Ein Notruf ohne Verbindung heißt „wartet auf Verbindung“ und geht raus, sobald jemand in Reichweite ist
- ✅ Schlüssel im Schlüsselbund (Keychain/Keystore), Kontakte und Chats verschlüsselt gespeichert; Kontakte lassen sich löschen und blockieren
- ✅ **Kontakt per Link oder QR-Code:** ihr müsst euch nicht treffen. Link über eine andere App schicken oder Code scannen,
  dann schreiben. Ein neuer Link macht die alten ungültig
- ✅ **Im Chat:** antworten mit Zitat, kopieren, löschen, in allen Chats suchen, stumm schalten,
  selbstlöschende Nachrichten (1 Stunde, 1 Tag, 1 Woche)
- ✅ **Umzug auf ein neues Handy:** verschlüsselte Sicherungsdatei mit Passwort (Name, Kontakte, Gruppen, Chats)

## Fahrplan

1. ✅ Rust-Kern mit Tests und Mesh-Simulator
2. ✅ Flutter-App-Gerüst mit ASCII-Engine, Screens, Simulationsmodus
3. ✅ Bluetooth Handy zu Handy (iOS und Android) – *Test auf echten Geräten steht aus*
4. ⏳ Mesh über Bluetooth im Alltag: Hintergrundbetrieb ✅ (Android-Vordergrund-Dienst), Akku, viele Geräte
5. ✅ WLAN Handy zu Handy (selbes Netz oder Hotspot) – WLAN ohne gemeinsames Netz ✅ (Wi-Fi Aware/Direct, Multipeer) – Kartenpakete ✅
6. ✅ Alle Inhaltstypen in der App: Foto → ASCII, Sprachnachrichten, Umfragen, Sensoren, SOS, Karte mit GPS
   und Straßenkarten zum Laden ✅
7. ⏳ Erste Testversion: Android-APK ✅ → [Download](https://github.com/HOAI-droid/OffGrid/releases/latest),
   iPhone-IPA ✅ zum Selbst-Signieren (Sideloadly), TestFlight folgt
8. ✅ **LoRa-Begleiter** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): Firmware mit Länderwahl beim Aufspielen, Relais, offenes Notfall-WLAN mit
   Notfall-Seite (wie im Hotel-WLAN) – *auf echter Hardware noch ungetestet; Speichern auf dem Modul und Funkprofile folgen*
9. ✅ **Verschüttet-Modus:** nach dem Notruf sendet das Handy tagelang sparsam ein Lebenszeichen
   (*Akku-Messungen auf echten Geräten folgen*)
10. ✅ **Suchmodus für Retter:** Signalstärke von Notruf-Handys in der Nähe, „wärmer – kälter“ wie ein Lawinensuchgerät
    (*Entfernung auf echten Geräten kalibrieren*)
11. ✅ **Schutzmodus** (normal / leise / unsichtbar, kurz sichtbar, Schnell-Löschen, Taschenrechner-Modus)
12. ✅ **Lagekarte:** Punkte mit Abstimmung, verfallen je Art
13. ✅ **Lastfestigkeit:** im Simulator kommen bei 100 Handys 99,8–100 % an (vorher ~60 %); Notrufe kommen im Stau
    7× schneller durch

Später: Funkgeräte (UV-K5) und Empfänger (ATS-20+) als Notfallweg, Gruppen.

## Wie es funktioniert

```
  App (Flutter, ASCII)          ┐
  ─────────────────────────────  │  auf jedem Handy
  og-core (Rust)                 │
    Inhalte · og-pack · Krypto   │
    Mesh: weiterleiten, merken   │
  ─────────────────────────────  ┘
  Transporte:  Bluetooth · WLAN · LoRa · Funk
```

Eine Nachricht kostet auf der Luft **34 Byte Verwaltung** plus Inhalt. Ein typischer
Satz ist nach dem Packen 15–40 Byte groß. Details stehen in [`docs/PROTOKOLL.md`](docs/PROTOKOLL.md).

## Für Entwickler

| Ordner | Inhalt |
|---|---|
| `docs/PROTOKOLL.md` | Protokoll-Entwurf OGP v0.1 (Formate, Krypto, Funk, Karten) |
| `core/` | Rust-Kern: Identität, Krypto, Mesh, Inhalte, Text-Codec, BLE-Verbindungsschicht, Simulator |
| `firmware/` | LoRa-Begleiter (C++, PlatformIO): Bluetooth ↔ LoRa, Relais, Notfall-WLAN, Flash-Seite mit Länderwahl |
| `app/` | Flutter-App (iOS zuerst, Android) |
| `app/rust/` | Brücke App ↔ Kern (`flutter_rust_bridge`): echter Funk-Knoten |
| `app/packages/og_ble/` | Bluetooth für iOS (Swift, CoreBluetooth) und Android (Kotlin), Android-Vordergrund-Dienst, WLAN direkt (Wi-Fi Aware/Direct, Multipeer) |
| `app/lib/net/` | WLAN Handy zu Handy (TCP + Bonjour), Bündelung mit Bluetooth |
| `.github/workflows/` | Android-APK als Release, Browser-Version auf GitHub Pages |

Die eingebaute Grundkarte stammt aus [Natural Earth](https://www.naturalearthdata.com) (gemeinfrei),
neu bauen mit `tools/build_basemap.py` (Gebiete: `tools/build_regions.py`).
Kartenpakete: Daten © [OpenStreetMap](https://www.openstreetmap.org/copyright)-Mitwirkende (ODbL), Kacheln von [OpenFreeMap](https://openfreemap.org).
Sprachnachrichten nutzen die Rust-Bibliothek [`codec2`](https://crates.io/crates/codec2) (LGPL-2.1).

Kern testen:

```bash
cd core
cargo test
cargo run --release --example demo
```

App bauen (Flutter ≥ 3.50, Rust über rustup; für iOS ein Mac mit Xcode). Die
Rust-Bibliothek wird beim Bauen automatisch mitkompiliert.

```bash
cd app
flutter pub get
flutter run
```

**iPhone ohne App Store:** Mac mit Xcode, iPhone per Kabel, kostenloses Apple-Konto reicht.
In `app/` `flutter build ios` (oder `open ios/Runner.xcworkspace`), in Xcode unter *Signing & Capabilities*
das eigene Team wählen und die Bundle-ID eindeutig machen (z. B. `app.offgrid.deinname`), dann ▶ auf das
iPhone. Auf dem iPhone einmal unter *Einstellungen → Allgemein → VPN & Geräteverwaltung* dem Entwickler
vertrauen. Mit kostenlosem Konto läuft die App 7 Tage, dann neu aufspielen. Die CI baut die iOS-App bei
jedem Stand ohne Signatur (Workflow `ios`) als Prüfung. Auf dem iPhone die App offen lassen: im Hintergrund
finden sich iPhones kaum, und das Internet bricht ab.

Notfall-Seite für Browser-Gäste (der Kern als WebAssembly kommt nach `app/assets/guest/`;
ohne ihn bietet die App nur die APK an):

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.92
tools/build_guest.sh
```

Tests der App (die Funk-Tests brauchen die Rust-Bibliothek für den Rechner):

```bash
cd app/rust && cargo build && cd ..
flutter test
```

Nach Änderungen an `app/rust/src/api/` die Dart-Bindungen neu erzeugen:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

**Bluetooth ausprobieren:** App auf zwei Handys starten, unter *3 mesh* den Modus
*funk* wählen. Die Handys erscheinen gegenseitig unter *in der nähe*. Auf beiden
*+ kontakt* drücken und den Fingerabdruck vergleichen, dann kann man schreiben.
Mit einem dritten Handy dazwischen läuft die Nachricht über das mittlere Gerät.

**Notfall-Funktionen ausprobieren** (geht auch ohne zweites Handy; gesendet wird, sobald jemand in Reichweite ist):
*!sos* → lange drücken für einen Notruf, *verschüttet* für den Verschüttet-Modus; Reiter *sicher*,
*personen* und *orten* (Suchmodus, braucht ein zweites Handy im Verschüttet-Modus). Auf der
Karte lange drücken, um einen Punkt zu setzen; einen Punkt antippen, um abzustimmen.
Schutzmodus, und Schnell-Löschen stehen unter *4 ich*, Taschenrechner-Modus und (Android) *im hintergrund weiterfunken* unter *4 ich → einstellungen*.

**WLAN ausprobieren:** beide Handys ins selbe WLAN (oder eins macht einen Hotspot,
das andere verbindet sich), Modus *funk*. Die Handys erscheinen unter *in der nähe*
mit dem Zusatz *wlan*. Finden sie sich nicht, steht unter *einstellungen → wlan* die eigene Adresse;
die auf dem anderen Handy eintragen und *verbinden* drücken.

**Automatische Builds (GitHub Actions):**

- *Browser-Version:* bei jedem Push auf `main` gebaut und auf GitHub Pages veröffentlicht.
  Einmalig nötig: *Settings → Pages → Source: GitHub Actions*.
- *Android-APK:* bei jedem Push auf `main` gebaut; das eine Release *android* wird dabei ersetzt.
  Updates ohne Deinstallieren brauchen einen festen Schlüssel: einmal `bash tools/android_key.sh` ausführen
  (führt durch die drei Secrets bei GitHub), den Ordner danach sicher aufbewahren.
- *iPhone:* bei jedem Push auf `main` gebaut und im Simulator gestartet.
- *Versionen:* Rust steht fest in `rust-toolchain.toml` (rustup lädt sie von selbst, auch aus Xcode), Flutter in
  `.github/actions/setup/action.yml`. Bekannte Lücken in fremden Bausteinen prüft `tools/check_vulns.py` jede Woche.

## Lizenz

OffGrid ist freie Software unter der **GNU General Public License, Version 3 oder neuer** ([LICENSE](LICENSE)): Jeder darf
sie nutzen, ansehen, ändern und weitergeben. Wer eine veränderte Fassung weitergibt, muss auch deren Quelltext
unter derselben Lizenz offenlegen. Es gibt keine Garantie.

Eigene Lizenzen haben die Schrift JetBrains Mono (SIL Open Font License), die Kartendaten (siehe oben) und die
eingebundenen Bibliotheken.
