# Fahrplan

Stand: 22. Dezember 2026. Grundlage ist die Gesamtanalyse vom 9. Dezember. Jeder Punkt wird
**vor dem Umsetzen einzeln besprochen**; erst nach dem OK wird gebaut.

## Arbeitsweise

- Neue Stände gehen auf den Arbeits-Branch und auf `main`.
- Sicherung des Stands vor dem Umbau: Branch `sicherung-2026-12-09` (Commit bb93739). Nicht mehr verändern.
- Kein Demo- und kein Vorführmodus. Nie erfundene Kontakte, Nachrichten oder Notrufe.
- Zuerst ein Messenger für jeden Tag (auch Festival, Wandern, Funkloch): Nach dem Start kommt der Chat.
  Die Notfunktionen sind fest verankert, stören im Alltag aber nicht.

## Erledigt

| Nr. | Punkt | Commit |
|---|---|---|
| 1 | Demo-Modus entfernt, rote Funk-Leiste mit Abhilfe-Knopf, SOS zeigt ehrlich „wartet auf verbindung“ | ad262fa |
| 1b | Browser: Web Bluetooth zu OffGrid-Handys und LoRa-Modulen (Chrome/Edge), gelbe Leiste „verbinden“ | 43f4a2d |
| 2 | Neustartfest: getragene Nachrichten, Warteschlange (auch SOS), Lagekarte, Stimmen, Gefunden, Sicherheitsmeldungen als verschlüsseltes Abbild | 3df3ed1 |
| 3 | SOS mit Rückkanal: „von N geräten angezeigt“, „ich komme“ mit Zeit, antworten ohne Kontakt, Wiederholung alle 5 min mit Akku, „SOS beenden“ | 4102d1a |
| 4 | Abgleich beim Treffen: Bereichsabgleich statt Bloom-Filter, ohne Lücken, Wichtigstes zuerst, alte Versionen weiter bedient | d67253a |
| 5 | Bluetooth-Tempo: MTU 517, Turbo (Priorität + 2M) nur bei großen Übertragungen, Browser schreibt große Stücke, Anzeige „zuletzt x kB/s“ | 042ea58 |
| 6 | Akku: Takt nach Bedarf statt alle 100 ms, Funk im Hintergrund ausgewogen, Durchhalte-Modus mit Hinweis bei 20 %, Anzeige „takt: x/min“ | 1d395e9 |
| 7 | LoRa-Sendezeit: keine Fotos/Sprache über LoRa (ehrlicher Hinweis), Wiederholungen nach 30 s / 2,5 min / 10,5 min, Bremse im Modul, Zwischenspeicher fürs Handy, Anzeige „funkzeit x %“ | bb1f13c |
| 11 | Lesbarkeit: vier Schriftstufen (13/16/18/22), Kontrast mindestens 4,5:1, Tippflächen mindestens 48, Systemschrift bis 125 % (Schalter „große schrift“), Schalter „groß- und kleinschreibung“ in allen 6 Sprachen, SOS-Seite scrollt | f314524 |
| 12 | Sprache: „verschlüsselt“ statt e2e, „fälschungssicher“ statt signiert, Code statt Fingerabdruck, Mesh-Seite in Alltagssprache mit zugeklapptem Block „technik“, Schalter „technische angaben“, „hilfe“ unter ich (Hops, Mesh, LoRa, Sendezeit, OG-Pack …). Hops, Bytes und „mesh“ bleiben | 75cc690 |
| 12b | Peiler im Suchmodus: einmal im Kreis drehen (Körper schirmt ab), Richtungspfeil über den Kompass, Signalstärke mit dBm direkt darunter, beim Gehen „signal wird schwächer – richtung nochmal prüfen“ | 75cc690 (auf Geräten zu messen) |
| 13 | Zustellstatus: ~ wartet (nur auf diesem Handy, mit Satz was hilft) → > unterwegs (ein anderes Gerät hat sie, meldet der Kern) → >> angekommen → >>> gelesen; x nicht angekommen nach 24 h mit „nochmal senden“; ab 1 h unterwegs ein Hinweis; Antippen zeigt den Verlauf mit Uhrzeiten; Hilfe-Eintrag „Zustellung“ | bd55ce4 |
| 14 | Lage oben in der Chatliste – nur wenn etwas los ist (Notruf, Sicherheitsmeldung, Suche nach mir, eigenes SOS): verbunden?, Notruf in der Nähe, „meine Leute“ (in Sicherheit / braucht Hilfe / ohne Meldung, aufklappbar mit Namen), Knopf „ich bin in sicherheit“. Standardmäßig zugeklappt: eine leise Zeile („> lage !! 1 notruf in der nähe“), erst Antippen klappt auf. Im Alltag bleibt die Chatliste unverändert | 7e20eb4, zugeklappt: 5ce6590 |
| 14b | Internet als zusätzlicher Weg über 5 öffentliche Nostr-Relays (kein eigener Server), standardmäßig an, in „leise“/„unsichtbar“ immer aus: (1) eigene Chats übers Internet, Relay hält sie bis 24 h; (2) Brücke: ein Handy mit Internet trägt Post für seine Funk-Nachbarn hinaus und holt ihre Antworten; (3) Notruf, „in Sicherheit“, Suche gehen auch an alle in der Gegend (Gebietsmarke ~20 km). Fotos/Sprache auch über Mobilfunk, abschaltbar („nur im WLAN“). Anzeige „internet: 3 von 5 relays verbunden“, Schalter unter ich, Hilfe-Eintrag. Bluetooth-Warnleiste verschwindet, solange Internet trägt | 443d911 |
| 10 | Gruppen bis 16 Leute mit gemeinsamem Schlüssel (ohne Server): gründen unter *chats* („+gruppe“), einladen per Nachricht im 1:1-Chat mit „beitreten“ oder direkt nebeneinander (Code vergleichen, dann einladen). Jedes Mitglied darf einladen, der Gründer und Admins dürfen entfernen und Admins ernennen, jeder darf austreten; beim Entfernen bekommen alle anderen einen neuen Schlüssel. Jede Nachricht ist signiert und trägt eine laufende Nummer je Absender; fehlt etwas, holt das Handy es bis 7 Tage zurück von jedem Mitglied (Funk oder Internet). Fremde Handys und alte LoRa-Module tragen Gruppen-Nachrichten mit, ohne sie lesen zu können. Zustellstand „angekommen bei 3 von 5 · gelesen von 2 von 5“, Antippen zeigt, wer. Namen über den Blasen, Hilfe-Eintrag „Gruppe“ | 257caa8 |
| 8 | iPhone: iOS-Build in der CI (macOS, ohne Signatur, IPA als Artefakt), Installation über eigenen Mac mit Xcode (kostenloses Apple-Konto, 7 Tage). Bluetooth-Wiederherstellung (Restore-IDs), Verbinden auch mit Funden ohne Namen, doppelte Verbindungen werden aufgelöst. Mitteilung bei neuer Nachricht im Hintergrund (iPhone und Android, nicht in „unsichtbar“). Hinweis „App offen lassen“ unter *mesh* auf dem iPhone. Mindestens iOS 15 | e2e172c |
| P1 | Fehler aus der Gesamtprüfung im Dezember, Paket 1: Beim Treffen gehen getragene Nachrichten nicht mehr in der Sendebremse verloren; Vorrang „SOS“ gilt nur für echte Notrufe (Handy und LoRa-Modul); alte, wieder abgespielte Notrufe und Meldungen werden verworfen; Nachrichten von Handys mit vorgehender Uhr lassen sich lesen; keine Sicherung in iCloud/Google; keine Mitteilungen im Taschenrechner-Modus; Schnell-Löschen entfernt zuerst Schlüssel und Daten; iPhone-Schlüssel auch bei gesperrtem Bildschirm lesbar; sofort sichtbarer Start statt weißem Bild; unlesbare Dateien verhindern den Start nicht mehr | 025538d |
| P2 | Paket 2: Sparsamer speichern (eine Datei je Chat, nur Geändertes; Funkzustand höchstens einmal je Minute und nur nach einer echten Änderung, Eigenes sofort); Chats, Kontakte und Profil verschlüsselt, Taschenrechner-Code im Schlüsselbund, alte Daten stellen sich beim ersten Start um; Kontakte löschen und blockieren (Notrufe kommen immer an, der andere merkt nichts) | 314b5e1 |
| P3 | Paket 3, neues Funkformat: Häkchen nur noch mit Nachweis des echten Empfängers, Handys und LoRa-Module prüfen ihn, bevor sie löschen (+6 B je Nachricht); Bluetooth-Name wechselt stündlich (fest nur „verschüttet“), Handys weisen sich beim Verbinden aus, Fremde können Name und Logo eines Kontakts nicht mehr ändern; Internet mit täglicher Marke je Kontaktpaar; Stimmen auf der Lagekarte unterschrieben, „Von 7 bestätigt · 2 Kontakte“. Notrufe und „in Sicherheit“ gehen weiter zwischen alt und neu, normale Nachrichten nur zwischen neuen Versionen („Ältere Version, bitte aktualisieren“). LoRa-Module brauchen die neue Firmware | 9a6ac2c, 6ff0230 |
| P4 | Paket 4, Bauen und Aufräumen: Android mit festem Schlüssel (`tools/android_key.sh`), dadurch Updates ohne Datenverlust; ein Release *android* statt eines neuen je Push; Rust und Flutter in festen Versionen, auch aus Xcode; iPhone-App startet in der CI im Simulator, Texte für alle Erlaubnis-Fragen werden geprüft; LoRa-Abbilder nur bei Änderungen neu; wöchentliche Prüfung fremder Bausteine auf bekannte Lücken; Nachrichtenspeicher zählt mit statt jedes Mal alles zu summieren (rund 30-mal schneller bei 12 000 Nachrichten), Obergrenzen für Stimmen, Meldungen und gesehene Nachrichten; unbenutzte Texte und Symbolschriften entfernt | 1ac48fd |
| 9 | Kontakt per Link oder QR-Code, ohne sich zu treffen: Link teilen (WhatsApp, Mail, ausgedruckt), öffnen, einfügen, scannen oder aus einem Bild lesen; eigene Seite `/k/`, die ihn an App oder Browser-Version weitergibt; „neuen link machen“ macht alte ungültig; wer ihn benutzt, steht als „nicht geprüft“ da und lässt sich behalten oder blockieren | 723821e |
| 9b | Chat: auf Nachrichten antworten mit Zitat, Text kopieren, einzelne löschen, in allen Chats suchen, Chat stumm schalten (Notrufe melden sich immer), selbstlöschende Nachrichten (1 Stunde, 1 Tag, 1 Woche) auch in Gruppen. Antworten und Selbstlöschen brauchen auf beiden Seiten diese Version | 723821e |
| 9c | Sicherung und Umzug: verschlüsselte Datei mit Passwort, einspielen bei der Einrichtung oder unter *einstellungen*. Name, Kontakte, Gruppen, Chats, Einstellungen und der verschickte Link bleiben | 723821e |
| K | Karte und Menü neu (nach Entwurf): Karte mit Häusern, Straßennamen, Flächen und vielen Stellen, gut lesbar; das eigene Land mit allen Straßen (Deutschland ~245 MB), automatisch angeboten; neues Paketformat; Legende. Einstellungen in einem eigenen Menü, *karte*, *mesh* und *ich* aufgeräumt | d5b251b, 0d9d10d |
| S | Kartensuche ohne Netz: Orte, Straßen und Stellen in den geladenen Karten, „in der nähe“ mit Entfernung, Treffer an Kontakte schicken, fehlende Umgebungskarte gleich laden. Repo unter GPL-3.0-or-later; das iPhone fragt in allen 6 Sprachen nach Erlaubnissen | 168a5d7 |
| T | Standort für eine Weile teilen: 15 min bis 8 h, mit Kontakt oder Gruppe, nur die neueste Position, auch mit dem Handy in der Tasche, über LoRa höchstens alle 5 min | (dieser Stand) |

