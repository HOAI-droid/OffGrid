# OffGrid-Protokoll (OGP) — Entwurf v0.1

Stand: Dezember 2026 · Status: **Vorschlag zur Diskussion**, nichts davon ist final.
Zahlen zu Kompression, Kartengrößen und Funk-Durchsatz sind Schätzungen. Sie müssen mit Prototypen gemessen werden.

Referenz-Umsetzung: `core/og-core` (Rust). Abweichungen zwischen Text und Code sind Fehler im Text oder im Code – bitte melden.

---

## 0. Ziele

1. **Jedes Byte zählt.** LoRa überträgt im EU868-Band bei 1 % Duty-Cycle nur ca. 36 s pro Stunde. Alles ist binär, fest definiert und klein, kein JSON, kein Freitext-Protokoll.
2. **Was alle Apps schon kennen, wird nicht übertragen.** Sticker, Profil-Logos, Status-Codes, Wörterbücher und Kartenpakete liegen in der App. Übertragen werden nur Nummern.
3. **Ende-zu-Ende-verschlüsselt, ohne Server.** Identität ist ein Schlüsselpaar, nicht eine Telefonnummer.
4. **Ein Format, viele Wege.** Dieselbe Nachricht kann über BLE, WLAN, LoRa, Funk oder Internet laufen. Jeder Knoten wählt den Weg.
5. **Speichern und weiterleiten.** Nachrichten bleiben bis zu 24 h im Netz, bis sie zugestellt sind.
6. **Erweiterbar.** Jede Schicht hat eine Versions- oder Codec-ID. Alte Geräte verstehen das, was sie können, und ignorieren den Rest.

---

## 1. Schichten

```
+-----------------------------------------------------------+
| 5  inhalt     text, position, sticker, foto, sprache ...  |  abschnitt 5
+-----------------------------------------------------------+
| 4  krypto     e2e: x25519 + chacha20-poly1305, signaturen |  abschnitt 4
+-----------------------------------------------------------+
| 3  mesh       routing, ttl, quittungen, store & forward   |  abschnitt 3
+-----------------------------------------------------------+
| 2  link       rahmen je transport, fragmente              |  abschnitt 2
+-----------------------------------------------------------+
| 1  transport  ble · wlan · lora (OGL) · funk-fsk · inet   |  abschnitt 6
+-----------------------------------------------------------+
| 0  sync       kartenpakete, app-kataloge (nur ble/wlan)   |  abschnitt 8
+-----------------------------------------------------------+
```

---

## 2. Identität

| Element | Größe | Beschreibung |
|---|---|---|
| Schlüsselpaar | 32 B öffentlich | Ed25519 (Signatur), daraus X25519 (Schlüsseltausch) abgeleitet |
| Node-ID | 3 B (Netz) / 8 B (Anzeige) | Hash des öffentlichen Schlüssels |
| Handle | — | `name#7f3a`: Name frei wählbar, `#7f3a` = erste 2 B des Schlüssel-Hashs |
| Profil-Logo | **2 B** | 4 bit Stil (12 von 16 belegt) + 12 bit Variante |
| Prüfbild | 0 B | Randomart aus dem Schlüssel, wird lokal berechnet |

**Eindeutigkeit:** Namen sind *nicht* eindeutig und müssen es nicht sein. Eindeutig ist der Schlüssel.
- Zwei „anna“ unterscheiden sich durch `#tag`, Logo und Prüfbild.
- Verifiziert wird per QR-Code von Angesicht zu Angesicht.
- Ändert sich der Schlüssel eines Kontakts, gibt es eine deutliche Warnung.

**Profil wird nur einmal übertragen.** Beim Hinzufügen eines Kontakts schickt jede Seite einmal ein `PROFIL` (siehe 5.14): Name, 2-B-Logo und eine Profil-Version.
- Danach zeigt jede App das Logo dauerhaft lokal an und animiert es selbst.
- Neu übertragen wird nur, wenn sich das Profil ändert. Der Empfänger merkt das an der Profil-Version (1 B), die in Quittungen mitläuft.

Die 12 Logo-Generatoren sind Teil der App und deterministisch. `stil + variante` ergibt auf jedem Gerät exakt dasselbe Bild.

---

## 3. Mesh-Schicht

### 3.1 Mesh-Kopf (10 B, auf jedem Transport gleich)

```
byte  bits  feld
0     4|4   version (1 oder 2, je art) | art
1     2|4|2 prio | hops (bisher, 0-15) | reichweite (0, 7, 11, 15 sprünge)
2-5   32    nachrichten-id (zufall)         -> duplikate erkennen
6-8   24    ziel (node-id, kanal-id oder 0xFFFFFF = alle)
9     8     restlaufzeit in 6-min-schritten (240 = 24 h)
```

**Version je Art:** `DATA`, `FRAG`, `ACK` und `VOTE` haben Version 2, alle anderen Version 1. Ein Rahmen mit
der falschen Version wird verworfen. Alte Apps (nur Version 1) und neue verstehen sich deshalb weiter bei
Notruf, „gehört“/„ich komme“, „in Sicherheit“, Suche, Gefunden, Lagepunkten und Abgleich, aber nicht bei
Nachrichten, Quittungen und Stimmen. Das gilt auch für LoRa-Module: Alte Firmware leitet Nachrichten neuer
Apps nicht weiter. Verbindet sich eine alte Version, zeigt die App „ältere Version, bitte aktualisieren“ und
schickt ihr nur Rahmen der Version 1. Nachrichten im alten Format, die beim Update noch unterwegs waren, gehen
verloren und müssen neu geschickt werden.

**`art`:**

| Wert | Name | Zweck |
|---|---|---|
| 0 | DATA | verschlüsselter Inhalt für eine Person oder einen Kanal |
| 1 | ACK | Quittungen (angekommen / gelesen), sammelbar. Dass eine eigene Nachricht ein anderes Gerät erreicht hat („unterwegs“), sieht der Absender ohne eigenes Paket: der Kern merkt es, wenn er sie an eine Verbindung übergibt. |
| 2 | ANNOUNCE | „ich bin da“: Node-ID, Fähigkeiten, Speicherstand |
| 3 | ROUTE-REQ | Wegsuche |
| 4 | ROUTE-REP | Wegantwort |
| 5 | TRACE | Ping/Traceroute: jeder Hop hängt 6 B an |
| 6 | SOS | **unverschlüsselt, signiert**, Priorität 0, jeder leitet weiter |
| 7 | SYNC-OFFER | alter Abgleich (Bloom-Filter, 64 B), nur noch für ältere Versionen (3.4.2) |
| 8 | SYNC-REQ | Bereichsabgleich: Prüfsummen über ID-Bereiche, ID-Listen, „schick mir diese“ (3.4.2) |
| 9 | FRAG | Fragment einer großen Nachricht |
| 10 | SAFE | „ich bin in sicherheit“: **unverschlüsselt, signiert**, an alle (4.5) |
| 11 | SEEK | Personensuche nach einem Namen, an alle (4.5) |
| 12 | FOUND | Retter: „diese verschüttete Person ist gefunden“, **signiert**, an alle (4.6) |
| 13 | MARK | Lagekarte: Punkt (Wasser, Gefahr, Sammelpunkt …), an alle (4.7) |
| 14 | VOTE | Lagekarte: „stimmt“ / „stimmt nicht mehr“ zu einem Punkt (4.7) |
| 15 | SOS_HELP | Hilfe zum Notruf: „gehört“ (zurück zum Absender) oder „ich komme“ (**signiert**, an alle) (4.8) |

**`prio`:** 0 = SOS, 1 = Nachricht, 2 = Quittung/Status, 3 = Hintergrund (Profil, Sync).

### 3.2 Absender verborgen

Der Absender steht **nicht** im Klartext-Kopf. Er steckt in der Verschlüsselung (siehe 4). Fremde Relais sehen nur Ziel, Größe und Zeit.

Quittungen und Antworten laufen über den **Rückweg**: Jeder Knoten merkt sich für jede `nachrichten-id`, von welchem Nachbarn sie kam, bis die Laufzeit abläuft. Das ist dasselbe Prinzip wie die Rückwege bei AODV.

### 3.3 Weiterleitung

1. **Unbekanntes Ziel: gesteuertes Fluten.**
   - Jeder Knoten leitet eine neue `nachrichten-id` genau einmal weiter.
   - Vorher wartet er eine Zeit, die **mit besserem Empfang länger** wird. Dadurch senden weit entfernte Knoten zuerst.
   - Hört ein Knoten in der Wartezeit dieselbe Nachricht von einem anderen, lässt er sie fallen.
2. **Bekanntes Ziel: gerichtet.** Nach der ersten Zustellung kennt jeder Knoten auf dem Weg den nächsten Hop zum Ziel. Folgenachrichten gehen nur diesen Weg. Fällt der Weg aus, wird wieder geflutet.
3. **Reichweite in Ringen.** Eine Nachricht startet mit 7 Sprüngen. Kommt nach 30 s keine Quittung,
   geht die Wiederholung mit 11, danach mit 15 Sprüngen hinaus (2 Bit im Kopf: 0, 7, 11, 15). Die Pausen
   wachsen: 30 s, 2 min, 8 min (höchstens 8 min), also Wiederholungen nach 30 s, 2,5 min und 10,5 min.
   Das schont die LoRa-Sendezeit und erreicht auch jemanden, der erst später in Reichweite kommt. Fotos,
   Sprache und Skizzen (Vorrang „Hintergrund“, nur Bluetooth/WLAN) wiederholen gleichmäßig alle 30 s. Wer die
   Nachricht schon kennt, streut sie bei größerer Reichweite genau einmal weiter; wer ihre Quittung schon
   gesehen hat, schickt nur die Quittung zurück. Notrufe starten gleich mit 11 Sprüngen.
4. **Gelernte Wege zählen nicht gegen die Grenze.** Ist die Reichweite verbraucht, geht eine Nachricht
   trotzdem weiter, wenn der Knoten einen gelernten Weg zum Ziel kennt (gerichtet, ein Funkspruch je Sprung).
   Nach dem ersten Kontakt erreichen Folgenachrichten so auch Ziele hinter 15 Sprüngen.
5. **Vorrang beim Senden.** Was auf dieselbe Verbindung wartet, geht nach `prio` hinaus: Notruf vor
   Nachricht vor Quittung/Status vor Hintergrund. Ein laufender Funkspruch wird nicht unterbrochen.
   `prio` setzt der Absender, deshalb gilt beim Lesen des Kopfs: Vorrang 0 nur für die Art `SOS` (dort
   immer), alles andere höchstens 1 (Handy und LoRa-Firmware).
6. **Sendebremse je Nachbar.** Fremde Rahmen eines Nachbarn leitet ein Handy mit höchstens 20 je Sekunde
   weiter (Vorrat 200 für Spitzen); Notrufe sind ausgenommen. Gebremstes geht nicht verloren: Was
   speicherbar ist und in den freien Speicher passt, wird aufgehoben und jede Sekunde im erlaubten Takt
   weitergegeben (Wichtigstes zuerst, dann Neuestes). Für Gebremstes muss
   nichts anderes weichen; wird der Speicher voll, weicht es als Erstes. Notrufe desselben Absenders werden höchstens
   alle 20 s weitergeleitet (angezeigt werden alle). Ein Handy, das das Netz flutet, bremst so nur sich selbst.
7. **Transportwahl pro Hop:** schnellster verfügbarer Weg (WLAN > BLE > LoRa-schnell > LoRa-weit > Funk). Bei großen Inhalten gilt: Fotos und Sprache warten lieber auf BLE oder WLAN, wenn der Empfänger in den nächsten Minuten erreichbar ist.

### 3.4 Speichern und weiterleiten

- Jeder Knoten mit Speicher (Handy, Relais) hält nicht zugestellte Nachrichten bis zum Ablauf der Restlaufzeit, **maximal 24 h**.
- **Speicherkontingent:** 2 MB pro Handy, 256 kB pro ESP32-Relais. Wird es voll, fallen zuerst große, alte Inhalte niedriger Priorität heraus.
- **Obergrenzen gegen Fluten:** 500 Stimmen je Punkt (Kontakte und eigene zählen immer), 4000 Punkte, je 2000 „ich komme“ und Gefunden-Meldungen, 10 000 langlebige Inhalte, 100 000 gemerkte IDs. Darüber fällt zuerst das Älteste weg, Eigenes zuletzt. „Ich komme“ verfällt nach 24 h.
- Treffen sich zwei Knoten, gleichen sie per `SYNC-REQ` ab, was jeder kennt, und schicken sich nur das Fehlende (3.4.2).

#### 3.4.1 Über einen Neustart hinweg (umgesetzt: `Node::save_state` / `load_state`)

Beendet das System die App (Akku leer, Speicherdruck, Neustart), bleibt erhalten:

- getragene fremde Nachrichten (mit Ablaufzeit),
- die eigene Warteschlange unbestätigter Nachrichten, auch ein wartendes SOS,
- gesehene IDs (nichts wird doppelt angezeigt oder weitergeleitet), Quittungen, Lesestatus,
- Lagekarte, Stimmen, „gefunden“, „ich bin in Sicherheit“ (inkl. eigene Punkte),
- ab Version 2 des Abbilds: das eigene laufende SOS (mit „gehört von“), gesehene fremde Notrufe und die offenen Vorstellungen an Helfer (4.8). Abbilder der Version 1 lassen sich weiter laden.

Nicht erhalten: Verbindungen und gelernte Wege (gelten nach dem Neustart nicht mehr) und halb empfangene große Nachrichten.

- **Form:** ein Abbild (kein Protokoll-Log). Klartext: Version (1 B), Zeitpunkt, dann die Abschnitte oben.
- **Verschlüsselt:** ChaCha20-Poly1305, Schlüssel = BLAKE2s(`og/1/state` ‖ eigener geheimer Schlüssel), AAD `og/1/state`, Datei = `[Nonce 12 B][Chiffrat + Tag 16 B]`. Der geheime Schlüssel liegt im Schlüsselbund, das Abbild in der App-Ablage (`state.json`, Base64), im Browser im localStorage (`og.state`).
- **Laden:** erst vollständig lesen, dann übernehmen. Eine beschädigte oder fremde Datei ändert nichts (sauberer Start). Abgelaufenes fällt beim Laden weg; die Speichergrenze gilt sofort.
- **Wann gespeichert wird:** höchstens einmal je Minute und nur, wenn sich wirklich etwas geändert hat (Prüfsumme über das Abbild; Begrüßungen und Abgleich allein zählen nicht). Sofort bei eigenen Nachrichten, Gruppen- und Kartenaktionen, SOS und wenn die App in den Hintergrund geht. Bei einem Absturz fehlt also höchstens eine Minute getragener fremder Post. Bietet ein Nachbar danach eine schon angezeigte Nachricht noch einmal an, erkennt die App sie an Absender und ID. Schnell-Löschen entfernt das Abbild mit.
- **Browser:** Speicher für fremde Nachrichten nur 512 kB (localStorage fasst wenige MB).

**Chats, Kontakte, Profil** liegen als eigene Dateien daneben, ebenfalls verschlüsselt (`crypto::seal_file`):

- ChaCha20-Poly1305, Schlüssel = BLAKE2s(`og/1/file` ‖ eigener geheimer Schlüssel), AAD = Name der Datei
  (Dateien lassen sich nicht unbemerkt vertauschen), Inhalt `og1:` + Base64(`[Nonce 12 B][Chiffrat + Tag 16 B]`).
