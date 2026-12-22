// ERZEUGT von tool/lower_strings.dart aus s_de.dart - nicht von Hand aendern.
// ignore_for_file: type=lint
import 'strings.dart';

class SDeLower implements S {
  const SDeLower();
  @override
  Lang get lang => Lang.de;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'zurück';
  @override
  String get backBtn => '[ zurück ]';
  @override
  String get send => 'senden';
  @override
  String get ok => 'ok';
  @override
  String get close => 'schließen';
  @override
  String get you => 'du';
  @override
  String get none => 'keine';
  @override
  String get chat => 'chat';
  @override
  String get searchingGps => 'suche gps ...';
  @override
  String get noGps => 'kein gps';
  @override
  String get noGpsLong => 'kein gps: standort erlauben und draußen versuchen';
  @override
  String hops(int n) => '$n hop${n == 1 ? '' : 's'}';
  @override
  String get now => 'jetzt';
  @override
  String inMin(int m) => 'in $m min';
  @override
  String inHours(int h) => 'in $h h';
  @override
  String agoMin(int m) => 'vor $m min';
  @override
  String agoHours(int h) => 'vor $h h';
  @override
  List<String> get compass => const ['n', 'no', 'o', 'so', 's', 'sw', 'w', 'nw'];
  @override
  String get nearYou => 'bei dir';
  @override
  String fromYou(String dist, String dir) => '$dist $dir von dir';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'messenger ohne netz';
  @override
  String get bootKeys => 'schlüssel Ed25519/X25519';
  @override
  String get bootPack => 'og-pack 1 (kontext-mix)';
  @override
  String get bootReady => 'bereit';
  @override
  String get bootOn => 'an';
  @override
  String get bootSlogan => 'kein netz? kein problem.';
  @override
  String get startApp => 'app starten';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 chats', '2 karte', '3 mesh', '4 ich'];
  @override
  String get sosSemantic => 'notruf';
  @override
  String get sosReceived => 'notruf empfangen';
  @override
  String get tap => 'antippen';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n kontakt${n == 1 ? '' : 'e'}';
  @override
  String get noContacts => 'noch keine kontakte.';
  @override
  String get noContactsHint => 'trefft euch, öffnet beide offgrid und\nfügt euch unter 3 mesh hinzu.';
  @override
  String get whoNearby => '[ wer ist in der nähe? ]';
  @override
  String get typing => 'schreibt ...';
  @override
  String get noMessage => 'noch keine nachricht';
  @override
  String chatWith(String name, int unread) => 'chat mit $name${unread > 0 ? ', $unread ungelesen' : ''}';
  @override
  String get receiptLegend => '~ wartet  > unterwegs  >> angekommen  >>> gelesen  x nicht angekommen';
  @override
  List<String> get receipts => const ['wartet', 'unterwegs', 'angekommen', 'gelesen', 'nicht angekommen'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'keine sensoren verfügbar';
  @override
  String get sendFailed => 'senden fehlgeschlagen';
  @override
  String get stickerSem => 'sticker';
  @override
  String get attachSem => 'anhang';
  @override
  String get messageHint => 'nachricht eintippen...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars zeichen -> og-pack $packed b -> funk $air b';
  @override
  List<String> get stickerNames => const [
        'winken', 'daumen hoch', 'danke', 'lachen', 'traurig', 'herz', 'umarmen', 'egal', 'müde', 'baff', 'cool', 'hm?', //
        'unterwegs', 'zelt', 'feuer', 'essen', 'wasser', 'kaffee', 'warten', 'zuhause', 'auto', 'fahrrad', 'hier lang', 'berg', //
        'sonne', 'regen', 'gewitter', 'schnee', 'nacht', 'baum', 'funk', 'akku leer', 'netz', 'sos', 'erste hilfe', 'bis bald',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'ascii-foto';
  @override
  String get position => '[*] position';
  @override
  String get onMap => '> auf der karte';
  @override
  String get onMapSem => 'auf der karte zeigen';
  @override
  String get meetTitle => '>> treffpunkt';
  @override
  String get noName => '(ohne namen)';
  @override
  String get sensors => '[~] sensoren';
  @override
  String get battery => 'akku';
  @override
  String get pressure => 'luftdruck';
  @override
  String get altitude => 'höhe';
  @override
  String get temperature => 'temperatur';
  @override
  String get humidity => 'feuchte';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'foto ${w}x$h · $levels stufen${color ? ' · farbe' : ''}';
  @override
  String get unknownContent => '[inhalt, den diese version nicht kennt]';
  @override
  String get poll => '? umfrage';
  @override
  String answerSem(String o) => 'antwort $o';
  @override
  String get tapToVote => 'antippen zum abstimmen';
  @override
  String votes(int n) => '$n stimme${n == 1 ? '' : 'n'}';
  @override
  String get stop => '[ stopp ]';
  @override
  String get playSem => 'sprachnachricht abspielen';
  @override
  String voiceInfo(String secs) => 'sprache $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  notfall', '[*] position', '>> treffpunkt', '?  umfrage', '#  foto', ')) sprache', '~  sensoren'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'umfrage';
  @override
  String get question => 'frage';
  @override
  String answer(String letter) => 'antwort $letter';
  @override
  String get addAnswer => '+ antwort';
  @override
  String get meetHere => 'treffpunkt hier';
  @override
  String get meetHint => 'name, z. b. nordtor';
  @override
  String at(String time) => 'um $time';
  @override
  String get photoAscii => 'foto als ascii';
  @override
  String get colorOn => 'farbe an';
  @override
  String get colorOff => 'farbe aus';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h zeichen · $bytes b auf dem funk';
  @override
  String get photoBig => 'groß: besser über bluetooth/wlan';
  @override
  String get voiceTitle => 'sprachnachricht';
  @override
  String get voiceIntro => 'max. 30 s · Codec2 1200 bit/s (150 b pro sekunde)';
  @override
  String recording(int secs) => '● aufnahme  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b auf dem funk';
  @override
  String get noMic => 'kein mikrofon-zugriff';
  @override
  String get recStart => '[ aufnahme starten ]';
  @override
  String get listen => '[ > anhören ]';
  @override
  String get photo => 'foto';
  @override
  String get camera => '[ kamera ]';
  @override
  String get gallery => '[ galerie ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[position]';
  @override
  String get sumMeet => '[treffpunkt]';
  @override
  String get sumPoll => '[umfrage]';
  @override
  String get sumVote => '[stimme]';
  @override
  String get sumSensors => '[sensoren]';
  @override
  String get sumPhoto => 'foto';
  @override
  String sumVoice(int secs) => '[sprache $secs s]';
  @override
  String get sumContent => '[inhalt]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> karte';
  @override
  String get loadingMap => 'lade karte ...';
  @override
  String get zoomIn => 'hineinzoomen';
  @override
  String get zoomOut => 'herauszoomen';
  @override
  String get toMe => 'zu mir';
  @override
  String get meetDefault => 'treffpunkt';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! notruf';
  @override
  String get sosSendSem => 'notruf senden, lange drücken';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'gesendet\n\nnochmal:\nlange drücken';
  @override
  String get sentNoPos => 'gesendet an alle – ohne position (kein gps)';
  @override
  String sentPos(String acc) => 'gesendet an alle · position ±$acc';
  @override
  String sosInNet(int n) => 'notrufe im netz: $n';
  @override
  List<String> get sosCodes => const ['hilfe', 'verletzt', 'medizinisch', 'verirrt', 'feuer', 'wasser/essen', 'verschüttet'];
  @override
  String get unknown => 'unbekannt';
  @override
  String get positionUnknown => 'position unbekannt';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> ich';
  @override
  String get name => 'name';
  @override
  String get renameSem => 'name ändern';
  @override
  String logoInfo(String style, String v) => 'logo: $style · v$v · 2 b, einmal übertragen';
  @override
  String get logoStyle => 'logo-stil';
  @override
  List<String> get logoNames => const [
        'orb', 'puls', 'kristall', 'blüte', 'spirale', 'moire', //
        'planet', 'auge', 'flamme', 'stern', 'welle', 'waben',
      ];
  @override
  String get newVariant => '[ # neue variante ]';
  @override
  String get appearance => 'darstellung';
  @override
  String accentSem(String n) => 'akzentfarbe $n';
  @override
  List<String> get accentNames => const ['phosphor', 'amber', 'cyan', 'magenta', 'eis'];
  @override
  String get animation => 'animation';
  @override
  String get scanlines => 'scanlines';
  @override
  String get language => 'sprache';
  @override
  String get languageAuto => 'wie das handy';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'funk';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'gesendet: $frames pakete ($sent) · für andere aufbewahrt: $stored';
  @override
  String get logTitle => 'protokoll';
  @override
  String get searching => 'suche';
  @override
  String get nearbyHint => 'andere handys mit offgrid\nerscheinen hier (bluetooth an oder im selben\nwlan / hotspot, app offen).';
  @override
  String get contactHint => 'vergleicht beim hinzufügen den code auf beiden handys. stimmt er, seid ihr wirklich verbunden.\n'
      'beide müssen einander hinzufügen. danach geht es auch über andere handys (mesh).';
  @override
  String get addContact => '+ kontakt';
  @override
  String addTitle(String handle) => '> $handle hinzufügen?';
  @override
  String addBody(String fp, String name, String mine) => 'vergleicht den code.\n'
      'auf dem anderen handy muss stehen:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (du)\n\n'
      'stimmt es nicht, ist es jemand anderes.';
  @override
  String get cancel => 'abbrechen';
  @override
  String get matches => 'stimmt';
  @override
  String get wifi => 'wlan';
  @override
  String lastRate(String r) => 'zuletzt $r';
  @override
  String get enduranceToggle => 'durchhalte-modus';
  @override
  String get enduranceInfo => 'funk sparsamer (seltener suchen und senden), keine animationen, app wacht seltener auf. nachrichten kommen etwas später an. für lange stunden ohne strom.';
  @override
  String get enduranceOn => 'durchhalten';
  @override
  String get enduranceHint => 'akku knapp – durchhalte-modus einschalten?';
  @override
  String get switchOn => 'einschalten';
  @override
  String wakesPerMin(int n) => 'aufwachen: $n× pro minute';
  @override
  String loraState(int airtime, int queued, int held) => 'funkmodul verbunden · sendezeit $airtime % genutzt · $queued nachrichten warten · $held für dich aufbewahrt';
  @override
  String get notOverLora => 'geht nicht über lora – wartet auf bluetooth oder wlan';
  @override
  String get bigText => 'große schrift (125 %)';
  @override
  String get normalCaseToggle => 'groß- und kleinschreibung';
  @override
  String get noWifi => 'kein wlan. router oder hotspot eines handys an,\nbeide handys im selben netz.';
  @override
  String myAddress(String a) => 'meine adresse  $a\n'
      'handys im selben wlan finden sich von selbst.\n'
      'sonst: adresse des anderen handys eingeben.';
  @override
  String get connect => 'verbinden';
  @override
  String get connected => 'verbunden';
  @override
  String get unreachable => 'nicht erreichbar. selbes wlan? adresse richtig?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'an', 'aus', 'nicht erlaubt', 'nicht vorhanden'];
  @override
  String status(String ble, String wifi, int near) => 'bluetooth $ble$wifi · $near in der nähe';
  @override
  String get wifiNoNet => 'wlan: kein netz';
  @override
  String get wifiDirect => 'wlan direkt';
  @override
  String get mtInfo => 'ein meshtastic-funkgerät koppeln: sos, „ich bin in sicherheit“, suche und kurze nachrichten gehen dann auch über das meshtastic-netz, im eigenen kanal „OffGrid“. dafür richtet die app auf dem gerät einen freien kanal-platz ein. andere meshtastic-geräte leiten weiter, ohne mitzulesen.';
  @override
  String get mtScan => '[ geräte suchen ]';
  @override
  String get mtStop => '[ suche stoppen ]';
  @override
  String get mtNone => 'noch kein gerät gefunden. bluetooth am funkgerät an?';
  @override
  String mtStatus(int state, String n, int s) => ['getrennt', 'verbinde mit $n ... (pin steht auf dem display, sonst 123456)', 'lese einstellungen von $n ...', 'verbunden: $n · kanal OffGrid (platz $s)', '$n: alle 8 kanal-plätze belegt. einen in der meshtastic-app frei machen.'][state];
  @override
  String mtStats(int a, int b, int c) => 'gesendet $a · empfangen $b · gebremst $c';
  @override
  String get mtForget => 'trennen';
  @override
  String logStarted(String h, String adv) => 'gestartet als $h ($adv)';
  @override
  String logContact(String h) => 'kontakt: $h';
  @override
  String logHello(String h) => 'hallo von $h';
  @override
  String logSos(String h) => '!sos von $h';
  @override
  String logConnecting(String n) => 'verbinde mit $n';
  @override
  String logWifiConnecting(String a) => 'verbinde per wlan mit $a';
  @override
  String logWifiUnreachable(String a) => 'wlan: $a nicht erreichbar';
  @override
  String logLink(int link, bool me, int chunk) => 'verbindung $link (${me ? 'ich' : 'gegenseite'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'verbindung $link getrennt';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> einrichtung';
  @override
  String get yourName => 'dein name';
  @override
  String get nameHint => 'z. b. anna';
  @override
  String get done => '[ fertig ]';
  @override
  String get viewDots => 'punkte';
  @override
  String get viewAscii => 'ascii';
  @override
  String get contrast => 'kontrast';
  @override
  String get brightness => 'helligkeit';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Notfallbausteine';
  @override
  String get phraseHint => 'kommt beim empfänger in seiner sprache an';
  @override
  List<String> get phraseCats => const ['lage', 'brauchen', 'gesundheit', 'gefahr', 'antwort'];
  @override
  String get phraseUnknown => 'baustein';
  @override
  String phrasePicked(int n, int b) => '$n/8 gewählt · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'mir geht es gut',
        2: 'wir sind # personen',
        3: '# verletzte',
        4: '# kinder dabei',
        5: 'brauche hilfe',
        6: 'ich bleibe hier',
        7: 'wir gehen weiter',
        8: 'bin auf dem weg zu dir',
        9: 'warte am treffpunkt',
        10: 'akku noch # %',
        11: 'eingeschlossen, komme nicht raus',
        12: 'habe meine gruppe verloren',
        20: 'brauchen wasser',
        21: 'brauchen essen',
        22: 'brauchen medikamente',
        23: 'brauchen einen arzt',
        24: 'brauchen eine unterkunft',
        25: 'brauchen decken, warme kleidung',
        26: 'brauchen strom zum laden',
        27: 'brauchen transport',
        28: 'brauchen babynahrung, windeln',
        40: 'starke blutung',
        41: 'knochenbruch',
        42: 'atemnot',
        43: 'jemand ist bewusstlos',
        44: 'schwangere dabei',
        45: 'braucht dauermedikament (z. b. insulin)',
        46: 'verbrennungen',
        60: 'feuer',
        61: 'wasser steigt',
        62: 'einsturzgefahr',
        63: 'straße gesperrt',
        64: 'gasgeruch',
        65: 'schüsse oder kämpfe in der nähe',
        66: 'nicht hierher kommen',
        67: 'wasser nicht trinkbar',
        80: 'ja',
        81: 'nein',
        82: 'verstanden',
        83: 'hilfe kommt',
        84: 'in # minuten da',
        85: 'wo bist du?',
        86: 'bleib, wo du bist',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'sicher';
  @override
  String get seekTag => 'suche';
  @override
  List<String> get notfallTabs => const ['notruf', 'sicher', 'personen', 'orten'];
  @override
  String get safeTitle => 'ich bin in sicherheit';
  @override
  String get safeInfo => 'geht offen an alle, fälschungssicher. wer nach deinem namen sucht, findet die meldung, auch später. position nur ungefähr und nur, wenn du willst.';
  @override
  List<String> get safeStatus => const ['in sicherheit', 'leicht verletzt', 'in einer unterkunft', 'verlasse das gebiet', 'brauche hilfe, nicht dringend'];
  @override
  String get safePeople => 'personen';
  @override
  String safePeopleN(int n) => n == 0 ? 'allein' : n == 1 ? '1 person' : '$n personen';
  @override
  String get safeName => 'name, unter dem man dich sucht';
  @override
  String get safeWithPos => 'position mitsenden (~1 km)';
  @override
  String get safeSend => '[ status aktualisieren / senden ]';
  @override
  String safeSent(String t) => 'gesendet · $t. erneut senden ersetzt sie.';
  @override
  String get seekHint => 'name suchen';
  @override
  String get seekSend => '[ im netz suchen ]';
  @override
  String seekSent(String q) => 'suche nach "$q" gesendet. antworten erscheinen hier.';
  @override
  String get seekTooShort => 'mindestens 2 zeichen';
  @override
  String safeInNet(int n) => 'meldungen im netz ($n)';
  @override
  String seekingYou(String q) => 'jemand sucht nach dir ("$q")';
  @override
  String get seekingYouAct => 'tippen: "ich bin in sicherheit" senden';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'messenger ohne netz. dieses handy gibt die app weiter, ganz ohne internet.';
  @override
  String get webGetApk => '[ app für android laden ]';
  @override
  String get webApkHint => 'danach öffnen und „aus unbekannten quellen installieren“ erlauben.';
  @override
  String get webOpenBrowser => '[ sofort im browser mitmachen ]';
  @override
  String get webBrowserHint => 'für iphone und alle anderen: nachrichten, notruf, „ich bin in sicherheit“, suche. ohne installieren, ca. 250 KB.';
  @override
  String get webNothing => 'hier gibt es gerade nichts zu laden.';
  @override
  String get guestTitle => 'notfall-zugang';
  @override
  String get guestIntro => 'du bist über ein handy in der nähe mit dem offgrid-netz verbunden, ohne internet. lass diese seite offen.';
  @override
  String get guestYourName => 'dein name (so finden dich andere)';
  @override
  String get guestStart => '[ los ]';
  @override
  String get guestConnecting => 'verbinde …';
  @override
  String guestConnected(String a) => 'verbunden über $a';
  @override
  String get guestLost => 'verbindung weg, versuche es weiter …';
  @override
  String get guestWaiting => 'warte auf das handy …';
  @override
  String guestChatWith(String a) => 'nachrichten mit $a';
  @override
  String get guestWrite => 'nachricht';
  @override
  String get guestTabChat => 'chat';
  @override
  String get guestNoGps => 'im browser gibt es hier kein gps. schreib im chat dazu, wo du bist.';
  @override
  String get guestSosIdle => 'S O S\n\ntippen';
  @override
  String get guestSosArmed => 'nochmal tippen:\nnotruf an alle';
  @override
  String get shareInfo => 'ohne internet: andere handys laden die app von diesem handy. android bekommt die ganze app, iphones und alle anderen eine schlanke notfall-seite im browser.';
  @override
  String get shareHotspot => '[ eigenes wlan starten ]';
  @override
  String get shareNoNet => 'kein wlan. eigenes wlan starten oder den hotspot in den einstellungen einschalten.';
  @override
  String shareStats(int a, int b, int c) => 'geladen: app $a× · browser $b× · gäste verbunden: $c';
  @override
  String shareHotspotFailed(String a) => 'eigenes wlan geht nicht ($a). hotspot in den einstellungen einschalten.';
  @override
  String get shareOwnWifi => 'oder alle im selben wlan / hotspot:';
  @override
  String get buriedBtn => '[ verschüttet-modus ]';
  @override
  String get buriedHint => 'eingeschlossen? sendet tagelang ein lebenszeichen, spart akku.';
  @override
  String get buriedTitle => 'VERSCHÜTTET';
  @override
  String get buriedBeacon => 'sendet tagelang lebenszeichen über BLE';
  @override
  String buriedBattery(int pct, String left) => 'akku: $pct% · reicht ca. $left';
  @override
  String get buriedNoBattery => 'akku: unbekannt';
  @override
  String duration(int d, int h) => d > 1 ? '$d tage $h std' : d == 1 ? '1 tag $h std' : '$h std';
  @override
  List<String> get buriedTips => const ['klopfen statt rufen: spart kraft', 'mund und nase vor staub schützen', 'handy warm am körper halten', 'hörst du helfer: klopfen, dann rufen'];
  @override
  String get buriedSendNow => '[ jetzt notruf senden ]';
  @override
  String get buriedStop => '[ beenden: lange drücken (3s) ]';
  @override
  String sosRepeats(int n) => '$n× gerufen';
  @override
  String logBuriedOn(String adv) => 'verschüttet-modus an ($adv)';
  @override
  String get logBuriedOff => 'verschüttet-modus aus';
  @override
  String logBuriedSeen(String n, int rssi) => '!! verschüttete person in der nähe: $n ($rssi dBm)';
  @override
  String get searchTitle => 'retter-suchmodus';
  @override
  String get searchInfo => 'zeigt verschüttete handys in der nähe. langsam gehen, handy ruhig halten: je stärker das signal, desto näher. bluetooth sucht jetzt schnell und braucht mehr akku.';
  @override
  String get searchSoundOn => '[ ton: an ]';
  @override
  String get searchSoundOff => '[ ton: aus ]';
  @override
  String get searchNone => 'noch kein verschüttetes handy in reichweite (bluetooth reicht etwa 10–30 m, durch trümmer weniger).';
  @override
  String get searchWarmer => 'wärmer ++';
  @override
  String get searchColder => 'kälter --';
  @override
  String get searchSteady => 'gleich bleibend';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'vor $s s';
  @override
  String get searchFoundBtn => '[ als gefunden markieren ]';
  @override
  String searchFoundBy(String who, String at) => 'gefunden von $who · $at';
  @override
  String logFound(String a, String b) => 'gefunden: $a (von $b)';
  @override
  String get protectTitle => 'funk-schutzmodus';
  @override
  List<String> get protectModes => const ['normal', 'leise', 'unsichtbar'];
  @override
  String get protectWarn => 'ehrlich: jeder funk ist ortbar. auch "unsichtbar" sendet, sobald du schreibst oder dich verbindest.';
  @override
  String get wipeBtn => '[ alles löschen: lange drücken (3s) ]';
  @override
  String get wipeInfo => 'löscht schlüssel, kontakte, chats und einstellungen sofort. nicht rückgängig zu machen.';
  @override
  String logProtect(String m) => 'schutzmodus: $m';
  @override
  List<String> get markKinds => const ['wasser', 'essen', 'unterkunft', 'arzt', 'strom/laden', 'netz', 'sammelpunkt', 'gefahr', 'gesperrt', 'feuer', 'überflutet', 'einsturz'];
  @override
  String get markHint => 'Lange drücken: Lagepunkt setzen\n(+ wasser, ! gefahr, sammelpunkt)';
  @override
  String get markAddTitle => 'punkt hier setzen – für alle sichtbar:';
  @override
  String markSent(String k) => '„$k“ gesendet';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'von $yes bestätigt${known > 0 ? ' · $known ${known == 1 ? 'kontakt' : 'kontakte'}' : ''}${no > 0 ? ' · $no: stimmt nicht mehr' : ''} · zuletzt $ago';
  @override
  String markLeft(String d) => 'gilt noch $d';
  @override
  String get markYes => '[ stimmt ]';
  @override
  String get markNo => '[ stimmt nicht mehr ]';
  @override
  String get bgInfo => 'sonst beendet android die app im hintergrund nach einiger zeit. so zeigt offgrid eine dauerhafte benachrichtigung und leitet weiter nachrichten weiter, auch wenn die app zu ist. kostet etwas akku.';
  @override
  String bgText(int n) => 'funkt im hintergrund · $n in der nähe';
  @override
  String get bgBuried => 'verschüttet-modus: lebenszeichen läuft';
  @override
  String get protectBlink => 'alle 60 s kurz sichtbar';
  @override
  String get calcTitle => 'rechner';
  @override
  String get calcBtn => '[ tarnung: taschenrechner-modus ]';
  @override
  String get calcInfo => 'die app sieht dann aus wie ein taschenrechner (er rechnet wirklich) und funkt weiter. zurück: code eintippen und = drücken. auch nach einem neustart bleibt der rechner, bis der code kommt. mitteilungen über neue nachrichten und notrufe bleiben dann aus.';
  @override
  String get calcCodeHint => 'code (4–8 ziffern)';
  @override
  String get calcStart => '[ starten ]';
  @override
  String get calcBadCode => 'der code braucht 4–8 ziffern';

  @override
  List<String> get radioIssues => const ['bluetooth ist aus – nachrichten können nicht gesendet werden', 'offgrid darf bluetooth nicht nutzen – nachrichten können nicht gesendet werden', 'dieses gerät hat kein bluetooth – nachrichten gehen nur über wlan', 'dieser browser kann kein bluetooth – nutze chrome oder edge, oder das wlan eines offgrid-handys', 'verbinde den browser per bluetooth mit einem offgrid-handy oder lora-modul in der nähe'];

  @override
  List<String> get radioFixes => const ['einschalten', 'erlauben', '', '', 'verbinden'];

  @override
  String get sosWaiting => 'S O S\n\nwartet auf\nverbindung';

  @override
  String sosQueued(String? acc) => "noch nicht gesendet: kein gerät in reichweite. dein sos geht automatisch raus, sobald eins in der nähe ist${acc == null ? ' (ohne position)' : ' · position ±$acc'}";

  @override
  String get startFailed => 'offgrid konnte nicht starten. bitte app schließen und neu öffnen; hilft das nicht, neu installieren.';

  @override
  String sosHeard(int n) => n == 0 ? 'noch auf keinem anderen gerät angezeigt' : 'angezeigt auf $n gerät${n == 1 ? '' : 'en'}';

  @override
  String sosOnTheWay(int n) => '$n unterwegs';

  @override
  String sosEta(int m) => 'ca. $m min';

  @override
  String get sosEtaNone => 'ohne zeit';

  @override
  String sosBattery(int b) => 'akku $b %';

  @override
  String get sosRepeatInfo => 'wiederholt sich alle 5 min mit position und akku, bis du es beendest';

  @override
  String get sosEnd => 'sos beenden';

  @override
  String get sosEndHint => 'sendet allen eine entwarnung („ich bin in sicherheit“)';

  @override
  String sosEnded(String time) => 'entwarnung $time · in sicherheit';

  @override
  String get sosComeBtn => 'ich komme';

  @override
  String get sosComeChange => 'zeit ändern';

  @override
  String get sosReplyBtn => 'antworten';

  @override
  String get sosMapBtn => 'karte';

  @override
  String get sosComeTitle => 'wann bist du da? alle sehen, dass du kommst.';

  @override
  String get sosComeWithPos => 'meinen standort mitsenden';

  @override
  String sosYouComing(String eta) => 'du bist unterwegs · $eta';

  @override
  String get sosContactNote => 'aus einem notruf · nicht geprüft · verschwindet 72 h nach der entwarnung';

  @override
  String get sosContactKeep => 'behalten';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'je paket: kopf 10 b · hinweis 2 b · prüfsumme 16 b';
  @override
  String logoShort(String style) => 'logo: $style';
  @override
  String get encrypted => 'verschlüsselt';
  @override
  String get techToggle => 'technische angaben';
  @override
  String get techTitle => 'technik';
  @override
  String get helpTitle => 'hilfe';
  @override
  Map<String, String> get help => const {
        'hop': 'ein sprung von handy zu handy. „2 hops“ heißt: die nachricht ist über zwei andere handys gereist.',
        'mesh': 'das netz aus allen handys in der nähe. jedes reicht nachrichten weiter, auch für fremde – so geht es ohne internet und mobilfunk.',
        'verschlüsselt': 'nur ihr beide könnt die nachricht lesen, auch die handys dazwischen nicht.',
        'fälschungssicher': 'jede meldung trägt eine digitale unterschrift. niemand kann in deinem namen etwas senden oder sie verändern.',
        'lora': 'funk über mehrere kilometer mit einem kleinen zusatzgerät. sehr langsam: nur text, keine fotos und sprache.',
        'sendezeit': 'funkgeräte dürfen nur einen teil der zeit senden. die zahl zeigt, wie viel davon das lora-gerät gerade nutzt.',
        'og-pack': 'die app packt text vor dem senden klein, damit er schneller durch den funk geht.',
        'byte (b)': 'maß für die größe. je weniger bytes, desto schneller kommt eine nachricht an.',
        'zustellung': '~ wartet: noch auf deinem handy. > unterwegs: ein anderes gerät trägt sie weiter. >> angekommen: auf dem handy des empfängers. >>> gelesen: geöffnet (wenn er das zeigt). x nicht angekommen: nach 24 h aufgegeben. antippen zeigt den verlauf.',
        'internet': 'hat das handy wlan oder mobilfunk, gehen nachrichten zusätzlich über öffentliche relays (vermittler im internet). sie bleiben dort bis zu 24 h, falls der empfänger offline ist. notrufe gehen auch an alle in der gegend.',
        'gruppe': 'bis zu 16 leute mit einem gemeinsamen schlüssel. jedes mitglied darf einladen; admins dürfen entfernen. verpasste nachrichten der letzten 7 tage holt dein handy von den anderen nach.',
        'karten': 'straßen, wege und orte für unterwegs ohne netz, in stufen: umgebung (auch häuser, geschäfte und haltestellen), region (alle straßen und wege mit namen), land (alle straßen), grob. laden über OpenFreeMap (OpenStreetMap), standardmäßig nur im wlan. geladene karten kannst du an handys in der nähe weitergeben.',
        'kontakt-link': 'damit nimmt dich jemand als kontakt auf, ohne dass ihr euch trefft: per link über eine andere app oder als qr-code. der link enthält deinen namen und deinen öffentlichen schlüssel. ein neuer link macht den alten ungültig.',
        'selbst löschen': 'nachrichten verschwinden nach der gewählten zeit auf allen handys im chat. beim absender läuft die zeit ab dem senden, beim empfänger ab dem lesen.',
        'sicherung': 'eine verschlüsselte datei mit deiner identität, deinen kontakten und chats. damit ziehst du auf ein neues handy um.',
      };
  @override
  List<String> get strengthWords => const ['schwach', 'mittel', 'stark'];
  @override
  String signal(String word) => 'signal $word';
  @override
  String peilTarget(String who) => 'signalpeilung: $who';
  @override
  String get peilStart => 'handy vor die brust halten und langsam einmal im kreis drehen (etwa 20 s). dein körper schirmt das signal von hinten ab – so findet die app die richtung.';
  @override
  String get peilStartBtn => '[ richtung bestimmen ]';
  @override
  String peilTurning(int deg) => 'langsam weiterdrehen … $deg° von 360°';
  @override
  String get peilUnclear => 'keine klare richtung: das signal ist ringsum gleich stark. ein paar meter weitergehen und nochmal drehen.';
  @override
  String get peilGo => 'langsam in pfeilrichtung gehen. wird das signal deutlich schwächer, meldet sich die app.';
  @override
  String get peilRecheck => 'das signal wird schwächer. bleib stehen und prüfe die richtung nochmal.';
  @override
  String get peilAgainBtn => '[ nochmal drehen ]';
  @override
  String get peilNear => 'ganz nah: langsam absuchen, rufen, klopfen, lauschen.';
  @override
  String get peilNoCompass => 'kein kompass auf diesem gerät: dem signal folgen – stärker heißt näher.';
  @override
  String get peilPick => '[ anpeilen ]';
  @override
  String get peilSem => 'richtungspfeil';
  @override
  String get waitNoOne => 'noch kein handy in reichweite. geh näher zu anderen oder höher – die nachricht geht von selbst raus.';
  @override
  String longWay(String name) => 'noch nicht angekommen. das netz trägt sie bis zu 24 h weiter, bis $name erreichbar ist.';
  @override
  String failedInfo(String name) => 'in 24 h war $name nicht erreichbar.';
  @override
  String get resendBtn => '[ nochmal senden ]';
  @override
  String get receiptTitle => 'zustellung';
  @override
  String get receiptSentAt => 'gesendet';
  @override
  String get lageTitle => 'lage';
  @override
  String lageLink(int n) => n == 0 ? 'niemand in reichweite – nachrichten warten' : n == 1 ? '1 handy in der nähe' : '$n handys in der nähe';
  @override
  String lageSos(int n) => n == 0 ? 'kein notruf in der nähe' : n == 1 ? '1 notruf in der nähe · antippen' : '$n notrufe in der nähe · antippen';
  @override
  String lageOk(int n) => '$n in sicherheit';
  @override
  String lageHelp(int n) => n == 1 ? '1 braucht hilfe' : '$n brauchen hilfe';
  @override
  String lageNone(int n) => '$n ohne meldung';
  @override
  String get lagePeople => 'meine leute';
  @override
  String get lageNoNews => 'keine meldung';
  @override
  String lageLastHeard(String time) => 'zuletzt gehört $time';
  @override
  String lageSafeDone(String time) => 'in sicherheit gemeldet $time · ändern';
  @override
  String get lageConnected => 'verbunden';
  @override
  String get netTitle => 'internet';
  @override
  String get netToggle => 'internet nutzen';
  @override
  String get netMobileToggle => 'fotos und sprache auch über mobilfunk';
  @override
  String get netInfo => 'wenn das handy internet hat, gehen nachrichten zusätzlich über öffentliche relays – verschlüsselt, auch zu kontakten weit weg. was du schreibst, sieht das relay nicht. es sieht aber deine ip-adresse, die ungefähre gegend und kann erkennen, welche geräte einander schreiben. ohne internet läuft alles weiter über funk.';
  @override
  String get netProtectOff => 'im schutzmodus leise und unsichtbar bleibt das internet aus.';
  @override
  String netLine(int up, int total) => up == 0 ? 'internet: kein relay erreichbar' : 'internet: $up von $total relays verbunden';
  @override
  String get netLineOff => 'internet aus';
  @override
  List<String> get relayStates => const ['aus', 'verbinde', 'verbunden', 'gestört'];
  @override
  String get logNetOn => 'internet an';
  @override
  String get logNetOff => 'internet aus';
  @override
  String logNet(int up, int total) => 'internet: $up/$total relays';
  @override
  String get groupTag => 'gruppe';
  @override
  String get groupInvite => 'einladung in eine gruppe';
  @override
  String members(int n) => n == 1 ? '1 mitglied' : '$n mitglieder';
  @override
  String get groupOpen => 'öffnen';
  @override
  String get groupJoin => 'beitreten';
  @override
  String logGroupRemoved(String who) => 'aus einer gruppe entfernt von $who';
  @override
  String get newGroup => 'neue gruppe';
  @override
  String get groupName => 'name der gruppe';
  @override
  String get groupInviteWho => 'wen einladen?';
  @override
  String get groupCreate => 'gründen';
  @override
  String get groupAdmin => 'admin';
  @override
  String get groupInviteBtn => 'einladen';
  @override
  String get groupLeave => 'austreten';
  @override
  String groupLeaveAsk(String name) => 'aus „$name“ austreten? der verlauf wird auf diesem handy gelöscht.';
  @override
  String get makeAdmin => 'zum admin machen';
  @override
  String get removeMember => 'entfernen';
  @override
  String removeAsk(String who) => '$who aus der gruppe entfernen? alle anderen bekommen einen neuen schlüssel.';
  @override
  String get groupRemovedNote => 'du bist nicht mehr in dieser gruppe.';
  @override
  String get deleteChat => 'chat löschen';
  @override
  String groupDelivered(int d, int n) => 'angekommen bei $d von $n';
  @override
  String groupRead(int r, int n) => 'gelesen von $r von $n';
  @override
  String get receiptNotYet => 'noch nicht';
  @override
  String get groupFull => 'die gruppe ist voll (16).';
  @override
  String get groupNearbyHint => 'noch kein kontakt? wer in der nähe ist, kannst du hier hinzufügen – vorher den code vergleichen.';
  @override
  String groupInvited(String who) => 'einladung an $who gesendet';
  @override
  String get groupNoContacts => 'alle kontakte sind schon dabei.';
  @override
  String get groupCatchUp => 'verpasste nachrichten der letzten 7 tage holt dein handy von den anderen mitgliedern nach.';
  @override
  String get groupInfoSem => 'mitglieder und einstellungen der gruppe';
  @override
  String get iosHint => 'iphone: am zuverlässigsten mit offener app. im hintergrund findet es andere iphones nur schlecht, android-handys schon.';
  @override
  String get mapsInfo => 'straßen, wege und orte für unterwegs ohne netz. kartendaten © OpenStreetMap-mitwirkende, geladen über OpenFreeMap.';
  @override
  String get mapsNoWeb => 'karten laden geht nur in der app, nicht im browser.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB laden · ~$kept MB auf dem handy';
  @override
  String get mapsWhere => '[ gps: wo bin ich? ]';
  @override
  String stageArea(String town) => 'umgebung $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'alles: häuser, straßennamen, geschäfte, haltestellen', 'state': 'alle straßen und wege mit namen', 'country': 'alle straßen, viele wege, orte', 'coarse': 'grob: autobahnen und städte'};
  @override
  Map<String, String> get stageNames => const {'area': 'umgebung', 'state': 'region', 'country': 'land', 'coarse': 'grob'};
  @override
  String get mapsNoGps => 'kein gps. länder auswählen:';
  @override
  Map<String, String> get continents => const {'africa': 'afrika', 'antarctica': 'antarktis', 'asia': 'asien', 'europe': 'europa', 'northamerica': 'nordamerika', 'oceania': 'ozeanien', 'seas': 'meere', 'southamerica': 'südamerika'};
  @override
  String stageCoarse(String continent) => 'länder in $continent auswählen …';
  @override
  String get mapsAll => 'alle';
  @override
  String mapsLoadBtn(int mb) => '[ laden · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'kein wlan: lädt, sobald wlan da ist (oder unten mobilfunk erlauben).';
  @override
  String get mapsPrivacy => 'beim laden sieht OpenFreeMap, welche gegend du lädst – wie bei jeder online-karte. sonst geht nichts raus.';
  @override
  String get mapsNone => 'noch keine karte geladen. die grundkarte (länder, küsten, regionen) ist immer dabei.';
  @override
  String get mapsNewHead => 'karte laden';
  @override
  Map<String, String> get jobStates => const {'running': 'lädt', 'waitwifi': 'wartet auf wlan', 'waitnet': 'wartet auf internet', 'paused': 'angehalten', 'failed': 'fehler beim laden – später nochmal'};
  @override
  String get mapsPause => '[ anhalten ]';
  @override
  String get mapsResume => '[ weiter ]';
  @override
  String get mapsCancel => '[ abbrechen ]';
  @override
  String mapsStand(String date) => 'stand $date';
  @override
  String get mapsSend => '[ weitergeben ]';
  @override
  String get mapsRefresh => '[ aktualisieren ]';
  @override
  String get mapsDelete => '[ löschen ]';
  @override
  String get mapsNearbyInfo => 'ein handy in der nähe tippt bei einer karte „weitergeben“. ihr müsst im selben wlan sein oder in seinem hotspot (einstellungen > app weitergeben).';
  @override
  String get mapsSearch => '[ suchen ]';
  @override
  String get mapsSearching => '[ suche … ]';
  @override
  String get mapsNoneNearby => 'keine karten gefunden. seid ihr im selben wlan?';
  @override
  String get mapsGet => '[ laden ]';
  @override
  String get mapsGot => 'geladen';
  @override
  String get mapsSendTitle => 'karte weitergeben';
  @override
  String get mapsSendInfo => 'die karte ist jetzt freigegeben. das andere handy muss im selben wlan sein oder in deinem hotspot (einstellungen > app weitergeben). dort: einstellungen > offline-karten > von handys in der nähe > suchen.';
  @override
  String get mapsStop => '[ fertig ]';
  @override
  String statusPeers(int n) => '$n peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'akku: $p%';
  @override
  String get notfallTitle => 'notfall & sos';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'ersteinrichtung';
  @override
  String get sosHold => 'lange drücken (3s)';
  @override
  String get sosHoldSub => 'sendet notruf mit gps an alle';
  @override
  String get quickTitle => 'schnell-meldung (1 Byte / multi-lang)';
  @override
  String get rescueBtn => 'retter-suchmodus';
  @override
  String modeActive(String m) => '$m-modus aktiv:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'hintergrund & akku';
  @override
  String get pageLora => 'lora & meshtastic';
  @override
  String get pageShare => 'teilen ohne netz';
  @override
  String get pageContact => 'kontakt & schlüssel';
  @override
  String get pageMaps => 'offline-karten';
  @override
  String get pageMesh => 'mesh & nodes';
  @override
  String get pageSafe => 'sicher & suche';
  @override
  String get pageSearch => 'orten (retter)';
  @override
  String get transports => 'transports';
  @override
  String meshLine(int n, int h) => 'peers in reichweite: $n · aktive hops: 1-$h';
  @override
  String get peersTitle => 'peers in reichweite';
  @override
  String get relayTitle => 'mesh relay status';
  @override
  String get relayOn => 'active';
  @override
  String get relayOff => 'off';
  @override
  String relayInfo(int n, int k) => 'gesendet: $n pkt · gepuffert: $k pkt';
  @override
  String get meshLegend => '=== direkt · ··· über andere';
  @override
  String get safeSection => 'status-meldung senden';
  @override
  String get seekSection => 'personensuche im netz';
  @override
  String get seekLabel => 'suche:';
  @override
  String get nameLabel => 'name:';
  @override
  String get inputLabel => 'eingabe:';
  @override
  String get statusLabel => 'status:';
  @override
  String get statusNone => 'noch nichts gemeldet';
  @override
  String get peopleCount => 'personenzahl:';
  @override
  String get buriedActive => 'verschüttet-modus aktiv';
  @override
  String get buriedCall => 'notruf:';
  @override
  String buriedCallInfo(int n, String at) => 'gesendet $n× · nächster um $at';
  @override
  String get buriedEnergy => 'akku & energie';
  @override
  String get buriedEco => '[ display dunkel · funk gedrosselt ]';
  @override
  String get tipsTitle => 'verhaltenstipps:';
  @override
  String get searchShort => 'peilen: verschüttete handys in der nähe';
  @override
  String get signalLabel => 'signal';
  @override
  String get distLabel => 'entfernung';
  @override
  String get trendLabel => 'trend';
  @override
  String get detectedTitle => 'detektierte notrufe';
  @override
  String get setupWelcome => 'willkommen bei offgrid - mesh messenger';
  @override
  String get langHead => 'sprache / language';
  @override
  String get nameHead => 'dein name & handle';
  @override
  String get keyLine => 'generiere schlüssel...';
  @override
  String get logoLine => 'logo-stil:';
  @override
  String get mapHead => 'offline-karte vorab laden?';
  @override
  String get finish => 'fertig & starten';
  @override
  String get mapsSource => 'kartenquelle: OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'größe:';
  @override
  String get installed => 'installiert [ok]';
  @override
  String get ready => 'bereit';
  @override
  String get mapTransfer => 'wlan karten-transfer (mesh)';
  @override
  String get wifiOnly => 'download nur im wlan (nicht mobil)';
  @override
  String get shareLead => 'kein internet? app direkt weitergeben:';
  @override
  String get shareStart => '[ teilen starten ]';
  @override
  String get shareStep1 => '1. wlan verbinden';
  @override
  String get shareStep2 => '2. im browser öffnen';
  @override
  String shareNet(String s) => 'netzwerk: $s';
  @override
  String sharePass(String s) => 'passwort: $s';
  @override
  String get guestHead => 'browser-gastzugang (og-web)';
  @override
  String get fpLabel => 'fingerabdruck (Ed25519):';
  @override
  String get fpCheck => '[ fingerabdruck prüfen ]';
  @override
  String fpCompare(String mine) => 'vergleicht die codes auf beiden handys. auf dem anderen handy muss dieser code stehen. dein eigener code: $mine';
  @override
  String get verified => '[x] geprüft';
  @override
  String get unverified => '[!] UNVERIFIZIERT';
  @override
  String get verifyBtn => '[✓ bestätigen: persönlich getroffen]';
  @override
  String get cryptoTitle => 'krypto-daten:';
  @override
  String get cryptoInfo => 'X25519 schlüsseltausch: aktiv\nChaCha20-Poly1305: ende zu ende';
  @override
  String get radioModule => 'external radio module';
  @override
  String get noModule => 'kein lora-modul verbunden';
  @override
  String get outdated => 'ältere version, bitte aktualisieren';
  @override
  String loraRows(int air, int queued, int held) => 'sendezeit: $air % genutzt\nwarteschlange: $queued pkt\naufbewahrt: $held pkt';
  @override
  String get bridgeTitle => 'meshtastic bridge';
  @override
  String get trafficTitle => 'radio traffic & telemetry';
  @override
  String trafficInfo(int n, String b) => 'gesendet: $n pkt · $b';
  @override
  String get bgService => 'background service';
  @override
  String get batteryTitle => 'battery & endurance';
  @override
  String get batteryLevel => 'akkustand';
  @override
  String get queueTitle => 'packet queue summary';
  @override
  String queueInfo(int k) => 'puffer: $k pkt (24h gültig)';
  @override
  String get queuePrio => 'priorität:';
  @override
  String get queueOrder => ' > text > rest';
  @override
  String get langSelector => 'language selector';
  @override
  String get voiceBox => 'voice Codec2 & audio';
  @override
  String get voiceBoxInfo => 'codec: Codec2 (150 byte/s)\nbitrate: 1200 bps\nmax. länge: 30 s';
  @override
  String get logoPicker => 'sticker & logo picker';
  @override
  String get activeLogo => 'aktives logo:';
  @override
  List<List<String>> get protectPoints => const [['Andere sehen dich in der Nähe.', 'Leitet Mesh-Nachrichten weiter.', 'Bestätigt Empfang und Lesen.'], ['Handelt passiv, wirbt nicht aktiv.', 'Leitet Mesh-Nachrichten weiter.', 'Keine Lesebestätigungen.'], ['Nur empfangen, wirbt nicht.', 'Leitet nichts weiter.', 'Dein Name bleibt verborgen.']];
  @override
  List<String> get guestPoints => const ['android lädt die .apk direkt', 'ios/browser läuft direkt im web', 'voller mesh-knoten via webassembly'];
  @override
  String get quickSend => '[ an kontakt senden ]';
  @override
  String get quickTo => 'an wen?';
  @override
  String quickSent(String who) => 'schnell-meldung an $who gesendet';
  @override
  String get sosKind => 'art des notrufs';
  @override
  String get activeTag => '(aktiv)';
  @override
  String get foundLabel => 'gefunden:';
  @override
  String get bgPause => '[ hintergrunddienst anhalten ]';
  @override
  String get bgResume => '[ hintergrunddienst starten ]';
  @override
  String queueWaiting(int n) => 'wartet auf versand: $n nachr.';
  @override
  String get audioTest => 'audio-test:';
  @override
  String get playTest => 'testton';
  @override
  String get photoQuality => 'photo & ascii quality';
  @override
  String get resolution => 'zeichen:';
  @override
  String get rendering => 'darstellung:';
  @override
  String get moduleHint => 'ein modul mit offgrid-firmware (Heltec V3, XIAO S3) verbindet sich per bluetooth von selbst.';
  @override
  String get wipeChat => '[ schnell-löschen: chat vernichten (3s) ]';

  @override
  String get blocked => 'blockiert';

  @override
  String get blockedNote => 'blockiert: private nachrichten kommen nicht an, notrufe schon.';

  @override
  String get unblock => 'zulassen';

  @override
  String get deleteContact => '[ kontakt löschen (3s) ]';

  @override
  String get blockContact => '[ kontakt blockieren (3s) ]';

  @override
  String get unblockContact => '[ blockierung aufheben (3s) ]';
  @override
  String get youHere => 'du hier';
  @override
  String get pageLink => 'kontakt-link';
  @override
  String get linkLead => 'so findet ihr euch, ohne euch zu treffen: schick deinen link über eine andere app oder lass deinen code scannen.';
  @override
  String get linkMine => 'mein link';
  @override
  String get linkMineInfo => 'wer diesen link hat, kann dir schreiben. gib ihn nur leuten, die das sollen.';
  @override
  String get linkShare => '[ link teilen ]';
  @override
  String get linkCopy => '[ link kopieren ]';
  @override
  String get copied => 'kopiert.';
  @override
  String linkShareText(String url) => 'mein kontakt bei offgrid: $url';
  @override
  String get linkAdd => 'kontakt hinzufügen';
  @override
  String get linkPasteHint => 'link hier einfügen';
  @override
  String get linkAddBtn => '[ hinzufügen ]';
  @override
  String get linkScan => '[ qr-code fotografieren ]';
  @override
  String get linkPic => '[ qr-code aus einem bild ]';
  @override
  String get linkBad => 'das ist kein vollständiger kontakt-link. kopiere ihn noch einmal ganz.';
  @override
  String get linkNoQr => 'kein qr-code zu erkennen. geh näher heran und halte das handy ruhig.';
  @override
  String get linkOwn => 'das ist dein eigener link.';
  @override
  String linkKnown(String who) => '$who ist schon dein kontakt.';
  @override
  String linkAddBody(String fp) => 'code: $fp\n\nein link kann unterwegs vertauscht werden. ganz sicher ist der kontakt erst, wenn ihr eure codes vergleicht, zum beispiel am telefon.';
  @override
  String get linkNetOff => 'das internet ist unter „ich“ aus. dein kontakt erfährt erst von dir, wenn ihr über funk verbunden seid.';
  @override
  String get linkWaits => 'wartet auf antwort';
  @override
  String get linkWaitNote => 'wartet auf antwort. dein kontakt sieht dich, sobald sein handy erreichbar ist.';
  @override
  String get linkUsed => 'hat deinen kontakt-link benutzt';
  @override
  String get linkUsedNote => 'hat deinen kontakt-link benutzt · nicht geprüft';
  @override
  String get linkRenew => '[ neuen link machen (3s) ]';
  @override
  String get linkRenewInfo => 'der alte link geht dann nicht mehr. deine kontakte bleiben.';
  @override
  String get linkRenewed => 'neuer link. der alte gilt nicht mehr.';
  @override
  String get block => 'blockieren';
  @override
  String get msgMenu => 'nachricht';
  @override
  String get reply => 'antworten';
  @override
  String get copyText => 'text kopieren';
  @override
  String get delete => 'löschen';
  @override
  String get deleteInfo => 'löschen entfernt die nachricht nur auf deinem handy.';
  @override
  String get deleteStops => 'löschen stoppt auch das senden. ist die nachricht schon unterwegs, kann sie trotzdem ankommen.';
  @override
  String replyTo(String who) => 'antwort an $who';
  @override
  String get replyGone => 'nachricht nicht mehr da';
  @override
  String get replyStop => 'antwort abbrechen';
  @override
  String get searchChats => 'in chats suchen';
  @override
  String get findTag => 'suche';
  @override
  String get searchHint => 'wort oder name';
  @override
  String get findNone => 'nichts gefunden.';
  @override
  String get chatBox => 'dieser chat';
  @override
  String get muteToggle => 'stumm: keine mitteilungen (notrufe immer)';
  @override
  String get muted => 'stumm';
  @override
  String get ttlTitle => 'nachrichten löschen sich:';
  @override
  String get ttlNever => 'nie';
  @override
  String ttlAfter(String span) => 'nach $span';
  @override
  String ttlSub(String span) => 'löscht nach $span';
  @override
  String get ttlInfo => 'gilt für alle in diesem chat, ab der nächsten nachricht. die zeit läuft ab dem senden, beim empfänger ab dem lesen. alle brauchen die neueste version von offgrid. abfotografieren verhindert das nicht.';
  @override
  String get pageBackup => 'sicherung & umzug';
  @override
  String get backupLead => 'geht das handy verloren, ist ohne sicherung alles weg: dein name, deine kontakte, deine chats. bewahre die datei woanders auf, nicht nur auf diesem handy.';
  @override
  String get backupMake => 'sicherung machen';
  @override
  String get passHint => 'passwort, mindestens 8 zeichen';
  @override
  String get passAgain => 'passwort wiederholen';
  @override
  String get passShort => 'das passwort braucht mindestens 8 zeichen.';
  @override
  String get passDiffers => 'die beiden passwörter sind verschieden.';
  @override
  String get passInfo => 'schreib dir das passwort auf. ohne es lässt sich die datei nie wieder öffnen.';
  @override
  String get backupSave => '[ als datei speichern ]';
  @override
  String get backupShare => '[ an andere app geben ]';
  @override
  String get backupWorking => 'moment ...';
  @override
  String get backupSaved => 'sicherung gespeichert.';
  @override
  String get backupFailed => 'das hat nicht geklappt. versuch es noch einmal.';
  @override
  String get backupNotIn => 'nicht dabei: nachrichten, die sich selbst löschen, geladene karten und der code vom taschenrechner.';
  @override
  String get restoreTitle => 'sicherung einspielen';
  @override
  String get restoreInfo => 'auf dem neuen handy: datei wählen, passwort eingeben, fertig.';
  @override
  String get restorePick => '[ datei wählen ]';
  @override
  String get restorePass => 'passwort der sicherung';
  @override
  String get restoreOpen => '[ öffnen ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'sicherung von $name vom $date\nkontakte: $contacts · chats: $chats';
  @override
  String get restoreWarn => 'was jetzt auf diesem handy in offgrid ist, wird ersetzt und ist dann weg.';
  @override
  String get restoreOnce => 'benutze danach nur noch ein handy. lösche offgrid auf dem alten, sonst gehen nachrichten verloren.';
  @override
  String get restoreBtn => '[ einspielen (3s) ]';
  @override
  String get restoreDone => 'sicherung eingespielt.';
  @override
  List<String> get restoreErrors => const ['das ist keine sicherung von offgrid.', 'die sicherung kommt von einer neueren version. aktualisiere zuerst die app.', 'das passwort stimmt nicht, oder die datei ist beschädigt.'];
  @override
  String get setupRestore => '[ ich habe eine sicherung ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minute', 'minuten'), ('stunde', 'stunden'), ('tag', 'tagen'), ('woche', 'wochen')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'nachrichten bleiben ab jetzt erhalten' : 'nachrichten löschen sich ab jetzt nach ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'einstellungen';
  @override
  String get grpGeneral => 'allgemein';
  @override
  String get grpSecurity => 'sicherheit';
  @override
  String get grpConnect => 'verbindung';
  @override
  String get grpMaps => 'karten';
  @override
  String get grpMore => 'mehr';
  @override
  String get setLang => 'sprache';
  @override
  String get setCalc => 'taschenrechner-modus';
  @override
  String get setShake => '5× schütteln löscht alles';
  @override
  String get valOn => 'an';
  @override
  String get valOff => 'aus';
  @override
  String get notConnected => 'nicht verbunden';
  @override
  String get pageLegend => 'symbole & legende';
  @override
  String get legendPlaces => 'wichtige stellen';
  @override
  String get legendWays => 'wege & flächen';
  @override
  String get legendMarks => 'von dir und anderen';
  @override
  String get legendHow => 'karte lange drücken: lagepunkt setzen, z. b. wasser, gefahr oder sammelpunkt. je näher du heranzoomst, desto mehr symbole und namen erscheinen.';
  @override
  String get setPower => 'mitteilungen & akku';
  @override
  String get setShare => 'app weitergeben';
  @override
  String get wipeShort => 'löscht sofort alles auf diesem handy';
  @override
  String get pageMedia => 'foto & sprache';
  @override
  String get pageName => 'name & logo';
  @override
  String get linkQr => 'kontakt-link & qr-code';
  @override
  String get meshSettings => 'verbindungen einstellen';
  @override
  String get mapsExact => 'genau laden (alle straßen, groß)';
  @override
  String get mapsOldHint => 'ältere karte: aktualisieren bringt straßennamen, häuser und mehr orte.';
  @override
  String mapsCount(int n) => '$n geladen';
  @override
  String mapNoCountry(String c) => 'genaue karte fehlt: $c';
  @override
  String mapOldCountry(String c) => 'neue, genauere karte: $c';
  @override
  List<String> get legendPoi => const ['krankenhaus', 'bahnhof', 'polizei', 'feuerwehr', 'apotheke', 'trinkwasser', 'schutzhütte', 'berggipfel', 'campingplatz', 'straßenbahn', 'supermarkt, laden', 'toilette', 'tankstelle', 'schule, hochschule', 'arztpraxis', 'bäckerei', 'geldautomat, bank', 'bushaltestelle', 'ladesäule'];
  @override
  List<String> get legendLines => const ['autobahn, schnellstraße', 'hauptstraße', 'land- und kreisstraße', 'nebenstraße', 'weg, pfad', 'bahngleis', 'wasser', 'wald', 'häuser'];

  // karte: suchen
  @override
  String get mapSearch => 'suchen';
  @override
  String get mapSearchLabel => 'suche:';
  @override
  String get mapSearchHint => 'ort, straße, apotheke …';
  @override
  String get findNear => 'in der nähe';
  @override
  String get findPlaces => 'orte';
  @override
  String get findStreets => 'straßen';
  @override
  String get findSpots => 'stellen';
  @override
  String get findStreet => 'straße';
  @override
  String get findNote => 'entfernung ist luftlinie. quelle: deine geladene karte.';
  @override
  String get findFromCenter => 'dein standort ist nicht bekannt: entfernung ab der kartenmitte.';
  @override
  String get findWorking => 'karten werden durchgesehen …';
  @override
  String get findNothing => 'nichts gefunden. bei straßen weiter weg den ort dazuschreiben, z. b. „rheinstraße mainz“.';
  @override
  String findExactHave(String c) => 'apotheken, toiletten, läden und nebenstraßen stehen nur in der genauen umgebungskarte. du hast sie für: $c.';
  @override
  String get findExactNone => 'apotheken, toiletten, läden und nebenstraßen stehen nur in der genauen umgebungskarte. hier fehlt sie noch.';
  @override
  String get findLoadHere => '[ genaue umgebung laden ]';
  @override
  String findLoadAt(String c) => '[ umgebung $c laden ]';
  @override
  String get findLoadOther => '[ andere umgebung laden ]';
  @override
  String get findLoadAsk => 'such den ort und tippe ihn an, dann kannst du seine umgebung laden.';
  @override
  String get beeline => 'luftlinie';
  @override
  String findSent(String n) => 'gesendet an $n';
  @override
  List<String> get findPlaceKinds => const ['stadt', 'stadt', 'dorf', 'ortsteil', 'gewässer'];
  @override
  List<String> get findWords => const ['klinik,spital,notaufnahme,hospital', 'zug,bahn,u-bahn,s-bahn', 'polizeirevier,wache', 'brandwache', 'medikamente,medizin', 'wasser,brunnen', 'hütte,unterstand,biwak', 'gipfel,berg', 'camping,zeltplatz', 'tram,haltestelle', 'laden,einkaufen,lebensmittel,markt', 'wc,klo', 'benzin,diesel,tanken', 'universität,uni', 'arzt,doktor,praxis', 'bäcker,brot', 'bank,bankomat,geld', 'bus,haltestelle', 'strom,laden auto,e-auto'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'standort läuft';
  @override
  String get liveOver => 'standort beendet';
  @override
  String get liveSend => 'standort senden';
  @override
  String get liveOnce => 'nur einmal, jetzt';
  @override
  String get liveFor => 'oder laufend teilen für';
  @override
  String liveHours(int h) => '$h std';
  @override
  String liveAbout(String who, String t) => '$who sieht auf der karte, wo du bist. endet von selbst um $t, vorher jederzeit mit „beenden“. braucht etwas mehr akku.';
  @override
  String liveAboutGroup(String who, String t) => 'alle in $who sehen auf der karte, wo du bist. endet von selbst um $t, vorher jederzeit mit „beenden“. braucht etwas mehr akku.';
  @override
  String get liveHidden => 'laufend teilen geht nicht, solange du unsichtbar bist.';
  @override
  String get liveShare => 'teilen';
  @override
  String get liveStop => 'beenden';
  @override
  String liveLeft(String t) => 'noch $t';
  @override
  String liveUntil(String t) => 'bis $t';
  @override
  String liveLast(String ago) => 'zuletzt gesendet: $ago';
  @override
  String liveTo(String who) => 'live an $who';
  @override
  String liveEnded(String t) => 'beendet um $t';
  @override
  String liveSilent(String who) => 'noch keine antwort. läuft bei $who eine ältere version, kommen keine neuen positionen an.';
}
