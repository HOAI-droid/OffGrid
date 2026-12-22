// ERZEUGT von tool/lower_strings.dart aus s_en.dart - nicht von Hand aendern.
// ignore_for_file: type=lint
import 'strings.dart';

class SEnLower implements S {
  const SEnLower();
  @override
  Lang get lang => Lang.en;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'back';
  @override
  String get backBtn => '[ back ]';
  @override
  String get send => 'send';
  @override
  String get ok => 'ok';
  @override
  String get close => 'close';
  @override
  String get you => 'you';
  @override
  String get none => 'none';
  @override
  String get chat => 'chat';
  @override
  String get searchingGps => 'searching gps ...';
  @override
  String get noGps => 'no gps';
  @override
  String get noGpsLong => 'no gps: allow location and try outside';
  @override
  String hops(int n) => '$n hop${n == 1 ? '' : 's'}';
  @override
  String get now => 'now';
  @override
  String inMin(int m) => 'in $m min';
  @override
  String inHours(int h) => 'in $h h';
  @override
  String agoMin(int m) => '$m min ago';
  @override
  String agoHours(int h) => '$h h ago';
  @override
  List<String> get compass => const ['n', 'ne', 'e', 'se', 's', 'sw', 'w', 'nw'];
  @override
  String get nearYou => 'near you';
  @override
  String fromYou(String dist, String dir) => '$dist $dir of you';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'messenger without network';
  @override
  String get bootKeys => 'keys Ed25519/X25519';
  @override
  String get bootPack => 'og-pack 1 (context mix)';
  @override
  String get bootReady => 'ready';
  @override
  String get bootOn => 'on';
  @override
  String get bootSlogan => 'no network? no problem.';
  @override
  String get startApp => 'start app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 chats', '2 map', '3 mesh', '4 me'];
  @override
  String get sosSemantic => 'emergency call';
  @override
  String get sosReceived => 'emergency call received';
  @override
  String get tap => 'tap';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contact${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'no contacts yet.';
  @override
  String get noContactsHint => 'meet up, both open offgrid and\nadd each other under 3 mesh.';
  @override
  String get whoNearby => '[ who is nearby? ]';
  @override
  String get typing => 'typing ...';
  @override
  String get noMessage => 'no message yet';
  @override
  String chatWith(String name, int unread) => 'chat with $name${unread > 0 ? ', $unread unread' : ''}';
  @override
  String get receiptLegend => '~ waiting  > on the way  >> arrived  >>> read  x not arrived';
  @override
  List<String> get receipts => const ['waiting', 'on the way', 'arrived', 'read', 'not arrived'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'no sensors available';
  @override
  String get sendFailed => 'sending failed';
  @override
  String get stickerSem => 'sticker';
  @override
  String get attachSem => 'attachment';
  @override
  String get messageHint => 'type a message...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars chars -> og-pack $packed b -> radio $air b';
  @override
  List<String> get stickerNames => const [
        'wave', 'thumbs up', 'thanks', 'laugh', 'sad', 'heart', 'hug', 'whatever', 'tired', 'wow', 'cool', 'hm?', //
        'on the way', 'tent', 'fire', 'food', 'water', 'coffee', 'waiting', 'home', 'car', 'bike', 'this way', 'mountain', //
        'sun', 'rain', 'storm', 'snow', 'night', 'tree', 'radio', 'battery low', 'network', 'sos', 'first aid', 'see you',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'ascii photo';
  @override
  String get position => '[*] position';
  @override
  String get onMap => '> on the map';
  @override
  String get onMapSem => 'show on the map';
  @override
  String get meetTitle => '>> meeting point';
  @override
  String get noName => '(no name)';
  @override
  String get sensors => '[~] sensors';
  @override
  String get battery => 'battery';
  @override
  String get pressure => 'pressure';
  @override
  String get altitude => 'altitude';
  @override
  String get temperature => 'temperature';
  @override
  String get humidity => 'humidity';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'photo ${w}x$h · $levels levels${color ? ' · color' : ''}';
  @override
  String get unknownContent => '[content this version does not know]';
  @override
  String get poll => '? poll';
  @override
  String answerSem(String o) => 'answer $o';
  @override
  String get tapToVote => 'tap to vote';
  @override
  String votes(int n) => '$n vote${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ stop ]';
  @override
  String get playSem => 'play voice message';
  @override
  String voiceInfo(String secs) => 'voice $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  emergency', '[*] position', '>> meet', '?  poll', '#  photo', ')) voice', '~  sensors'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'poll';
  @override
  String get question => 'question';
  @override
  String answer(String letter) => 'answer $letter';
  @override
  String get addAnswer => '+ answer';
  @override
  String get meetHere => 'meeting point here';
  @override
  String get meetHint => 'name, e.g. north gate';
  @override
  String at(String time) => 'at $time';
  @override
  String get photoAscii => 'photo as ascii';
  @override
  String get colorOn => 'color on';
  @override
  String get colorOff => 'color off';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h chars · $bytes b on air';
  @override
  String get photoBig => 'large: better via bluetooth/wifi';
  @override
  String get voiceTitle => 'voice message';
  @override
  String get voiceIntro => 'max. 30 s · Codec2 1200 bit/s (150 b per second)';
  @override
  String recording(int secs) => '● recording  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b on air';
  @override
  String get noMic => 'no microphone access';
  @override
  String get recStart => '[ start recording ]';
  @override
  String get listen => '[ > listen ]';
  @override
  String get photo => 'photo';
  @override
  String get camera => '[ camera ]';
  @override
  String get gallery => '[ gallery ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[position]';
  @override
  String get sumMeet => '[meeting point]';
  @override
  String get sumPoll => '[poll]';
  @override
  String get sumVote => '[vote]';
  @override
  String get sumSensors => '[sensors]';
  @override
  String get sumPhoto => 'photo';
  @override
  String sumVoice(int secs) => '[voice $secs s]';
  @override
  String get sumContent => '[content]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> map';
  @override
  String get loadingMap => 'loading map ...';
  @override
  String get zoomIn => 'zoom in';
  @override
  String get zoomOut => 'zoom out';
  @override
  String get toMe => 'to me';
  @override
  String get meetDefault => 'meeting point';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! emergency';
  @override
  String get sosSendSem => 'send emergency call, long press';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'sent\n\nagain:\nlong press';
  @override
  String get sentNoPos => 'sent to everyone – without position (no gps)';
  @override
  String sentPos(String acc) => 'sent to everyone · position ±$acc';
  @override
  String sosInNet(int n) => 'emergency calls in the network: $n';
  @override
  List<String> get sosCodes => const ['help', 'injured', 'medical', 'lost', 'fire', 'water/food', 'trapped'];
  @override
  String get unknown => 'unknown';
  @override
  String get positionUnknown => 'position unknown';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> me';
  @override
  String get name => 'name';
  @override
  String get renameSem => 'change name';
  @override
  String logoInfo(String style, String v) => 'logo: $style · v$v · 2 b, sent once';
  @override
  String get logoStyle => 'logo style';
  @override
  List<String> get logoNames => const [
        'orb', 'pulse', 'crystal', 'bloom', 'spiral', 'moire', //
        'planet', 'eye', 'flame', 'star', 'wave', 'honeycomb',
      ];
  @override
  String get newVariant => '[ # new variant ]';
  @override
  String get appearance => 'appearance';
  @override
  String accentSem(String n) => 'accent color $n';
  @override
  List<String> get accentNames => const ['phosphor', 'amber', 'cyan', 'magenta', 'ice'];
  @override
  String get animation => 'animation';
  @override
  String get scanlines => 'scanlines';
  @override
  String get language => 'language';
  @override
  String get languageAuto => 'like the phone';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'radio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'sent: $frames packets ($sent) · kept for others: $stored';
  @override
  String get logTitle => 'log';
  @override
  String get searching => 'searching';
  @override
  String get nearbyHint => 'other phones with offgrid\nappear here (bluetooth on or in the same\nwifi / hotspot, app open).';
  @override
  String get contactHint => 'compare the code on both phones when adding. if it matches, you are really connected.\n'
      'both have to add each other. after that it also works via other phones (mesh).';
  @override
  String get addContact => '+ contact';
  @override
  String addTitle(String handle) => '> add $handle?';
  @override
  String addBody(String fp, String name, String mine) => 'compare the code.\n'
      'the other phone must show:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (you)\n\n'
      'if it does not match, it is someone else.';
  @override
  String get cancel => 'cancel';
  @override
  String get matches => 'matches';
  @override
  String get wifi => 'wifi';
  @override
  String lastRate(String r) => 'last $r';
  @override
  String get enduranceToggle => 'endurance mode';
  @override
  String get enduranceInfo => 'radio more frugal (scans and announces less often), no animations, app wakes up less often. messages arrive a little later. for long hours without power.';
  @override
  String get enduranceOn => 'enduring';
  @override
  String get enduranceHint => 'battery low – switch on endurance mode?';
  @override
  String get switchOn => 'switch on';
  @override
  String wakesPerMin(int n) => 'wake-ups: $n× per minute';
  @override
  String loraState(int airtime, int queued, int held) => 'radio module connected · airtime $airtime % used · $queued messages waiting · $held kept for you';
  @override
  String get notOverLora => 'can\'t go over lora – waiting for bluetooth or wifi';
  @override
  String get bigText => 'large text (125 %)';
  @override
  String get normalCaseToggle => 'upper and lower case';
  @override
  String get noWifi => 'no wifi. turn on a router or a phone hotspot,\nboth phones in the same network.';
  @override
  String myAddress(String a) => 'my address  $a\n'
      'phones in the same wifi find each other.\n'
      'otherwise: enter the other phone\'s address.';
  @override
  String get connect => 'connect';
  @override
  String get connected => 'connected';
  @override
  String get unreachable => 'not reachable. same wifi? address correct?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'on', 'off', 'not allowed', 'not available'];
  @override
  String status(String ble, String wifi, int near) => 'bluetooth $ble$wifi · $near nearby';
  @override
  String get wifiNoNet => 'wifi: no network';
  @override
  String get wifiDirect => 'wi-fi direct';
  @override
  String get mtInfo => 'pair a meshtastic radio: sos, "i am safe", search and short messages then also travel over the meshtastic network, in a channel of their own named "OffGrid". the app sets up a free channel slot on the radio for this. other meshtastic radios relay without reading along.';
  @override
  String get mtScan => '[ find radios ]';
  @override
  String get mtStop => '[ stop search ]';
  @override
  String get mtNone => 'no radio found yet. is bluetooth on at the radio?';
  @override
  String mtStatus(int state, String n, int s) => ['disconnected', 'connecting to $n ... (pin is on the display, else 123456)', 'reading settings from $n ...', 'connected: $n · channel OffGrid (slot $s)', '$n: all 8 channel slots in use. free one in the meshtastic app.'][state];
  @override
  String mtStats(int a, int b, int c) => 'sent $a · received $b · held back $c';
  @override
  String get mtForget => 'disconnect';
  @override
  String logStarted(String h, String adv) => 'started as $h ($adv)';
  @override
  String logContact(String h) => 'contact: $h';
  @override
  String logHello(String h) => 'hello from $h';
  @override
  String logSos(String h) => '!sos from $h';
  @override
  String logConnecting(String n) => 'connecting to $n';
  @override
  String logWifiConnecting(String a) => 'connecting via wifi to $a';
  @override
  String logWifiUnreachable(String a) => 'wifi: $a not reachable';
  @override
  String logLink(int link, bool me, int chunk) => 'link $link (${me ? 'me' : 'other side'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'link $link closed';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> setup';
  @override
  String get yourName => 'your name';
  @override
  String get nameHint => 'e.g. anna';
  @override
  String get done => '[ done ]';
  @override
  String get viewDots => 'dots';
  @override
  String get viewAscii => 'ascii';
  @override
  String get contrast => 'contrast';
  @override
  String get brightness => 'brightness';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Emergency phrases';
  @override
  String get phraseHint => 'arrives in the reader\'s own language';
  @override
  List<String> get phraseCats => const ['status', 'need', 'health', 'danger', 'reply'];
  @override
  String get phraseUnknown => 'phrase';
  @override
  String phrasePicked(int n, int b) => '$n/8 picked · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'i\'m okay',
        2: 'we are # people',
        3: '# injured',
        4: '# children with us',
        5: 'need help',
        6: 'staying here',
        7: 'we are moving on',
        8: 'on my way to you',
        9: 'waiting at the meeting point',
        10: 'battery at # %',
        11: 'trapped, can\'t get out',
        12: 'lost my group',
        20: 'need water',
        21: 'need food',
        22: 'need medicine',
        23: 'need a doctor',
        24: 'need shelter',
        25: 'need blankets, warm clothes',
        26: 'need power to charge',
        27: 'need transport',
        28: 'need baby food, diapers',
        40: 'heavy bleeding',
        41: 'broken bone',
        42: 'trouble breathing',
        43: 'someone is unconscious',
        44: 'pregnant woman with us',
        45: 'needs regular medication (e.g. insulin)',
        46: 'burns',
        60: 'fire',
        61: 'water is rising',
        62: 'risk of collapse',
        63: 'road blocked',
        64: 'smell of gas',
        65: 'shooting or fighting nearby',
        66: 'don\'t come here',
        67: 'water not safe to drink',
        80: 'yes',
        81: 'no',
        82: 'understood',
        83: 'help is coming',
        84: 'there in # minutes',
        85: 'where are you?',
        86: 'stay where you are',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'safe';
  @override
  String get seekTag => 'search';
  @override
  List<String> get notfallTabs => const ['sos', 'safe', 'people', 'locate'];
  @override
  String get safeTitle => 'i\'m safe';
  @override
  String get safeInfo => 'goes openly to everyone, tamper-proof. anyone searching for your name will find it, even later. position only approximate and only if you want.';
  @override
  List<String> get safeStatus => const ['safe', 'slightly injured', 'in a shelter', 'leaving the area', 'need help, not urgent'];
  @override
  String get safePeople => 'people';
  @override
  String safePeopleN(int n) => n == 0 ? 'alone' : n == 1 ? '1 person' : '$n people';
  @override
  String get safeName => 'name people search you by';
  @override
  String get safeWithPos => 'send position too (~1 km)';
  @override
  String get safeSend => '[ update / send status ]';
  @override
  String safeSent(String t) => 'sent · $t. sending again replaces it.';
  @override
  String get seekHint => 'search a name';
  @override
  String get seekSend => '[ search the mesh ]';
  @override
  String seekSent(String q) => 'search for "$q" sent. answers show up here.';
  @override
  String get seekTooShort => 'at least 2 characters';
  @override
  String safeInNet(int n) => 'reports in the mesh ($n)';
  @override
  String seekingYou(String q) => 'someone is looking for you ("$q")';
  @override
  String get seekingYouAct => 'tap: send "i\'m safe"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'messenger without network. this phone shares the app, no internet needed.';
  @override
  String get webGetApk => '[ get the android app ]';
  @override
  String get webApkHint => 'then open it and allow "install unknown apps".';
  @override
  String get webOpenBrowser => '[ join right now in the browser ]';
  @override
  String get webBrowserHint => 'for iphone and everyone else: messages, sos, "i\'m safe", search. nothing to install, about 250 KB.';
  @override
  String get webNothing => 'nothing to download here right now.';
  @override
  String get guestTitle => 'emergency access';
  @override
  String get guestIntro => 'you are connected to the offgrid mesh through a phone nearby, without internet. keep this page open.';
  @override
  String get guestYourName => 'your name (how others find you)';
  @override
  String get guestStart => '[ go ]';
  @override
  String get guestConnecting => 'connecting …';
  @override
  String guestConnected(String a) => 'connected via $a';
  @override
  String get guestLost => 'connection lost, still trying …';
  @override
  String get guestWaiting => 'waiting for the phone …';
  @override
  String guestChatWith(String a) => 'messages with $a';
  @override
  String get guestWrite => 'message';
  @override
  String get guestTabChat => 'chat';
  @override
  String get guestNoGps => 'no gps in the browser here. say in the chat where you are.';
  @override
  String get guestSosIdle => 'S O S\n\ntap';
  @override
  String get guestSosArmed => 'tap again:\nsos to everyone';
  @override
  String get shareInfo => 'no internet needed: other phones load the app from this phone. android gets the full app, iphones and everyone else a slim emergency page in the browser.';
  @override
  String get shareHotspot => '[ start own wifi ]';
  @override
  String get shareNoNet => 'no wifi. start own wifi or turn on the hotspot in settings.';
  @override
  String shareStats(int a, int b, int c) => 'loaded: app $a× · browser $b× · guests connected: $c';
  @override
  String shareHotspotFailed(String a) => 'own wifi does not work ($a). turn on the hotspot in settings.';
  @override
  String get shareOwnWifi => 'or everyone on the same wifi / hotspot:';
  @override
  String get buriedBtn => '[ trapped mode ]';
  @override
  String get buriedHint => 'trapped? sends a sign of life for days, saves battery.';
  @override
  String get buriedTitle => 'TRAPPED';
  @override
  String get buriedBeacon => 'sends signs of life over BLE for days';
  @override
  String buriedBattery(int pct, String left) => 'battery: $pct% · lasts ~$left';
  @override
  String get buriedNoBattery => 'battery: unknown';
  @override
  String duration(int d, int h) => d > 1 ? '$d days $h h' : d == 1 ? '1 day $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['knock instead of shouting: saves strength', 'protect mouth and nose from dust', 'keep the phone warm on your body', 'hear rescuers? knock, then call'];
  @override
  String get buriedSendNow => '[ send sos now ]';
  @override
  String get buriedStop => '[ stop: press and hold (3s) ]';
  @override
  String sosRepeats(int n) => 'called $n×';
  @override
  String logBuriedOn(String adv) => 'trapped mode on ($adv)';
  @override
  String get logBuriedOff => 'trapped mode off';
  @override
  String logBuriedSeen(String n, int rssi) => '!! trapped person nearby: $n ($rssi dBm)';
  @override
  String get searchTitle => 'rescue search mode';
  @override
  String get searchInfo => 'shows trapped phones nearby. walk slowly, hold the phone still: the stronger the signal, the closer. bluetooth now scans fast and uses more battery.';
  @override
  String get searchSoundOn => '[ sound: on ]';
  @override
  String get searchSoundOff => '[ sound: off ]';
  @override
  String get searchNone => 'no trapped phone in range yet (bluetooth reaches about 10–30 m, less through rubble).';
  @override
  String get searchWarmer => 'warmer ++';
  @override
  String get searchColder => 'colder --';
  @override
  String get searchSteady => 'steady';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => '${s}s ago';
  @override
  String get searchFoundBtn => '[ mark as found ]';
  @override
  String searchFoundBy(String who, String at) => 'found by $who · $at';
  @override
  String logFound(String a, String b) => 'found: $a (by $b)';
  @override
  String get protectTitle => 'radio protection';
  @override
  List<String> get protectModes => const ['normal', 'quiet', 'hidden'];
  @override
  String get protectWarn => 'honestly: any radio can be located. even "hidden" transmits as soon as you write or connect.';
  @override
  String get wipeBtn => '[ wipe all: press and hold (3s) ]';
  @override
  String get wipeInfo => 'erases key, contacts, chats and settings at once. cannot be undone.';
  @override
  String logProtect(String m) => 'protection: $m';
  @override
  List<String> get markKinds => const ['water', 'food', 'shelter', 'doctor', 'power/charge', 'network', 'meeting point', 'danger', 'blocked', 'fire', 'flooded', 'collapse'];
  @override
  String get markHint => 'Press and hold: set a point\n(+ water, ! danger, meeting point)';
  @override
  String get markAddTitle => 'add point here – visible to everyone:';
  @override
  String markSent(String k) => '"$k" sent';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'confirmed by $yes${known > 0 ? ' · $known ${known == 1 ? 'contact' : 'contacts'}' : ''}${no > 0 ? ' · $no: no longer true' : ''} · last $ago';
  @override
  String markLeft(String d) => 'valid for $d';
  @override
  String get markYes => '[ true ]';
  @override
  String get markNo => '[ no longer true ]';
  @override
  String get bgInfo => 'otherwise android stops the app in the background after a while. with this, offgrid shows a permanent notification and keeps relaying messages, even when the app is closed. uses some battery.';
  @override
  String bgText(int n) => 'relaying in the background · $n nearby';
  @override
  String get bgBuried => 'trapped mode: sending signs of life';
  @override
  String get protectBlink => 'briefly visible every 60 s';
  @override
  String get calcTitle => 'calculator';
  @override
  String get calcBtn => '[ disguise: calculator mode ]';
  @override
  String get calcInfo => 'the app then looks like a calculator (it really calculates) and keeps relaying. to return: type the code and press =. the calculator stays even after a restart until the code is entered. notifications about new messages and emergency calls stay off meanwhile.';
  @override
  String get calcCodeHint => 'code (4–8 digits)';
  @override
  String get calcStart => '[ start ]';
  @override
  String get calcBadCode => 'the code needs 4–8 digits';

  @override
  List<String> get radioIssues => const ['bluetooth is off – messages cannot be sent', 'offgrid may not use bluetooth – messages cannot be sent', 'this device has no bluetooth – messages only go over wifi', 'this browser has no bluetooth – use chrome or edge, or the wifi of an offgrid phone', 'connect the browser via bluetooth to an offgrid phone or lora module nearby'];

  @override
  List<String> get radioFixes => const ['turn on', 'allow', '', '', 'connect'];

  @override
  String get sosWaiting => 'S O S\n\nwaiting for\nconnection';

  @override
  String sosQueued(String? acc) => "not sent yet: no device in range. your sos goes out automatically as soon as one is nearby${acc == null ? ' (no position)' : ' · position ±$acc'}";

  @override
  String get startFailed => 'offgrid could not start. please close and reopen the app; if that does not help, reinstall it.';

  @override
  String sosHeard(int n) => n == 0 ? 'not shown on any other device yet' : 'shown on $n device${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n on the way';

  @override
  String sosEta(int m) => 'approx. $m min';

  @override
  String get sosEtaNone => 'no time';

  @override
  String sosBattery(int b) => 'battery $b %';

  @override
  String get sosRepeatInfo => 'repeats every 5 min with position and battery until you end it';

  @override
  String get sosEnd => 'end sos';

  @override
  String get sosEndHint => 'sends an all-clear to everyone (“i am safe”)';

  @override
  String sosEnded(String time) => 'all-clear $time · safe';

  @override
  String get sosComeBtn => 'i am coming';

  @override
  String get sosComeChange => 'change time';

  @override
  String get sosReplyBtn => 'reply';

  @override
  String get sosMapBtn => 'map';

  @override
  String get sosComeTitle => 'when will you be there? everyone sees that you are coming.';

  @override
  String get sosComeWithPos => 'send my location too';

  @override
  String sosYouComing(String eta) => 'you are on the way · $eta';

  @override
  String get sosContactNote => 'from an sos · not verified · disappears 72 h after the all-clear';

  @override
  String get sosContactKeep => 'keep';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'per packet: header 10 b · hint 2 b · checksum 16 b';
  @override
  String logoShort(String style) => 'logo: $style';
  @override
  String get encrypted => 'encrypted';
  @override
  String get techToggle => 'technical details';
  @override
  String get techTitle => 'technical';
  @override
  String get helpTitle => 'help';
  @override
  Map<String, String> get help => const {
        'hop': 'one jump from phone to phone. "2 hops" means the message travelled via two other phones.',
        'mesh': 'the network of all phones nearby. each one passes messages on, even for strangers – so it works without internet or mobile network.',
        'encrypted': 'only the two of you can read the message, not even the phones in between.',
        'tamper-proof': 'every message carries a digital signature. nobody can send anything in your name or change it.',
        'lora': 'radio over several kilometres with a small extra device. very slow: text only, no photos or voice.',
        'airtime': 'radios may only transmit part of the time. the number shows how much of it the lora device is using.',
        'og-pack': 'the app packs text small before sending, so it gets through the radio faster.',
        'byte (b)': 'a measure of size. the fewer bytes, the faster a message arrives.',
        'delivery': '~ waiting: still on your phone. > on the way: another device is carrying it. >> arrived: on the recipient\'s phone. >>> read: opened (if they share that). x not arrived: given up after 24 h. tap a message to see its history.',
        'internet': 'if the phone has wi-fi or mobile data, messages also go via public relays (go-betweens on the internet). they stay there up to 24 h in case the recipient is offline. emergency calls also reach everyone in the area.',
        'group': 'up to 16 people sharing one key. every member can invite; admins can remove. your phone fetches missed messages from the last 7 days from the others.',
        'maps': 'streets, paths and places for when there is no network, in levels: area (also buildings, shops and stops), region (all roads and paths with names), country (all roads), coarse. loaded via OpenFreeMap (OpenStreetMap), by default only on wi-fi. you can pass loaded maps on to phones nearby.',
        'contact link': 'lets someone add you without meeting: as a link through another app or as a qr code. it contains your name and your public key. a new link makes the old one invalid.',
        'self-deleting': 'messages disappear after the chosen time on all phones in the chat. for the sender time runs from sending, for the recipient from reading.',
        'backup': 'an encrypted file with your identity, contacts and chats. use it to move to a new phone.',
      };
  @override
  List<String> get strengthWords => const ['weak', 'medium', 'strong'];
  @override
  String signal(String word) => 'signal $word';
  @override
  String peilTarget(String who) => 'signal tracking: $who';
  @override
  String get peilStart => 'hold the phone in front of your chest and slowly turn once in a circle (about 20 s). your body blocks the signal from behind – that is how the app finds the direction.';
  @override
  String get peilStartBtn => '[ find direction ]';
  @override
  String peilTurning(int deg) => 'keep turning slowly … $deg° of 360°';
  @override
  String get peilUnclear => 'no clear direction: the signal is equally strong all around. walk a few metres and turn again.';
  @override
  String get peilGo => 'walk slowly where the arrow points. if the signal gets clearly weaker, the app will tell you.';
  @override
  String get peilRecheck => 'the signal is getting weaker. stop and check the direction again.';
  @override
  String get peilAgainBtn => '[ turn again ]';
  @override
  String get peilNear => 'very close: search slowly, call out, knock, listen.';
  @override
  String get peilNoCompass => 'no compass on this device: follow the signal – stronger means closer.';
  @override
  String get peilPick => '[ track ]';
  @override
  String get peilSem => 'direction arrow';
  @override
  String get waitNoOne => 'no phone in range yet. move closer to others or higher up – the message goes out by itself.';
  @override
  String longWay(String name) => 'not arrived yet. the network keeps carrying it for up to 24 h until $name can be reached.';
  @override
  String failedInfo(String name) => '$name could not be reached within 24 h.';
  @override
  String get resendBtn => '[ send again ]';
  @override
  String get receiptTitle => 'delivery';
  @override
  String get receiptSentAt => 'sent';
  @override
  String get lageTitle => 'situation';
  @override
  String lageLink(int n) => n == 0 ? 'nobody in range – messages are waiting' : n == 1 ? '1 phone nearby' : '$n phones nearby';
  @override
  String lageSos(int n) => n == 0 ? 'no emergency call nearby' : n == 1 ? '1 emergency call nearby · tap' : '$n emergency calls nearby · tap';
  @override
  String lageOk(int n) => '$n safe';
  @override
  String lageHelp(int n) => n == 1 ? '1 needs help' : '$n need help';
  @override
  String lageNone(int n) => '$n no news';
  @override
  String get lagePeople => 'my people';
  @override
  String get lageNoNews => 'no news';
  @override
  String lageLastHeard(String time) => 'last heard $time';
  @override
  String lageSafeDone(String time) => 'reported safe $time · change';
  @override
  String get lageConnected => 'connected';
  @override
  String get netTitle => 'internet';
  @override
  String get netToggle => 'use the internet';
  @override
  String get netMobileToggle => 'photos and voice over mobile data too';
  @override
  String get netInfo => 'when the phone has internet, messages also travel via public relays – encrypted, even to contacts far away. the relay cannot see what you write. but it does see your ip address and the rough area, and can tell which devices write to each other. without internet everything keeps working over radio.';
  @override
  String get netProtectOff => 'in quiet and hidden protection mode the internet stays off.';
  @override
  String netLine(int up, int total) => up == 0 ? 'internet: no relay reachable' : 'internet: $up of $total relays connected';
  @override
  String get netLineOff => 'internet off';
  @override
  List<String> get relayStates => const ['off', 'connecting', 'connected', 'failing'];
  @override
  String get logNetOn => 'internet on';
  @override
  String get logNetOff => 'internet off';
  @override
  String logNet(int up, int total) => 'internet: $up/$total relays';
  @override
  String get groupTag => 'group';
  @override
  String get groupInvite => 'invitation to a group';
  @override
  String members(int n) => n == 1 ? '1 member' : '$n members';
  @override
  String get groupOpen => 'open';
  @override
  String get groupJoin => 'join';
  @override
  String logGroupRemoved(String who) => 'removed from a group by $who';
  @override
  String get newGroup => 'new group';
  @override
  String get groupName => 'group name';
  @override
  String get groupInviteWho => 'who to invite?';
  @override
  String get groupCreate => 'create';
  @override
  String get groupAdmin => 'admin';
  @override
  String get groupInviteBtn => 'invite';
  @override
  String get groupLeave => 'leave';
  @override
  String groupLeaveAsk(String name) => 'leave "$name"? the history will be deleted on this phone.';
  @override
  String get makeAdmin => 'make admin';
  @override
  String get removeMember => 'remove';
  @override
  String removeAsk(String who) => 'remove $who from the group? everyone else gets a new key.';
  @override
  String get groupRemovedNote => 'you are no longer in this group.';
  @override
  String get deleteChat => 'delete chat';
  @override
  String groupDelivered(int d, int n) => 'arrived at $d of $n';
  @override
  String groupRead(int r, int n) => 'read by $r of $n';
  @override
  String get receiptNotYet => 'not yet';
  @override
  String get groupFull => 'the group is full (16).';
  @override
  String get groupNearbyHint => 'not a contact yet? you can add people nearby here – compare the code first.';
  @override
  String groupInvited(String who) => 'invitation sent to $who';
  @override
  String get groupNoContacts => 'all contacts are already in.';
  @override
  String get groupCatchUp => 'your phone fetches missed messages from the last 7 days from the other members.';
  @override
  String get groupInfoSem => 'group members and settings';
  @override
  String get iosHint => 'iphone: most reliable with the app open. in the background it finds other iphones poorly, android phones fine.';
  @override
  String get mapsInfo => 'streets, paths and places for when there is no network. map data © OpenStreetMap contributors, loaded via OpenFreeMap.';
  @override
  String get mapsNoWeb => 'loading maps only works in the app, not in the browser.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB download · ~$kept MB on the phone';
  @override
  String get mapsWhere => '[ gps: where am i? ]';
  @override
  String stageArea(String town) => 'around $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'everything: buildings, street names, shops, stops', 'state': 'all roads and paths with names', 'country': 'all roads, many paths, places', 'coarse': 'coarse: motorways and cities'};
  @override
  Map<String, String> get stageNames => const {'area': 'area', 'state': 'region', 'country': 'country', 'coarse': 'coarse'};
  @override
  String get mapsNoGps => 'no gps. choose countries:';
  @override
  Map<String, String> get continents => const {'africa': 'africa', 'antarctica': 'antarctica', 'asia': 'asia', 'europe': 'europe', 'northamerica': 'north america', 'oceania': 'oceania', 'seas': 'seas', 'southamerica': 'south america'};
  @override
  String stageCoarse(String continent) => 'choose countries in $continent …';
  @override
  String get mapsAll => 'all';
  @override
  String mapsLoadBtn(int mb) => '[ load · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'no wi-fi: loads as soon as wi-fi is there (or allow mobile data below).';
  @override
  String get mapsPrivacy => 'while loading, OpenFreeMap sees which area you load – like any online map. nothing else leaves the phone.';
  @override
  String get mapsNone => 'no map loaded yet. the base map (countries, coasts, regions) is always included.';
  @override
  String get mapsNewHead => 'load a map';
  @override
  Map<String, String> get jobStates => const {'running': 'loading', 'waitwifi': 'waiting for wi-fi', 'waitnet': 'waiting for internet', 'paused': 'paused', 'failed': 'loading failed – try again later'};
  @override
  String get mapsPause => '[ pause ]';
  @override
  String get mapsResume => '[ continue ]';
  @override
  String get mapsCancel => '[ cancel ]';
  @override
  String mapsStand(String date) => 'data from $date';
  @override
  String get mapsSend => '[ pass on ]';
  @override
  String get mapsRefresh => '[ update ]';
  @override
  String get mapsDelete => '[ delete ]';
  @override
  String get mapsNearbyInfo => 'a phone nearby taps “pass on” at a map. you need to be on the same wi-fi or in its hotspot (settings > share app).';
  @override
  String get mapsSearch => '[ search ]';
  @override
  String get mapsSearching => '[ searching … ]';
  @override
  String get mapsNoneNearby => 'no maps found. are you on the same wi-fi?';
  @override
  String get mapsGet => '[ load ]';
  @override
  String get mapsGot => 'loaded';
  @override
  String get mapsSendTitle => 'pass on map';
  @override
  String get mapsSendInfo => 'the map is now shared. the other phone needs to be on the same wi-fi or in your hotspot (settings > share app). there: settings > offline maps > from phones nearby > search.';
  @override
  String get mapsStop => '[ done ]';
  @override
  String statusPeers(int n) => '$n peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'battery: $p%';
  @override
  String get notfallTitle => 'emergency & sos';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'first setup';
  @override
  String get sosHold => 'press and hold (3s)';
  @override
  String get sosHoldSub => 'sends sos with gps to everyone';
  @override
  String get quickTitle => 'quick message (1 byte / multi-lang)';
  @override
  String get rescueBtn => 'rescue search';
  @override
  String modeActive(String m) => '$m mode active:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'background & battery';
  @override
  String get pageLora => 'lora & meshtastic';
  @override
  String get pageShare => 'share offline';
  @override
  String get pageContact => 'contact & keys';
  @override
  String get pageMaps => 'offline maps';
  @override
  String get pageMesh => 'mesh & nodes';
  @override
  String get pageSafe => 'safe & search';
  @override
  String get pageSearch => 'locate (rescue)';
  @override
  String get transports => 'transports';
  @override
  String meshLine(int n, int h) => 'peers in range: $n · active hops: 1-$h';
  @override
  String get peersTitle => 'peers in range';
  @override
  String get relayTitle => 'mesh relay status';
  @override
  String get relayOn => 'active';
  @override
  String get relayOff => 'off';
  @override
  String relayInfo(int n, int k) => 'sent: $n pkts · buffered: $k pkts';
  @override
  String get meshLegend => '=== direct · ··· via others';
  @override
  String get safeSection => 'send status message';
  @override
  String get seekSection => 'people search';
  @override
  String get seekLabel => 'search:';
  @override
  String get nameLabel => 'name:';
  @override
  String get inputLabel => 'input:';
  @override
  String get statusLabel => 'status:';
  @override
  String get statusNone => 'nothing reported yet';
  @override
  String get peopleCount => 'people:';
  @override
  String get buriedActive => 'buried mode active';
  @override
  String get buriedCall => 'sos:';
  @override
  String buriedCallInfo(int n, String at) => 'sent $n× · next at $at';
  @override
  String get buriedEnergy => 'battery & power';
  @override
  String get buriedEco => '[ screen dark · radio throttled ]';
  @override
  String get tipsTitle => 'what to do:';
  @override
  String get searchShort => 'track: buried phones nearby';
  @override
  String get signalLabel => 'signal';
  @override
  String get distLabel => 'distance';
  @override
  String get trendLabel => 'trend';
  @override
  String get detectedTitle => 'detected emergency calls';
  @override
  String get setupWelcome => 'welcome to offgrid - mesh messenger';
  @override
  String get langHead => 'language';
  @override
  String get nameHead => 'your name & handle';
  @override
  String get keyLine => 'generating key...';
  @override
  String get logoLine => 'logo style:';
  @override
  String get mapHead => 'load an offline map first?';
  @override
  String get finish => 'finish & start';
  @override
  String get mapsSource => 'map source: OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'size:';
  @override
  String get installed => 'installed [ok]';
  @override
  String get ready => 'ready';
  @override
  String get mapTransfer => 'wi-fi map transfer (mesh)';
  @override
  String get wifiOnly => 'download on wi-fi only (not mobile)';
  @override
  String get shareLead => 'no internet? pass the app on directly:';
  @override
  String get shareStart => '[ start sharing ]';
  @override
  String get shareStep1 => '1. join the wi-fi';
  @override
  String get shareStep2 => '2. open in the browser';
  @override
  String shareNet(String s) => 'network: $s';
  @override
  String sharePass(String s) => 'password: $s';
  @override
  String get guestHead => 'browser guest access (og-web)';
  @override
  String get fpLabel => 'fingerprint (Ed25519):';
  @override
  String get fpCheck => '[ check fingerprint ]';
  @override
  String fpCompare(String mine) => 'compare the codes on both phones. the other phone must show this code. your own code: $mine';
  @override
  String get verified => '[x] verified';
  @override
  String get unverified => '[!] UNVERIFIED';
  @override
  String get verifyBtn => '[✓ confirm: met in person]';
  @override
  String get cryptoTitle => 'crypto data:';
  @override
  String get cryptoInfo => 'X25519 key exchange: active\nChaCha20-Poly1305: end to end';
  @override
  String get radioModule => 'external radio module';
  @override
  String get noModule => 'no lora module connected';
  @override
  String get outdated => 'older version, please update';
  @override
  String loraRows(int air, int queued, int held) => 'airtime: $air % used\nqueue: $queued pkts\nheld: $held pkts';
  @override
  String get bridgeTitle => 'meshtastic bridge';
  @override
  String get trafficTitle => 'radio traffic & telemetry';
  @override
  String trafficInfo(int n, String b) => 'sent: $n pkts · $b';
  @override
  String get bgService => 'background service';
  @override
  String get batteryTitle => 'battery & endurance';
  @override
  String get batteryLevel => 'battery level';
  @override
  String get queueTitle => 'packet queue summary';
  @override
  String queueInfo(int k) => 'buffer: $k pkts (valid 24h)';
  @override
  String get queuePrio => 'priority:';
  @override
  String get queueOrder => ' > text > rest';
  @override
  String get langSelector => 'language selector';
  @override
  String get voiceBox => 'voice Codec2 & audio';
  @override
  String get voiceBoxInfo => 'codec: Codec2 (150 byte/s)\nbitrate: 1200 bps\nmax length: 30 s';
  @override
  String get logoPicker => 'sticker & logo picker';
  @override
  String get activeLogo => 'active logo:';
  @override
  List<List<String>> get protectPoints => const [['Others nearby can see you.', 'Relays mesh messages.', 'Confirms receipt and reading.'], ['Passive, does not advertise.', 'Relays mesh messages.', 'No read receipts.'], ['Receive only, no advertising.', 'Relays nothing.', 'Your name stays hidden.']];
  @override
  List<String> get guestPoints => const ['android downloads the .apk directly', 'ios/browser runs right in the web', 'full mesh node via webassembly'];
  @override
  String get quickSend => '[ send to contact ]';
  @override
  String get quickTo => 'to whom?';
  @override
  String quickSent(String who) => 'quick message sent to $who';
  @override
  String get sosKind => 'type of emergency';
  @override
  String get activeTag => '(active)';
  @override
  String get foundLabel => 'found:';
  @override
  String get bgPause => '[ pause background service ]';
  @override
  String get bgResume => '[ start background service ]';
  @override
  String queueWaiting(int n) => 'waiting to send: $n msgs';
  @override
  String get audioTest => 'audio test:';
  @override
  String get playTest => 'play test';
  @override
  String get photoQuality => 'photo & ascii quality';
  @override
  String get resolution => 'columns:';
  @override
  String get rendering => 'rendering:';
  @override
  String get moduleHint => 'a module with offgrid firmware (Heltec V3, XIAO S3) connects over bluetooth by itself.';
  @override
  String get wipeChat => '[ quick wipe: destroy chat (3s) ]';

  @override
  String get blocked => 'blocked';

  @override
  String get blockedNote => 'blocked: private messages do not get through, sos calls do.';

  @override
  String get unblock => 'unblock';

  @override
  String get deleteContact => '[ delete contact (3s) ]';

  @override
  String get blockContact => '[ block contact (3s) ]';

  @override
  String get unblockContact => '[ unblock contact (3s) ]';
  @override
  String get youHere => 'you are here';
  @override
  String get pageLink => 'contact link';
  @override
  String get linkLead => 'find each other without meeting: send your link through another app or let someone scan your code.';
  @override
  String get linkMine => 'my link';
  @override
  String get linkMineInfo => 'anyone with this link can write to you. only give it to people who should.';
  @override
  String get linkShare => '[ share link ]';
  @override
  String get linkCopy => '[ copy link ]';
  @override
  String get copied => 'copied.';
  @override
  String linkShareText(String url) => 'my contact on offgrid: $url';
  @override
  String get linkAdd => 'add a contact';
  @override
  String get linkPasteHint => 'paste the link here';
  @override
  String get linkAddBtn => '[ add ]';
  @override
  String get linkScan => '[ photograph a qr code ]';
  @override
  String get linkPic => '[ qr code from a picture ]';
  @override
  String get linkBad => 'that is not a complete contact link. copy the whole link again.';
  @override
  String get linkNoQr => 'no qr code found. move closer and hold the phone still.';
  @override
  String get linkOwn => 'that is your own link.';
  @override
  String linkKnown(String who) => '$who is already your contact.';
  @override
  String linkAddBody(String fp) => 'code: $fp\n\na link can be swapped on its way. you can only be sure once you compare your codes, for example on the phone.';
  @override
  String get linkNetOff => 'the internet is off under "me". your contact only hears from you once you are connected by radio.';
  @override
  String get linkWaits => 'waiting for a reply';
  @override
  String get linkWaitNote => 'waiting for a reply. your contact sees you as soon as their phone can be reached.';
  @override
  String get linkUsed => 'used your contact link';
  @override
  String get linkUsedNote => 'used your contact link · not verified';
  @override
  String get linkRenew => '[ make a new link (3s) ]';
  @override
  String get linkRenewInfo => 'the old link then stops working. your contacts stay.';
  @override
  String get linkRenewed => 'new link. the old one no longer works.';
  @override
  String get block => 'block';
  @override
  String get msgMenu => 'message';
  @override
  String get reply => 'reply';
  @override
  String get copyText => 'copy text';
  @override
  String get delete => 'delete';
  @override
  String get deleteInfo => 'deleting only removes the message on your phone.';
  @override
  String get deleteStops => 'deleting also stops sending. if the message is already on its way, it may still arrive.';
  @override
  String replyTo(String who) => 'reply to $who';
  @override
  String get replyGone => 'message no longer here';
  @override
  String get replyStop => 'cancel reply';
  @override
  String get searchChats => 'search chats';
  @override
  String get findTag => 'search';
  @override
  String get searchHint => 'word or name';
  @override
  String get findNone => 'nothing found.';
  @override
  String get chatBox => 'this chat';
  @override
  String get muteToggle => 'muted: no notifications (sos always)';
  @override
  String get muted => 'muted';
  @override
  String get ttlTitle => 'messages delete themselves:';
  @override
  String get ttlNever => 'never';
  @override
  String ttlAfter(String span) => 'after $span';
  @override
  String ttlSub(String span) => 'deletes after $span';
  @override
  String get ttlInfo => 'applies to everyone in this chat, from the next message on. time runs from sending, for the recipient from reading. everyone needs the latest version of offgrid. it cannot stop anyone from taking a photo.';
  @override
  String get pageBackup => 'backup & new phone';
  @override
  String get backupLead => 'if you lose the phone, everything is gone without a backup: your name, your contacts, your chats. keep the file somewhere else, not only on this phone.';
  @override
  String get backupMake => 'make a backup';
  @override
  String get passHint => 'password, at least 8 characters';
  @override
  String get passAgain => 'repeat the password';
  @override
  String get passShort => 'the password needs at least 8 characters.';
  @override
  String get passDiffers => 'the two passwords do not match.';
  @override
  String get passInfo => 'write the password down. without it the file can never be opened again.';
  @override
  String get backupSave => '[ save as a file ]';
  @override
  String get backupShare => '[ send to another app ]';
  @override
  String get backupWorking => 'one moment ...';
  @override
  String get backupSaved => 'backup saved.';
  @override
  String get backupFailed => 'that did not work. please try again.';
  @override
  String get backupNotIn => 'not included: messages that delete themselves, downloaded maps and the calculator code.';
  @override
  String get restoreTitle => 'restore a backup';
  @override
  String get restoreInfo => 'on the new phone: choose the file, enter the password, done.';
  @override
  String get restorePick => '[ choose file ]';
  @override
  String get restorePass => 'password of the backup';
  @override
  String get restoreOpen => '[ open ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'backup of $name from $date\ncontacts: $contacts · chats: $chats';
  @override
  String get restoreWarn => 'everything in offgrid on this phone will be replaced and is then gone.';
  @override
  String get restoreOnce => 'after that, use only one phone. delete offgrid on the old one, or messages will get lost.';
  @override
  String get restoreBtn => '[ restore (3s) ]';
  @override
  String get restoreDone => 'backup restored.';
  @override
  List<String> get restoreErrors => const ['this is not an offgrid backup.', 'the backup comes from a newer version. update the app first.', 'the password is wrong, or the file is damaged.'];
  @override
  String get setupRestore => '[ i have a backup ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minute', 'minutes'), ('hour', 'hours'), ('day', 'days'), ('week', 'weeks')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'messages now stay' : 'messages now delete themselves after ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'settings';
  @override
  String get grpGeneral => 'general';
  @override
  String get grpSecurity => 'security';
  @override
  String get grpConnect => 'connection';
  @override
  String get grpMaps => 'maps';
  @override
  String get grpMore => 'more';
  @override
  String get setLang => 'language';
  @override
  String get setCalc => 'calculator mode';
  @override
  String get setShake => '5× shake wipes everything';
  @override
  String get valOn => 'on';
  @override
  String get valOff => 'off';
  @override
  String get notConnected => 'not connected';
  @override
  String get pageLegend => 'symbols & legend';
  @override
  String get legendPlaces => 'important places';
  @override
  String get legendWays => 'ways & areas';
  @override
  String get legendMarks => 'from you and others';
  @override
  String get legendHow => 'long-press the map: set a point such as water, danger or meeting point. the closer you zoom in, the more symbols and names appear.';
  @override
  String get setPower => 'notifications & battery';
  @override
  String get setShare => 'share app';
  @override
  String get wipeShort => 'erases everything on this phone at once';
  @override
  String get pageMedia => 'photo & voice';
  @override
  String get pageName => 'name & logo';
  @override
  String get linkQr => 'contact link & qr code';
  @override
  String get meshSettings => 'set up connections';
  @override
  String get mapsExact => 'load in detail (all roads, large)';
  @override
  String get mapsOldHint => 'older map: updating adds street names, buildings and more places.';
  @override
  String mapsCount(int n) => '$n loaded';
  @override
  String mapNoCountry(String c) => 'detailed map missing: $c';
  @override
  String mapOldCountry(String c) => 'new, more detailed map: $c';
  @override
  List<String> get legendPoi => const ['hospital', 'station', 'police', 'fire station', 'pharmacy', 'drinking water', 'shelter', 'mountain peak', 'campsite', 'tram stop', 'supermarket, shop', 'toilet', 'petrol station', 'school, university', 'doctor', 'bakery', 'atm, bank', 'bus stop', 'charging station'];
  @override
  List<String> get legendLines => const ['motorway', 'main road', 'secondary road', 'side street', 'path, track', 'railway', 'water', 'forest', 'buildings'];

  // karte: suchen
  @override
  String get mapSearch => 'search';
  @override
  String get mapSearchLabel => 'search:';
  @override
  String get mapSearchHint => 'place, street, pharmacy …';
  @override
  String get findNear => 'nearby';
  @override
  String get findPlaces => 'places';
  @override
  String get findStreets => 'streets';
  @override
  String get findSpots => 'points';
  @override
  String get findStreet => 'street';
  @override
  String get findNote => 'distances are as the crow flies. source: your downloaded map.';
  @override
  String get findFromCenter => 'your position is unknown: distances from the centre of the map.';
  @override
  String get findWorking => 'reading your maps …';
  @override
  String get findNothing => 'nothing found. for streets further away add the town, e.g. “high street oxford”.';
  @override
  String findExactHave(String c) => 'pharmacies, toilets, shops and side streets are only in the detailed local map. you have it for: $c.';
  @override
  String get findExactNone => 'pharmacies, toilets, shops and side streets are only in the detailed local map. it is still missing here.';
  @override
  String get findLoadHere => '[ get detailed local map ]';
  @override
  String findLoadAt(String c) => '[ get map around $c ]';
  @override
  String get findLoadOther => '[ get another area ]';
  @override
  String get findLoadAsk => 'search for the place and tap it, then you can get the map around it.';
  @override
  String get beeline => 'as the crow flies';
  @override
  String findSent(String n) => 'sent to $n';
  @override
  List<String> get findPlaceKinds => const ['city', 'town', 'village', 'district', 'lake'];
  @override
  List<String> get findWords => const ['clinic,emergency,er', 'train,railway,subway,metro,tube', 'cops', 'fire', 'chemist,drugstore,medicine', 'water,fountain', 'hut', 'summit,mountain', 'camping,tent', 'tram,streetcar', 'shop,grocery,store,market', 'wc,restroom,bathroom,loo', 'gas station,petrol,gas,fuel', 'college', 'physician,gp,clinic', 'bread', 'cash,money,bank', 'bus', 'ev,electric,charger'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'live location';
  @override
  String get liveOver => 'live location ended';
  @override
  String get liveSend => 'send location';
  @override
  String get liveOnce => 'just once, now';
  @override
  String get liveFor => 'or keep sharing for';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who sees on the map where you are. ends by itself at $t, or any time before with “stop”. uses a little more battery.';
  @override
  String liveAboutGroup(String who, String t) => 'everyone in $who sees on the map where you are. ends by itself at $t, or any time before with “stop”. uses a little more battery.';
  @override
  String get liveHidden => 'you can’t keep sharing while you are invisible.';
  @override
  String get liveShare => 'share';
  @override
  String get liveStop => 'stop';
  @override
  String liveLeft(String t) => '$t left';
  @override
  String liveUntil(String t) => 'until $t';
  @override
  String liveLast(String ago) => 'last sent: $ago';
  @override
  String liveTo(String who) => 'live to $who';
  @override
  String liveEnded(String t) => 'ended at $t';
  @override
  String liveSilent(String who) => 'no answer yet. if $who has an older version, new positions won’t arrive.';
}