- **Eine Datei je Chat**, `chat.<Kennung>`, die letzten 500 Nachrichten. Kennung = die ersten 8 B von
  BLAKE2s(`og/1/name` ‖ geheimer Schlüssel ‖ `c:<Kontakt>` bzw. `g:<Gruppe>`): Der Dateiname verrät nicht, mit wem.
  Geschrieben wird nur der Chat, der sich geändert hat. Gruppennamen stehen in `chatlist`.
- Der Code des Taschenrechner-Modus liegt wie der geheime Schlüssel im Schlüsselbund.
- **Umstellung:** Daten älterer Versionen (offen, alle Chats in einer Datei) werden beim ersten Start umgestellt;
  die alte Datei verschwindet erst, wenn alles Neue geschrieben ist (Browser: vorher, der Platz reicht sonst nicht).
- **Grenzen:** Das schützt kopierte Dateien, nicht ein entsperrtes Handy. Im Browser liegt der Schlüssel neben den
  Daten, dort hilft es wenig. Einstellungen (Sprache, Schrift, Schutzmodus) sind nicht verschlüsselt.

#### 3.4.2 Abgleich beim Treffen (umgesetzt: Bereichsabgleich)

Idee wie „Negentropy“: Beide Seiten vergleichen Prüfsummen über Bereiche des ID-Raums (IDs sind zufällige
4 B, also gleichmäßig verteilt) und gehen nur dort tiefer, wo sie sich unterscheiden. Danach weiß jede Seite
genau, was der anderen fehlt, ohne Lücken.

- **Was zählt:** alle gesehenen, noch gültigen IDs speicherbarer Arten (auch schon aus dem Speicher
  verdrängte: was man kennt, will man nicht noch einmal). Die Gruppen-ID großer Nachrichten zählt nicht,
  nur ihre Fragmente.
- **Nachricht** (`SYNC-REQ`, Priorität Status, max. 0 Sprünge, nur zum direkten Nachbarn, nie über Funk):
  `[version 1 = 1][flags 1][lo 4][token 4, wenn eröffnend][stücke …]`. Die Stücke beschreiben lückenlos
  aufeinanderfolgende Bereiche ab `lo`, jeder endet bei `hi` (einschließlich):
  - `[0][hi 4]` gleich, nichts zu tun,
  - `[1][hi 4][n 1][(anzahl 2, prüfsumme 4) · n]` geteilt: der Bereich in bis zu 16 gleich breite Teile, je
    Teil Anzahl und Prüfsumme der eigenen IDs,
  - `[2][hi 4][n 1][ids 4 B · n]` alle eigenen IDs im Bereich (bei höchstens 24),
  - `[3][n 1][ids 4 B · n]` „diese fehlen mir, schick sie“ (belegt keinen Bereich).

  Prüfsumme = Summe (mod 2³²) gemischter IDs (splitmix64, obere Hälfte verworfen). Eine Nachricht passt in
  einen Rahmen (≤ 200 B); mehr geht auf mehrere Rahmen, jeder mit eigenem `lo`.
- **Ablauf:** Bei einer neuen Verbindung eröffnet jede Seite mit dem ganzen ID-Raum (wenige IDs: als Liste,
  sonst geteilt) und einem Zufalls-Token. Eröffnen beide, antwortet nur die Seite mit dem größeren Token.
  Antwort je Stück: gleiche Teile abhaken, abweichende wieder teilen oder (bei ≤ 24 eigenen) als Liste
  schicken. Auf eine Liste antwortet man mit dem, was der anderen fehlt (sofort senden), und „schick mir“
  für das, was einem selbst fehlt. Nachrichten nur aus „gleich“ werden nicht gesendet.
- **Reihenfolge beim Senden:** SOS → „ich komme“/„in Sicherheit“/„gefunden“/Suche → Text → Lagekarte und
  Stimmen → Fotos, Sprache und Hintergrund, jeweils das Neueste zuerst. Was auf einer Verbindung schon
  geschickt wurde, geht dort nicht noch einmal.
- **Kosten (Simulation):** Kennen beide dasselbe (1500 Nachrichten), kostet ein Treffen 244 B. Mit 30 neuen
  Nachrichten auf jeder Seite ~9,5 kB, davon ~3,4 kB die Nachrichten selbst. Der alte Bloom-Abgleich
  hätte hier rund 1400 alte Nachrichten (~80 kB) erneut geschickt und dabei etwa 9 % übersehen.
- **Ältere Versionen** schicken beim Verbinden einen Bloom-Filter (`SYNC-OFFER`, 64 B, die 100 neuesten
  IDs) und ignorieren `SYNC-REQ`. Kommt ein solcher Filter, antwortet das Handy auf die alte Art (alles
  nicht im Filter, in obiger Reihenfolge) und schickt einmal je Verbindung den eigenen Filter zurück.

### 3.5 Quittungen (Lesebestätigung)

Eine Quittung trägt einen **Nachweis**, den nur der echte Empfänger bilden kann. Dazu gehört zu jeder
Nachricht an einen Kontakt (und zu jedem ihrer Fragmente) eine Kette aus drei Werten zu je 8 B:

```
schlüssel = blake2s("og/2/ack" ‖ gemeinsam)
read      = blake2s("og/2/read" ‖ schlüssel ‖ kopf ‖ rumpf)[..8]    gelesen
got       = blake2s("og/2/step" ‖ nachrichten-id ‖ read)[..8]       angekommen
lock      = blake2s("og/2/step" ‖ nachrichten-id ‖ got)[..8]        steht offen vorn im Rahmen

ACK:  [anzahl 1 B] + n x ( [ref 2 B = untere 16 bit der nachrichten-id] [nachweis 8 B] )   höchstens 18
```

- **Prüfen kann jeder**, ohne einen Schlüssel zu kennen: Ein Schritt vom Nachweis zum Schloss heißt „angekommen“,
  zwei Schritte „gelesen“. Handys und LoRa-Module löschen eine getragene Nachricht nur nach einer gültigen
  Quittung. Fremde können also weder Häkchen erfinden noch Nachrichten aus dem Netz räumen, und aus
  „angekommen“ lässt sich „gelesen“ nicht machen.
- **Eine Quittung kostet 10 B**; wartende werden in einem Rahmen gesammelt.
- **Gruppen** haben kein Schloss (kein einzelner Empfänger); ihr Zustellstand kommt signiert (4.3).
- **Grenze:** Verändert jemand unterwegs eine Kopie und ist damit schneller als das Original, halten Handys, die
  nur die veränderte Kopie kennen, das Original für doppelt. Die Nachricht kommt dort dann erst mit der
  Wiederholung über einen anderen Weg an; ein falsches Häkchen entsteht dabei nicht.
- **Anzeige:** `~ wartet` · `> im netz` · `>> zugestellt` · `>>> gelesen`.
- Lesebestätigungen lassen sich abschalten (Datenschutz). Dann wird nur `zugestellt` gesendet.

### 3.6 Schutzmodus (umgesetzt)

Wer sich verstecken muss, schaltet unter *ich* um. Der Kern kennt dafür vier Schalter (`Config`):
weiterleiten, quittieren, auf Suchen antworten, Lesebestätigungen.

| Modus | wirbt (BLE) | leitet weiter | quittiert | antwortet auf Suchen | Name im HELLO |
|---|---|---|---|---|---|
| normal | ja | ja | ja | ja | ja |
| leise | nein | ja | ja | nein | ja |
| unsichtbar | nein | nein | nein | nein | nein |

- Wer nicht wirbt, sucht selbst und verbindet sich mit jedem Handy, das er sieht. Zwei leise Handys finden
  sich deshalb nicht gegenseitig, außer mit der Option **„alle 60 s kurz sichtbar“**: Das Handy wirbt dann
  alle 50–70 s für 3 s unter einem zufälligen Namen (`og` + 6 Zufalls-Hex), nicht unter seiner Node-ID.
  Das andere leise Handy sucht ständig, sieht das Fenster und verbindet sich.
- **Unsichtbar** gibt beim Abgleich nur eigene Nachrichten heraus, keine fremden.
- Ehrlich: Jeder Funk ist ortbar. Auch „unsichtbar“ sendet, sobald man schreibt oder sich verbindet.
- **Taschenrechner-Modus:** In der laufenden App wählbar (Code aus 4–8 Ziffern). Die App zeigt dann einen
  gewöhnlichen, funktionierenden Rechner und funkt darunter weiter; die eigentliche App bleibt unsichtbar im
  Hintergrund und ist nach dem Code genau wie vorher. Zurück nur mit Code + `=`. Der Modus bleibt auch nach
  einem Neustart. Die Hintergrund-Benachrichtigung heißt dann nur „Rechner“ (den App-Namen zeigt Android
  trotzdem im Kopf der Benachrichtigung und in den Einstellungen). Mitteilungen über neue Nachrichten und
  Notrufe zeigt die App in diesem Modus nicht.
- **Schnell-Löschen:** langer Druck auf den Knopf (oder, wenn eingeschaltet, 5× kräftig schütteln in 3 s)
  löscht Schlüssel, Kontakte, Chats und Einstellungen. Danach startet die App wie neu installiert.
  Reihenfolge: zuerst Schlüssel und Daten, dann Funk, WLAN und Karten (jeder Schritt höchstens 3 s, ein
  hängender Funk hält nichts auf). Wird die App dabei beendet, macht der nächste Start weiter.
- **Keine Sicherung:** Kontakte, Chats und Schlüssel sind von iCloud-, Google- und Umzugs-Sicherungen
  ausgenommen. Auf dem iPhone ist der Schlüssel ab dem ersten Entsperren nach dem Einschalten lesbar (sonst
  könnte iOS die App nicht im Hintergrund starten) und verlässt das Gerät nicht.

#### 3.6.1 Kontakte löschen und blockieren (umgesetzt: `Node::remove_contact`, `Node::set_blocked`)

| | Löschen | Blockieren |
|---|---|---|
| Kontakt und Chat | weg | bleiben, Hinweis „blockiert“ |
| neue private Nachrichten | kommen nicht an | kommen nicht an |
| Nachrichten in Gruppen | weiter zu sehen | ausgeblendet (gespeichert, nach dem Aufheben wieder da) |
| Notrufe, „in Sicherheit“ | kommen an | kommen an |
| rückgängig | neu hinzufügen, der Chat bleibt weg | jederzeit |

- Der andere erfährt nichts: Seine private Nachricht wird nicht geöffnet und nicht quittiert, bei ihm steht
  „unterwegs“ und nach 24 h „nicht angekommen“. Bei großen Nachrichten bleibt dafür das erste Stück ohne
  Quittung. Das gilt für alle unbekannten Absender. Auch „gelesen“ geht an Blockierte nicht mehr hinaus.
- In Gruppen quittiert das Handy weiter „angekommen“, aber nicht „gelesen“.
- Post von und für Gelöschte und Blockierte trägt das Handy für andere weiter mit.
- Beim Löschen verfällt, was noch an diesen Kontakt wartete. Auf einen eigenen Notruf darf ein gelöschter
  Kontakt wieder antworten wie jeder Fremde (4.8), ein blockierter nicht.

---

## 4. Krypto

| Zweck | Verfahren |
|---|---|
| Schlüsseltausch | X25519, statisch pro Kontaktpaar + Tages-Epoche |
| Verschlüsselung | ChaCha20-Poly1305 (AEAD) |
| Signatur (SOS, Rundmeldungen, Kartenpakete) | Ed25519 |
| Hash | BLAKE2s |

### 4.1 Nachrichtenschlüssel

```
gemeinsam  = X25519(mein_privat, dein_öffentlich)
tag_key    = BLAKE2s(gemeinsam || "og/1" || epoche_tag)          // wechselt täglich
nonce      = nachrichten-id (4 B) || epoche_tag (2 B) || richtung (1 B) || 0-padding
```

Der Empfänger probiert heute, gestern (Laufzeit bis 24 h) und morgen (die Uhr des Absenders geht vor).

**Keine Vorwärtssicherheit:** Der Tagesschlüssel wird aus den dauerhaften Schlüsseln berechnet. Wer den geheimen
Schlüssel eines der beiden Geräte bekommt (Handy entsperrt in fremder Hand), kann damit auch früher
aufgezeichnete Nachrichten dieses Paars entschlüsseln. Der tägliche Wechsel sorgt nur dafür, dass Nonces sich
nicht wiederholen und nicht alles mit einem einzigen Schlüssel verschlüsselt wird.

Ein voller Double Ratchet wie bei Signal ist über LoRa schwierig, weil Nachrichten verloren gehen und in falscher Reihenfolge ankommen können. Als optionale Stufe 2 bleibt er auf der Liste für BLE/WLAN-Verbindungen.

### 4.2 Overhead pro Nachricht: 34 B

```
mesh-kopf 10 B + schloss 8 B + poly1305-tag 16 B = 34 B
```

**Schloss:** 8 B, siehe 3.5. Es ersetzt den früheren Absender-Hinweis (2 B): Der Empfänger rechnet es für seine
Kontakte nach und weiß so, von wem die Nachricht ist, bevor er entschlüsselt. Für Fremde sieht es bei jeder
Nachricht zufällig aus.

### 4.3 Gruppen (umgesetzt in `og-core/src/group.rs`)

Kleine Gruppen bis 16 Mitglieder mit einem gemeinsamen Schlüssel, ohne Server.

**Transport.** Der Kopf hat keine freie Art mehr; Gruppen-Rahmen sind normale `Data`- bzw.
`Frag`-Rahmen. Ziel ist eine täglich wechselnde Kanal-Adresse (3 B):

    kanal(id, tag) = blake2s("og/g1/ch" | gruppen_id(16) | tag_be(2))[..3]   (nie 000000/ffffff)

`tag` = Tage seit 1970 (UTC). Jedes Mitglied rechnet die Adresse selbst aus; es braucht dafür nur
Gruppen-ID und Datum, kein Netz. Es hört auf gestern, heute und morgen (Uhren laufen auseinander)
und nimmt Einträge mit Tag −2 … +1 an. Fremde Handys und LoRa-Module behandeln den Rahmen wie Post
an ein unbekanntes Ziel: fluten, speichern, weitergeben (3.3, 3.4). Über das Internet geht der
Rahmen an die Marke der Kanal-Adresse (6.5); Mitglieder abonnieren ihre Kanäle mit.

**Eintrag** (im Rahmen, ggf. fragmentiert):

    eintrag = epoche(1) | nonce(12, zufällig) | ChaCha20-Poly1305(klar, aad = gruppen_id)
    klar    = absender(32) | nummer u32 | zeit_s u32 | art(1) | daten | ed25519-signatur(64)
    signiert: "og/g1/sig" | gruppen_id | absender | nummer | zeit | art | daten

Aufschlag etwa 134 B je Eintrag plus 10 B Kopf. Jeder Eintrag ist signiert: Ein Mitglied kann
Einträge anderer weitergeben (Nachholen), aber keine fälschen.

**Arten:** 0 Text/Inhalt (wie 5., `daten` = Inhalt), 1 Beitritt (Name, Logo), 2 Austritt,
3 Stand, 4 Admin (Ziel 32), 5 Entfernen (Ziel 32 | neue Epoche | n | n × (Kennung 4 | versiegelt 48)),
6 neuer Stand eines geteilten Standorts (5.18; Nummer 0, wird weder aufgehoben noch nachgereicht).

**Laufende Nummer.** Jeder Absender zählt seine Einträge 1, 2, 3 … (Stand hat Nummer 0).
Lücken sind damit sichtbar.

