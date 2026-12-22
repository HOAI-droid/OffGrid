import 'strings.dart';

class SDe implements S {
  const SDe();
  @override
  Lang get lang => Lang.de;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'Zurück';
  @override
  String get backBtn => '[ Zurück ]';
  @override
  String get send => 'Senden';
  @override
  String get ok => 'OK';
  @override
  String get close => 'Schließen';
  @override
  String get you => 'Du';
  @override
  String get none => 'Keine';
  @override
  String get chat => 'Chat';
  @override
  String get searchingGps => 'Suche GPS ...';
  @override
  String get noGps => 'Kein GPS';
  @override
  String get noGpsLong => 'Kein GPS: Standort erlauben und draußen versuchen';
  @override
  String hops(int n) => '$n Hop${n == 1 ? '' : 's'}';
  @override
  String get now => 'Jetzt';
  @override
  String inMin(int m) => 'In $m min';
  @override
  String inHours(int h) => 'In $h h';
  @override
  String agoMin(int m) => 'Vor $m min';
  @override
  String agoHours(int h) => 'Vor $h h';
  @override
  List<String> get compass => const ['N', 'NO', 'O', 'SO', 'S', 'SW', 'W', 'NW'];
  @override
  String get nearYou => 'Bei dir';
  @override
  String fromYou(String dist, String dir) => '$dist $dir von dir';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'Messenger ohne Netz';
  @override
  String get bootKeys => 'Schlüssel Ed25519/X25519';
  @override
  String get bootPack => 'OG-Pack 1 (Kontext-Mix)';
  @override
  String get bootReady => 'Bereit';
  @override
  String get bootOn => 'An';
  @override
  String get bootSlogan => 'Kein Netz? Kein Problem.';
  @override
  String get startApp => 'App starten';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 Chats', '2 Karte', '3 Mesh', '4 Ich'];
  @override
  String get sosSemantic => 'Notruf';
  @override
  String get sosReceived => 'Notruf empfangen';
  @override
  String get tap => 'Antippen';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n Kontakt${n == 1 ? '' : 'e'}';
  @override
  String get noContacts => 'Noch keine Kontakte.';
  @override
  String get noContactsHint => 'Trefft euch, öffnet beide OffGrid und\nfügt euch unter 3 Mesh hinzu.';
  @override
  String get whoNearby => '[ Wer ist in der Nähe? ]';
  @override
  String get typing => 'Schreibt ...';
  @override
  String get noMessage => 'Noch keine Nachricht';
  @override
  String chatWith(String name, int unread) => 'Chat mit $name${unread > 0 ? ', $unread ungelesen' : ''}';
  @override
  String get receiptLegend => '~ Wartet  > unterwegs  >> angekommen  >>> gelesen  x nicht angekommen';
  @override
  List<String> get receipts => const ['Wartet', 'Unterwegs', 'Angekommen', 'Gelesen', 'Nicht angekommen'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'Keine Sensoren verfügbar';
  @override
  String get sendFailed => 'Senden fehlgeschlagen';
  @override
  String get stickerSem => 'Sticker';
  @override
  String get attachSem => 'Anhang';
  @override
  String get messageHint => 'Nachricht eintippen...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars Zeichen -> OG-Pack $packed b -> Funk $air b';
  @override
  List<String> get stickerNames => const [
        'Winken', 'Daumen hoch', 'Danke', 'Lachen', 'Traurig', 'Herz', 'Umarmen', 'Egal', 'Müde', 'Baff', 'Cool', 'Hm?', //
        'Unterwegs', 'Zelt', 'Feuer', 'Essen', 'Wasser', 'Kaffee', 'Warten', 'Zuhause', 'Auto', 'Fahrrad', 'Hier lang', 'Berg', //
        'Sonne', 'Regen', 'Gewitter', 'Schnee', 'Nacht', 'Baum', 'Funk', 'Akku leer', 'Netz', 'SOS', 'Erste Hilfe', 'Bis bald',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'ASCII-Foto';
  @override
  String get position => '[*] Position';
  @override
  String get onMap => '> Auf der Karte';
  @override
  String get onMapSem => 'Auf der Karte zeigen';
  @override
  String get meetTitle => '>> Treffpunkt';
  @override
  String get noName => '(Ohne Namen)';
  @override
  String get sensors => '[~] Sensoren';
  @override
  String get battery => 'Akku';
  @override
  String get pressure => 'Luftdruck';
  @override
  String get altitude => 'Höhe';
  @override
  String get temperature => 'Temperatur';
  @override
  String get humidity => 'Feuchte';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'Foto ${w}x$h · $levels Stufen${color ? ' · Farbe' : ''}';
  @override
  String get unknownContent => '[Inhalt, den diese Version nicht kennt]';
  @override
  String get poll => '? Umfrage';
  @override
  String answerSem(String o) => 'Antwort $o';
  @override
  String get tapToVote => 'Antippen zum Abstimmen';
  @override
  String votes(int n) => '$n Stimme${n == 1 ? '' : 'n'}';
  @override
  String get stop => '[ Stopp ]';
  @override
  String get playSem => 'Sprachnachricht abspielen';
  @override
  String voiceInfo(String secs) => 'Sprache $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  Notfall', '[*] Position', '>> Treffpunkt', '?  Umfrage', '#  Foto', ')) Sprache', '~  Sensoren'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'Umfrage';
  @override
  String get question => 'Frage';
  @override
  String answer(String letter) => 'Antwort $letter';
  @override
  String get addAnswer => '+ Antwort';
  @override
  String get meetHere => 'Treffpunkt hier';
  @override
  String get meetHint => 'Name, z. B. Nordtor';
  @override
  String at(String time) => 'Um $time';
  @override
  String get photoAscii => 'Foto als ASCII';
  @override
  String get colorOn => 'Farbe an';
  @override
  String get colorOff => 'Farbe aus';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h Zeichen · $bytes b auf dem Funk';
  @override
  String get photoBig => 'Groß: besser über Bluetooth/WLAN';
  @override
  String get voiceTitle => 'Sprachnachricht';
  @override
  String get voiceIntro => 'Max. 30 s · Codec2 1200 Bit/s (150 b pro Sekunde)';
  @override
  String recording(int secs) => '● Aufnahme  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b auf dem Funk';
  @override
  String get noMic => 'Kein Mikrofon-Zugriff';
  @override
  String get recStart => '[ Aufnahme starten ]';
  @override
  String get listen => '[ > Anhören ]';
  @override
  String get photo => 'Foto';
  @override
  String get camera => '[ Kamera ]';
  @override
  String get gallery => '[ Galerie ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[Position]';
  @override
  String get sumMeet => '[Treffpunkt]';
  @override
  String get sumPoll => '[Umfrage]';
  @override
  String get sumVote => '[Stimme]';
  @override
  String get sumSensors => '[Sensoren]';
  @override
  String get sumPhoto => 'Foto';
  @override
  String sumVoice(int secs) => '[Sprache $secs s]';
  @override
  String get sumContent => '[Inhalt]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> Karte';
  @override
  String get loadingMap => 'Lade Karte ...';
  @override
  String get zoomIn => 'Hineinzoomen';
  @override
  String get zoomOut => 'Herauszoomen';
  @override
  String get toMe => 'Zu mir';
  @override
  String get meetDefault => 'Treffpunkt';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! Notruf';
  @override
  String get sosSendSem => 'Notruf senden, lange drücken';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'Gesendet\n\nNochmal:\nlange drücken';
  @override
  String get sentNoPos => 'Gesendet an alle – ohne Position (kein GPS)';
  @override
  String sentPos(String acc) => 'Gesendet an alle · Position ±$acc';
  @override
  String sosInNet(int n) => 'Notrufe im Netz: $n';
  @override
  List<String> get sosCodes => const ['Hilfe', 'Verletzt', 'Medizinisch', 'Verirrt', 'Feuer', 'Wasser/Essen', 'Verschüttet'];
  @override
  String get unknown => 'Unbekannt';
  @override
  String get positionUnknown => 'Position unbekannt';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> Ich';
  @override
  String get name => 'Name';
  @override
  String get renameSem => 'Name ändern';
  @override
  String logoInfo(String style, String v) => 'Logo: $style · V$v · 2 b, einmal übertragen';
  @override
  String get logoStyle => 'Logo-Stil';
  @override
  List<String> get logoNames => const [
        'Orb', 'Puls', 'Kristall', 'Blüte', 'Spirale', 'Moire', //
        'Planet', 'Auge', 'Flamme', 'Stern', 'Welle', 'Waben',
      ];
  @override
  String get newVariant => '[ # Neue Variante ]';
  @override
  String get appearance => 'Darstellung';
  @override
  String accentSem(String n) => 'Akzentfarbe $n';
  @override
  List<String> get accentNames => const ['Phosphor', 'Amber', 'Cyan', 'Magenta', 'Eis'];
  @override
  String get animation => 'Animation';
  @override
  String get scanlines => 'Scanlines';
  @override
  String get language => 'Sprache';
  @override
  String get languageAuto => 'Wie das Handy';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'Funk';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'Gesendet: $frames Pakete ($sent) · für andere aufbewahrt: $stored';
  @override
  String get logTitle => 'Protokoll';
  @override
  String get searching => 'Suche';
  @override
  String get nearbyHint => 'Andere Handys mit OffGrid\nerscheinen hier (Bluetooth an oder im selben\nWLAN / Hotspot, App offen).';
  @override
  String get contactHint => 'Vergleicht beim Hinzufügen den Code auf beiden Handys. Stimmt er, seid ihr wirklich verbunden.\n'
      'Beide müssen einander hinzufügen. Danach geht es auch über andere Handys (Mesh).';
  @override
  String get addContact => '+ Kontakt';
  @override
  String addTitle(String handle) => '> $handle hinzufügen?';
  @override
  String addBody(String fp, String name, String mine) => 'Vergleicht den Code.\n'
      'Auf dem anderen Handy muss stehen:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (du)\n\n'
      'Stimmt es nicht, ist es jemand anderes.';
  @override
  String get cancel => 'Abbrechen';
  @override
  String get matches => 'Stimmt';
  @override
  String get wifi => 'WLAN';
  @override
  String lastRate(String r) => 'Zuletzt $r';
  @override
  String get enduranceToggle => 'Durchhalte-Modus';
  @override
  String get enduranceInfo => 'Funk sparsamer (seltener suchen und senden), keine Animationen, App wacht seltener auf. Nachrichten kommen etwas später an. Für lange Stunden ohne Strom.';
  @override
  String get enduranceOn => 'Durchhalten';
  @override
  String get enduranceHint => 'Akku knapp – Durchhalte-Modus einschalten?';
  @override
  String get switchOn => 'Einschalten';
  @override
  String wakesPerMin(int n) => 'Aufwachen: $n× pro Minute';
  @override
  String loraState(int airtime, int queued, int held) => 'Funkmodul verbunden · Sendezeit $airtime % genutzt · $queued Nachrichten warten · $held für dich aufbewahrt';
  @override
  String get notOverLora => 'Geht nicht über LoRa – wartet auf Bluetooth oder WLAN';
  @override
  String get bigText => 'Große Schrift (125 %)';
  @override
  String get normalCaseToggle => 'Groß- und Kleinschreibung';
  @override
  String get noWifi => 'Kein WLAN. Router oder Hotspot eines Handys an,\nbeide Handys im selben Netz.';
  @override
  String myAddress(String a) => 'Meine Adresse  $a\n'
      'Handys im selben WLAN finden sich von selbst.\n'
      'Sonst: Adresse des anderen Handys eingeben.';
  @override
  String get connect => 'Verbinden';
  @override
  String get connected => 'Verbunden';
  @override
  String get unreachable => 'Nicht erreichbar. Selbes WLAN? Adresse richtig?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'An', 'Aus', 'Nicht erlaubt', 'Nicht vorhanden'];
  @override
  String status(String ble, String wifi, int near) => 'Bluetooth $ble$wifi · $near in der Nähe';
  @override
  String get wifiNoNet => 'WLAN: kein Netz';
  @override
  String get wifiDirect => 'WLAN direkt';
  @override
  String get mtInfo => 'Ein Meshtastic-Funkgerät koppeln: SOS, „Ich bin in Sicherheit“, Suche und kurze Nachrichten gehen dann auch über das Meshtastic-Netz, im eigenen Kanal „OffGrid“. Dafür richtet die App auf dem Gerät einen freien Kanal-Platz ein. Andere Meshtastic-Geräte leiten weiter, ohne mitzulesen.';
  @override
  String get mtScan => '[ Geräte suchen ]';
  @override
  String get mtStop => '[ Suche stoppen ]';
  @override
  String get mtNone => 'Noch kein Gerät gefunden. Bluetooth am Funkgerät an?';
  @override
  String mtStatus(int state, String n, int s) => ['Getrennt', 'Verbinde mit $n ... (PIN steht auf dem Display, sonst 123456)', 'Lese Einstellungen von $n ...', 'Verbunden: $n · Kanal OffGrid (Platz $s)', '$n: alle 8 Kanal-Plätze belegt. Einen in der Meshtastic-App frei machen.'][state];
  @override
  String mtStats(int a, int b, int c) => 'Gesendet $a · Empfangen $b · Gebremst $c';
  @override
  String get mtForget => 'Trennen';
  @override
  String logStarted(String h, String adv) => 'Gestartet als $h ($adv)';
  @override
  String logContact(String h) => 'Kontakt: $h';
  @override
  String logHello(String h) => 'Hallo von $h';
  @override
  String logSos(String h) => '!SOS von $h';
  @override
  String logConnecting(String n) => 'Verbinde mit $n';
  @override
  String logWifiConnecting(String a) => 'Verbinde per WLAN mit $a';
  @override
  String logWifiUnreachable(String a) => 'WLAN: $a nicht erreichbar';
  @override
  String logLink(int link, bool me, int chunk) => 'Verbindung $link (${me ? 'ich' : 'Gegenseite'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'Verbindung $link getrennt';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> Einrichtung';
  @override
  String get yourName => 'Dein Name';
  @override
  String get nameHint => 'Z. B. Anna';
  @override
  String get done => '[ Fertig ]';
  @override
  String get viewDots => 'Punkte';
  @override
  String get viewAscii => 'ASCII';
  @override
  String get contrast => 'Kontrast';
  @override
  String get brightness => 'Helligkeit';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Notfallbausteine';
  @override
  String get phraseHint => 'Kommt beim Empfänger in seiner Sprache an';
  @override
  List<String> get phraseCats => const ['Lage', 'Brauchen', 'Gesundheit', 'Gefahr', 'Antwort'];
  @override
  String get phraseUnknown => 'Baustein';
  @override
  String phrasePicked(int n, int b) => '$n/8 gewählt · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'Mir geht es gut',
        2: 'Wir sind # Personen',
        3: '# Verletzte',
        4: '# Kinder dabei',
        5: 'Brauche Hilfe',
        6: 'Ich bleibe hier',
        7: 'Wir gehen weiter',
        8: 'Bin auf dem Weg zu dir',
        9: 'Warte am Treffpunkt',
        10: 'Akku noch # %',
        11: 'Eingeschlossen, komme nicht raus',
        12: 'Habe meine Gruppe verloren',
        20: 'Brauchen Wasser',
        21: 'Brauchen Essen',
        22: 'Brauchen Medikamente',
        23: 'Brauchen einen Arzt',
        24: 'Brauchen eine Unterkunft',
        25: 'Brauchen Decken, warme Kleidung',
        26: 'Brauchen Strom zum Laden',
        27: 'Brauchen Transport',
        28: 'Brauchen Babynahrung, Windeln',
        40: 'Starke Blutung',
        41: 'Knochenbruch',
        42: 'Atemnot',
        43: 'Jemand ist bewusstlos',
        44: 'Schwangere dabei',
        45: 'Braucht Dauermedikament (z. B. Insulin)',
        46: 'Verbrennungen',
        60: 'Feuer',
        61: 'Wasser steigt',
        62: 'Einsturzgefahr',
        63: 'Straße gesperrt',
        64: 'Gasgeruch',
        65: 'Schüsse oder Kämpfe in der Nähe',
        66: 'Nicht hierher kommen',
        67: 'Wasser nicht trinkbar',
        80: 'Ja',
        81: 'Nein',
        82: 'Verstanden',
        83: 'Hilfe kommt',
        84: 'In # Minuten da',
        85: 'Wo bist du?',
        86: 'Bleib, wo du bist',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'Sicher';
  @override
  String get seekTag => 'Suche';
  @override
  List<String> get notfallTabs => const ['Notruf', 'Sicher', 'Personen', 'Orten'];
  @override
  String get safeTitle => 'Ich bin in Sicherheit';
  @override
  String get safeInfo => 'Geht offen an alle, fälschungssicher. Wer nach deinem Namen sucht, findet die Meldung, auch später. Position nur ungefähr und nur, wenn du willst.';
  @override
  List<String> get safeStatus => const ['In Sicherheit', 'Leicht verletzt', 'In einer Unterkunft', 'Verlasse das Gebiet', 'Brauche Hilfe, nicht dringend'];
  @override
  String get safePeople => 'Personen';
  @override
  String safePeopleN(int n) => n == 0 ? 'Allein' : n == 1 ? '1 Person' : '$n Personen';
  @override
  String get safeName => 'Name, unter dem man dich sucht';
  @override
  String get safeWithPos => 'Position mitsenden (~1 km)';
  @override
  String get safeSend => '[ Status aktualisieren / senden ]';
  @override
  String safeSent(String t) => 'Gesendet · $t. Erneut senden ersetzt sie.';
  @override
  String get seekHint => 'Name suchen';
  @override
  String get seekSend => '[ Im Netz suchen ]';
  @override
  String seekSent(String q) => 'Suche nach "$q" gesendet. Antworten erscheinen hier.';
  @override
  String get seekTooShort => 'Mindestens 2 Zeichen';
  @override
  String safeInNet(int n) => 'Meldungen im Netz ($n)';
  @override
  String seekingYou(String q) => 'Jemand sucht nach dir ("$q")';
  @override
  String get seekingYouAct => 'Tippen: "Ich bin in Sicherheit" senden';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'Messenger ohne Netz. Dieses Handy gibt die App weiter, ganz ohne Internet.';
  @override
  String get webGetApk => '[ App für Android laden ]';
  @override
  String get webApkHint => 'Danach öffnen und „Aus unbekannten Quellen installieren“ erlauben.';
  @override
  String get webOpenBrowser => '[ Sofort im Browser mitmachen ]';
  @override
  String get webBrowserHint => 'Für iPhone und alle anderen: Nachrichten, Notruf, „Ich bin in Sicherheit“, Suche. Ohne Installieren, ca. 250 KB.';
  @override
  String get webNothing => 'Hier gibt es gerade nichts zu laden.';
  @override
  String get guestTitle => 'Notfall-Zugang';
  @override
  String get guestIntro => 'Du bist über ein Handy in der Nähe mit dem OffGrid-Netz verbunden, ohne Internet. Lass diese Seite offen.';
  @override
  String get guestYourName => 'Dein Name (so finden dich andere)';
  @override
  String get guestStart => '[ Los ]';
  @override
  String get guestConnecting => 'Verbinde …';
  @override
  String guestConnected(String a) => 'Verbunden über $a';
  @override
  String get guestLost => 'Verbindung weg, versuche es weiter …';
  @override
  String get guestWaiting => 'Warte auf das Handy …';
  @override
  String guestChatWith(String a) => 'Nachrichten mit $a';
  @override
  String get guestWrite => 'Nachricht';
  @override
  String get guestTabChat => 'Chat';
  @override
  String get guestNoGps => 'Im Browser gibt es hier kein GPS. Schreib im Chat dazu, wo du bist.';
  @override
  String get guestSosIdle => 'S O S\n\nTippen';
  @override
  String get guestSosArmed => 'Nochmal tippen:\nNotruf an alle';
  @override
  String get shareInfo => 'Ohne Internet: andere Handys laden die App von diesem Handy. Android bekommt die ganze App, iPhones und alle anderen eine schlanke Notfall-Seite im Browser.';
  @override
  String get shareHotspot => '[ Eigenes WLAN starten ]';
  @override
  String get shareNoNet => 'Kein WLAN. Eigenes WLAN starten oder den Hotspot in den Einstellungen einschalten.';
  @override
  String shareStats(int a, int b, int c) => 'Geladen: App $a× · Browser $b× · Gäste verbunden: $c';
  @override
  String shareHotspotFailed(String a) => 'Eigenes WLAN geht nicht ($a). Hotspot in den Einstellungen einschalten.';
  @override
  String get shareOwnWifi => 'Oder alle im selben WLAN / Hotspot:';
  @override
  String get buriedBtn => '[ Verschüttet-Modus ]';
  @override
  String get buriedHint => 'Eingeschlossen? Sendet tagelang ein Lebenszeichen, spart Akku.';
  @override
  String get buriedTitle => 'VERSCHÜTTET';
  @override
  String get buriedBeacon => 'Sendet tagelang Lebenszeichen über BLE';
  @override
  String buriedBattery(int pct, String left) => 'Akku: $pct% · Reicht ca. $left';
  @override
  String get buriedNoBattery => 'Akku: unbekannt';
  @override
  String duration(int d, int h) => d > 1 ? '$d Tage $h Std' : d == 1 ? '1 Tag $h Std' : '$h Std';
  @override
  List<String> get buriedTips => const ['Klopfen statt rufen: spart Kraft', 'Mund und Nase vor Staub schützen', 'Handy warm am Körper halten', 'Hörst du Helfer: klopfen, dann rufen'];
  @override
  String get buriedSendNow => '[ Jetzt Notruf senden ]';
  @override
  String get buriedStop => '[ Beenden: lange drücken (3s) ]';
  @override
  String sosRepeats(int n) => '$n× gerufen';
  @override
  String logBuriedOn(String adv) => 'Verschüttet-Modus an ($adv)';
  @override
  String get logBuriedOff => 'Verschüttet-Modus aus';
  @override
  String logBuriedSeen(String n, int rssi) => '!! Verschüttete Person in der Nähe: $n ($rssi dBm)';
  @override
  String get searchTitle => 'Retter-Suchmodus';
  @override
  String get searchInfo => 'Zeigt verschüttete Handys in der Nähe. Langsam gehen, Handy ruhig halten: je stärker das Signal, desto näher. Bluetooth sucht jetzt schnell und braucht mehr Akku.';
  @override
  String get searchSoundOn => '[ Ton: an ]';
  @override
  String get searchSoundOff => '[ Ton: aus ]';
  @override
  String get searchNone => 'Noch kein verschüttetes Handy in Reichweite (Bluetooth reicht etwa 10–30 m, durch Trümmer weniger).';
  @override
  String get searchWarmer => 'Wärmer ++';
  @override
  String get searchColder => 'Kälter --';
  @override
  String get searchSteady => 'Gleich bleibend';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'Vor $s s';
  @override
  String get searchFoundBtn => '[ Als gefunden markieren ]';
  @override
  String searchFoundBy(String who, String at) => 'Gefunden von $who · $at';
  @override
  String logFound(String a, String b) => 'Gefunden: $a (von $b)';
  @override
  String get protectTitle => 'Funk-Schutzmodus';
  @override
  List<String> get protectModes => const ['Normal', 'Leise', 'Unsichtbar'];
  @override
  String get protectWarn => 'Ehrlich: jeder Funk ist ortbar. Auch "Unsichtbar" sendet, sobald du schreibst oder dich verbindest.';
  @override
  String get wipeBtn => '[ Alles löschen: lange drücken (3s) ]';
  @override
  String get wipeInfo => 'Löscht Schlüssel, Kontakte, Chats und Einstellungen sofort. Nicht rückgängig zu machen.';
  @override
  String logProtect(String m) => 'Schutzmodus: $m';
  @override
  List<String> get markKinds => const ['Wasser', 'Essen', 'Unterkunft', 'Arzt', 'Strom/Laden', 'Netz', 'Sammelpunkt', 'Gefahr', 'Gesperrt', 'Feuer', 'Überflutet', 'Einsturz'];
  @override
  String get markHint => 'Lange drücken: Lagepunkt setzen\n(+ Wasser, ! Gefahr, Sammelpunkt)';
  @override
  String get markAddTitle => 'Punkt hier setzen – für alle sichtbar:';
  @override
  String markSent(String k) => '„$k“ gesendet';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'Von $yes bestätigt${known > 0 ? ' · $known ${known == 1 ? 'Kontakt' : 'Kontakte'}' : ''}${no > 0 ? ' · $no: stimmt nicht mehr' : ''} · Zuletzt $ago';
  @override
  String markLeft(String d) => 'Gilt noch $d';
  @override
  String get markYes => '[ Stimmt ]';
  @override
  String get markNo => '[ Stimmt nicht mehr ]';
  @override
  String get bgInfo => 'Sonst beendet Android die App im Hintergrund nach einiger Zeit. So zeigt OffGrid eine dauerhafte Benachrichtigung und leitet weiter Nachrichten weiter, auch wenn die App zu ist. Kostet etwas Akku.';
  @override
  String bgText(int n) => 'Funkt im Hintergrund · $n in der Nähe';
  @override
  String get bgBuried => 'Verschüttet-Modus: Lebenszeichen läuft';
  @override
  String get protectBlink => 'Alle 60 s kurz sichtbar';
  @override
  String get calcTitle => 'Rechner';
  @override
  String get calcBtn => '[ Tarnung: Taschenrechner-Modus ]';
  @override
  String get calcInfo => 'Die App sieht dann aus wie ein Taschenrechner (er rechnet wirklich) und funkt weiter. Zurück: Code eintippen und = drücken. Auch nach einem Neustart bleibt der Rechner, bis der Code kommt. Mitteilungen über neue Nachrichten und Notrufe bleiben dann aus.';
  @override
  String get calcCodeHint => 'Code (4–8 Ziffern)';
  @override
  String get calcStart => '[ Starten ]';
  @override
  String get calcBadCode => 'Der Code braucht 4–8 Ziffern';

  @override
  List<String> get radioIssues => const ['Bluetooth ist aus – Nachrichten können nicht gesendet werden', 'OffGrid darf Bluetooth nicht nutzen – Nachrichten können nicht gesendet werden', 'Dieses Gerät hat kein Bluetooth – Nachrichten gehen nur über WLAN', 'Dieser Browser kann kein Bluetooth – nutze Chrome oder Edge, oder das WLAN eines OffGrid-Handys', 'Verbinde den Browser per Bluetooth mit einem OffGrid-Handy oder LoRa-Modul in der Nähe'];

  @override
  List<String> get radioFixes => const ['Einschalten', 'Erlauben', '', '', 'Verbinden'];

  @override
  String get sosWaiting => 'S O S\n\nWartet auf\nVerbindung';

  @override
  String sosQueued(String? acc) => "Noch nicht gesendet: kein Gerät in Reichweite. Dein SOS geht automatisch raus, sobald eins in der Nähe ist${acc == null ? ' (ohne Position)' : ' · Position ±$acc'}";

  @override
  String get startFailed => 'OffGrid konnte nicht starten. Bitte App schließen und neu öffnen; hilft das nicht, neu installieren.';

  @override
  String sosHeard(int n) => n == 0 ? 'Noch auf keinem anderen Gerät angezeigt' : 'Angezeigt auf $n Gerät${n == 1 ? '' : 'en'}';

  @override
  String sosOnTheWay(int n) => '$n unterwegs';

  @override
  String sosEta(int m) => 'Ca. $m min';

  @override
  String get sosEtaNone => 'Ohne Zeit';

  @override
  String sosBattery(int b) => 'Akku $b %';

  @override
  String get sosRepeatInfo => 'Wiederholt sich alle 5 min mit Position und Akku, bis du es beendest';

  @override
  String get sosEnd => 'SOS beenden';

  @override
  String get sosEndHint => 'Sendet allen eine Entwarnung („Ich bin in Sicherheit“)';

  @override
  String sosEnded(String time) => 'Entwarnung $time · In Sicherheit';

  @override
  String get sosComeBtn => 'Ich komme';

  @override
  String get sosComeChange => 'Zeit ändern';

  @override
  String get sosReplyBtn => 'Antworten';

  @override
  String get sosMapBtn => 'Karte';

  @override
  String get sosComeTitle => 'Wann bist du da? Alle sehen, dass du kommst.';

  @override
  String get sosComeWithPos => 'Meinen Standort mitsenden';

  @override
  String sosYouComing(String eta) => 'Du bist unterwegs · $eta';

  @override
  String get sosContactNote => 'Aus einem Notruf · Nicht geprüft · Verschwindet 72 h nach der Entwarnung';

  @override
  String get sosContactKeep => 'Behalten';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'Je Paket: Kopf 10 b · Hinweis 2 b · Prüfsumme 16 b';
  @override
  String logoShort(String style) => 'Logo: $style';
  @override
  String get encrypted => 'verschlüsselt';
  @override
  String get techToggle => 'Technische Angaben';
  @override
  String get techTitle => 'Technik';
  @override
  String get helpTitle => 'Hilfe';
  @override
  Map<String, String> get help => const {
        'Hop': 'Ein Sprung von Handy zu Handy. „2 Hops“ heißt: Die Nachricht ist über zwei andere Handys gereist.',
        'Mesh': 'Das Netz aus allen Handys in der Nähe. Jedes reicht Nachrichten weiter, auch für Fremde – so geht es ohne Internet und Mobilfunk.',
        'Verschlüsselt': 'Nur ihr beide könnt die Nachricht lesen, auch die Handys dazwischen nicht.',
        'Fälschungssicher': 'Jede Meldung trägt eine digitale Unterschrift. Niemand kann in deinem Namen etwas senden oder sie verändern.',
        'LoRa': 'Funk über mehrere Kilometer mit einem kleinen Zusatzgerät. Sehr langsam: nur Text, keine Fotos und Sprache.',
        'Sendezeit': 'Funkgeräte dürfen nur einen Teil der Zeit senden. Die Zahl zeigt, wie viel davon das LoRa-Gerät gerade nutzt.',
        'OG-Pack': 'Die App packt Text vor dem Senden klein, damit er schneller durch den Funk geht.',
        'Byte (b)': 'Maß für die Größe. Je weniger Bytes, desto schneller kommt eine Nachricht an.',
        'Zustellung': '~ Wartet: noch auf deinem Handy. > Unterwegs: ein anderes Gerät trägt sie weiter. >> Angekommen: auf dem Handy des Empfängers. >>> Gelesen: geöffnet (wenn er das zeigt). x Nicht angekommen: nach 24 h aufgegeben. Antippen zeigt den Verlauf.',
        'Internet': 'Hat das Handy WLAN oder Mobilfunk, gehen Nachrichten zusätzlich über öffentliche Relays (Vermittler im Internet). Sie bleiben dort bis zu 24 h, falls der Empfänger offline ist. Notrufe gehen auch an alle in der Gegend.',
        'Gruppe': 'Bis zu 16 Leute mit einem gemeinsamen Schlüssel. Jedes Mitglied darf einladen; Admins dürfen entfernen. Verpasste Nachrichten der letzten 7 Tage holt dein Handy von den anderen nach.',
        'Karten': 'Straßen, Wege und Orte für unterwegs ohne Netz, in Stufen: Umgebung (auch Häuser, Geschäfte und Haltestellen), Region (alle Straßen und Wege mit Namen), Land (alle Straßen), grob. Laden über OpenFreeMap (OpenStreetMap), standardmäßig nur im WLAN. Geladene Karten kannst du an Handys in der Nähe weitergeben.',
        'Kontakt-Link': 'Damit nimmt dich jemand als Kontakt auf, ohne dass ihr euch trefft: per Link über eine andere App oder als QR-Code. Der Link enthält deinen Namen und deinen öffentlichen Schlüssel. Ein neuer Link macht den alten ungültig.',
        'Selbst löschen': 'Nachrichten verschwinden nach der gewählten Zeit auf allen Handys im Chat. Beim Absender läuft die Zeit ab dem Senden, beim Empfänger ab dem Lesen.',
        'Sicherung': 'Eine verschlüsselte Datei mit deiner Identität, deinen Kontakten und Chats. Damit ziehst du auf ein neues Handy um.',
      };
  @override
  List<String> get strengthWords => const ['schwach', 'mittel', 'stark'];
  @override
  String signal(String word) => 'Signal $word';
  @override
  String peilTarget(String who) => 'Signalpeilung: $who';
  @override
  String get peilStart => 'Handy vor die Brust halten und langsam einmal im Kreis drehen (etwa 20 s). Dein Körper schirmt das Signal von hinten ab – so findet die App die Richtung.';
  @override
  String get peilStartBtn => '[ Richtung bestimmen ]';
  @override
  String peilTurning(int deg) => 'Langsam weiterdrehen … $deg° von 360°';
  @override
  String get peilUnclear => 'Keine klare Richtung: Das Signal ist ringsum gleich stark. Ein paar Meter weitergehen und nochmal drehen.';
  @override
  String get peilGo => 'Langsam in Pfeilrichtung gehen. Wird das Signal deutlich schwächer, meldet sich die App.';
  @override
  String get peilRecheck => 'Das Signal wird schwächer. Bleib stehen und prüfe die Richtung nochmal.';
  @override
  String get peilAgainBtn => '[ Nochmal drehen ]';
  @override
  String get peilNear => 'Ganz nah: langsam absuchen, rufen, klopfen, lauschen.';
  @override
  String get peilNoCompass => 'Kein Kompass auf diesem Gerät: dem Signal folgen – stärker heißt näher.';
  @override
  String get peilPick => '[ Anpeilen ]';
  @override
  String get peilSem => 'Richtungspfeil';
  @override
  String get waitNoOne => 'Noch kein Handy in Reichweite. Geh näher zu anderen oder höher – die Nachricht geht von selbst raus.';
  @override
  String longWay(String name) => 'Noch nicht angekommen. Das Netz trägt sie bis zu 24 h weiter, bis $name erreichbar ist.';
  @override
  String failedInfo(String name) => 'In 24 h war $name nicht erreichbar.';
  @override
  String get resendBtn => '[ Nochmal senden ]';
  @override
  String get receiptTitle => 'Zustellung';
  @override
  String get receiptSentAt => 'Gesendet';
  @override
  String get lageTitle => 'Lage';
  @override
  String lageLink(int n) => n == 0 ? 'Niemand in Reichweite – Nachrichten warten' : n == 1 ? '1 Handy in der Nähe' : '$n Handys in der Nähe';
  @override
  String lageSos(int n) => n == 0 ? 'Kein Notruf in der Nähe' : n == 1 ? '1 Notruf in der Nähe · antippen' : '$n Notrufe in der Nähe · antippen';
  @override
  String lageOk(int n) => '$n in Sicherheit';
  @override
  String lageHelp(int n) => n == 1 ? '1 braucht Hilfe' : '$n brauchen Hilfe';
  @override
  String lageNone(int n) => '$n ohne Meldung';
  @override
  String get lagePeople => 'Meine Leute';
  @override
  String get lageNoNews => 'Keine Meldung';
  @override
  String lageLastHeard(String time) => 'zuletzt gehört $time';
  @override
  String lageSafeDone(String time) => 'In Sicherheit gemeldet $time · ändern';
  @override
  String get lageConnected => 'Verbunden';
  @override
  String get netTitle => 'Internet';
  @override
  String get netToggle => 'Internet nutzen';
  @override
  String get netMobileToggle => 'Fotos und Sprache auch über Mobilfunk';
  @override
  String get netInfo => 'Wenn das Handy Internet hat, gehen Nachrichten zusätzlich über öffentliche Relays – verschlüsselt, auch zu Kontakten weit weg. Was du schreibst, sieht das Relay nicht. Es sieht aber deine IP-Adresse, die ungefähre Gegend und kann erkennen, welche Geräte einander schreiben. Ohne Internet läuft alles weiter über Funk.';
  @override
  String get netProtectOff => 'Im Schutzmodus leise und unsichtbar bleibt das Internet aus.';
  @override
  String netLine(int up, int total) => up == 0 ? 'Internet: kein Relay erreichbar' : 'Internet: $up von $total Relays verbunden';
  @override
  String get netLineOff => 'Internet aus';
  @override
  List<String> get relayStates => const ['aus', 'verbinde', 'verbunden', 'gestört'];
  @override
  String get logNetOn => 'Internet an';
  @override
  String get logNetOff => 'Internet aus';
  @override
  String logNet(int up, int total) => 'Internet: $up/$total Relays';
  @override
  String get groupTag => 'Gruppe';
  @override
  String get groupInvite => 'Einladung in eine Gruppe';
  @override
  String members(int n) => n == 1 ? '1 Mitglied' : '$n Mitglieder';
  @override
  String get groupOpen => 'Öffnen';
  @override
  String get groupJoin => 'Beitreten';
  @override
  String logGroupRemoved(String who) => 'Aus einer Gruppe entfernt von $who';
  @override
  String get newGroup => 'Neue Gruppe';
  @override
  String get groupName => 'Name der Gruppe';
  @override
  String get groupInviteWho => 'Wen einladen?';
  @override
  String get groupCreate => 'Gründen';
  @override
  String get groupAdmin => 'Admin';
  @override
  String get groupInviteBtn => 'Einladen';
  @override
  String get groupLeave => 'Austreten';
  @override
  String groupLeaveAsk(String name) => 'Aus „$name“ austreten? Der Verlauf wird auf diesem Handy gelöscht.';
  @override
  String get makeAdmin => 'Zum Admin machen';
  @override
  String get removeMember => 'Entfernen';
  @override
  String removeAsk(String who) => '$who aus der Gruppe entfernen? Alle anderen bekommen einen neuen Schlüssel.';
  @override
  String get groupRemovedNote => 'Du bist nicht mehr in dieser Gruppe.';
  @override
  String get deleteChat => 'Chat löschen';
  @override
  String groupDelivered(int d, int n) => 'angekommen bei $d von $n';
  @override
  String groupRead(int r, int n) => 'gelesen von $r von $n';
  @override
  String get receiptNotYet => 'noch nicht';
  @override
  String get groupFull => 'Die Gruppe ist voll (16).';
  @override
  String get groupNearbyHint => 'Noch kein Kontakt? Wer in der Nähe ist, kannst du hier hinzufügen – vorher den Code vergleichen.';
  @override
  String groupInvited(String who) => 'Einladung an $who gesendet';
  @override
  String get groupNoContacts => 'Alle Kontakte sind schon dabei.';
  @override
  String get groupCatchUp => 'Verpasste Nachrichten der letzten 7 Tage holt dein Handy von den anderen Mitgliedern nach.';
  @override
  String get groupInfoSem => 'Mitglieder und Einstellungen der Gruppe';
  @override
  String get iosHint => 'iPhone: am zuverlässigsten mit offener App. Im Hintergrund findet es andere iPhones nur schlecht, Android-Handys schon.';
  @override
  String get mapsInfo => 'Straßen, Wege und Orte für unterwegs ohne Netz. Kartendaten © OpenStreetMap-Mitwirkende, geladen über OpenFreeMap.';
  @override
  String get mapsNoWeb => 'Karten laden geht nur in der App, nicht im Browser.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB laden · ~$kept MB auf dem Handy';
  @override
  String get mapsWhere => '[ GPS: Wo bin ich? ]';
  @override
  String stageArea(String town) => 'Umgebung $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'alles: Häuser, Straßennamen, Geschäfte, Haltestellen', 'state': 'alle Straßen und Wege mit Namen', 'country': 'alle Straßen, viele Wege, Orte', 'coarse': 'grob: Autobahnen und Städte'};
  @override
  Map<String, String> get stageNames => const {'area': 'Umgebung', 'state': 'Region', 'country': 'Land', 'coarse': 'grob'};
  @override
  String get mapsNoGps => 'Kein GPS. Länder auswählen:';
  @override
  Map<String, String> get continents => const {'africa': 'Afrika', 'antarctica': 'Antarktis', 'asia': 'Asien', 'europe': 'Europa', 'northamerica': 'Nordamerika', 'oceania': 'Ozeanien', 'seas': 'Meere', 'southamerica': 'Südamerika'};
  @override
  String stageCoarse(String continent) => 'Länder in $continent auswählen …';
  @override
  String get mapsAll => 'alle';
  @override
  String mapsLoadBtn(int mb) => '[ Laden · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'Kein WLAN: lädt, sobald WLAN da ist (oder unten Mobilfunk erlauben).';
  @override
  String get mapsPrivacy => 'Beim Laden sieht OpenFreeMap, welche Gegend du lädst – wie bei jeder Online-Karte. Sonst geht nichts raus.';
  @override
  String get mapsNone => 'Noch keine Karte geladen. Die Grundkarte (Länder, Küsten, Regionen) ist immer dabei.';
  @override
  String get mapsNewHead => 'Karte laden';
  @override
  Map<String, String> get jobStates => const {'running': 'lädt', 'waitwifi': 'wartet auf WLAN', 'waitnet': 'wartet auf Internet', 'paused': 'angehalten', 'failed': 'Fehler beim Laden – später nochmal'};
  @override
  String get mapsPause => '[ Anhalten ]';
  @override
  String get mapsResume => '[ Weiter ]';
  @override
  String get mapsCancel => '[ Abbrechen ]';
  @override
  String mapsStand(String date) => 'Stand $date';
  @override
  String get mapsSend => '[ Weitergeben ]';
  @override
  String get mapsRefresh => '[ Aktualisieren ]';
  @override
  String get mapsDelete => '[ Löschen ]';
  @override
  String get mapsNearbyInfo => 'Ein Handy in der Nähe tippt bei einer Karte „Weitergeben“. Ihr müsst im selben WLAN sein oder in seinem Hotspot (Einstellungen > App weitergeben).';
  @override
  String get mapsSearch => '[ Suchen ]';
  @override
  String get mapsSearching => '[ Suche … ]';
  @override
  String get mapsNoneNearby => 'Keine Karten gefunden. Seid ihr im selben WLAN?';
  @override
  String get mapsGet => '[ Laden ]';
  @override
  String get mapsGot => 'geladen';
  @override
  String get mapsSendTitle => 'Karte weitergeben';
  @override
  String get mapsSendInfo => 'Die Karte ist jetzt freigegeben. Das andere Handy muss im selben WLAN sein oder in deinem Hotspot (Einstellungen > App weitergeben). Dort: Einstellungen > Offline-Karten > Von Handys in der Nähe > Suchen.';
  @override
  String get mapsStop => '[ Fertig ]';
  @override
  String statusPeers(int n) => '$n Peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'Akku: $p%';
  @override
  String get notfallTitle => 'Notfall & SOS';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'Ersteinrichtung';
  @override
  String get sosHold => 'Lange drücken (3s)';
  @override
  String get sosHoldSub => 'Sendet Notruf mit GPS an alle';
  @override
  String get quickTitle => 'Schnell-Meldung (1 Byte / multi-lang)';
  @override
  String get rescueBtn => 'Retter-Suchmodus';
  @override
  String modeActive(String m) => '$m-Modus aktiv:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'Hintergrund & Akku';
  @override
  String get pageLora => 'LoRa & Meshtastic';
  @override
  String get pageShare => 'Teilen ohne Netz';
  @override
  String get pageContact => 'Kontakt & Schlüssel';
  @override
  String get pageMaps => 'Offline-Karten';
  @override
  String get pageMesh => 'Mesh & Nodes';
  @override
  String get pageSafe => 'Sicher & Suche';
  @override
  String get pageSearch => 'Orten (Retter)';
  @override
  String get transports => 'Transports';
  @override
  String meshLine(int n, int h) => 'Peers in Reichweite: $n · aktive Hops: 1-$h';
  @override
  String get peersTitle => 'Peers in Reichweite';
  @override
  String get relayTitle => 'Mesh Relay Status';
  @override
  String get relayOn => 'Active';
  @override
  String get relayOff => 'Off';
  @override
  String relayInfo(int n, int k) => 'Gesendet: $n Pkt · gepuffert: $k Pkt';
  @override
  String get meshLegend => '=== direkt · ··· über andere';
  @override
  String get safeSection => 'Status-Meldung senden';
  @override
  String get seekSection => 'Personensuche im Netz';
  @override
  String get seekLabel => 'Suche:';
  @override
  String get nameLabel => 'Name:';
  @override
  String get inputLabel => 'Eingabe:';
  @override
  String get statusLabel => 'Status:';
  @override
  String get statusNone => 'Noch nichts gemeldet';
  @override
  String get peopleCount => 'Personenzahl:';
  @override
  String get buriedActive => 'Verschüttet-Modus aktiv';
  @override
  String get buriedCall => 'Notruf:';
  @override
  String buriedCallInfo(int n, String at) => 'gesendet $n× · nächster um $at';
  @override
  String get buriedEnergy => 'Akku & Energie';
  @override
  String get buriedEco => '[ Display dunkel · Funk gedrosselt ]';
  @override
  String get tipsTitle => 'Verhaltenstipps:';
  @override
  String get searchShort => 'Peilen: verschüttete Handys in der Nähe';
  @override
  String get signalLabel => 'Signal';
  @override
  String get distLabel => 'Entfernung';
  @override
  String get trendLabel => 'Trend';
  @override
  String get detectedTitle => 'Detektierte Notrufe';
  @override
  String get setupWelcome => 'Willkommen bei OffGrid - Mesh Messenger';
  @override
  String get langHead => 'Sprache / Language';
  @override
  String get nameHead => 'Dein Name & Handle';
  @override
  String get keyLine => 'Generiere Schlüssel...';
  @override
  String get logoLine => 'Logo-Stil:';
  @override
  String get mapHead => 'Offline-Karte vorab laden?';
  @override
  String get finish => 'Fertig & starten';
  @override
  String get mapsSource => 'Kartenquelle: OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'Größe:';
  @override
  String get installed => 'Installiert [ok]';
  @override
  String get ready => 'Bereit';
  @override
  String get mapTransfer => 'WLAN Karten-Transfer (Mesh)';
  @override
  String get wifiOnly => 'Download nur im WLAN (nicht mobil)';
  @override
  String get shareLead => 'Kein Internet? App direkt weitergeben:';
  @override
  String get shareStart => '[ Teilen starten ]';
  @override
  String get shareStep1 => '1. WLAN verbinden';
  @override
  String get shareStep2 => '2. Im Browser öffnen';
  @override
  String shareNet(String s) => 'Netzwerk: $s';
  @override
  String sharePass(String s) => 'Passwort: $s';
  @override
  String get guestHead => 'Browser-Gastzugang (og-web)';
  @override
  String get fpLabel => 'Fingerabdruck (Ed25519):';
  @override
  String get fpCheck => '[ Fingerabdruck prüfen ]';
  @override
  String fpCompare(String mine) => 'Vergleicht die Codes auf beiden Handys. Auf dem anderen Handy muss dieser Code stehen. Dein eigener Code: $mine';
  @override
  String get verified => '[x] GEPRÜFT';
  @override
  String get unverified => '[!] UNVERIFIZIERT';
  @override
  String get verifyBtn => '[✓ Bestätigen: persönlich getroffen]';
  @override
  String get cryptoTitle => 'Krypto-Daten:';
  @override
  String get cryptoInfo => 'X25519 Schlüsseltausch: aktiv\nChaCha20-Poly1305: Ende zu Ende';
  @override
  String get radioModule => 'External Radio Module';
  @override
  String get noModule => 'Kein LoRa-Modul verbunden';
  @override
  String get outdated => 'Ältere Version, bitte aktualisieren';
  @override
  String loraRows(int air, int queued, int held) => 'Sendezeit: $air % genutzt\nWarteschlange: $queued Pkt\nAufbewahrt: $held Pkt';
  @override
  String get bridgeTitle => 'Meshtastic Bridge';
  @override
  String get trafficTitle => 'Radio Traffic & Telemetry';
  @override
  String trafficInfo(int n, String b) => 'Gesendet: $n Pkt · $b';
  @override
  String get bgService => 'Background Service';
  @override
  String get batteryTitle => 'Battery & Endurance';
  @override
  String get batteryLevel => 'Akkustand';
  @override
  String get queueTitle => 'Packet Queue Summary';
  @override
  String queueInfo(int k) => 'Puffer: $k Pkt (24h gültig)';
  @override
  String get queuePrio => 'Priorität:';
  @override
  String get queueOrder => ' > Text > Rest';
  @override
  String get langSelector => 'Language Selector';
  @override
  String get voiceBox => 'Voice Codec2 & Audio';
  @override
  String get voiceBoxInfo => 'Codec: Codec2 (150 Byte/s)\nBitrate: 1200 bps\nMax. Länge: 30 s';
  @override
  String get logoPicker => 'Sticker & Logo Picker';
  @override
  String get activeLogo => 'Aktives Logo:';
  @override
  List<List<String>> get protectPoints => const [['Andere sehen dich in der Nähe.', 'Leitet Mesh-Nachrichten weiter.', 'Bestätigt Empfang und Lesen.'], ['Handelt passiv, wirbt nicht aktiv.', 'Leitet Mesh-Nachrichten weiter.', 'Keine Lesebestätigungen.'], ['Nur empfangen, wirbt nicht.', 'Leitet nichts weiter.', 'Dein Name bleibt verborgen.']];
  @override
  List<String> get guestPoints => const ['Android lädt die .apk direkt', 'iOS/Browser läuft direkt im Web', 'Voller Mesh-Knoten via WebAssembly'];
  @override
  String get quickSend => '[ An Kontakt senden ]';
  @override
  String get quickTo => 'An wen?';
  @override
  String quickSent(String who) => 'Schnell-Meldung an $who gesendet';
  @override
  String get sosKind => 'Art des Notrufs';
  @override
  String get activeTag => '(aktiv)';
  @override
  String get foundLabel => 'Gefunden:';
  @override
  String get bgPause => '[ Hintergrunddienst anhalten ]';
  @override
  String get bgResume => '[ Hintergrunddienst starten ]';
  @override
  String queueWaiting(int n) => 'Wartet auf Versand: $n Nachr.';
  @override
  String get audioTest => 'Audio-Test:';
  @override
  String get playTest => 'Testton';
  @override
  String get photoQuality => 'Photo & ASCII Quality';
  @override
  String get resolution => 'Zeichen:';
  @override
  String get rendering => 'Darstellung:';
  @override
  String get moduleHint => 'Ein Modul mit OffGrid-Firmware (Heltec V3, XIAO S3) verbindet sich per Bluetooth von selbst.';
  @override
  String get wipeChat => '[ Schnell-Löschen: Chat vernichten (3s) ]';

  @override
  String get blocked => 'blockiert';

  @override
  String get blockedNote => 'Blockiert: Private Nachrichten kommen nicht an, Notrufe schon.';

  @override
  String get unblock => 'Zulassen';

  @override
  String get deleteContact => '[ Kontakt löschen (3s) ]';

  @override
  String get blockContact => '[ Kontakt blockieren (3s) ]';

  @override
  String get unblockContact => '[ Blockierung aufheben (3s) ]';
  @override
  String get youHere => 'Du hier';
  @override
  String get pageLink => 'Kontakt-Link';
  @override
  String get linkLead => 'So findet ihr euch, ohne euch zu treffen: Schick deinen Link über eine andere App oder lass deinen Code scannen.';
  @override
  String get linkMine => 'Mein Link';
  @override
  String get linkMineInfo => 'Wer diesen Link hat, kann dir schreiben. Gib ihn nur Leuten, die das sollen.';
  @override
  String get linkShare => '[ Link teilen ]';
  @override
  String get linkCopy => '[ Link kopieren ]';
  @override
  String get copied => 'Kopiert.';
  @override
  String linkShareText(String url) => 'Mein Kontakt bei OffGrid: $url';
  @override
  String get linkAdd => 'Kontakt hinzufügen';
  @override
  String get linkPasteHint => 'Link hier einfügen';
  @override
  String get linkAddBtn => '[ Hinzufügen ]';
  @override
  String get linkScan => '[ QR-Code fotografieren ]';
  @override
  String get linkPic => '[ QR-Code aus einem Bild ]';
  @override
  String get linkBad => 'Das ist kein vollständiger Kontakt-Link. Kopiere ihn noch einmal ganz.';
  @override
  String get linkNoQr => 'Kein QR-Code zu erkennen. Geh näher heran und halte das Handy ruhig.';
  @override
  String get linkOwn => 'Das ist dein eigener Link.';
  @override
  String linkKnown(String who) => '$who ist schon dein Kontakt.';
  @override
  String linkAddBody(String fp) => 'Code: $fp\n\nEin Link kann unterwegs vertauscht werden. Ganz sicher ist der Kontakt erst, wenn ihr eure Codes vergleicht, zum Beispiel am Telefon.';
  @override
  String get linkNetOff => 'Das Internet ist unter „Ich“ aus. Dein Kontakt erfährt erst von dir, wenn ihr über Funk verbunden seid.';
  @override
  String get linkWaits => 'Wartet auf Antwort';
  @override
  String get linkWaitNote => 'Wartet auf Antwort. Dein Kontakt sieht dich, sobald sein Handy erreichbar ist.';
  @override
  String get linkUsed => 'Hat deinen Kontakt-Link benutzt';
  @override
  String get linkUsedNote => 'Hat deinen Kontakt-Link benutzt · Nicht geprüft';
  @override
  String get linkRenew => '[ Neuen Link machen (3s) ]';
  @override
  String get linkRenewInfo => 'Der alte Link geht dann nicht mehr. Deine Kontakte bleiben.';
  @override
  String get linkRenewed => 'Neuer Link. Der alte gilt nicht mehr.';
  @override
  String get block => 'Blockieren';
  @override
  String get msgMenu => 'Nachricht';
  @override
  String get reply => 'Antworten';
  @override
  String get copyText => 'Text kopieren';
  @override
  String get delete => 'Löschen';
  @override
  String get deleteInfo => 'Löschen entfernt die Nachricht nur auf deinem Handy.';
  @override
  String get deleteStops => 'Löschen stoppt auch das Senden. Ist die Nachricht schon unterwegs, kann sie trotzdem ankommen.';
  @override
  String replyTo(String who) => 'Antwort an $who';
  @override
  String get replyGone => 'Nachricht nicht mehr da';
  @override
  String get replyStop => 'Antwort abbrechen';
  @override
  String get searchChats => 'In Chats suchen';
  @override
  String get findTag => 'Suche';
  @override
  String get searchHint => 'Wort oder Name';
  @override
  String get findNone => 'Nichts gefunden.';
  @override
  String get chatBox => 'Dieser Chat';
  @override
  String get muteToggle => 'Stumm: keine Mitteilungen (Notrufe immer)';
  @override
  String get muted => 'stumm';
  @override
  String get ttlTitle => 'Nachrichten löschen sich:';
  @override
  String get ttlNever => 'Nie';
  @override
  String ttlAfter(String span) => 'Nach $span';
  @override
  String ttlSub(String span) => 'löscht nach $span';
  @override
  String get ttlInfo => 'Gilt für alle in diesem Chat, ab der nächsten Nachricht. Die Zeit läuft ab dem Senden, beim Empfänger ab dem Lesen. Alle brauchen die neueste Version von OffGrid. Abfotografieren verhindert das nicht.';
  @override
  String get pageBackup => 'Sicherung & Umzug';
  @override
  String get backupLead => 'Geht das Handy verloren, ist ohne Sicherung alles weg: dein Name, deine Kontakte, deine Chats. Bewahre die Datei woanders auf, nicht nur auf diesem Handy.';
  @override
  String get backupMake => 'Sicherung machen';
  @override
  String get passHint => 'Passwort, mindestens 8 Zeichen';
  @override
  String get passAgain => 'Passwort wiederholen';
  @override
  String get passShort => 'Das Passwort braucht mindestens 8 Zeichen.';
  @override
  String get passDiffers => 'Die beiden Passwörter sind verschieden.';
  @override
  String get passInfo => 'Schreib dir das Passwort auf. Ohne es lässt sich die Datei nie wieder öffnen.';
  @override
  String get backupSave => '[ Als Datei speichern ]';
  @override
  String get backupShare => '[ An andere App geben ]';
  @override
  String get backupWorking => 'Moment ...';
  @override
  String get backupSaved => 'Sicherung gespeichert.';
  @override
  String get backupFailed => 'Das hat nicht geklappt. Versuch es noch einmal.';
  @override
  String get backupNotIn => 'Nicht dabei: Nachrichten, die sich selbst löschen, geladene Karten und der Code vom Taschenrechner.';
  @override
  String get restoreTitle => 'Sicherung einspielen';
  @override
  String get restoreInfo => 'Auf dem neuen Handy: Datei wählen, Passwort eingeben, fertig.';
  @override
  String get restorePick => '[ Datei wählen ]';
  @override
  String get restorePass => 'Passwort der Sicherung';
  @override
  String get restoreOpen => '[ Öffnen ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'Sicherung von $name vom $date\nKontakte: $contacts · Chats: $chats';
  @override
  String get restoreWarn => 'Was jetzt auf diesem Handy in OffGrid ist, wird ersetzt und ist dann weg.';
  @override
  String get restoreOnce => 'Benutze danach nur noch ein Handy. Lösche OffGrid auf dem alten, sonst gehen Nachrichten verloren.';
  @override
  String get restoreBtn => '[ Einspielen (3s) ]';
  @override
  String get restoreDone => 'Sicherung eingespielt.';
  @override
  List<String> get restoreErrors => const ['Das ist keine Sicherung von OffGrid.', 'Die Sicherung kommt von einer neueren Version. Aktualisiere zuerst die App.', 'Das Passwort stimmt nicht, oder die Datei ist beschädigt.'];
  @override
  String get setupRestore => '[ Ich habe eine Sicherung ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('Minute', 'Minuten'), ('Stunde', 'Stunden'), ('Tag', 'Tagen'), ('Woche', 'Wochen')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'Nachrichten bleiben ab jetzt erhalten' : 'Nachrichten löschen sich ab jetzt nach ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'Einstellungen';
  @override
  String get grpGeneral => 'Allgemein';
  @override
  String get grpSecurity => 'Sicherheit';
  @override
  String get grpConnect => 'Verbindung';
  @override
  String get grpMaps => 'Karten';
  @override
  String get grpMore => 'Mehr';
  @override
  String get setLang => 'Sprache';
  @override
  String get setCalc => 'Taschenrechner-Modus';
  @override
  String get setShake => '5× schütteln löscht alles';
  @override
  String get valOn => 'an';
  @override
  String get valOff => 'aus';
  @override
  String get notConnected => 'nicht verbunden';
  @override
  String get pageLegend => 'Symbole & Legende';
  @override
  String get legendPlaces => 'Wichtige Stellen';
  @override
  String get legendWays => 'Wege & Flächen';
  @override
  String get legendMarks => 'Von dir und anderen';
  @override
  String get legendHow => 'Karte lange drücken: Lagepunkt setzen, z. B. Wasser, Gefahr oder Sammelpunkt. Je näher du heranzoomst, desto mehr Symbole und Namen erscheinen.';
  @override
  String get setPower => 'Mitteilungen & Akku';
  @override
  String get setShare => 'App weitergeben';
  @override
  String get wipeShort => 'Löscht sofort alles auf diesem Handy';
  @override
  String get pageMedia => 'Foto & Sprache';
  @override
  String get pageName => 'Name & Logo';
  @override
  String get linkQr => 'Kontakt-Link & QR-Code';
  @override
  String get meshSettings => 'Verbindungen einstellen';
  @override
  String get mapsExact => 'Genau laden (alle Straßen, groß)';
  @override
  String get mapsOldHint => 'Ältere Karte: Aktualisieren bringt Straßennamen, Häuser und mehr Orte.';
  @override
  String mapsCount(int n) => '$n geladen';
  @override
  String mapNoCountry(String c) => 'Genaue Karte fehlt: $c';
  @override
  String mapOldCountry(String c) => 'Neue, genauere Karte: $c';
  @override
  List<String> get legendPoi => const ['Krankenhaus', 'Bahnhof', 'Polizei', 'Feuerwehr', 'Apotheke', 'Trinkwasser', 'Schutzhütte', 'Berggipfel', 'Campingplatz', 'Straßenbahn', 'Supermarkt, Laden', 'Toilette', 'Tankstelle', 'Schule, Hochschule', 'Arztpraxis', 'Bäckerei', 'Geldautomat, Bank', 'Bushaltestelle', 'Ladesäule'];
  @override
  List<String> get legendLines => const ['Autobahn, Schnellstraße', 'Hauptstraße', 'Land- und Kreisstraße', 'Nebenstraße', 'Weg, Pfad', 'Bahngleis', 'Wasser', 'Wald', 'Häuser'];

  // karte: suchen
  @override
  String get mapSearch => 'Suchen';
  @override
  String get mapSearchLabel => 'Suche:';
  @override
  String get mapSearchHint => 'Ort, Straße, Apotheke …';
  @override
  String get findNear => 'In der Nähe';
  @override
  String get findPlaces => 'Orte';
  @override
  String get findStreets => 'Straßen';
  @override
  String get findSpots => 'Stellen';
  @override
  String get findStreet => 'Straße';
  @override
  String get findNote => 'Entfernung ist Luftlinie. Quelle: deine geladene Karte.';
  @override
  String get findFromCenter => 'Dein Standort ist nicht bekannt: Entfernung ab der Kartenmitte.';
  @override
  String get findWorking => 'Karten werden durchgesehen …';
  @override
  String get findNothing => 'Nichts gefunden. Bei Straßen weiter weg den Ort dazuschreiben, z. B. „Rheinstraße Mainz“.';
  @override
  String findExactHave(String c) => 'Apotheken, Toiletten, Läden und Nebenstraßen stehen nur in der genauen Umgebungskarte. Du hast sie für: $c.';
  @override
  String get findExactNone => 'Apotheken, Toiletten, Läden und Nebenstraßen stehen nur in der genauen Umgebungskarte. Hier fehlt sie noch.';
  @override
  String get findLoadHere => '[ Genaue Umgebung laden ]';
  @override
  String findLoadAt(String c) => '[ Umgebung $c laden ]';
  @override
  String get findLoadOther => '[ Andere Umgebung laden ]';
  @override
  String get findLoadAsk => 'Such den Ort und tippe ihn an, dann kannst du seine Umgebung laden.';
  @override
  String get beeline => 'Luftlinie';
  @override
  String findSent(String n) => 'Gesendet an $n';
  @override
  List<String> get findPlaceKinds => const ['Stadt', 'Stadt', 'Dorf', 'Ortsteil', 'Gewässer'];
  @override
  List<String> get findWords => const ['Klinik,Spital,Notaufnahme,Hospital', 'Zug,Bahn,U-Bahn,S-Bahn', 'Polizeirevier,Wache', 'Brandwache', 'Medikamente,Medizin', 'Wasser,Brunnen', 'Hütte,Unterstand,Biwak', 'Gipfel,Berg', 'Camping,Zeltplatz', 'Tram,Haltestelle', 'Laden,Einkaufen,Lebensmittel,Markt', 'WC,Klo', 'Benzin,Diesel,Tanken', 'Universität,Uni', 'Arzt,Doktor,Praxis', 'Bäcker,Brot', 'Bank,Bankomat,Geld', 'Bus,Haltestelle', 'Strom,Laden Auto,E-Auto'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'Standort läuft';
  @override
  String get liveOver => 'Standort beendet';
  @override
  String get liveSend => 'Standort senden';
  @override
  String get liveOnce => 'Nur einmal, jetzt';
  @override
  String get liveFor => 'Oder laufend teilen für';
  @override
  String liveHours(int h) => '$h Std';
  @override
  String liveAbout(String who, String t) => '$who sieht auf der Karte, wo du bist. Endet von selbst um $t, vorher jederzeit mit „beenden“. Braucht etwas mehr Akku.';
  @override
  String liveAboutGroup(String who, String t) => 'Alle in $who sehen auf der Karte, wo du bist. Endet von selbst um $t, vorher jederzeit mit „beenden“. Braucht etwas mehr Akku.';
  @override
  String get liveHidden => 'Laufend teilen geht nicht, solange du unsichtbar bist.';
  @override
  String get liveShare => 'Teilen';
  @override
  String get liveStop => 'beenden';
  @override
  String liveLeft(String t) => 'Noch $t';
  @override
  String liveUntil(String t) => 'bis $t';
  @override
  String liveLast(String ago) => 'Zuletzt gesendet: $ago';
  @override
  String liveTo(String who) => 'Live an $who';
  @override
  String liveEnded(String t) => 'Beendet um $t';
  @override
  String liveSilent(String who) => 'Noch keine Antwort. Läuft bei $who eine ältere Version, kommen keine neuen Positionen an.';
}