## Offen, in vorgeschlagener Reihenfolge

Vereinbarte Reihenfolge: 15 (Einrichtung in 30 Sekunden) → Meshtastic im Browser.
Nicht mehr geplant: 10b (offener Lagekanal), 16 (Barrierefreiheit), 17 (Feldtest-Modus), MeshCore-Weg.

### Stufe 1 – lebenswichtig

Erledigt (Punkte 1–3).

### Stufe 2 – Leistung, Datenrate, Akku

Erledigt (Punkte 6–7). Später: LBT+AFA für mehr Sendezeit (braucht echte Hardware und eine Prüfung der Regeln).

### Stufe 3 – Bedienung und Optik

Erledigt: Punkte 11–14 und 14b.

**15. Einrichtung in 30 Sekunden**
- Erledigt (Teil): Die vorgetäuschte Kartenauswahl ist entfernt. Die Einrichtung ist jetzt Sprache, Name und
  (überspringbar) eine echte Offline-Karte für die eigene Gegend.
- Offen: Eine Liste „Vorbereiten“, solange Internet da ist: Kontakte, Karte, Gruppe, Testnachricht.

**Offline-Karten – erledigt**
- Die App erkennt den Ort ohne Netz (Land, Bundesland, Kontinent aus Natural Earth; der Ortsname kommt aus
  der Kachel am Standort) und bietet gestaffelt an: Umgebung (~20 km, alle Straßen und Wege), Region
  (Bundesland), Land, und einzelne Länder des Kontinents grob zum Anklicken. Für alle Länder gleich.