**Stand und Nachholen.** Der Stand ist ein Vektor `n × (Kennung 4, habe u32, gelesen u32)`: je
Absender die höchste lückenlose Nummer und bis wohin gelesen. Er dient zugleich als Quittung
(„angekommen bei 3 von 5“, „gelesen von 2 von 5“). Gesendet wird er 3 s nach einer Änderung
(höchstens alle 10 s), alle 30 min und nach einem Anstoß (neuer Nachbar, Internet da; höchstens
einmal pro Minute). Wer einen Stand mit Lücken empfängt, schickt die fehlenden Einträge aus seinem
Verlauf (höchstens 30 je Stand, nach 1–6 s Zufallspause; sieht er vorher die Kopie eines anderen,
lässt er es). Hat der andere mehr oder kennt Absender, die ich nicht kenne, sende ich meinen Stand.
Der Verlauf reicht 7 Tage zurück (höchstens 4 MB je Gruppe).

**Mitglieder.** Jedes Mitglied darf einladen. Die Einladung ist ein Inhalt im 1:1-Chat
(`INVITE` 0x10: Version, ID, Name, Gründer, Epoche, Schlüssel, Mitglieder, Stand des Einladenden als
Ausgangspunkt) mit dem Knopf „beitreten“. Der Gründer ist Admin; Admins ernennen Admins und
entfernen. Geht der letzte Admin, wird das erste Mitglied Admin. Absender, die nicht in der Liste
stehen, werden ohne Namen aufgenommen (Beitritt noch nicht angekommen).

**Entfernen und Schlüsselwechsel.** Der Admin erzeugt einen neuen Schlüssel (Epoche + 1) und
versiegelt ihn für jedes verbleibende Mitglied einzeln:
`blake2s("og/g1/rekey" | X25519(admin, mitglied) | id | epoche)` als Schlüssel, Nonce 0. Alte
Schlüssel bleiben 7 Tage zum Lesen nachgeholter Einträge. Zwei Wechsel in derselben Epoche: Der
kleinere Schlüssel gewinnt. Einträge eines Entfernten mit einer Nummer über seinem letzten Stand
werden verworfen.

**Schutzmodus.** In „unsichtbar“ sendet die Gruppe keinen Stand und gibt nichts nach.

### 4.4 Öffentliche, signierte Meldungen

`SOS` und Rundmeldungen (z. B. „Wasserausgabe Rathaus 14 Uhr“) sind **nicht verschlüsselt**, aber mit Ed25519 signiert (64 B). Bekannte Stellen wie Feuerwehr oder Gemeinde können ihren Schlüssel vorab per QR verteilen, damit ihre Meldungen als echt erkannt werden.

### 4.5 „Ich bin in Sicherheit“ und Personensuche (umgesetzt)

Nach einer Katastrophe suchen Angehörige nach Menschen, deren Schlüssel sie nicht kennen. Deshalb geht
die Sicherheitsmeldung **offen an alle** (signiert, nicht verschlüsselt) und wird über den **Namen**
gefunden, den man selbst angibt. Wer nichts davon preisgeben will, schickt einfach keine.

**SAFE** (Art 10, Priorität Nachricht, speichern und weiterleiten wie üblich):

```
32 B  absender (öffentlicher schlüssel)
1 B   zustand: 0 in sicherheit, 1 leicht verletzt, 2 in einer unterkunft,
               3 verlasse das gebiet, 4 brauche hilfe (nicht dringend)
1 B   personen (0 = allein / keine angabe)
1 B   flags: bit0 = position folgt
(11 B position, auf ~1 km gerundet; nur wenn der nutzer es einschaltet)
4 B   zeit (unix-sekunden)
1+n B name (≤ 24 B utf-8)
64 B  ed25519-signatur über alle felder davor
```

Ohne Position mit Namen „anna“: 108 B (+ 10 B Mesh-Kopf). Die Signatur hängt **nicht** an der
Nachrichten-ID: jedes Handy kann eine fremde Meldung später unter neuer ID erneut aussenden, und der
Empfänger kann trotzdem prüfen, dass sie echt ist. Gefälschte Meldungen werden verworfen.

Jedes Handy merkt sich je Absender die **neueste** Meldung, 7 Tage lang.

**SEEK** (Art 11, Priorität Status, Laufzeit 1 h): `1+n B suchbegriff (2–24 zeichen) + 4 B zeit`.
Treffer = der Suchbegriff steckt im Namen (ohne Groß/Klein). Handys mit passenden Meldungen senden
sie erneut aus, aber gebremst, damit nicht hundert Handys gleichzeitig antworten:

- Wartezeit `500 ms + hops × 1500 ms + zufall(0–800 ms)`: wer näher am Suchenden ist, antwortet zuerst.
- Hört ein Handy während der Wartezeit dieselbe Meldung (Absender + Zeit), lässt es seine Antwort fallen.
- Höchstens 3 Meldungen je Suche, dieselbe Meldung höchstens alle 10 min.

In der Simulation (Gitter 5×5, alle kennen die Meldung) kommen so 1–2 Antworten statt 24.

Wer selbst gesucht wird und noch nichts gemeldet hat, sieht in der App einen gelben Balken
„jemand sucht nach dir“ und kann mit einem Tippen antworten.

### 4.6 Gefunden (umgesetzt)

Der **Suchmodus für Retter** (Notfall → *orten*) zeigt verschüttete Handys in der Nähe nach Signalstärke:
geglättet (gleitender Mittelwert), mit Verlauf, „wärmer / kälter“ und auf Wunsch einem Ton, der schneller
wird, je näher man kommt. Bluetooth sucht schnell, solange die Seite offen ist (Android: Funde alle 250 ms
statt 2 s). Name und Schlüssel kommen aus dem HELLO, sobald der Retter verbunden ist; sonst aus dem Notruf
mit passendem Werbe-Namen.

**FOUND** (Art 12, Priorität Nachricht, an alle, signiert, 132 B):

```
32 B  gefunden (öffentlicher schlüssel der verschütteten person)
32 B  retter (öffentlicher schlüssel)
4 B   zeit (unix-sekunden)
64 B  ed25519-signatur des retters über "og/1/found" + alle felder davor
```

Andere Retter sehen „gefunden von …“ und suchen dort nicht weiter. Die Meldung bleibt 3 Tage im Netz.

### 4.7 Lagekarte (umgesetzt)

Punkte auf der Karte, die alle sehen: Wasser, Essen, Unterkunft, Arzt, Strom, Netz, Sammelpunkt, Gefahr,
gesperrt, Feuer, Überflutung, Einsturz.

**MARK** (Art 13, Priorität Status, 16 B): `[art 1 B][position 11 B][zeit 4 B]`.
Die Punkt-ID sind die ersten 4 B von `blake2s("og/1/mark" + punkt)`; derselbe Punkt hat überall dieselbe ID.
Punkte verfallen je Art: Feuer nach 6 h; Essen, Strom, Netz nach 12 h; Unterkunft, Sammelpunkt, Einsturz
nach 3 Tagen; alles andere nach 24 h.

**VOTE** (Art 14, Priorität Status, 105 B): `[punkt-id 4 B][stimmt 1 B][wähler 32 B][zeit 4 B][signatur 64 B]`.
`wähler` ist der öffentliche Schlüssel, unterschrieben wird `"og/2/vote"` und alles davor. Jeder Schlüssel zählt je
Punkt einmal (neueste Stimme gilt), niemand kann im Namen eines anderen abstimmen. Wer einen Punkt setzt, zählt
als erste Bestätigung. Dafür ist jetzt sichtbar, wer abgestimmt hat. Neue Schlüssel kann sich jeder beliebig
viele machen; verlässlich ist deshalb die Zahl der eigenen Kontakte, die die Karte getrennt nennt.
Die Karte zeigt „von 7 bestätigt · 2 Kontakte · zuletzt vor 40 min“; Punkte verblassen mit dem Alter der letzten
Bestätigung und noch stärker, wenn mehr „stimmt nicht mehr“ als „stimmt“ sagen. Gefahren (Feuer,
Überflutung, Einsturz, Gefahr) haben eine gepunktete Fläche.

Punkte, Stimmen und Gefunden-Meldungen leben länger als der 24-h-Speicher: Läuft die gespeicherte Kopie ab,
legt jedes Handy sie unter neuer ID wieder in den Speicher (ohne zu senden). Neue Nachbarn bekommen sie beim
Abgleich. Was ein Handy schon kennt, leitet es nicht erneut weiter.

### 4.8 Hilfe zum Notruf (umgesetzt)

Wer ein SOS sendet, erfährt, ob es ankam und wer kommt; wer es empfängt, kann antworten, ohne Kontakt zu sein.

**SOS mit Akku.** Das SOS (Art 6) trägt hinter der Zeit optional 1 B Akku in %, mitsigniert.
Länge 112 B ohne, 113 B mit Akku; ältere Geräte lesen beides.

**Alte Meldungen gelten nicht.** Signierte Meldungen tragen ihre Zeit. Damit niemand eine aufgezeichnete
alte Meldung wieder abspielt, verwirft ein Handy sie (kein Alarm, nicht speichern, nicht weitergeben), wenn
sie älter ist als: SOS 72 h, SAFE 7 Tage, FOUND 3 Tage, „ich komme“ 24 h. Von einem Absender zählt nur das
neueste SOS. MARK, VOTE und FOUND gelten auch nicht, wenn ihre Zeit mehr als 24 h in der Zukunft liegt. SOS,
SAFE und „ich komme“ mit vorgehender Uhr gelten dagegen immer: lieber ein Alarm zu viel. LoRa-Module haben
keine Uhr und leiten weiter wie bisher.

**Laufendes SOS.** Die App wiederholt ein aktives SOS alle 5 min mit neuer Position und Akku (neue ID,
gleicher Absender). Empfänger zeigen eine Kachel je Absender: „3× gerufen“, letzte Position, Akku.

**SOS_HELP** (Art 15), erstes Byte = Unterart:

- **0 „gehört“** (8 B): `[0][sos-id 4 B][knoten-id 3 B]`. Jedes Handy, das ein fremdes SOS anzeigt,
  schickt das einmal je SOS. Ziel ist der Rückweg (`dst` 000000, max. 15 Sprünge): jeder Knoten gibt es an
  den Nachbarn weiter, von dem er das SOS bekam, je SOS höchstens 20 Stück. Der Absender zählt verschiedene
  Knoten-IDs: „von 3 geräten angezeigt“. Abschaltbar (`Config::sos_heard`).
- **1 „ich komme“** (an alle, signiert, Priorität Nachricht):
  `[1][sos-absender 32 B][helfer 32 B][eta 1 B][flags 1 B][position 11 B, wenn flags&1][zeit 4 B][name ≤ 24 B][signatur 64 B]`,
  Signatur über `og/1/coming` + alles davor. `eta` in Minuten, 0 = ohne Angabe. Alle sehen es, auch andere
  Helfer („1 unterwegs · cara · ca. 10 min“). Die neueste Meldung je Helfer gilt; sie wird wie Lagekarte und
  Gefunden 24 h lang erneuert und beim Abgleich weitergegeben.

**Antworten ohne Kontakt.** Der Schlüssel des Absenders steht im SOS. Der Helfer schreibt ihm normal
verschlüsselt (Art DATA), stellt aber seinen eigenen öffentlichen Schlüssel (32 B) vor den versiegelten Teil,
bis eine Antwort von dort kommt. Der Empfänger probiert erst seine Kontakte, dann den vorangestellten
Schlüssel; einen unbekannten nimmt er nur an, solange das eigene SOS läuft oder seit höchstens 72 h beendet
ist. So entsteht auf beiden Seiten ein vorläufiger Kontakt „aus notruf · nicht geprüft“, der 72 h nach dem
Ende des SOS verschwindet, wenn man ihn nicht behält. Kosten: +32 B nur für die ersten Nachrichten.

**SOS beenden** sendet ein normales „ich bin in Sicherheit“ (4.5). Ist es neuer als das SOS, zeigen alle die
Kachel als „beendet um 13:05“ (grün) und die App wiederholt nicht mehr. Notrufe bleiben bis 72 h nach dem
letzten Lebenszeichen bzw. dem Ende sichtbar (höchstens 500).

### 4.9 Kontakt-Link (umgesetzt: `og-core/src/card.rs`, `Node::my_invite`, `Node::link_contact`)

Zwei Leute werden Kontakte, ohne sich je nahe zu sein: Einer schickt seinen Link über eine andere App oder
zeigt den QR-Code, der andere öffnet ihn und schreibt.

**Karte.** `[1][schlüssel 32][einladung 16][logo 2][name kurz][prüfsumme 4]`, base64url ohne Füllzeichen, rund
80–110 Zeichen. Prüfsumme = erste 4 B von BLAKE2s(`og/3/card` ‖ alles davor); eine abgeschnittene Karte fällt
damit auf. Die App findet die Karte in beliebigem Text, auch mitten in einer weitergeleiteten Nachricht.

**Link.** `https://…/k/#<karte>`. Der Teil hinter `#` bleibt im Browser und kommt bei keinem Server an. Die
Seite reicht ihn an die App weiter (`offgrid://k/<karte>`) oder öffnet die Browser-Version (`../#k=<karte>`).
Der QR-Code enthält denselben Link.

**Einladung.** 16 B = BLAKE2s(`og/3/invite` ‖ eigener geheimer Schlüssel ‖ zähler u32). Gespeichert wird nur der
Zähler. „Neuen Link machen“ zählt hoch: Alte Links gelten dann nicht mehr, bestehende Kontakte bleiben.

**Vorstellung.** Wer den Link hat, schreibt normal verschlüsselt (Art DATA) und stellt wie in 4.8 seinen
eigenen Schlüssel (32 B) voran, bis eine Antwort oder Quittung kommt. Hier ist er verdeckt:
`schlüssel XOR BLAKE2s("og/3/invite-key" ‖ einladung ‖ nachrichten-id)`. Nur der Aussteller des Links sieht
also, wer ihm schreibt. Als Erstes geht ein PROFIL (Name, Logo) hinaus; es erscheint nicht als Nachricht.
Der Empfänger probiert erst seine Kontakte, dann die verdeckte Fassung, dann (nur bei laufendem SOS) die offene.
Passt sie, entsteht ein Kontakt „hat deinen kontakt-link benutzt · nicht geprüft“ mit den Knöpfen behalten und
blockieren. Blockierte kommen auch mit einem Link nicht durch.

**Internet.** Bis zur ersten Antwort geht die Post an die Marke BLAKE2s(`og/3/net-invite` ‖ einladung ‖ tag)[..8].
Der Aussteller hört darauf (heute und gestern), sobald er einmal einen Link gezeigt hat. Danach gelten die
normalen Marken je Kontaktpaar (6.5). Die Vorstellung wird über Tage wiederholt, bis der andere online war.

**Grenzen.** Wer den Link unterwegs austauschen kann, kann sich als der andere ausgeben. Sicher ist ein Kontakt
erst nach dem Vergleich der Codes (2.). Wer den Link hat, kann schreiben: Er gehört nicht auf öffentliche Seiten.

---

## 5. Inhalte (im verschlüsselten Teil)

Erstes Byte: **Inhaltstyp**. Danach folgt das feste Format des Typs. Die Größen in der Tabelle sind ohne dieses Typ-Byte; auf dem Funk kommt also 34 B + 1 B Typ + Nutzlast zusammen (ein Status „OK“ = 36 B).