- Quelle: OpenFreeMap (OpenStreetMap), auf dem Handy umgewandelt; nur im WLAN, Mobilfunk per Schalter;
  fortsetzbar nach Abbruch und Neustart. Bei der Einrichtung und unter *Karte → [ Karten ]*.
- Weitergabe von Handy zu Handy über WLAN/Hotspot (Webserver von „App weitergeben“). Details: PROTOKOLL 8.2–8.4.
- Abweichung: **nicht über Bluetooth**. Pakete sind Megabytes groß, das Mesh trägt ~50 KB je Inhalt. Kein
  automatisches Anbieten, keine Signatur, Weitergabe nicht fortsetzbar.
- Noch auf echten Handys zu testen: Download im WLAN, Weitergabe im Hotspot (Android ↔ Android, iPhone ↔ Android).

### Stufe 4 – mehr Menschen erreichen

**14b – Grenzen, später angehen**
- Das Relay sieht die IP-Adresse, die ungefähre Gegend und kann erkennen, welche Geräte einander schreiben
  (nicht Name, nicht Inhalt; PROTOKOLL.md, 6.5). Später: Marken aus dem gemeinsamen Geheimnis zweier
  Kontakte; wählbar Tor/eigenes Relay.
- Brücke trägt nur für direkte Funk-Nachbarn; weiter entfernte Knoten erreichen das Internet nur über
  gelernte Wege.
- Ohne Vordergrund-Dienst hält das Betriebssystem die Websockets im Hintergrund nicht offen.

**8 – Grenzen, später angehen**
- Zwei iPhones, die beide im Hintergrund sind, finden sich kaum (iOS wirbt dann ohne Namen); ein
  Android-Handy oder ein LoRa-Modul in der Nähe überbrückt.
- Ohne Vordergrund-Dienst brechen die Internet-Verbindungen im Hintergrund ab.
- TestFlight (Apple-Entwicklerkonto) kommt später.

**9. Kontakt per Code/QR ohne Nähe**
- Vorschlag: Den Schlüssel vorher über jeden Messenger teilen können. Aufwand: klein.

**10 – Grenzen, später angehen**
- Ein entferntes Mitglied hat alte Nachrichten noch, bis sein Handy den neuen Schlüssel kennt; es kann
  sie nicht mehr lesen, sobald es den Schlüsselwechsel bekommt, nur was es vorher schon hatte.
- Nachholen geht nur bis 7 Tage und höchstens 4 MB je Gruppe; ältere Lücken bleiben.
- Zwei Admins, die gleichzeitig entfernen, erzeugen zwei Schlüssel; der kleinere gewinnt, das
  Entfernen beider gilt.

**Meshtastic im Browser**
- Den Meshtastic-Weg zusätzlich über Web Bluetooth anbieten. Die Handys können es schon.

### Laufend