| Typ | Name | Größe | Format |
|---|---|---|---|
| 0x01 | TEXT | 1 + n | `codec 1 B` + gepackter Text (siehe 7) |
| 0x02 | STATUS | **1**–~20 | 1–8 Notfallbausteine aus festem Katalog, je 1 B (+ Zahl als Varint), siehe 5.2 |
| 0x03 | STICKER | **1** | Sticker-Nr. aus dem App-Katalog; Animation liegt lokal |
| 0x04 | POSITION | **11** | siehe 5.4 |
| 0x05 | POS-DELTA | **6** | für „finde mich“, relativ zur letzten Position |
| 0x06 | TREFFPUNKT | ~16 | Position 8 B + Zeit 3 B + Text-Codec ~5 B |
| 0x07 | KONTAKT | 44 | Schlüssel 32 + Logo 2 + Name ~8 + Flags 2 |
| 0x08 | UMFRAGE | ~20 | ID 2 + Anzahl 1 + Frage und Antworten im Text-Codec |
| 0x09 | STIMME | **3** | Umfrage-ID 2 + Wahl 1 |
| 0x0A | SENSOR | 14 | siehe 5.10 |
| 0x0B | FOTO | ~0,4–3 kB | siehe 5.11 |
| 0x0C | SPRACHE | 150 B/s | `modus 1 B` + Codec2-Rahmen, siehe 5.12 |
| 0x0D | SKIZZE | ~100–300 | Striche als Delta-Punktfolgen |
| 0x0E | PROFIL | ~12 | Name + Logo 2 B + Profil-Version 1 B; **nur bei Kontaktaufnahme oder Änderung** |
| 0x0F | REAKTION | 3 | Ref 2 B + Sticker/Status 1 B |
| 0x10 | EINLADUNG | ~110 + 34/Mitglied | Einladung in eine Gruppe, siehe 4.3 |
| 0x11 | HÜLLE | 2–43 + Inhalt | Antwort auf eine Nachricht, löscht sich nach, siehe 5.17 |
| 0x12 | STANDORT LÄUFT | 3–17 | Standort für eine Weile teilen, siehe 5.18 |
| 0x13–0x7F | — | — | reserviert (Standard) |
| 0x80–0xFF | — | — | experimentell / Erweiterungen |

### 5.2 Notfallbausteine (STATUS, umgesetzt)

Feste Sätze aus einem Katalog in der App, z. B. „wir sind 4 personen“, „brauchen wasser“, „straße gesperrt“.
Über den Funk geht nur die Nummer; der Empfänger liest den Satz **in seiner eigenen Sprache**.
So versteht eine Helferin aus Portugal die Nachricht eines türkischen Absenders ohne Übersetzung.

```
je baustein:  b7=1 → zahl folgt   b0-6 = code (0..127)
              [varint zahl]       nur wenn b7=1, z. b. personen, minuten, akku-%
1 bis 8 bausteine bis zum ende des inhalts
```

Beispiel „wir sind 4 personen, brauchen wasser, straße gesperrt“: `02 82 04 14 3F` = 1 B Typ + 4 B → **33 B auf dem Funk**.

| Codes | Gruppe | Beispiele |
|---|---|---|
| 1–19 | Lage | mir geht es gut, wir sind # personen, # verletzte, # kinder, eingeschlossen, akku # % |
| 20–39 | Bedarf | wasser, essen, medikamente, arzt, unterkunft, decken, strom, transport, babynahrung |
| 40–59 | Gesundheit | starke blutung, knochenbruch, atemnot, bewusstlos, schwangere, dauermedikament, verbrennungen |
| 60–79 | Gefahr | feuer, wasser steigt, einsturzgefahr, straße gesperrt, gasgeruch, kämpfe, nicht herkommen, wasser nicht trinkbar |
| 80–99 | Antwort | ja, nein, verstanden, hilfe kommt, in # minuten da, wo bist du?, bleib wo du bist |

Nummern werden nie geändert, nur neue angehängt (`app/lib/backend/phrases.dart`). Eine ältere App zeigt
unbekannte Nummern als „[baustein 99]“. Bausteine haben Nachrichten-Vorrang, nicht den niedrigeren Status-Vorrang.

### 5.4 Position (11 B)

```
lat  int32  1e-7 grad   (~1 cm)
lon  int32  1e-7 grad
acc  uint8  genauigkeit, log-skala: 1 m ... 10 km
age  uint16 sekunden seit messung (max ~18 h)
```

**Datenschutz-Option „grob“:** auf 1 km gerundet, gleiches Format.

### 5.5 Pos-Delta (6 B)

`dlat int16`, `dlon int16` in 1e-5 Grad (ca. 1 m, ±300 m), `acc 1 B`, `age 1 B`. Gedacht für „finde mich“ mit einem Paket alle 30 s.

### 5.10 Sensor (14 B)

```
akku     uint8   %
temp     int16   0.1 °C
druck    uint16  0.1 hPa - 8000
hoehe    int16   m
sats     uint8
feuchte  uint8   relative luftfeuchte %
trend    4 B     luftdruck der letzten 6 h, 8 x 4 bit relativ
flags    1 B     welche felder gültig
```

### 5.11 Foto als ASCII (umgesetzt in `og-core/src/media.rs`)

```
kopf   4 B   breite 1 B, höhe 1 B, flags 1 B, codec 1 B
             flags: bit0 16 stufen, bit1 farbe, bit2 punktbild, bit3 4 stufen (sonst 8)
daten  n B   ein arithmetisch codierter strom: erst alle helligkeiten, dann alle farbtöne
```