**Weiterhin geplant (aus früheren Absprachen)**
- Test auf echter Hardware: Handys, Heltec V3, XIAO S3 + Wio-SX1262, Meshtastic-Gerät.

## Auf echten Geräten prüfen

**Punkt 5 (Bluetooth-Tempo)**
1. Zwei Android-Handys mit der alten Version: Kontakt hinzufügen, ein Foto (Punktbild, groß) schicken.
   Beim Empfänger unter *mesh* bei der Verbindung „zuletzt x kB/s“ ablesen. Dreimal, Mittelwert notieren.
2. Dasselbe mit der neuen Version. Im Protokoll (*mesh*, unten) muss „turbo an … 2M“ und nach ein paar
   Sekunden „turbo aus“ stehen. Fehlt „2M“, kann eines der Handys kein 2M-PHY.
3. Browser (Chrome) mit einem Handy verbinden und ein Foto vom Browser schicken: Rate beim Handy ablesen,
   vorher/nachher vergleichen.
4. Akku: eine Stunde verbunden mit nur Textnachrichten, alte und neue Version vergleichen (soll gleich sein).

**Punkt 6 (Akku)**
1. Zwei gleiche Android-Handys voll laden, beide mit der neuen Version, beide Bluetooth an, ein Kontakt
   zueinander. Abends den Akkustand notieren.
2. Handy A normal, Handy B mit *einstellungen → mitteilungen & akku* → durchhalte-modus. Beide über Nacht (8 h) liegen lassen,
   Bildschirm aus, App im Hintergrund. Alle 2 h eine Textnachricht von einem dritten Handy schicken.
3. Morgens Akkustand notieren und den Verbrauch pro Stunde ausrechnen. Kommen alle Nachrichten an?
   Wie spät (Zeit in der Blase)?
4. Zum Vergleich einmal mit der alten Version (Branch `sicherung-2026-12-09`) wiederholen.
5. Unter *mesh* „takt: x/min“ ablesen: sichtbar ohne Verkehr etwa 30, im Durchhalte-Modus etwa 2.

**Punkt 7 (LoRa-Sendezeit)**
1. Zwei Module mit der neuen Firmware flashen, je ein Handy verbinden; die Handys so weit auseinander,
   dass sie sich nicht per Bluetooth sehen.
2. Ein Foto schicken: Unter dem Foto steht „geht nicht über lora – wartet auf bluetooth oder wlan“,
   auf dem Display bleibt „funkzeit“ unverändert. Unter *mesh* beim Modul „lora · funkzeit …“ ablesen.
3. 20 Textnachrichten schicken: alle kommen an, „funkzeit“ steigt sichtbar, aber nur um wenige Prozent.
4. Bei Handy B Bluetooth aus, von A drei Texte schicken, nach 5 min Bluetooth wieder an: Die Texte kommen
   sofort aus dem Zwischenspeicher von Modul B. Gleich nach dem Verbinden zeigt *mesh* beim Modul
   „3 aufgehoben“ (bis zum nächsten Stand nach 30 s).
5. Handy B ganz aus, eine Nachricht schicken, nach 9 min wieder an: Die Wiederholung nach 10,5 min
   erreicht es.

**Punkt 11 (Lesbarkeit)**
1. Am Handy die Systemschrift auf die größte Stufe stellen: Die App wird höchstens 125 % groß,
   nichts ragt aus dem Bild, SOS-Seite und *ich* lassen sich bis unten scrollen.
2. Unter *einstellungen → darstellung* „große schrift (125 %)“ an: gleich groß wie eben, auch bei normaler Systemschrift.
3. „groß- und kleinschreibung“ an: alle Texte normal geschrieben, auch nach einem Neustart der App.
4. Draußen bei Sonne: Sind graue Texte (Zeiten, Hinweise) noch lesbar?

**Punkt 12b (Peiler)**
1. Handy A in den Verschüttet-Modus, irgendwo ablegen (zuerst im Freien, später hinter einer Wand).
   Mit Handy B 15–20 m entfernt *!sos* → *orten* öffnen.
2. „richtung bestimmen“, Handy vor die Brust, langsam einmal drehen (etwa 20 s). Zeigt der Pfeil
   ungefähr zu A? Fünfmal von verschiedenen Stellen, Abweichung grob schätzen (Viertel, Achtel).
3. In Pfeilrichtung gehen: Die dBm-Zahl unter dem Pfeil muss steigen. Absichtlich falsch abbiegen:
   Nach wenigen Sekunden kommt „signal wird schwächer – richtung nochmal prüfen“.
4. Mit Hülle, ohne Hülle und flach gehalten wiederholen; Kompass vorher mit einer Acht kalibrieren.
5. Notieren: Wie oft „keine klare richtung“? Ab welcher Entfernung wird es zuverlässig?

**Punkt 13 (Zustellstatus)**
1. Handy A allein (B aus): Nachricht an B senden. Sie zeigt „~ wartet“ und darunter den Satz,
   was hilft. Bluetooth aus: Der Satz sagt das.
2. Handy C (Relais) einschalten, B bleibt aus: Nach wenigen Sekunden „> unterwegs“.
3. B einschalten: „>> angekommen“, nach dem Öffnen „>>> gelesen“. Nachricht antippen: Verlauf
   mit Uhrzeiten.
4. Nur LoRa-Modul verbunden, Foto senden: bleibt „~ wartet“ mit dem LoRa-Hinweis.

**Punkt 14 (Lage)**
1. Alltag: In der Chatliste erscheint kein Lage-Block.
2. Handy B sendet einen Notruf oder „ich bin in sicherheit“: Auf A erscheint oben nur eine leise
   Zeile „> lage …“. Antippen klappt die drei Zeilen auf; „meine leute“ antippen zeigt die Namen.
3. „v lage“ antippen: wieder zugeklappt.
4. „ich bin in sicherheit“ führt zur Seite „Sicher“; nach dem Senden steht dort „in sicherheit gemeldet … · ändern“.

**Punkt 10 (Gruppen)**
1. A, B, C sind Kontakte. A tippt unter *chats* „+gruppe“, gibt einen Namen ein, wählt B und C:
   Die Gruppe steht oben in der Chatliste, bei B und C kommt im 1:1-Chat „einladung in eine gruppe“.
2. B tippt „beitreten“: Die Gruppe öffnet sich. A schreibt: unter der Blase „angekommen bei 1 von 2“,
   nach dem Öffnen bei B „gelesen von 1 von 2“. Antippen zeigt, wer sie hat.
3. C erst nach einer Stunde beitreten lassen (B dazwischen aus): C bekommt die älteren Nachrichten
   nachgeliefert, an der richtigen Stelle einsortiert.
4. Ein viertes Handy D (kein Mitglied) zwischen A und C: Nachrichten kommen über D an, D sieht nichts.
5. A (Gründer) macht B zum Admin; B entfernt C: C sieht „du bist nicht mehr in dieser gruppe“,
   bekommt nichts Neues mehr; A und B schreiben weiter.
6. Neben jemandem, der noch kein Kontakt ist: Gruppe → einladen → Person in der Nähe → Code vergleichen → Einladung kommt an.
7. Ein Mitglied ganz ohne Funk, aber mit Internet: Gruppen-Nachrichten kommen trotzdem an.

**Punkt 8 (iPhone)**
1. Auf dem Mac `app/` öffnen, App aufs iPhone spielen (siehe README). Erster Start: Bluetooth- und
   Mitteilungs-Erlaubnis werden gefragt. Unter *mesh* steht der gelbe Hinweis „App offen lassen“.
2. iPhone (App offen) und Android-Handy nebeneinander: finden sich, Kontakt hinzufügen, Nachrichten hin und
   zurück, Foto. Unter *mesh* genau eine Verbindung (nicht zwei).
3. iPhone-App in den Hintergrund (Home), Android schickt eine Nachricht: Mitteilung auf dem iPhone mit
   Absender und Text. App öffnen: Mitteilung verschwindet.
4. Dasselbe in einer Gruppe: Titel ist der Gruppenname, Text „Name: …“. Notruf vom Android: Mitteilung „S O S“.
5. Schutzmodus „unsichtbar“: keine Mitteilungen.
6. iPhone gesperrt 10 min liegen lassen, dann Nachricht vom Android: kommt sie an (Wiederherstellung)?
7. Zwei iPhones: beide offen → finden sich; eins im Hintergrund → finden sich (langsamer); beide im
   Hintergrund → notieren, ob überhaupt.