- **Die Zeichen selbst werden nicht übertragen.** Der Empfänger kennt die Zeichen-Rampe
  (16 Stufen: `` .'`-:;=+*ox%#&@``, 8 Stufen: ` .:-=+#@`).
- **Codec 1:** Jeder Wert wird über einen Bit-Baum codiert; Kontext sind der linke und der
  obere Nachbar. Adaptive 12-bit-Wahrscheinlichkeiten, derselbe binäre arithmetische Coder
  wie beim Text-Codec (Kapitel 7).
- **Farbe:** 3 bit je 2x2-Zeichen-Block: 0 neutral, 1 rot, 2 orange, 3 gelb, 4 grün,
  5 türkis, 6 blau, 7 magenta. Kostet typisch 5–10 % zusätzlich.
- **Umrechnung im Sender:** Flächenmittel je Zelle, Kontrast auf 2 %/98 % gestreckt,
  Zeilenzahl = Breite × Bildhöhe/Bildbreite × 0,5 (Zeichen sind halb so breit wie hoch),
  höchstens 96 Zeilen, Breite 8–128 Zeichen.
- **Bildgrößen (Breite in Zeichen)**, 16 Stufen mit Farbe, je nach Motiv:
  - 48: ~0,2–0,6 kB
  - 64: ~0,3–1 kB
  - 80: ~0,5–1,5 kB
  - 96: ~0,7–2,2 kB
- Ab etwa 1 kB lieber über BLE oder WLAN, sonst als Fragmente über LoRa.
- **Kontrast und Helligkeit** stellt der Absender ein (wirkt nach dem automatischen Strecken);
  am Format ändert das nichts.

#### 5.11.1 Punktbild (Dithering, umgesetzt)

Statt Buchstaben zeichnet der Empfänger **Punkte**, 2×4 je Zeichen wie die Karte.

- **Übertragen:** 2×2 Pixel je Zeichen mit **4 Stufen** (bit2 + bit3). Breite und Höhe zählen dann Pixel
  (ein Bild mit 64 Zeichen Breite hat 128 Pixel). Gleicher Codec, Farbton je 2×2 Pixel, also je Zeichen.
- **Beim Empfänger:** Stufen weich auf das Punktraster hochrechnen, dann mit fester 4×4-Bayer-Matrix rastern.
  Jeder Punkt hat die Farbe seines Zeichens. Auch alte ASCII-Bilder lassen sich so als Punkte zeigen, und
  Punktbilder als Buchstaben (2×2 Pixel gemittelt).
- **Warum 4 Stufen und nicht 1 Bit:** echtes 1-Bit-Dithering (Floyd-Steinberg) auf Punktauflösung ist
  verrauscht und kostete im Test das **Dreifache**. 4 Stufen auf doppelter Auflösung lassen sich gut packen.
- **Gemessen** (5 Fotos, je 64 und 96 Zeichen breit): Punktbild ohne Farbe 20–50 % kleiner als ASCII mit
  16 Stufen, mit Farbe 5–40 % kleiner (die Farbe ist viermal so fein). Und deutlich besser lesbar.

### 5.12 Sprache (Codec2)

```
modus  1 B   1 = codec2 1200 bit/s (6 B je 40 ms)
             2 = codec2 1600 bit/s (8 B je 40 ms)
             3 = codec2 3200 bit/s (8 B je 20 ms)
rahmen n B   codec2-rahmen hintereinander, 8 kHz mono
```

- Standard ist Modus 1: **150 B pro Sekunde**, höchstens 30 s (4,5 kB).
- Die App nimmt mit 16 kHz auf; der Sender mittelt auf 8 kHz herunter und normalisiert auf ca. −3 dBFS.
- Umgesetzt mit der reinen Rust-Bibliothek `codec2` (LGPL-2.1) in `app/rust`, nicht im Kern.
- Codec2 700C (88 B/s) ist dort noch nicht verfügbar; sobald es kommt, wird es Modus 4.

### 5.17 Hülle: antworten und selbst löschen (umgesetzt: `Content::With`)

    0x11 | flags(1) | [id 4, wenn flags&1] | [absender 32, wenn flags&2] | [minuten varint, wenn flags&4] | inhalt

- **Antwort:** `id` ist die Nachricht, auf die sich die Antwort bezieht: im 1:1-Chat die Nachrichten-ID, in der
  Gruppe die laufende Nummer, dort mit Absender. Der zitierte Text geht nicht mit. Jeder zeigt ihn aus dem
  eigenen Verlauf; ist er dort weg, steht „nachricht nicht mehr da“.
- **Löscht sich nach:** Der Absender löscht so viele Minuten nach dem Senden, der Empfänger nach dem Lesen.
  Eine eigene Nachricht, die noch unterwegs ist, bleibt, bis klar ist, ob sie ankam (höchstens 24 h).
  Höchstens 366 Tage.
- **Ohne Inhalt** stellt die Hülle die Frist für den Chat um (0 = nie). Beide Seiten zeigen das als Zeile im Chat.
- Eine Hülle in einer Hülle ist ungültig.
- **Unbekannte Inhalte** zeigt die App als „[inhalt]“ statt sie zu verschlucken. Versionen vor der Hülle können sie nicht
  lesen und quittieren sie nicht: Antworten und selbstlöschende Nachrichten brauchen auf beiden Seiten die neue
  Version. Ohne beides geht eine Nachricht hinaus wie bisher.
- **Grenze:** In Gruppen halten die Mitglieder Einträge bis zu 7 Tage verschlüsselt zum Nachholen bereit (4.3),
  auch solche, die sich im Chat schon gelöscht haben. Abfotografieren verhindert niemand.

**Löschen** einer einzelnen Nachricht wirkt nur auf dem eigenen Handy. Eine eigene, die noch nicht angekommen
ist, wird nicht weiter gesendet (`Node::cancel`); Kopien bei anderen Handys laufen ab.

### 5.18 Standort für eine Weile teilen (umgesetzt: `Content::Live`, `app/lib/backend/live_share.dart`)

    0x12 | id u16 | 0 | ende u24 | vorher u16 | lat i32 | lon i32 | genauigkeit u8     neuester Stand (18 B)
    0x12 | id u16 | 1                                                                 beendet
    0x12 | id u16 | 2                                                                 verstanden (nur 1:1)

`ende` zählt Minuten wie beim Treffpunkt, `vorher` sagt, wie viele Sekunden vor dem Ende gemessen wurde. So kennt
jeder das Alter der Position, auch wenn sie lange unterwegs war. Dauer: 15 min, 1, 4 oder 8 h.

- **Nur der neueste Stand:** Im Chat steht eine Karte, neue Stände ersetzen den alten, ältere werden verworfen. Nach dem
  Ende löschen beide Seiten auch die letzte Position. Einen Weg speichert niemand.
- **Takt:** höchstens ein Stand je Minute und erst ab 20 m Bewegung (bei ungenauem GPS mehr). Wer steht, misst alle
  10 min neu und sendet das; ohne Empfang geht nichts hinaus, und das Alter steigt sichtbar.
- **LoRa:** Stände gehen mit Vorrang 3 (Hintergrund) hinaus, die nehmen LoRa-Module nicht mit. Nur einer alle 5 min hat
  Vorrang 2 und geht auch über LoRa. Das gilt für jedes Modul unterwegs, nicht nur für das eigene.
- **Kurzlebig:** Andere tragen einen Stand höchstens 1 h weiter; im 1:1-Chat zieht der Absender den vorigen zurück.
- **Ältere Versionen** zeigen 0x12 als „[inhalt]“. Damit sie nicht jede Minute eine leere Nachricht bekommen, folgt
  im 1:1-Chat nach dem Anfang erst dann ein weiterer Stand, wenn „verstanden“ kam. Bleibt die Antwort 2 min nach der
  Quittung aus, sagt die App das. In Gruppen haben nur Anfang und Ende eine Nummer, die Stände
  dazwischen (Eintrag 6) übergehen ältere Versionen.
- **Ende:** von selbst zur genannten Zeit (auch wenn die Ende-Nachricht nie ankommt), mit „beenden“, beim Wechsel auf
  „unsichtbar“, beim Blockieren und beim Löschen von Karte, Chat oder Kontakt. Ein neues Teilen im selben Chat löst das alte ab.
- **Hintergrund:** iPhone mit Hintergrundart `location` (die Anzeige oben am Bildschirm sagt es), Android mit einem
  Vordergrunddienst der Art `location`. Wird die App weggewischt, kommen keine neuen Stände; beim nächsten Öffnen geht es
  weiter, solange die Zeit nicht um ist. Aus einer Sicherung auf einem anderen Handy läuft es nie weiter.
- **Grenze:** Der erste Stand in einer Gruppe ist ein gewöhnlicher Eintrag und liegt bis zu 7 Tage verschlüsselt bei den
  Mitgliedern (4.3). Wer den Standort sieht, kann ihn abfotografieren.

### 5.x Fragmente (umgesetzt in `og-core/src/mesh.rs`)

Passt ein Inhalt nicht in einen Rahmen (`MAX_FRAME` = 200 B), wird er **einmal** wie eine
normale Nachricht verschlüsselt (Kopf mit der Nachrichten-ID als Gruppen-ID). Den fertigen
verschlüsselten Rumpf teilt der Sender in Stücke:

```
FRAG-rahmen:  kopf 10 B (art FRAG, eigene id) | schloss 8 B | gruppe 4 B | index 1 B | anzahl 1 B | daten ≤ 176 B
```

Das Schloss (3.5) hat jedes Fragment für sich. Bei Gruppen fehlt es, dort sind es bis zu 184 B Daten.

- Jedes Fragment hat eine **eigene Nachrichten-ID** und wird wie jede Nachricht gespeichert,
  weitergeleitet, quittiert und wiederholt. Weiterleiter sehen nur einzelne Stücke.
- Es werden also nur **fehlende** Fragmente wiederholt (bis zu 8 Versuche statt 4).
- Der Empfänger setzt die Gruppe zusammen (höchstens 64 offene Gruppen, je 64 kB) und
  entschlüsselt erst dann.
- *Zugestellt* gilt, wenn alle Fragmente quittiert sind. Die Lesebestätigung verweist auf das letzte Fragment.
- Fotos, Sprache und Skizzen laufen mit niedriger Priorität (Hintergrund).

---

## 6. Transporte

### 6.1 BLE

- **GATT-Dienst `OG` mit zwei Charakteristiken:** RX und TX für Mesh-Rahmen bis 244 B; L2CAP-CoC für Fotos und Sprache.
- **Gleiche Verbindung für den LoRa-Begleiter** (Heltec V3, XIAO). Das Handy spricht über BLE ein kleines **Begleiter-Protokoll**:
  ```
  [len 1 B][cmd 1 B][daten]
  cmd: 0x01 SEND  0x02 RECV  0x03 CONFIG(region, preset, leistung)  0x04 STATUS(akku, airtime, nachbarn)
  ```
- **Werbung:** Werbe-Name `og` + 6 Hex-Zeichen, jede Stunde andere (6.1.1); im Verschüttet-Modus fest die
  Node-ID in GROSSBUCHSTABEN als Notfall-Kennzeichen. Im Schutzmodus *leise* und *unsichtbar* wird nicht geworben. Im Suchmodus meldet
  Android Funde alle 250 ms statt alle 2 s.
- **Hintergrund (Android):** ein Vordergrund-Dienst (`connectedDevice`) mit dauerhafter, leiser
  Benachrichtigung („funkt im hintergrund · 3 in der nähe“), abschaltbar unter *einstellungen → mitteilungen & akku*. Die Flutter-Engine
  überlebt das Wegwischen der App, solange der Dienst läuft; Mesh, Bluetooth und Verschüttet-Modus laufen weiter.
- **Vorrang:** Die Bridge gibt die Stücke wartender Rahmen nach `prio` sortiert heraus (stabil, die
  Stücke eines Rahmens bleiben zusammen).
- **iOS-Hintergrund:**
  - Scannen geht nur mit Service-UUID und deutlich langsamer. Im Hintergrund wirbt iOS ohne lokalen Namen,
    die Service-UUID steht im Überlaufbereich; zwei iPhones, die beide im Hintergrund sind, finden sich kaum.
  - Die App verbindet sich deshalb auch mit Funden ohne Namen (höchstens alle 30 s je Gerät, mit Namen alle 8 s);
    wer es ist, sagt das HELLO.
  - Doppelte Verbindungen (beide Seiten haben sich verbunden): Die Seite mit dem größeren Schlüssel trennt
    ihre eigene Verbindung als Zentrale, die andere bleibt. Hat eine Seite beide aufgebaut (sie fand denselben
    Nachbarn unter neuem Namen), trennt sie die neue und merkt sich das Gerät, solange die alte steht.
  - Wiederherstellung: Zentrale und Peripherie laufen mit Restore-IDs (`offgrid.central`,
    `offgrid.peripheral`). Beendet iOS die App im Hintergrund, startet es sie bei Bluetooth-Ereignissen neu und
    gibt die Verbindungen und den Dienst zurück.
  - Kein Vordergrund-Dienst: Internet-Verbindungen (Relays) brechen im Hintergrund ab. Unter *mesh* steht auf
    dem iPhone der Hinweis, die App offen zu lassen.
  - Das Begleitgerät übernimmt das Speichern, während das iPhone schläft.
- **Mitteilungen (iOS und Android):** Kommt im Hintergrund eine neue Nachricht an (1:1, Gruppe oder neuer
  Notruf), zeigt das Handy eine Mitteilung mit Absender und Kurzinhalt, je Chat zusammengefasst. Quittungen
  lösen keine aus; im Schutzmodus *unsichtbar* gibt es keine. Öffnen der App räumt sie weg. Android nutzt den
  Kanal `offgrid_msg`, iOS `UNUserNotificationCenter` (Erlaubnis wird beim ersten Start gefragt).

#### 6.1.1 BLE-Verbindungsschicht (umgesetzt in `og-core/src/link.rs`)

- **UUIDs:** Dienst `4F470001-2C7A-4B8E-9F3D-6F6666677264`, RX `…0002` (Central schreibt ohne Antwort), TX `…0003` (Peripheral benachrichtigt).
- **Jedes Handy ist beides:** Es wirbt als Peripheral und sucht als Central.
- **Werbe-Name `og` + 6 Hex-Zeichen**, wechselt zu jeder vollen Stunde:
  - `blake2s("og/2/adv" ‖ geheimer schlüssel ‖ stunde)[..3]`, oberstes Bit 0 (`ff…` gehört LoRa-Modulen). Fremde
    können zwei Namen nicht demselben Handy zuordnen. Bestehende Verbindungen bleiben beim Wechsel.
  - Nur im Verschüttet-Modus steht fest die Node-ID darin, damit Retter ein Handy wiederfinden.
  - Grenze: Die Bluetooth-Adresse wechselt das Betriebssystem in eigenem Takt (meist etwa alle 15 min). Wer genau
    über den Wechsel hinweg mithört, kann alten und neuen Namen verbinden.
  - iOS setzt ihn als lokalen Namen.
  - Android kann den Namen nicht frei setzen und schickt ihn in den Herstellerdaten der Scan-Antwort (Kennung `0xFFFF`).
- **Nur eine Verbindung pro Paar:** Es verbindet sich das Gerät mit dem kleineren Werbe-Namen.
- **Verschüttet-Modus:** Der Werbe-Name steht in Großbuchstaben (`OG9B6E01` statt `og9b6e01`).
  - Er ist gleich lang und passt weiter in die Werbung. Retter erkennen den Notfall schon beim Suchen, ohne Verbindung.
  - Ein verschüttetes Handy baut selbst keine Verbindung auf, das spart Strom. Jedes andere Handy verbindet sich sofort zu ihm, unabhängig von der Node-ID (`link::should_connect_to`).
  - Android wirbt und sucht dann im Stromsparmodus (`ADVERTISE_MODE_LOW_POWER`, `SCAN_MODE_LOW_POWER`), bei voller Sendeleistung.
  - Die App wiederholt den Notruf mit Code 6 („verschüttet“): in der ersten Stunde alle 10 Minuten, bis 6 Stunden alle 20 Minuten, danach alle 30 Minuten.
  - Empfänger fassen Wiederholungen eines Absenders zu einem Eintrag mit Zähler zusammen.
  - Als Position dient die letzte bekannte. Unter Trümmern findet GPS meist nichts, und die Suche kostet Akku.
- **Stücke:** `[kopf 1 B][daten]`, Kopf = `ende (1 bit) | folge (7 bit)`.
  - Die Stückgröße ergibt sich aus der MTU (iOS meist 182 B, mindestens 20 B).
  - Fehlt ein Stück, wird nur dieses Paket verworfen. Die Mesh-Schicht wiederholt es.
- **Pakete:** `0x01 HELLO`, `0x02 FRAME` (Mesh-Rahmen), `0x03 STATUS` (nur vom LoRa-Modul, 6.3.1),
  `0x04 PROOF`, `0x05 NET-FRAME` und `0x06 NET-TAGS` (6.5). Unbekannte Pakete werden übersprungen.
  - HELLO (ca. 52 B): `version 1 B`, `öffentlicher Schlüssel 32 B`, `logo 2 B`, `profil-version 1 B`, `name`,
    optional `max_write 2 B`: so groß darf die Gegenseite auf dieser Verbindung Stücke an mich schreiben
    (ausgehandelte MTU − 3), 0 = unbekannt. Dahinter `funkformat 1 B` (= 2), `flags 1 B` (Bit 0: `nonce` folgt,
    Bit 1: ich habe gerade Internet) und `nonce 8 B` (Zufall je Verbindung). Ältere Versionen lesen darüber
    hinweg; fehlt `funkformat`, ist die Gegenseite eine ältere Version.
  - PROOF (65 B): Ed25519-Signatur über `"og/2/hello" ‖ nonce der gegenseite ‖ schlüssel der gegenseite ‖ mein
    schlüssel ‖ logo ‖ profil-version ‖ funkformat ‖ name`. Damit weist sich jede Seite für genau diese
    Verbindung aus; eine Aufzeichnung lässt sich nicht wieder abspielen.
  - Ablauf: Jede Seite schickt ihr HELLO, und auf das HELLO der anderen ihren PROOF. Erst danach steht der
    Nachbar in der Liste „in der Nähe“ und Mesh-Rahmen laufen. Name und Logo eines Kontakts ändern sich nur nach
    einem gültigen PROOF. Geht etwas verloren, wiederholt jede Seite ihr HELLO nach 2, 4, 8 … s (bis 6-mal).
  - LoRa-Module schicken kein `nonce` und keinen PROOF; sie erscheinen als Nachbar, aber nie als Kontakt.
    Wird später eine größere MTU ausgehandelt, kommt ein neues HELLO mit dem neuen Wert.
  - Ist `max_write` größer als die eigene Stückgröße, schreibt man ab dann in dieser Größe (bis 512 B).
    Das braucht vor allem der Browser (siehe unten).
- **Tempo (Android):** Das verbindende Handy handelt MTU 517 aus (Stücke bis 512 B). Gehen auf einer
  Verbindung mehr als 2 kB pro Sekunde hinaus (Fotos, Sprache, großer Abgleich), schaltet die App auf
  „Turbo“: hohe Verbindungspriorität (nur die verbindende Seite kann das) und 2M-PHY, wenn das Gerät sie
  kann. Nach 3 s ohne viel Verkehr geht es zurück auf ausgewogen und 1M-PHY. Bei Textnachrichten bleibt
  alles sparsam. iOS regelt MTU, PHY und Takt selbst.
- **Messen:** Nach jeder Übertragung ab 4 kB zeigt der Mesh-Bildschirm bei der Verbindung „zuletzt x kB/s“
  (Empfangsrate des Schubs).
- **Langstrecke (Coded PHY):** noch nicht. Sie braucht erweitertes Advertising, viele Handys und iOS
  können sie nicht, und für Reichweite ist LoRa da.
- **Kontakt:** Ein Kontakt wird nur von Hand hinzugefügt, nach dem Vergleich der Fingerabdrücke. Nachrichten von Nicht-Kontakten kann der Knoten nicht entschlüsseln; er leitet sie nur weiter.
- **Offen:**
  - Wer sich aktiv verbindet, sieht im HELLO weiterhin Name und öffentlichen Schlüssel. Später könnte es nur noch Kontakten gegenüber vollständig sein.
  - Im iOS-Hintergrund fehlt der Werbe-Name. Die App verbindet sich deshalb auch mit Funden ohne Namen (siehe oben).

#### 6.1.1 Browser (Web Bluetooth)

- Chrome und Edge (Android, Windows, macOS, Linux) können über Web Bluetooth nur Zentrale sein. Der Browser wirbt nicht und sucht nicht selbst.
- Der Nutzer wählt ein Gerät in der Auswahl des Browsers (Filter: OffGrid-Dienst `4f470001-…`). Das kann ein OffGrid-Handy oder ein OffGrid-LoRa-Modul sein. Browser untereinander gehen nicht.
- Ablauf wie bei Handys: Benachrichtigungen auf `TX` einschalten (erst dann legt die Gegenstelle die Verbindung an), dann HELLO und Mesh-Abgleich über `RX`.
- Web Bluetooth verrät die ausgehandelte MTU nicht. Der Browser schreibt deshalb zuerst Stücke von 20 B. Nennt das Handy im HELLO `max_write` (die MTU, die es für genau diese Verbindung kennt), schreibt der Browser danach in dieser Größe. Auf dem Mac schneidet der Browser zu große Stücke stillschweigend ab, deshalb wird nicht einfach ausprobiert. Die Gegenstelle sendet ohnehin in ihrer eigenen Stückgröße. LoRa-Module nennen `max_write` nicht (0); zu ihnen bleibt es bei 20 B.
- Reißt die Verbindung ab, versucht der Browser es einige Male neu, ohne neue Auswahl.
- Safari (iPhone) und Firefox können kein Web Bluetooth. Dort bleibt das WLAN eines OffGrid-Handys (6.2).

#### 6.1.2 Akku: Takt und Funkstufen (umgesetzt)

- **Takt nach Bedarf:** Die App läuft nicht mehr im festen 100-ms-Takt. Der Kern sagt mit
  `Node::next_due(now)`, wann er das nächste Mal etwas zu tun hat: verzögerte Weiterleitung, Echo,
  gesammelte Quittungen, Wiederholung einer unbestätigten Nachricht, Ablauf einer Sicherheitsmeldung.
  Die Brücke ergänzt das Ende eines Empfangsschubs (für „zuletzt x kB/s“), die App ihre eigenen Fristen: SOS-Wiederholung, Verschüttet-Signal, Blinken im Schutzmodus, Speichern, WLAN-Prüfung, Akku.
- **Sofort wach:** Ankommende Daten (Bluetooth, WLAN, Meshtastic) und jede Eingabe wecken die App
  sofort. Mehrere Anlässe fallen zu einem Schritt zusammen.
- **Obergrenze:** Auch ohne Anlass wacht die App spätestens nach 2 s auf (sichtbar), nach 10 s
  (Hintergrund) bzw. 30 s (Durchhalte-Modus). Aufräumen ist keine Frist: Der Kern räumt beim nächsten
  Aufwachen mit auf, höchstens alle 10 s (`GC_EVERY_MS`). Ergebnis in der Simulation (`tests/power.rs`):
  gleiche Zustellung und Wiederholungen mit 251 statt 50 200 Aufrufen.
- **Funkstufen (Android):** sichtbar schnell (`LOW_LATENCY`), im Hintergrund ausgewogen (`BALANCED`) für
  Werben und Suchen. Bestehende Verbindungen bleiben unberührt. Verschüttet- und Durchhalte-Modus:
  `LOW_POWER`. Der Suchmodus für Retter bleibt immer schnell.
- **iOS:** kennt keine Stufen; im Sparmodus sucht es 10 s pro Minute und ohne Duplikate.
- **Durchhalte-Modus** (*einstellungen → mitteilungen & akku*): Funk sparsam, keine Animationen, Takt höchstens alle 30 s,
  WLAN-Prüfung jede Minute. Oben steht „durchhalten“. Bei 20 % Akku schlägt die App ihn einmal vor
  (wieder nach dem Laden über 50 %); sie schaltet ihn nie selbst ein. Nachrichten kommen etwas später an.
- **Animationen** stehen still, solange die App nicht sichtbar ist.
- **Messen:** Der Mesh-Bildschirm zeigt „takt: x/min“ (Aufwachen pro Minute).

### 6.2 WLAN

| Paar | Verfahren |
|---|---|
| Android ↔ Android | Wi-Fi Aware (NAN) oder Wi-Fi Direct (6.2.2) |
| iOS ↔ iOS | Multipeer Connectivity (6.2.2) |
| **iOS ↔ Android** | Kein gemeinsamer P2P-Standard. Ein Handy öffnet einen Hotspot, das andere tritt bei (QR-Code, siehe 8.5); danach TCP wie in 6.2.1. |

Durchsatz grob 10–30 MB/s. Gedacht für Fotos, Sprache, Synchronisation und **Kartenpakete** (siehe 8).

### 6.3 LoRa: eigenes Protokoll „OGL“, getrennt von Meshtastic

Das Ziel ist, das Meshtastic-Netz nicht zu stören, auch wenn beide auf denselben Bändern funken. Dazu vier Maßnahmen:

1. **Eigenes Sync-Wort.** Meshtastic nutzt `0x2B`, LoRaWAN `0x12`/`0x34`. OGL nimmt einen deutlich abweichenden Wert, Vorschlag `0x4F`. Das Sync-Wort trennt allein nicht zuverlässig, weil benachbarte Werte teils dekodiert werden. Deshalb kommen die folgenden Punkte dazu.
2. **Andere Frequenzen** als die Meshtastic-Standardkanäle der Region (siehe Tabelle).
3. **Magic-Nibble** im ersten Byte (Version 1 = `0x1x`) plus kurze Prüfsumme. Fremde Pakete werden sofort verworfen.
4. **Erst hören, dann senden:** Kanalaktivität prüfen (CAD), vor dem Senden zufällig warten.

| Region | Bereich | OGL-Vorschlag | Regeln |
|---|---|---|---|
| EU868 | 863–870 MHz | 869,85 MHz (250 kHz, 869,725–869,975) im Teilband 869,7–870 MHz (ERC 70-03 h1.9) | 1 % Duty-Cycle, 25 mW ERP. Abseits von LoRaWAN (868,1/868,3/868,5, TTN 867,1–867,9, RX2 869,525), Meshtastic (869,525) und MeshCore (869,618) |
| US915 | 902–928 MHz | Kanal aus Netz-ID-Hash; Meshtastic-Standard-Slot und TTN-Subband 2 (903,9–905,3) ausgenommen; 500 kHz Bandbreite (digitale Modulation, kein Hopping nötig) | max. 1 W, Dwell-Regeln beachten |
| AU915 / AS923 / IN865 / KR920 / CN470 | je Land | Tabelle in der App, gewählt bei der Einrichtung | landesspezifisch |
| 2,4 GHz | weltweit | SX1280-Module (optional) | kein Duty-Cycle, aber kürzere Reichweite |

**Funkprofile**

| Profil | SF | BW | Rate | Zweck |
|---|---|---|---|---|
| OGL-FAST | 7 | 250 kHz | ~11 kbit/s | Stadt, nahe Relais, Fotos |
| OGL-STD | 9 | 125 kHz | ~1,76 kbit/s | Standard |
| OGL-FAR | 11 | 125 kHz | ~0,54 kbit/s | Land, weite Strecken |
| OGL-SOS | 12 | 125 kHz | ~0,29 kbit/s | Notruf, maximale Reichweite |

**Rahmen:** max. 200 B Nutzlast, darin der Mesh-Kopf. Der Begleiter zählt die Sendezeit (Token-Bucket pro Region) und meldet `airtime` ans Handy. Die App zeigt das als Balken an.

#### 6.3.1 Erste Stufe: LoRa-Begleiter (umgesetzt in `firmware/`)

Platinen: Heltec WiFi LoRa 32 V3, Seeed XIAO ESP32S3 + Wio-SX1262. Die Region
steht fest in der Firmware; die Flash-Seite (`/flash/`) fragt nach dem Land
und spielt die passende auf.

| Region | Kanal | BW | SF | Leistung | Sendezeit |
|---|---|---|---|---|---|
| EU868 | 869,85 MHz | 250 kHz | 9 | 14 dBm | 1 % |
| US915 | 913,5 MHz | 500 kHz | 9 | 22 dBm | 10 % (freiwillig) |
| AU915 | 921,5 MHz | 500 kHz | 9 | 22 dBm | 10 % (freiwillig) |
| AS923 | 923,4 MHz | 125 kHz | 9 | 16 dBm | 1 % |
| KR920 | 922,3 MHz | 125 kHz | 9 | 14 dBm | 1 % |
| IN865 | 866,0 MHz | 125 kHz | 9 | 22 dBm | 10 % (freiwillig) |
| RU864 | 868,9 MHz | 125 kHz | 9 | 14 dBm | 1 % |

Gemeinsam: Sync-Wort `0x4F`, Präambel 16, CR 4/5, CRC an. Ein LoRa-Paket ist
genau ein Mesh-Rahmen (≤ 200 B) plus 4 B Anhang `[von 2][über 2]`; das obere
Halbbyte des ersten Bytes (Version 1) dient als Magic. `von` ist die Kennung
des sendenden Moduls (erste 2 B seines Schlüssels), `über` das Modul, das
weiterfunken soll (`0xffff` = jedes, also fluten). Der Anhang bleibt zwischen
den Modulen; die Handys bekommen nur den Rahmen.

- **Zum Handy** ist das Modul ein gewöhnlicher BLE-Nachbar (Dienst `OG`, 6.1):
  Werbename `ogff` + 2 Bytes, damit immer das Handy verbindet; HELLO mit eigenem
  Ed25519-Schlüssel und Namen `lora-xxxx`. Es nimmt bis zu 4 Handys an.
- **Drehscheibe:** Ein Rahmen von einem Handy oder Browser-Gast geht an alle
  anderen vor Ort und per LoRa hinaus. Ein Rahmen aus dem Funk geht an alle vor
  Ort. Doppelte (Art + Nachrichten-ID, 30 min) werden verworfen; mit größerer
  Reichweite (zweiter Versuch) gilt ein Rahmen wieder als neu.
- **Relais:** Funk → Funk mit Sprung + 1, solange `sprünge < reichweite`, nach
  einer Zufallspause (SOS 0,1–0,5 s, sonst 0,3–1,5 s × (1 + prio)). Wer
  inzwischen zwei Kopien gehört hat, schweigt (außer SOS).
- **Gelernte Wege** (nach dem Vorbild von MeshCore, ohne Pfad im Mesh-Kopf):
  Jedes Modul merkt sich je Nachricht, von welchem Modul es sie zuerst gehört
  hat, und ihr Schloss (3.5): Quittungen ohne passenden Nachweis verwirft es,
  sobald es die Nachricht kennt. Die Quittung (`Ack`, Bezug = letzte 2 B der Nachrichten-ID) geht
  gerichtet genau dorthin zurück, Schritt für Schritt. Wer eine Quittung von
  Modul X hört, lernt: das Ziel der quittierten Nachricht erreicht man über X.
  Quittiert ein Handy am eigenen Modul, sitzt das Ziel „hier“. Danach gehen
  `Data`/`Frag` an dieses Ziel gerichtet (`über` = nächstes Modul, kurze
  Pause 30–150 ms); andere Module hören nur zu und geben an ihre Handys. Sitzt
  das Ziel hier, geht nichts in die Luft. Quittungen gehen nur über Module
  zurück, die die Nachricht weitergegeben haben. Kommt dieselbe Nachricht mit
  größerer Reichweite wieder (zweiter Versuch des Handys, keine Quittung),
  wird der Weg verworfen und geflutet. Wege verfallen nach 30 min, 64 pro Modul.
  Rundsendungen (SOS, Sicherheit, Suche, Lagekarte) werden immer geflutet.
  Im Test-Netz mit kurzem und langem Weg: erste Nachricht mit Quittung 10
  Aussendungen, jede weitere 6; der Umweg schweigt.
- **Nicht über Funk:**
  - `SyncOffer`/`SyncReq` (Abgleich nur zwischen direkten Nachbarn).
  - Alles mit Vorrang „Hintergrund“ (3) der Arten `Data` und `Frag`: Fotos, Sprache, Skizzen. Ein Foto
    bräuchte 20–30 volle Rahmen, also bis zur Hälfte der Sendezeit einer Stunde, und wäre bei einem
    verlorenen Stück ganz verloren. Es geht nur an die Handys vor Ort und wartet sonst auf Bluetooth/WLAN.
    Die App sagt das unter dem Foto („geht nicht über lora“), wenn nur LoRa da ist.
  - Über Funk erlaubt: SOS, Hilfe zum Notruf, Sicherheit, Suche, gefunden, Quittungen, Lagekarte,
    Stimmen, Texte und Bausteine (lange Texte als Stücke mit Vorrang „Nachricht“).
- **Wiederholungsbremse:** Dieselbe Nachricht mit größerer Reichweite (Wiederholung) funkt das Modul
  frühestens 60 s nach dem letzten Mal (außer SOS). Ältere Apps wiederholen nach 20 s; das bremst sie.
- **Sendezeit-Buch:** Eimer = Region-Anteil × 1 h. SOS darf ihn leeren,
  Prio 1 bis 20 % Rest, Prio 2–3 bis 50 % Rest. Schlange: 24 Rahmen, wichtigste
  zuerst; SOS verfällt nach 10 min, anderes nach 2 min. Vor dem Senden CAD.
- **Notfall-WLAN:** offenes WLAN `OffGrid SOS xxxx`, DNS beantwortet alles mit
  192.168.4.1 (Anmeldeseite). Die Notfall-Seite (8.5) liegt im Modul
  (LittleFS), dazu die Texte aller Sprachen; der Browser wählt seine. WebSocket
  `/mesh` wie beim Handy, jeder Gast ist eine Verbindung vor Ort.
- **Zwischenspeicher fürs Handy:** Ist kein Handy und kein Gast verbunden, hebt das Modul bis zu 32
  Rahmen aus dem Funk auf, höchstens 6 h, nur im RAM (beim Neustart weg):
  - an seine Handys gerichtete `Data`/`Frag`. Seine Handys kennt es aus deren HELLO (Knoten-ID =
    BLAKE2s des Schlüssels, erste 3 B, bis zu 4 Handys) oder aus einem gelernten Weg „hier“;
  - dazu SOS, Hilfe zum Notruf, Sicherheit, Suche und gefunden.
  Verbindet sich ein Handy, bekommt es nach HELLO und STATUS alles Aufgehobene, ältestes zuerst. Ist der
  Speicher voll, fällt das Älteste heraus.
- **STATUS ans Handy** (alle 30 s und direkt nach dem Verbinden):
  `[0x03][version 1][funkzeit % 1][wartend 1][aufgehoben 1]`. Funkzeit = verbrauchter Anteil des
  Stunden-Eimers. Spätere Versionen dürfen hinten anhängen; ältere Apps überspringen den Typ. Der
  Mesh-Bildschirm zeigt beim Modul „lora · funkzeit 23 % · 2 warten · 0 aufgehoben“ (ab 80 % gelb).
- Noch nicht: Funkprofile (FAST/FAR/SOS), LBT+AFA für mehr Sendezeit.

#### 6.3.2 Meshtastic als zusätzlicher Weg (umgesetzt in `app/lib/net/meshtastic.dart`)

Wer schon ein Meshtastic-Funkgerät hat, koppelt es im Mesh-Bildschirm mit dem
Handy (Bluetooth, PIN vom Display oder 123456). Die App spricht dann die
Meshtastic-Schnittstelle für Handy-Apps (Dienst `6ba1b218-…`, ToRadio/FromRadio/
FromNum, Protobuf) und sieht das Gerät als **eine** Verbindung wie Bluetooth.

- **Eigener Kanal:** Beim Verbinden liest die App die 8 Kanal-Plätze. Gibt es
  schon einen Kanal `OffGrid`, nimmt sie ihn, sonst den ersten freien Platz
  (1–7) und richtet ihn per `AdminMessage.set_channel` als Nebenkanal ein:
  Name `OffGrid`, fester 32-Byte-Schlüssel (sha256 von
  „OffGrid mesh ogp1 meshtastic channel“). Fremde Kanäle bleiben unberührt; sind
  alle belegt, sagt die App das. Der Nebenkanal funkt auf Frequenz und Profil
  des Hauptkanals, er stört also kein anderes Band.
- **Paket:** jedes Stück der Verbindungsschicht (genau ein Rahmen, `[kopf][0x02][rahmen]`)
  ist ein Meshtastic-Paket an alle, Port `PRIVATE_APP` (256), im Kanal `OffGrid`.
  HELLO und PROOF gehen nicht hinaus: Auf dem Kanal funken viele zugleich, es gibt keine einzelne Gegenseite.
  Das Gerät ist kein Nachbar mit Profil, Rahmen laufen sofort.
- **Nur Wichtiges:** SOS, „ich komme“, Ack, „ich bin in Sicherheit“, Suche, Gefunden und
  Nachrichten bis 160 B Rahmen. „Gehört“ geht nicht über Meshtastic. Keine Fragmente (Fotos, Sprache), kein
  Abgleich, keine Lagekarte.
- **Rücksicht auf das Meshtastic-Netz:** Sendebremse 5 Pakete am Stück, dann
  eins pro 30 s (SOS ausgenommen); 3 Sprünge, SOS 5 mit hoher Priorität.
  Meshtastic-Knoten ohne den Kanal leiten weiter (Standard), lesen aber nicht
  mit; die Inhalte sind ohnehin Ende-zu-Ende verschlüsselt bzw. signiert.
- Das Gerät wird gemerkt und beim nächsten Start wieder verbunden; reißt die
  Verbindung ab, versucht es die App alle 15 s neu.
- Noch nicht: MeshCore (gleiches Muster, eigenes Protokoll), lesbare Kopie von
  SOS als Meshtastic-Textnachricht.

### 6.4 Funkgerät (UV-K5(8)) und Empfänger (ATS-20+)

- **Amateurfunk verbietet Verschlüsselung.** Über Amateurfunkbänder gehen deshalb nur `SOS` und signierte öffentliche Meldungen, mit Rufzeichen, als AFSK 1200 Bd (Bell 202).
- **Private Nachrichten nie über Amateurfunk.**
- **ATS-20+:** nur Empfang. Denkbar als Downlink für signierte Rundmeldungen, die z. B. ein lizenzierter Rundfunk- oder Amateurfunksender in einem Datenmodus ausstrahlt. Das Handy dekodiert das Audiosignal.

### 6.5 Internet über Nostr-Relays (umgesetzt)

Kein eigener Server: Treffpunkt sind öffentliche Nostr-Relays (NIP-01), mehrere zugleich
(`app/lib/net/relays.dart`, Rust-Teil `app/rust/src/nostr.rs`). Ohne Internet funktioniert alles weiter.

- **Im Kern** ist das Internet eine Verbindung wie Bluetooth: Grundverbindung `0xF0000000`, dazu je
  Gegenstelle (Antwort-Marke) eine virtuelle Verbindung, höchstens 64. Doppelte verwirft der Kern wie immer.
- **Was rausgeht:** nur `DATA`, `FRAG`, `ACK` und `SOS`, `SAFE`, `SEEK`, `FOUND`, `SOS_HELP`. Keine HELLOs,
  kein Abgleich. Rundsendungen einmal, und nie zurück ins Internet, wenn sie von dort kamen.
  `BACKGROUND` (Foto, Sprache) nicht über Mobilfunk, wenn abgeschaltet.
- **Ziel-Marke** (Tag `x`, 8 B als Hex), alle wechseln täglich:
  - an einen Kontakt: `blake2s("og/2/net" ‖ gemeinsam ‖ schlüssel des empfängers ‖ tag)[..8]`. Nur die beiden
    können sie berechnen, je Richtung eine eigene;
  - Gruppe: `blake2s("og/2/net-group" ‖ gruppen-id ‖ tag)[..8]`, nur Mitglieder kennen sie;
  - an jemanden, der gerade um Hilfe ruft: `blake2s("og/2/net-open" ‖ sein schlüssel ‖ tag)[..8]`, damit auch
    Fremde antworten können (sein Schlüssel steht im Notruf);
  - Rundsendung: Gebietsmarke `sha256("og-area-1" ‖ zelle_y ‖ zelle_x ‖ tag)`, Zelle 0,2° (~20 km), wie bisher;
  - Antwort auf Post, die über eine Brücke oder die Gebietsmarke kam: Antwort-Marke der Gegenstelle
    (`blake2s("og/2/net-reply" ‖ ihr geheimer schlüssel ‖ ziel-marke)[..8]`), 24 h gemerkt.
- **Brücke:** Ein Nachbar mit Internet (Flag im HELLO) kann die Marken nicht mehr selbst berechnen. Wer keins hat,
  gibt ihm deshalb seine Empfangs-Marken (`NET-TAGS`, höchstens 200) und zu jeder eigenen Nachricht die Ziel-Marke
  (`NET-FRAME`: `[marke 8 B][rahmen]`). Das geht nur über Bluetooth und WLAN, einen Sprung weit. Liegt LoRa oder
  ein weiteres Handy dazwischen, kommt die Marke nicht mit und die Nachricht geht nicht ins Internet. Notrufe und
  andere Rundsendungen brauchen keine und gehen von jedem Handy mit Internet hinaus.
- **Ereignis:** Art 7368, Tags `["x", ziel]`, `["r", antwort-marke]`, `["expiration", jetzt+24 h]` (NIP-40),
  `["nonce", n, "8"]` (NIP-13, 8 Bit). Für jedes Ereignis ein neuer Wegwerf-Schlüssel (Schnorr, secp256k1):
  der Schlüssel des Ereignisses verrät also nichts, die Marken schon (siehe unten). Inhalt: base64 von längenpräfixierten Rahmen,
  höchstens 12 KiB je Ereignis. Die Rahmen sind die gleichen verschlüsselten wie über Funk.
- **Abo:** je Kontakt und Gruppe eine Marke, die der direkten Nachbarn ohne Internet (Brücke) und die 3×3
  Gebietszellen um die eigene Position, je für heute und gestern; ab dem letzten Empfang, neue Marken 24 h zurück.
- **Schutzmodus** leise/unsichtbar: alle Relays getrennt, auch Nachbarn bekommen keine Marken.
- **Sichtbar fürs Relay:** IP-Adresse, Zeitpunkt, Größe und Zahl der Marken. Nicht: Name, Schlüssel, Inhalt und
  wer mit wem schreibt. Aus Knoten-ID oder Schlüssel lässt sich keine Kontakt-Marke mehr ausrechnen.
- **Grenzen:** Ein Relay sieht, von welcher IP-Adresse eine Marke gefüllt und von welcher sie abonniert wird, und
  kann ein Handy über Mitternacht verfolgen (es abonniert heute und gestern zusammen). Die Gebietsmarke verrät die
  Gegend (~20 km). Ein Nachbar, der als Brücke hilft, lernt die Marken des anderen. Bei Notrufen und
  Sicherheitsmeldungen ist auch der Inhalt offen (gewollt). Wer das nicht will, schaltet das Internet unter *einstellungen*
  aus.

---

## 7. Text-Codec „og-pack“

**Ziel:** maximale Kompression bei vertretbarer App-Größe und ohne lange Rechenzeit.

Jeder TEXT beginnt mit einer **Codec-ID (1 B)**. Geräte melden im `ANNOUNCE` als Bitmaske, welche Codecs sie können. Der Sender wählt den besten gemeinsamen.

| ID | Codec | App-Größe | Rechenzeit / Nachricht | grob bit/Zeichen | Rolle |
|---|---|---|---|---|---|
| 0 | UTF-8 roh | 0 | 0 | 8 | Rückfallebene |
| 1 | **og-pack 1**: Wörterbuch (~16 000 Wörter/Silben je Sprache) + Kontextmodell Ordnung 3 + arithmetische Codierung, **nur Ganzzahlen** | **~3–6 MB** (de+en), weitere Sprachen je ~2 MB nachladbar | < 1 ms | **~2,0–2,6** | **Standard** |
| 2 | og-pack 2: kleines Sprachmodell (~10–20 Mio. Parameter, int8, deterministisch ganzzahlig) + arithmetische Codierung | ~15–25 MB je Sprachfamilie | ~30–150 ms | ~1,3–1,8 | optional „max“, Download |

**Warum nicht gleich ein großes LLM?**
- Sender und Empfänger müssen **bit-genau dasselbe** rechnen. Gleitkomma auf verschiedenen Chips (Apple, Qualcomm, Mediatek) weicht minimal ab, und dann wird die Nachricht unlesbar.
- Deshalb rechnen beide Codecs ausschließlich mit Ganzzahlen.
- Große Modelle (Hunderte MB) bringen bei kurzen Chat-Nachrichten nur noch wenig zusätzlich.

**Stand im Code (`core/og-core/src/pack.rs`):** og-pack 1 als Prototyp mit 6 Kontexten (Ordnung 1, 2, 3, 4, 8, Wort), lernendem Mischer und arithmetischer Codierung, nur Ganzzahlen. Vorgewärmt wird bisher mit einem winzigen Übungstext (~3 kB). Ergebnis bei 8 typischen Kurznachrichten: **~3,1 bit/Zeichen (38 % der Originalgröße)**. Die Testsätze ähneln dem Übungstext, echte Werte liefert erst ein unabhängiger Benchmark. Mit einem großen Übungstext (MBs statt kB) sind 2–2,6 bit/Zeichen realistisch.

**Empfehlung:**
1. og-pack 1 ist fest in der App (~6 MB).
2. og-pack 2 ist ein optionaler Download.
3. Für beide eine Benchmark-Sammlung echter Kurznachrichten (de/en, anonymisiert) aufbauen und die bit/Zeichen messen, bevor das Format eingefroren wird.

**Kontext-Vorwärmen:** Beide Seiten kennen die letzten Nachrichten im Chat. Das Modell wird damit vorbelegt, was kurze Antworten wie „ok, bis gleich“ stark verkleinert. Dafür braucht es einen gemeinsamen, quittierten Zustand. Sonst wird ohne Kontext codiert (Flag-Bit im Codec-Byte).

---

## 8. Kataloge und Kartenpakete

### 8.1 Feste Kataloge in der App

| Katalog | Inhalt | übertragen wird |
|---|---|---|
| Sticker v1 | 36 animierte ASCII-Sticker (Frames liegen lokal) | 1 B Nummer |
| Logos v1 | 12 animierte Logo-Generatoren | 2 B Stil + Variante, **einmal** pro Kontakt |
| Notfallbausteine v1 | 43 Sätze in 5 Gruppen, 6 Sprachen (Codes 1–127) | 1 B je Satz (+ Zahl) |
| Text-Codec | og-pack 1 | 0 B (Codec-ID 1 B pro Nachricht) |

**Katalog-Versionen** werden im `ANNOUNCE` mitgeteilt. Kennt der Empfänger einen Sticker nicht, sieht er ein Platzhalter-Symbol mit dem Namen. Neue Sticker kommen über App-Updates oder WLAN-Sync, nie über LoRa.

### 8.1.1 Eingebaute Grundkarte (umgesetzt)

Fest in der App: `app/assets/map/base.ogm`, ~1,2 MB, aus **Natural Earth** (gemeinfrei),
gebaut mit `tools/build_basemap.py` (Format dort beschrieben).

- Küsten, Landesgrenzen, Seen, Flüsse (1:50 Mio.), Bundesländer/Provinzen (1:10 Mio.), ~7 300 Orte mit Mindest-Zoom.
- Vereinfacht mit Douglas-Peucker (~1 km), Koordinaten in 1e-4 Grad als Deltas.
- Reicht für Welt bis Region (Zoom 1–8). Straßen, Namen und Häuser für die Nahansicht kommen mit den Kartenpaketen (8.2).
- Darstellung: Punktraster wie Braille (Punktabstand 3 pt), Ebenen nach Zoom ein- und ausgeblendet,
  Ortsnamen ohne Überlappung, Marker für mich, Kontakte, Treffpunkte und Notrufe, nahe Marker zusammengefasst.

### 8.1.2 Gebiete zum Erkennen des Orts (umgesetzt)

Fest in der App: `app/assets/map/regions.ogr`, ~1,3 MB, aus **Natural Earth** (Länder 1:50 Mio.,
Bundesländer/Provinzen 1:10 Mio.), gebaut mit `tools/build_regions.py`. 242 Länder, 4 580 Regionen.

- Format `OGR1`: je Land ISO-Code, Kontinent (1 B), Namen in 6 Sprachen, Umrisse in 1e-3 Grad als
  Zickzack-Delta-Varints; je Region die Nummer des Landes, Namen, Umrisse.
- Damit findet die App ohne Netz: Land, Bundesland, Kontinent. Den Ortsnamen (z. B. Darmstadt, den Natural
  Earth nicht kennt) liest sie aus der Kachel am Standort, sobald Internet da ist; sonst der nächste große Ort.

### 8.2 Kartenpakete (umgesetzt)

**Quelle:** Vektor-Kacheln von **OpenFreeMap** (OpenStreetMap-Daten, OpenMapTiles-Schema). Das Handy lädt
die Kacheln und wandelt sie selbst um; es gibt keinen eigenen Server. Kartendaten © OpenStreetMap-Mitwirkende.

**Stufen** (der Nutzer wählt, mehrere gleichzeitig möglich):

| Stufe | Inhalt | Kachel-Zooms | Beispiel | Download | auf dem Handy |
|---|---|---|---|---|---|
| Umgebung | ~20 km um den Ort: zusätzlich Häuser, Geschäfte, Haltestellen, Toiletten, Ärzte, Schulen, Geldautomaten … | 14 + 11 | Darmstadt | ~18 MB | ~11 MB |
| Region | Bundesland/Provinz: alle Straßen und Wege mit Namen | 13 + 10 | Hessen | ~42 MB | ~17 MB |
| Land | alle Straßen, viele Wege, Orte | 12 + 8 | Deutschland | ~245 MB | ~97 MB |
| grob | einzelne Länder eines Kontinents zum Anklicken: Autobahnen und Städte | 7 | je Land | klein | klein |

Die Größen schätzt die App vor dem Laden aus der Kachelzahl mit gemessenen Mittelwerten je Zoom. Der zweite,
gröbere Zoom ist für das Herauszoomen da. Große Länder bekommen automatisch einen gröberen Zoom (höchstens
12 000 Kacheln je Land, 9 000 je Region, sonst 3 000). Bei Region und Land werden nur Kacheln geladen, die das
Gebiet wirklich berühren.

**Das eigene Land genau:** Die App schlägt bei der Einrichtung Umgebung und Land vor. Fehlt später dort, wo man
ist, die genaue Landeskarte, bietet der Reiter *karte* sie einmal an (`[ laden ]` oder ausblenden, je Land
gemerkt). Andere Länder bleiben grob; mit dem Haken „genau laden“ gehen auch sie mit allen Straßen.

**Umwandlung** (`app/lib/map/pack.dart`): aus jeder Kachel bleiben Linien (Straßen nach Klasse, Wege, Bahn, Flüsse,
Grenzen), Flächen als Ringe (Wasser, Wald, Wiese, Bebauung, Häuser), Namen entlang von Straßen und Flüssen,
Straßennummern, Orte und wichtige Stellen. `PK.keep` legt fest, was ein Zoom behält. Umrisse werden mit
Douglas-Peucker vereinfacht, sehr kleine Flächen fallen weg. Als Krankenhaus (rot) gilt nur, was eines ist oder sich
so nennt; „Kliniken“ wie Fachpraxen oder Plasmaspenden stehen als Arzt da, Pflegeheime gar nicht. Wartehäuschen an
Haltestellen sind keine Schutzhütten.

**Zeichnen** (`app/lib/map/map_scene.dart`): grobe Kacheln zuerst, genaue darüber, dann Schrift nach Wichtigkeit ohne
Überlappung. Das fertige Bild ist größer als der Bildschirm und wird beim Verschieben nur bewegt (`MapShot`).

**Format `OGK2`** (eine Datei je Paket):

```
"OGK2" | version u8 = 2 | stufe u8 | genauester zoom u8 | frei u8 | erstellt u32 (Unix-s)
quelle str | schlüssel str | 6 namen str | box 4×f64 (s, w, n, o)
n u32 | n × (zoom<<24 | x  u32, y u32, offset u32, länge u32) | daten
```

`str` = Länge u8 + UTF-8, Zahlen mit dem höchsten Byte zuerst. Ein Datenstück ist eine Kachel: Anzahl als Varint,
dann je Eintrag die Art (u8). Koordinaten sind Zigzag-Varints in 0…4096 der Kachel, bei Linien als Differenz.

- Linie/Fläche (Art < 20 außer 16): Punktzahl, Punkte.
- Name (Art 16): Punktzahl, Punkte, Straßenart u8 (`| 0x40`: Nummer wie `A5`, dann ein Punkt), Länge u8, UTF-8.
- Ort/Stelle (Art ≥ 20): x, y, Rang u8, Länge u8, UTF-8.

Die App liest Stücke aus der Datei erst, wenn sie im Bild sind (Zwischenspeicher 160 Stücke je Paket). Der Schlüssel
(`a:lat,lon`, `s:N`, `c:N`) erkennt dasselbe Gebiet wieder (Aktualisieren ersetzt das alte Paket). Pakete im alten
Format `OGK1` bleiben lesbar, haben aber keine Namen und Häuser; mit *aktualisieren* kommen sie dazu. Ältere
App-Versionen können `OGK2` nicht lesen.

**Laden:** standardmäßig nur im WLAN (Schalter für Mobilfunk), 4 Kacheln gleichzeitig, fortsetzbar: fertige
Kacheln liegen in einer `.part`-Datei (`zoom<<24 | x  u32, y u32, länge u32, daten`), nach einem Neustart geht es dort
weiter. Fehler werden 3-mal wiederholt; nach mehr als 8 Fehlern hält das Laden an.

**Datenschutz:** Beim Laden sieht OpenFreeMap, welche Gegend geladen wird (wie bei jeder Online-Karte).
Sonst verlässt nichts das Handy.

**Abweichung vom ursprünglichen Plan:** Pakete sind nicht vom Herausgeber signiert, weil jedes Handy sie
selbst baut. Ein Paket von einem anderen Handy wird nur auf gültiges Format geprüft.

### 8.3 Ersteinrichtung (umgesetzt)

1. Sprache und Name.
2. **Karte für deine Gegend** (überspringbar): *GPS: Wo bin ich?* erkennt Ort, Bundesland, Land und
   Kontinent (8.1.2) und bietet die Stufen aus 8.2 mit Größe an; vorausgewählt sind Umgebung und Land. Ohne GPS:
   Kontinent wählen, dann Länder anklicken. Der Schritt erscheint nur in der App (nicht im Browser).
3. **Später:** *ich → einstellungen → offline-karten*: laufende Downloads (anhalten, weiter, abbrechen), Karten auf dem Handy
   (weitergeben, aktualisieren, löschen), neue Karte laden, Karten von Handys in der Nähe, Mobilfunk-Schalter.

### 8.3 Suche in den Karten (umgesetzt in `app/lib/map/find.dart`)

Alles auf dem Handy, ohne Netz; gesucht wird in der Grundkarte und in den geladenen Paketen.

- **Verzeichnis:** Beim ersten Öffnen der Suche liest die App je Paket nur Namen und Punkte aus den genauesten
  Kacheln (`scanChunk`, Linien werden übersprungen), bei Dateien neben der Oberfläche. Es bleibt bis zum Beenden im
  Speicher. Straßen kommen nur aus der Umgebungskarte ganz ins Verzeichnis. Bei Region und Land wären es
  Hunderttausende, dort sucht die App Straßen 12 km um den Standort oder um den dazugeschriebenen Ort.
- **Vergleich:** klein, ohne Umlaute und Akzente, `ß` = `ss`, `Str.` = `Straße`; `ae`, `oe`, `ue` gelten auch als Umlaut.
  Reihenfolge: genau gleich, fängt so an, Wörter fangen so an, kommt vor; dann Größe des Orts, dann Entfernung.
- **Ort dazu:** „rheinstraße mainz“ und „apotheke mainz“ suchen rund um Mainz. Hausnummern stehen nicht in der Karte
  und werden weggelassen.
- **Arten:** „apo“, „klo“, „klinik“ finden die Art in der Sprache der App (`legendPoi`, `findWords`).
- **Entfernung** ist Luftlinie vom eigenen Standort, ohne GPS ab der Kartenmitte.
- **Schicken:** ein Treffer geht als gewöhnliche Textnachricht, `name · art`, neue Zeile, `geo:49.87310,8.65210`. Neue
  Versionen zeigen daraus eine Karte zum Antippen, ältere den Text.

#### 6.2.1 Erste Stufe: TCP im selben Netz (umgesetzt in `app/lib/net/wlan.dart`)

Funktioniert heute auf allen Paaren, auch iOS ↔ Android, sobald beide Handys im
selben WLAN sind. Das kann ein Router sein oder der **Hotspot eines der Handys**,
ganz ohne Internet.

- Jedes Handy nimmt TCP-Verbindungen auf Port 47474 an (belegt: freier Port).
- Suche per mDNS/Bonjour, Dienst `_offgrid._tcp`, Dienstname = BLE-Werbename
  (`og` + 6 Zeichen, wechselt stündlich mit). Wer verbindet, entscheidet dieselbe Regel wie bei BLE
  (`should_connect`), es entsteht also genau eine Verbindung.
- Ohne mDNS (manche Hotspots filtern Multicast): Adresse `ip[:port]` von Hand
  eingeben (Mesh-Screen, Feld *wlan*).
- Auf der Leitung: Stücke `[u16 länge][daten]`, Stückgröße 512 B. Darüber läuft
  dieselbe Verbindungsschicht wie bei BLE (6.1.1): HELLO, Pakete, Mesh, Krypto.
  Das WLAN ist also nur ein schnellerer Weg; es braucht kein eigenes TLS, weil
  schon jede Nachricht Ende-zu-Ende verschlüsselt ist.
- In der App bündelt `MultiTransport` BLE und WLAN. WLAN-Verbindungen haben
  Nummern ab `0x10000`. Ist ein Nachbar über beide verbunden, zeigt die App ihn
  einmal (WLAN bevorzugt); das Mesh verwirft Doppelte ohnehin.

#### 6.2.2 Zweite Stufe: ohne gemeinsames Netz (umgesetzt in `og_ble`: `OgDirect.kt`, `OgDirect.swift`)

Kein Router, kein Hotspot: die Handys verbinden sich direkt per WLAN.

| Paar | Weg |
|---|---|
| Android ↔ Android (Android 10+, Gerät kann Wi-Fi Aware) | **Wi-Fi Aware**: Dienst `offgrid`, Dienstinfo = Werbename. Wer verbindet, schickt eine Nachricht `c`; beide fordern eine Datenverbindung an (PSK `offgrid-mesh-ogp1`, schützt nur die Funkstrecke), die Gegenseite nennt ihren Port. |
| Android ↔ Android (ohne Aware, Android 10+) | **Wi-Fi Direct**: jedes Handy öffnet eine eigene Gruppe `DIRECT-og-…` und kündigt sie per DNS-SD an (`_offgrid._tcp`, TXT `n` Werbename, `g` Gruppe, `p` Passwort, `o` Port). Wer verbindet, gibt die eigene Gruppe auf (nur wenn niemand drin ist) und tritt der anderen bei, ohne Rückfrage; danach TCP zum Gruppenleiter. Es entsteht ein Stern um das Handy, dem die anderen beitreten. |
| iOS ↔ iOS | **Multipeer Connectivity**: Dienst `offgrid-mesh`, Peer-Name und Info `n` = Werbename (der Gerätename bleibt geheim). Je Verbindung eine eigene, verschlüsselte Sitzung. |
| iOS ↔ Android | kein gemeinsamer Weg ohne Netz: Bluetooth, oder Hotspot + 6.2.1. |

- Die nativen Teile **suchen nur und bauen auf**; die Bytes laufen danach als TCP
  in denselben `WlanTransport` (Stücke `[u16 länge][daten]`, 512 B) wie in 6.2.1.
  Weil Sockets bei Wi-Fi Aware an dessen Netz gebunden sein müssen und Multipeer
  gar kein IP spricht, reicht eine **Brücke auf 127.0.0.1** die Bytes durch:
  wer verbindet, bekommt einen Port auf 127.0.0.1, die Gegenseite verbindet sich
  selbst mit dem eigenen WLAN-Port.
- Funde erscheinen als `direct:aware:…`, `direct:p2p:…` bzw. `direct:mp:…`; wer
  verbindet, entscheidet wieder `should_connect`. Bekannte Funde werden alle 10 s
  erneut gemeldet (nach 2 min vergessen), damit ein gescheiterter Versuch wiederholt wird.
- Der Name wechselt stündlich mit. Ausnahme: Der Gruppenname `DIRECT-og-…` bei Wi-Fi Direct ist zufällig und bleibt
  bis zum Neustart der App.
- Betriebsarten: *leise* und *unsichtbar* werben nicht (suchen aber), im
  Verschüttet-Modus ist der Direktweg ganz aus (Bluetooth reicht, spart Strom).
- Rechte: Android 13+ `NEARBY_WIFI_DEVICES` (ohne Standort), Android 10–12 Standort.
  Werden sie abgelehnt, laufen Bluetooth und WLAN im selben Netz weiter.

### 8.4 Karten per WLAN von Handy zu Handy (umgesetzt, einfacher als geplant)

1. Handy A tippt bei einer Karte auf *Weitergeben*. Die App startet den Webserver von „App weitergeben“
   (8.5, Port 8080) und bietet das Paket dort an: `GET /maps.json` (Liste: id, Namen, Stufe, Größe, Stand)
   und `GET /maps/<id>.ogk` (das Paket).
2. Handy B ist im selben WLAN oder im Hotspot von A und tippt *einstellungen → offline-karten → wlan karten-transfer → suchen*.
   B fragt die Adressen seiner WLAN-Nachbarn (6.2.1) und die übliche Router-/Hotspot-Adresse (`x.y.z.1`)
   ab, zeigt die gefundenen Karten und lädt die gewählte als Ganzes.
3. B prüft das Format und speichert das Paket; ein gleiches Gebiet wird ersetzt.
4. **Nie über LoRa oder Bluetooth.** Pakete sind Megabytes groß; das Mesh trägt höchstens ~50 KB je Inhalt.

Gegenüber dem Plan fehlen: automatisches Anbieten über `SYNC-OFFER`, Blöcke mit Hash, Laden von mehreren
Handys gleichzeitig, Fortsetzen nach Abbruch bei der Weitergabe und die Signatur (siehe 8.2).

### 8.5 App weitergeben und Browser-Gäste (umgesetzt)

Im Ernstfall hat kaum jemand die App, und es gibt kein Internet zum Herunterladen. Jedes Handy mit
OffGrid kann deshalb selbst verteilen (*mesh → app weitergeben*):

1. **Eigenes WLAN** (Android 8+, `LocalOnlyHotspot`): Name und Passwort vergibt das System, die App
   zeigt sie als WLAN-QR-Code (`WIFI:T:WPA;S:…;P:…;;`). Handy-Kameras verbinden damit direkt.
   Alternativ: normaler Hotspot oder gemeinsames WLAN.
2. **Webserver auf Port 8080**, Adresse als QR-Code (`http://192.168.x.1:8080/`):

| Pfad | Inhalt |
|---|---|
| `/` | Startseite in der Sprache des Handys |
| `/offgrid.apk` | die installierte App selbst (nur Android) |
| `/guest/` | schlanke Notfall-Seite für Browser (iPhone und alle anderen) |
| `/mesh` | WebSocket: der Browser-Gast als Verbindung im Mesh |

**Browser-Gast:** Eine HTML-Seite mit dem Kern `og-web` als WebAssembly, etwa **190 kB komprimiert**,
ohne Flutter, Karte und Fotos. Sie kann Nachrichten und Notfallbausteine schicken, Notrufe senden und
empfangen, „ich bin in Sicherheit“ melden und nach Personen suchen. Der Gast hat einen **eigenen
Schlüssel** im Browser-Speicher und ist ein vollwertiger Knoten. Das Handy leitet nur Stücke weiter:
Jede WebSocket-Nachricht ist ein Stück der Verbindungsschicht (bis 512 B), wie bei WLAN.

- Der Kern läuft ohne Threads und ohne geteilten Speicher, weil der Hotspot kein HTTPS hat und
  Browser `SharedArrayBuffer` nur mit HTTPS erlauben. Deshalb geht auch die Flutter-Browser-Version
  hier nicht.
- Ohne HTTPS gibt es im Browser kein GPS. Notrufe von Gästen gehen ohne Position; die Seite bittet,
  im Chat zu schreiben, wo man ist.
- Gast und Handy nehmen sich beim HELLO gegenseitig als Kontakt auf, damit sie sofort schreiben können.
- Die Texte setzt das Handy beim Ausliefern ein (`window.OG`), in seiner Sprache, mit dem gleichen
  Katalog der Notfallbausteine. Die Seite selbst enthält keine Übersetzungen.

---

## 9. Beispielrechnung: was kostet was über LoRa (OGL-STD, ~1,76 kbit/s)

| Aktion | Nutzlast | + 34 B | Sendezeit ca. |
|---|---|---|---|
| Status „OK“ | 1 B | 36 B | 0,16 s |
| Sticker | 1 B | 36 B | 0,16 s |
| Quittung (allein) | 10 B | 21 B | 0,10 s |
| Position | 11 B | 45 B | 0,20 s |
| Text „bin gleich am treffpunkt, bringe wasser mit“ (43 Zeichen) | ~13 B | ~47 B | 0,21 s |
| Kontaktkarte | 44 B | 78 B | 0,35 s |
| Stimme zur Lagekarte | 105 B | 115 B (offen, ohne Verschlüsselung) | 0,52 s |
| Sprachnotiz 5 s | 437 B | 3 Fragmente | ~2,5 s |
| Foto 64 Zeichen breit, Farbe | ~0,9 kB | 6 Fragmente | ~4,9 s |

Zum Vergleich: Bei 1 % Duty-Cycle stehen in EU868 **36 s Sendezeit pro Stunde** zur Verfügung.

---

## 10. Sicherung und Umzug (umgesetzt: `og-core/src/backup.rs`, `Session.makeBackup` / `restore`)

Eine Datei mit Passwort, mit der ein neues Handy dasselbe wird wie das alte.

    "OGSICHER" | 1 | speicher_kib u32 | runden u32 | salz(16) | ChaCha20-Poly1305(inhalt) + tag(16)

- **Schlüssel:** Argon2id(passwort, salz) mit 64 MiB und 3 Runden, damit sich die Datei nicht schnell
  durchprobieren lässt. Mindestens 8 Zeichen; Leerzeichen am Rand zählen nicht. Der Kopf ist mitgesichert.
  Dateien, die mehr als 256 MiB oder 10 Runden verlangen, nimmt die App nicht an.
- **Inhalt:** JSON mit geheimem Schlüssel, Kontakten, Profil, Gruppen, Chats, Chat-Einstellungen, Blockierten, dem
  Zähler des Kontakt-Links und den Einstellungen.
- **Nicht dabei:** Nachrichten, die sich selbst löschen, geladene Karten, getragene fremde Post und der Code des
  Taschenrechner-Modus.
- **Einspielen** ersetzt alles auf dem neuen Handy. Bricht es mittendrin ab, startet die App leer; die Datei
  bleibt gültig.
- **Gruppen nach dem Umzug:** Die Sicherung kann älter sein als die letzte eigene Nachricht. Damit keine Nummer
  doppelt vergeben wird, wartet das neue Handy mit eigenen Einträgen, bis ein Mitglied seinen Stand (4.3)
  geschickt hat, und macht hinter der höchsten bekannten Nummer weiter.
- **Nur ein Handy:** Altes und neues Handy haben denselben Schlüssel. Laufen beide, teilt sich die Post auf.
  Das alte wird deshalb nach dem Umzug gelöscht.
- **Passwort vergessen:** Niemand kann die Datei dann noch öffnen.

## 11. Offene Fragen

1. **Vorwärtssicherheit:** gibt es bisher nicht (Abschnitt 4.1). Ein Ratchet über BLE/WLAN oder wechselnde
   Schlüssel je Woche würden sie bringen.
2. **Sync-Wort und Kanäle:** messen, ob OGL und Meshtastic sich gegenseitig wirklich nicht dekodieren.
3. **og-pack:** Wörterbuch- und Modellgröße gegen gemessene Kompression abwägen.
4. **Kartengrößen:** an echten OSM-Extrakten verifizieren.
5. **Funk- und Rechtsfragen je Land:** Leistung, Duty-Cycle, Amateurfunk, PMR.
6. **Metadaten-Schutz:** Auffüllen auf feste Größenklassen kostet Bytes. Vermutlich nur als Option.
   Internet: Die Marken sind umgesetzt (6.5); offen ist, dass ein Relay IP-Adressen sieht und Abos über Tage
   zusammenhalten kann.
7. **Last und Reichweite** (`core/og-core/examples/load.rs`, 100 Handys im 10×10-Gitter über Bluetooth):
   100–3000 Nachrichten pro Minute kosten je Handy ~30–500 B/s. Das tragen Bluetooth und WLAN
   leicht; LoRa (~2 B/s im Mittel je Gerät) ist der Engpass.
   Mit Reichweite in Ringen und gelernten Wegen (3.3) kommen 99,8–100 % an (vorher ~60 %, weil Paare
   hinter 7 Sprüngen nie erreicht wurden), mit 54–100 statt ~105 Funksprüchen je Nachricht.
   Im Stau (36 Handys, LoRa-Geschwindigkeit, 300 Nachrichten in 10 s) braucht ein Notruf quer durchs
   Netz mit Vorrang 7 s, in einfacher Reihenfolge 48 s. Offen: echte Kanal-Kollisionen, die der
   Simulator nicht kennt, und Messungen auf Geräten.

## 12. Nächste Schritte

1. **Gemeinsamer Kern in Rust** (Krypto, Mesh, Codecs, Formate), per UniFFI in Swift und Kotlin eingebunden.
2. **Firmware für Heltec V3 / XIAO ESP32-S3 + SX1262:** RadioLib, OGL-Rahmen, Begleiter-Protokoll über BLE, Relais-Modus mit Speichern.
   Dazu ein **offenes Notruf-WLAN** mit Anmeldeseite (eigener DNS, wie im Hotel-WLAN): Handys ohne App bekommen
   die Gast-Seite (8.5) automatisch angezeigt, ohne Passwort und ohne QR-Code.
3. **Verschüttet-Modus und Suchmodus:** umgesetzt (6.1.1, 4.6), mit Vordergrund-Dienst auf Android (6.1).
   Offen: ob Android im Tiefschlaf (Doze) die Wiederholungen verzögert, dazu Messungen von Akkuverbrauch und Signalstärke
   auf echten Geräten (Entfernungsschätzung kalibrieren) und ein automatischer Start, wenn das Handy nach einem
   Notruf lange still liegt.
4. **Schutzmodus:** umgesetzt (3.6), mit „kurz sichtbar“ und Taschenrechner-Modus.
5. **Testaufbau:** 2 Handys + Heltec + XIAO, Messung von Reichweite, Airtime und Meshtastic-Koexistenz.
6. **Benchmark-Korpus für og-pack** und Prototyp des Codecs.
7. **Kartenpaket-Pipeline:** OSM-Extrakt → ASCII-Schema → PMTiles, Größe messen.