8. Android im Hintergrund: Mitteilung bei neuer Nachricht (zusätzlich zur leisen Dienst-Benachrichtigung).

**Punkt 14b (Internet)**
1. Zwei Handys treffen sich per Bluetooth, fügen sich als Kontakt hinzu. Dann ein Handy weit weg
   (oder Bluetooth aus): Nachricht geht trotzdem raus, „>> angekommen“ kommt zurück.
2. Empfänger offline (Flugmodus), Nachricht senden, nach 10 min wieder online: sie kommt an.
3. Mesh-Seite: „internet: x von 5 relays verbunden“; unter technik die Relays mit Zustand.
4. Schutzmodus „leise“: Zeile wird „internet aus“, Technik zeigt alle Relays „aus“.
5. Mobilfunk, Schalter „fotos und sprache auch über mobilfunk“ aus: Foto bleibt „~ wartet“ bis WLAN
   oder Bluetooth; Text geht sofort.
6. Brücke: A (kein Internet) – Bluetooth – B (Internet) … C weit weg (Internet): A schreibt C, C antwortet.
7. Notruf mit Position: ein Handy mit Internet im Umkreis ~20 km ohne Funkkontakt sieht ihn.

**P1 (Fehler aus der Gesamtprüfung)**
1. iPhone: App über die vorhandene Version spielen. Name, Kontakte und Chats sind noch da. Beim Start ist
   sofort der dunkle Startbildschirm zu sehen, kein weißes Bild.
2. iPhone neu starten, einmal entsperren, wieder sperren, vom Android schreiben: Kommt die Nachricht an?
3. Taschenrechner-Modus an, App in den Hintergrund, vom anderen Handy schreiben: keine Mitteilung. Nach dem
   Code ist die Nachricht im Chat.
4. Schnell-Löschen bei laufender Verbindung: sofort nichts mehr zu sehen, dann die Einrichtung.

**P2 (Speichern, Verschlüsselung, Kontakte)**
1. App über die vorhandene Version spielen: Name, Kontakte, Gruppen und alle Chats sind noch da. War der
   Taschenrechner-Modus an, geht der alte Code weiter.
2. Nachricht senden und die App sofort hart beenden (aus der App-Übersicht wischen): Nach dem Start ist sie noch da
   und geht raus.
3. Auf Handy A B blockieren, B schreibt: Bei A kommt nichts, bei B bleibt „unterwegs“. B ruft SOS: A sieht ihn.
   Zulassen, B schreibt: kommt an.
4. Auf A B löschen, B schreibt: nichts. B wieder hinzufügen: leerer Chat, Nachrichten kommen an.

**P3 (neues Funkformat)**
1. Nur Handy A aktualisieren, B bleibt alt: Bei A steht unter *mesh* bei B „Ältere Version, bitte aktualisieren“, eine
   Nachricht bleibt auf „wartet“. B ruft SOS: A sieht ihn und kann „ich komme“ schicken, B sieht es. Umgekehrt genauso.
2. B aktualisieren: Kontakte und Chats sind noch da, Nachrichten und Häkchen gehen in beide Richtungen.
3. Beide Handys über eine volle Stunde nebeneinander lassen (auch einmal gesperrt): Danach steht jeder nur einmal
   unter *mesh*, Nachrichten kommen an. Bluetooth und WLAN an, auch iPhone mit Android.
4. LoRa-Module neu flashen, zwei Handys ohne Bluetooth-Kontakt über LoRa: Nachricht, „angekommen“, „gelesen“.
5. Internet: A und B nur über Internet, dann ein Handy ohne Internet neben einem mit Internet: Nachricht und Antwort.
6. Lagekarte: Punkt setzen, ein Kontakt bestätigt: „Von 2 bestätigt · 1 Kontakt“.
7. Meshtastic (falls vorhanden): kurze Nachricht und SOS zwischen zwei neuen Versionen.

**P4 (Android-Updates)**
1. Schlüssel anlegen und bei GitHub hinterlegen (`bash tools/android_key.sh`), danach den Lauf *android* einmal
   starten. Im Release steht „Fester Schluessel“.
2. Alte App ein letztes Mal löschen, neue installieren, Kontakt und Nachricht anlegen.
3. Nächsten Bau darüber installieren: Name, Kontakte und Chats sind noch da.

**Punkt 9 (Kontakt-Link)**
1. Zwei Handys, die sich nie getroffen haben, beide mit Internet: A teilt den Link über einen Messenger, B tippt ihn an,
   dann „in offgrid öffnen“. Einmal mit laufender, einmal mit beendeter App, auf iPhone und Android.
2. B schreibt: Bei A erscheint B mit Name, „hat deinen kontakt-link benutzt“ und die Nachricht; bei B „>> angekommen“.
3. QR-Code vom Bildschirm und von Papier scannen, auch aus einem Bildschirmfoto.
4. A ist zwei Tage aus: Nachricht und Vorstellung kommen danach an.
5. „Neuen link machen“, C versucht den alten: Bei A kommt nichts an.
6. Taschenrechner-Modus an, Link antippen: Es bleibt der Taschenrechner, erst nach dem Code kommt die Frage.

**Punkt 9b (Chat)**
1. Antworten mit Zitat, auch auf Foto und Sprache, 1:1 und in der Gruppe; Zitat antippen springt zur Stelle.
2. Löscht nach 1 Stunde: verschwindet auf beiden Handys, auch wenn die App zu war.
3. Eigene wartende Nachricht löschen, dann den anderen in die Nähe holen: Sie kommt nicht an.
4. Chat stumm: keine Mitteilung bei Nachrichten, wohl aber beim Notruf.

**Punkt 9c (Sicherung)**
1. Sicherung auf dem alten Handy speichern und an eine andere App geben (Dateien, Drive, Mail), auf dem neuen einspielen:
   iPhone → Android und umgekehrt. Name, Kontakte, Gruppen und Chats sind da, Nachrichten gehen in beide Richtungen.
2. Zwischen Sicherung und Umzug noch in die Gruppe schreiben: Danach fehlt keine Nachricht und keine ist doppelt.
3. Falsches Passwort und irgendeine andere Datei: verständliche Meldung, nichts wird gelöscht.

**K (Karte und Menü)**
1. Unter *einstellungen → offline-karten* alte Karten einmal aktualisieren: Danach stehen Straßennamen und Häuser da.
2. *karte* öffnen: Hinweis „genaue karte fehlt: deutschland“, laden im WLAN (~245 MB), App zwischendurch schließen: Es
   geht weiter. Danach ist überall im Land jede Straße zu sehen, auch im Flugmodus.
3. Verschieben und Zoomen mit zwei Fingern läuft flüssig (auch mit Punktraster), auf dem ältesten Handy zuerst.
4. In einem anderen Land bietet die Karte dessen genaue Karte an; „x“ blendet das für dieses Land aus.

**S (Kartensuche)**
1. Mit geladener Umgebung *karte → suchen* öffnen: „in der nähe“ steht sofort da und stimmt mit der Wirklichkeit überein.
2. Mit der Deutschland-Karte suchen: Wie lange steht „karten werden durchgesehen …“ beim ersten Mal da?
3. Straße im Nachbarort mit Ortsnamen suchen, Treffer an den anderen schicken; dort antippen, die Karte geht auf.

**T (Standort teilen)**, beide Handys mit der neuen Version
1. Für 15 min teilen und mit dem Handy in der Tasche losgehen: Kommt auf dem anderen Handy jede Minute eine neue Position an?
   iPhone und Android je einmal; beim iPhone zeigt der Bildschirmrand, dass der Standort benutzt wird.
2. Wie viel Akku kostet eine Stunde?
3. „beenden“ und „unsichtbar“ probieren: Die Position verschwindet beim anderen, sobald er wieder erreichbar ist.
4. Nur mit LoRa dazwischen: höchstens alle 5 min ein neuer Stand.

## Nächster Schritt

Punkte 8 und 9 auf Geräten testen (siehe oben). Danach 15 und Meshtastic im Browser.
