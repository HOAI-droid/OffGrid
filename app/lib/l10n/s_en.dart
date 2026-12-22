import 'strings.dart';

class SEn implements S {
  const SEn();
  @override
  Lang get lang => Lang.en;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'Back';
  @override
  String get backBtn => '[ Back ]';
  @override
  String get send => 'Send';
  @override
  String get ok => 'OK';
  @override
  String get close => 'Close';
  @override
  String get you => 'You';
  @override
  String get none => 'None';
  @override
  String get chat => 'Chat';
  @override
  String get searchingGps => 'Searching GPS ...';
  @override
  String get noGps => 'No GPS';
  @override
  String get noGpsLong => 'No GPS: allow location and try outside';
  @override
  String hops(int n) => '$n hop${n == 1 ? '' : 's'}';
  @override
  String get now => 'Now';
  @override
  String inMin(int m) => 'In $m min';
  @override
  String inHours(int h) => 'In $h h';
  @override
  String agoMin(int m) => '$m min ago';
  @override
  String agoHours(int h) => '$h h ago';
  @override
  List<String> get compass => const ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  @override
  String get nearYou => 'Near you';
  @override
  String fromYou(String dist, String dir) => '$dist $dir of you';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'Messenger without network';
  @override
  String get bootKeys => 'Keys Ed25519/X25519';
  @override
  String get bootPack => 'OG-Pack 1 (context mix)';
  @override
  String get bootReady => 'Ready';
  @override
  String get bootOn => 'On';
  @override
  String get bootSlogan => 'No network? No problem.';
  @override
  String get startApp => 'Start app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 Chats', '2 Map', '3 Mesh', '4 Me'];
  @override
  String get sosSemantic => 'Emergency call';
  @override
  String get sosReceived => 'Emergency call received';
  @override
  String get tap => 'Tap';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contact${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'No contacts yet.';
  @override
  String get noContactsHint => 'Meet up, both open OffGrid and\nadd each other under 3 mesh.';
  @override
  String get whoNearby => '[ Who is nearby? ]';
  @override
  String get typing => 'Typing ...';
  @override
  String get noMessage => 'No message yet';
  @override
  String chatWith(String name, int unread) => 'Chat with $name${unread > 0 ? ', $unread unread' : ''}';
  @override
  String get receiptLegend => '~ Waiting  > on the way  >> arrived  >>> read  x not arrived';
  @override
  List<String> get receipts => const ['Waiting', 'On the way', 'Arrived', 'Read', 'Not arrived'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'No sensors available';
  @override
  String get sendFailed => 'Sending failed';
  @override
  String get stickerSem => 'Sticker';
  @override
  String get attachSem => 'Attachment';
  @override
  String get messageHint => 'Type a message...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars chars -> OG-Pack $packed b -> radio $air b';
  @override
  List<String> get stickerNames => const [
        'Wave', 'Thumbs up', 'Thanks', 'Laugh', 'Sad', 'Heart', 'Hug', 'Whatever', 'Tired', 'Wow', 'Cool', 'Hm?', //
        'On the way', 'Tent', 'Fire', 'Food', 'Water', 'Coffee', 'Waiting', 'Home', 'Car', 'Bike', 'This way', 'Mountain', //
        'Sun', 'Rain', 'Storm', 'Snow', 'Night', 'Tree', 'Radio', 'Battery low', 'Network', 'SOS', 'First aid', 'See you',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'ASCII photo';
  @override
  String get position => '[*] position';
  @override
  String get onMap => '> On the map';
  @override
  String get onMapSem => 'Show on the map';
  @override
  String get meetTitle => '>> Meeting point';
  @override
  String get noName => '(No name)';
  @override
  String get sensors => '[~] sensors';
  @override
  String get battery => 'Battery';
  @override
  String get pressure => 'Pressure';
  @override
  String get altitude => 'Altitude';
  @override
  String get temperature => 'Temperature';
  @override
  String get humidity => 'Humidity';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'Photo ${w}x$h · $levels levels${color ? ' · Color' : ''}';
  @override
  String get unknownContent => '[Content this version does not know]';
  @override
  String get poll => '? Poll';
  @override
  String answerSem(String o) => 'Answer $o';
  @override
  String get tapToVote => 'Tap to vote';
  @override
  String votes(int n) => '$n vote${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ Stop ]';
  @override
  String get playSem => 'Play voice message';
  @override
  String voiceInfo(String secs) => 'Voice $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  Emergency', '[*] position', '>> Meet', '?  Poll', '#  Photo', ')) voice', '~  Sensors'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'Poll';
  @override
  String get question => 'Question';
  @override
  String answer(String letter) => 'Answer $letter';
  @override
  String get addAnswer => '+ Answer';
  @override
  String get meetHere => 'Meeting point here';
  @override
  String get meetHint => 'Name, e.g. north gate';
  @override
  String at(String time) => 'At $time';
  @override
  String get photoAscii => 'Photo as ASCII';
  @override
  String get colorOn => 'Color on';
  @override
  String get colorOff => 'Color off';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h chars · $bytes b on air';
  @override
  String get photoBig => 'Large: better via Bluetooth/WiFi';
  @override
  String get voiceTitle => 'Voice message';
  @override
  String get voiceIntro => 'Max. 30 s · Codec2 1200 bit/s (150 b per second)';
  @override
  String recording(int secs) => '● Recording  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b on air';
  @override
  String get noMic => 'No microphone access';
  @override
  String get recStart => '[ Start recording ]';
  @override
  String get listen => '[ > Listen ]';
  @override
  String get photo => 'Photo';
  @override
  String get camera => '[ Camera ]';
  @override
  String get gallery => '[ Gallery ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[Position]';
  @override
  String get sumMeet => '[Meeting point]';
  @override
  String get sumPoll => '[Poll]';
  @override
  String get sumVote => '[Vote]';
  @override
  String get sumSensors => '[Sensors]';
  @override
  String get sumPhoto => 'Photo';
  @override
  String sumVoice(int secs) => '[Voice $secs s]';
  @override
  String get sumContent => '[Content]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> Map';
  @override
  String get loadingMap => 'Loading map ...';
  @override
  String get zoomIn => 'Zoom in';
  @override
  String get zoomOut => 'Zoom out';
  @override
  String get toMe => 'To me';
  @override
  String get meetDefault => 'Meeting point';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! Emergency';
  @override
  String get sosSendSem => 'Send emergency call, long press';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'Sent\n\nAgain:\nlong press';
  @override
  String get sentNoPos => 'Sent to everyone – without position (no GPS)';
  @override
  String sentPos(String acc) => 'Sent to everyone · Position ±$acc';
  @override
  String sosInNet(int n) => 'Emergency calls in the network: $n';
  @override
  List<String> get sosCodes => const ['Help', 'Injured', 'Medical', 'Lost', 'Fire', 'Water/food', 'Trapped'];
  @override
  String get unknown => 'Unknown';
  @override
  String get positionUnknown => 'Position unknown';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> Me';
  @override
  String get name => 'Name';
  @override
  String get renameSem => 'Change name';
  @override
  String logoInfo(String style, String v) => 'Logo: $style · V$v · 2 b, sent once';
  @override
  String get logoStyle => 'Logo style';
  @override
  List<String> get logoNames => const [
        'Orb', 'Pulse', 'Crystal', 'Bloom', 'Spiral', 'Moire', //
        'Planet', 'Eye', 'Flame', 'Star', 'Wave', 'Honeycomb',
      ];
  @override
  String get newVariant => '[ # New variant ]';
  @override
  String get appearance => 'Appearance';
  @override
  String accentSem(String n) => 'Accent color $n';
  @override
  List<String> get accentNames => const ['Phosphor', 'Amber', 'Cyan', 'Magenta', 'Ice'];
  @override
  String get animation => 'Animation';
  @override
  String get scanlines => 'Scanlines';
  @override
  String get language => 'Language';
  @override
  String get languageAuto => 'Like the phone';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'Radio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'Sent: $frames packets ($sent) · kept for others: $stored';
  @override
  String get logTitle => 'Log';
  @override
  String get searching => 'Searching';
  @override
  String get nearbyHint => 'Other phones with OffGrid\nappear here (Bluetooth on or in the same\nWiFi / hotspot, app open).';
  @override
  String get contactHint => 'Compare the code on both phones when adding. If it matches, you are really connected.\n'
      'Both have to add each other. After that it also works via other phones (mesh).';
  @override
  String get addContact => '+ Contact';
  @override
  String addTitle(String handle) => '> Add $handle?';
  @override
  String addBody(String fp, String name, String mine) => 'Compare the code.\n'
      'The other phone must show:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (you)\n\n'
      'If it does not match, it is someone else.';
  @override
  String get cancel => 'Cancel';
  @override
  String get matches => 'Matches';
  @override
  String get wifi => 'WiFi';
  @override
  String lastRate(String r) => 'Last $r';
  @override
  String get enduranceToggle => 'Endurance mode';
  @override
  String get enduranceInfo => 'Radio more frugal (scans and announces less often), no animations, app wakes up less often. Messages arrive a little later. For long hours without power.';
  @override
  String get enduranceOn => 'Enduring';
  @override
  String get enduranceHint => 'Battery low – switch on endurance mode?';
  @override
  String get switchOn => 'Switch on';
  @override
  String wakesPerMin(int n) => 'Wake-ups: $n× per minute';
  @override
  String loraState(int airtime, int queued, int held) => 'Radio module connected · airtime $airtime % used · $queued messages waiting · $held kept for you';
  @override
  String get notOverLora => 'Can\'t go over LoRa – waiting for Bluetooth or WiFi';
  @override
  String get bigText => 'Large text (125 %)';
  @override
  String get normalCaseToggle => 'Upper and lower case';
  @override
  String get noWifi => 'No WiFi. Turn on a router or a phone hotspot,\nboth phones in the same network.';
  @override
  String myAddress(String a) => 'My address  $a\n'
      'Phones in the same WiFi find each other.\n'
      'Otherwise: enter the other phone\'s address.';
  @override
  String get connect => 'Connect';
  @override
  String get connected => 'Connected';
  @override
  String get unreachable => 'Not reachable. Same WiFi? Address correct?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'On', 'Off', 'Not allowed', 'Not available'];
  @override
  String status(String ble, String wifi, int near) => 'Bluetooth $ble$wifi · $near nearby';
  @override
  String get wifiNoNet => 'WiFi: no network';
  @override
  String get wifiDirect => 'Wi-Fi direct';
  @override
  String get mtInfo => 'Pair a Meshtastic radio: SOS, "I am safe", search and short messages then also travel over the Meshtastic network, in a channel of their own named "OffGrid". The app sets up a free channel slot on the radio for this. Other Meshtastic radios relay without reading along.';
  @override
  String get mtScan => '[ Find radios ]';
  @override
  String get mtStop => '[ Stop search ]';
  @override
  String get mtNone => 'No radio found yet. Is Bluetooth on at the radio?';
  @override
  String mtStatus(int state, String n, int s) => ['Disconnected', 'Connecting to $n ... (PIN is on the display, else 123456)', 'Reading settings from $n ...', 'Connected: $n · Channel OffGrid (slot $s)', '$n: all 8 channel slots in use. Free one in the Meshtastic app.'][state];
  @override
  String mtStats(int a, int b, int c) => 'Sent $a · Received $b · Held back $c';
  @override
  String get mtForget => 'Disconnect';
  @override
  String logStarted(String h, String adv) => 'Started as $h ($adv)';
  @override
  String logContact(String h) => 'Contact: $h';
  @override
  String logHello(String h) => 'Hello from $h';
  @override
  String logSos(String h) => '!SOS from $h';
  @override
  String logConnecting(String n) => 'Connecting to $n';
  @override
  String logWifiConnecting(String a) => 'Connecting via WiFi to $a';
  @override
  String logWifiUnreachable(String a) => 'WiFi: $a not reachable';
  @override
  String logLink(int link, bool me, int chunk) => 'Link $link (${me ? 'me' : 'other side'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'Link $link closed';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> Setup';
  @override
  String get yourName => 'Your name';
  @override
  String get nameHint => 'E.g. Anna';
  @override
  String get done => '[ Done ]';
  @override
  String get viewDots => 'Dots';
  @override
  String get viewAscii => 'ASCII';
  @override
  String get contrast => 'Contrast';
  @override
  String get brightness => 'Brightness';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Emergency phrases';
  @override
  String get phraseHint => 'Arrives in the reader\'s own language';
  @override
  List<String> get phraseCats => const ['Status', 'Need', 'Health', 'Danger', 'Reply'];
  @override
  String get phraseUnknown => 'Phrase';
  @override
  String phrasePicked(int n, int b) => '$n/8 picked · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'I\'m okay',
        2: 'We are # people',
        3: '# Injured',
        4: '# Children with us',
        5: 'Need help',
        6: 'Staying here',
        7: 'We are moving on',
        8: 'On my way to you',
        9: 'Waiting at the meeting point',
        10: 'Battery at # %',
        11: 'Trapped, can\'t get out',
        12: 'Lost my group',
        20: 'Need water',
        21: 'Need food',
        22: 'Need medicine',
        23: 'Need a doctor',
        24: 'Need shelter',
        25: 'Need blankets, warm clothes',
        26: 'Need power to charge',
        27: 'Need transport',
        28: 'Need baby food, diapers',
        40: 'Heavy bleeding',
        41: 'Broken bone',
        42: 'Trouble breathing',
        43: 'Someone is unconscious',
        44: 'Pregnant woman with us',
        45: 'Needs regular medication (e.g. insulin)',
        46: 'Burns',
        60: 'Fire',
        61: 'Water is rising',
        62: 'Risk of collapse',
        63: 'Road blocked',
        64: 'Smell of gas',
        65: 'Shooting or fighting nearby',
        66: 'Don\'t come here',
        67: 'Water not safe to drink',
        80: 'Yes',
        81: 'No',
        82: 'Understood',
        83: 'Help is coming',
        84: 'There in # minutes',
        85: 'Where are you?',
        86: 'Stay where you are',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'Safe';
  @override
  String get seekTag => 'Search';
  @override
  List<String> get notfallTabs => const ['SOS', 'Safe', 'People', 'Locate'];
  @override
  String get safeTitle => 'I\'m safe';
  @override
  String get safeInfo => 'Goes openly to everyone, tamper-proof. Anyone searching for your name will find it, even later. Position only approximate and only if you want.';
  @override
  List<String> get safeStatus => const ['Safe', 'Slightly injured', 'In a shelter', 'Leaving the area', 'Need help, not urgent'];
  @override
  String get safePeople => 'People';
  @override
  String safePeopleN(int n) => n == 0 ? 'Alone' : n == 1 ? '1 Person' : '$n people';
  @override
  String get safeName => 'Name people search you by';
  @override
  String get safeWithPos => 'Send position too (~1 km)';
  @override
  String get safeSend => '[ update / send status ]';
  @override
  String safeSent(String t) => 'Sent · $t. Sending again replaces it.';
  @override
  String get seekHint => 'Search a name';
  @override
  String get seekSend => '[ Search the mesh ]';
  @override
  String seekSent(String q) => 'Search for "$q" sent. Answers show up here.';
  @override
  String get seekTooShort => 'At least 2 characters';
  @override
  String safeInNet(int n) => 'Reports in the mesh ($n)';
  @override
  String seekingYou(String q) => 'Someone is looking for you ("$q")';
  @override
  String get seekingYouAct => 'Tap: send "I\'m safe"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'Messenger without network. This phone shares the app, no internet needed.';
  @override
  String get webGetApk => '[ Get the Android app ]';
  @override
  String get webApkHint => 'Then open it and allow "Install unknown apps".';
  @override
  String get webOpenBrowser => '[ Join right now in the browser ]';
  @override
  String get webBrowserHint => 'For iPhone and everyone else: messages, SOS, "I\'m safe", search. Nothing to install, about 250 KB.';
  @override
  String get webNothing => 'Nothing to download here right now.';
  @override
  String get guestTitle => 'Emergency access';
  @override
  String get guestIntro => 'You are connected to the OffGrid mesh through a phone nearby, without internet. Keep this page open.';
  @override
  String get guestYourName => 'Your name (how others find you)';
  @override
  String get guestStart => '[ Go ]';
  @override
  String get guestConnecting => 'Connecting …';
  @override
  String guestConnected(String a) => 'Connected via $a';
  @override
  String get guestLost => 'Connection lost, still trying …';
  @override
  String get guestWaiting => 'Waiting for the phone …';
  @override
  String guestChatWith(String a) => 'Messages with $a';
  @override
  String get guestWrite => 'Message';
  @override
  String get guestTabChat => 'Chat';
  @override
  String get guestNoGps => 'No GPS in the browser here. Say in the chat where you are.';
  @override
  String get guestSosIdle => 'S O S\n\nTap';
  @override
  String get guestSosArmed => 'Tap again:\nSOS to everyone';
  @override
  String get shareInfo => 'No internet needed: other phones load the app from this phone. Android gets the full app, iPhones and everyone else a slim emergency page in the browser.';
  @override
  String get shareHotspot => '[ Start own WiFi ]';
  @override
  String get shareNoNet => 'No WiFi. Start own WiFi or turn on the hotspot in settings.';
  @override
  String shareStats(int a, int b, int c) => 'Loaded: app $a× · Browser $b× · Guests connected: $c';
  @override
  String shareHotspotFailed(String a) => 'Own WiFi does not work ($a). Turn on the hotspot in settings.';
  @override
  String get shareOwnWifi => 'Or everyone on the same WiFi / hotspot:';
  @override
  String get buriedBtn => '[ Trapped mode ]';
  @override
  String get buriedHint => 'Trapped? Sends a sign of life for days, saves battery.';
  @override
  String get buriedTitle => 'TRAPPED';
  @override
  String get buriedBeacon => 'Sends signs of life over BLE for days';
  @override
  String buriedBattery(int pct, String left) => 'Battery: $pct% · Lasts ~$left';
  @override
  String get buriedNoBattery => 'Battery: unknown';
  @override
  String duration(int d, int h) => d > 1 ? '$d days $h h' : d == 1 ? '1 day $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['Knock instead of shouting: saves strength', 'Protect mouth and nose from dust', 'Keep the phone warm on your body', 'Hear rescuers? Knock, then call'];
  @override
  String get buriedSendNow => '[ Send SOS now ]';
  @override
  String get buriedStop => '[ stop: press and hold (3s) ]';
  @override
  String sosRepeats(int n) => 'Called $n×';
  @override
  String logBuriedOn(String adv) => 'Trapped mode on ($adv)';
  @override
  String get logBuriedOff => 'Trapped mode off';
  @override
  String logBuriedSeen(String n, int rssi) => '!! Trapped person nearby: $n ($rssi dBm)';
  @override
  String get searchTitle => 'Rescue search mode';
  @override
  String get searchInfo => 'Shows trapped phones nearby. Walk slowly, hold the phone still: the stronger the signal, the closer. Bluetooth now scans fast and uses more battery.';
  @override
  String get searchSoundOn => '[ Sound: on ]';
  @override
  String get searchSoundOff => '[ Sound: off ]';
  @override
  String get searchNone => 'No trapped phone in range yet (Bluetooth reaches about 10–30 m, less through rubble).';
  @override
  String get searchWarmer => 'Warmer ++';
  @override
  String get searchColder => 'Colder --';
  @override
  String get searchSteady => 'Steady';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => '${s}s ago';
  @override
  String get searchFoundBtn => '[ mark as found ]';
  @override
  String searchFoundBy(String who, String at) => 'Found by $who · $at';
  @override
  String logFound(String a, String b) => 'Found: $a (by $b)';
  @override
  String get protectTitle => 'Radio protection';
  @override
  List<String> get protectModes => const ['Normal', 'Quiet', 'Hidden'];
  @override
  String get protectWarn => 'Honestly: any radio can be located. Even "Hidden" transmits as soon as you write or connect.';
  @override
  String get wipeBtn => '[ wipe all: press and hold (3s) ]';
  @override
  String get wipeInfo => 'Erases key, contacts, chats and settings at once. Cannot be undone.';
  @override
  String logProtect(String m) => 'Protection: $m';
  @override
  List<String> get markKinds => const ['Water', 'Food', 'Shelter', 'Doctor', 'Power/charge', 'Network', 'Meeting point', 'Danger', 'Blocked', 'Fire', 'Flooded', 'Collapse'];
  @override
  String get markHint => 'Press and hold: set a point\n(+ water, ! danger, meeting point)';
  @override
  String get markAddTitle => 'Add point here – visible to everyone:';
  @override
  String markSent(String k) => '"$k" sent';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'Confirmed by $yes${known > 0 ? ' · $known ${known == 1 ? 'contact' : 'contacts'}' : ''}${no > 0 ? ' · $no: no longer true' : ''} · Last $ago';
  @override
  String markLeft(String d) => 'Valid for $d';
  @override
  String get markYes => '[ True ]';
  @override
  String get markNo => '[ No longer true ]';
  @override
  String get bgInfo => 'Otherwise Android stops the app in the background after a while. With this, OffGrid shows a permanent notification and keeps relaying messages, even when the app is closed. Uses some battery.';
  @override
  String bgText(int n) => 'Relaying in the background · $n nearby';
  @override
  String get bgBuried => 'Trapped mode: sending signs of life';
  @override
  String get protectBlink => 'Briefly visible every 60 s';
  @override
  String get calcTitle => 'Calculator';
  @override
  String get calcBtn => '[ disguise: calculator mode ]';
  @override
  String get calcInfo => 'The app then looks like a calculator (it really calculates) and keeps relaying. To return: type the code and press =. The calculator stays even after a restart until the code is entered. Notifications about new messages and emergency calls stay off meanwhile.';
  @override
  String get calcCodeHint => 'Code (4–8 digits)';
  @override
  String get calcStart => '[ Start ]';
  @override
  String get calcBadCode => 'The code needs 4–8 digits';

  @override
  List<String> get radioIssues => const ['Bluetooth is off – messages cannot be sent', 'OffGrid may not use Bluetooth – messages cannot be sent', 'This device has no Bluetooth – messages only go over WiFi', 'This browser has no Bluetooth – use Chrome or edge, or the WiFi of an OffGrid phone', 'Connect the browser via Bluetooth to an OffGrid phone or LoRa module nearby'];

  @override
  List<String> get radioFixes => const ['Turn on', 'Allow', '', '', 'Connect'];

  @override
  String get sosWaiting => 'S O S\n\nWaiting for\nconnection';

  @override
  String sosQueued(String? acc) => "Not sent yet: no device in range. Your SOS goes out automatically as soon as one is nearby${acc == null ? ' (no position)' : ' · Position ±$acc'}";

  @override
  String get startFailed => 'OffGrid could not start. Please close and reopen the app; if that does not help, reinstall it.';

  @override
  String sosHeard(int n) => n == 0 ? 'Not shown on any other device yet' : 'Shown on $n device${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n on the way';

  @override
  String sosEta(int m) => 'Approx. $m min';

  @override
  String get sosEtaNone => 'No time';

  @override
  String sosBattery(int b) => 'Battery $b %';

  @override
  String get sosRepeatInfo => 'Repeats every 5 min with position and battery until you end it';

  @override
  String get sosEnd => 'End SOS';

  @override
  String get sosEndHint => 'Sends an all-clear to everyone (“I am safe”)';

  @override
  String sosEnded(String time) => 'All-clear $time · Safe';

  @override
  String get sosComeBtn => 'I am coming';

  @override
  String get sosComeChange => 'Change time';

  @override
  String get sosReplyBtn => 'Reply';

  @override
  String get sosMapBtn => 'Map';

  @override
  String get sosComeTitle => 'When will you be there? Everyone sees that you are coming.';

  @override
  String get sosComeWithPos => 'Send my location too';

  @override
  String sosYouComing(String eta) => 'You are on the way · $eta';

  @override
  String get sosContactNote => 'From an SOS · Not verified · Disappears 72 h after the all-clear';

  @override
  String get sosContactKeep => 'Keep';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'Per packet: header 10 b · hint 2 b · checksum 16 b';
  @override
  String logoShort(String style) => 'Logo: $style';
  @override
  String get encrypted => 'encrypted';
  @override
  String get techToggle => 'Technical details';
  @override
  String get techTitle => 'Technical';
  @override
  String get helpTitle => 'Help';
  @override
  Map<String, String> get help => const {
        'Hop': 'One jump from phone to phone. "2 hops" means the message travelled via two other phones.',
        'Mesh': 'The network of all phones nearby. Each one passes messages on, even for strangers – so it works without internet or mobile network.',
        'Encrypted': 'Only the two of you can read the message, not even the phones in between.',
        'Tamper-proof': 'Every message carries a digital signature. Nobody can send anything in your name or change it.',
        'LoRa': 'Radio over several kilometres with a small extra device. Very slow: text only, no photos or voice.',
        'Airtime': 'Radios may only transmit part of the time. The number shows how much of it the LoRa device is using.',
        'OG-Pack': 'The app packs text small before sending, so it gets through the radio faster.',
        'Byte (b)': 'A measure of size. The fewer bytes, the faster a message arrives.',
        'Delivery': '~ Waiting: still on your phone. > On the way: another device is carrying it. >> Arrived: on the recipient\'s phone. >>> Read: opened (if they share that). x Not arrived: given up after 24 h. Tap a message to see its history.',
        'Internet': 'If the phone has Wi-Fi or mobile data, messages also go via public relays (go-betweens on the internet). They stay there up to 24 h in case the recipient is offline. Emergency calls also reach everyone in the area.',
        'Group': 'Up to 16 people sharing one key. Every member can invite; admins can remove. Your phone fetches missed messages from the last 7 days from the others.',
        'Maps': 'Streets, paths and places for when there is no network, in levels: area (also buildings, shops and stops), region (all roads and paths with names), country (all roads), coarse. Loaded via OpenFreeMap (OpenStreetMap), by default only on Wi-Fi. You can pass loaded maps on to phones nearby.',
        'Contact link': 'Lets someone add you without meeting: as a link through another app or as a QR code. It contains your name and your public key. A new link makes the old one invalid.',
        'Self-deleting': 'Messages disappear after the chosen time on all phones in the chat. For the sender time runs from sending, for the recipient from reading.',
        'Backup': 'An encrypted file with your identity, contacts and chats. Use it to move to a new phone.',
      };
  @override
  List<String> get strengthWords => const ['weak', 'medium', 'strong'];
  @override
  String signal(String word) => 'Signal $word';
  @override
  String peilTarget(String who) => 'Signal tracking: $who';
  @override
  String get peilStart => 'Hold the phone in front of your chest and slowly turn once in a circle (about 20 s). Your body blocks the signal from behind – that is how the app finds the direction.';
  @override
  String get peilStartBtn => '[ Find direction ]';
  @override
  String peilTurning(int deg) => 'Keep turning slowly … $deg° of 360°';
  @override
  String get peilUnclear => 'No clear direction: the signal is equally strong all around. Walk a few metres and turn again.';
  @override
  String get peilGo => 'Walk slowly where the arrow points. If the signal gets clearly weaker, the app will tell you.';
  @override
  String get peilRecheck => 'The signal is getting weaker. Stop and check the direction again.';
  @override
  String get peilAgainBtn => '[ Turn again ]';
  @override
  String get peilNear => 'Very close: search slowly, call out, knock, listen.';
  @override
  String get peilNoCompass => 'No compass on this device: follow the signal – stronger means closer.';
  @override
  String get peilPick => '[ Track ]';
  @override
  String get peilSem => 'Direction arrow';
  @override
  String get waitNoOne => 'No phone in range yet. Move closer to others or higher up – the message goes out by itself.';
  @override
  String longWay(String name) => 'Not arrived yet. The network keeps carrying it for up to 24 h until $name can be reached.';
  @override
  String failedInfo(String name) => '$name could not be reached within 24 h.';
  @override
  String get resendBtn => '[ Send again ]';
  @override
  String get receiptTitle => 'Delivery';
  @override
  String get receiptSentAt => 'Sent';
  @override
  String get lageTitle => 'Situation';
  @override
  String lageLink(int n) => n == 0 ? 'Nobody in range – messages are waiting' : n == 1 ? '1 phone nearby' : '$n phones nearby';
  @override
  String lageSos(int n) => n == 0 ? 'No emergency call nearby' : n == 1 ? '1 emergency call nearby · tap' : '$n emergency calls nearby · tap';
  @override
  String lageOk(int n) => '$n safe';
  @override
  String lageHelp(int n) => n == 1 ? '1 needs help' : '$n need help';
  @override
  String lageNone(int n) => '$n no news';
  @override
  String get lagePeople => 'My people';
  @override
  String get lageNoNews => 'No news';
  @override
  String lageLastHeard(String time) => 'last heard $time';
  @override
  String lageSafeDone(String time) => 'Reported safe $time · change';
  @override
  String get lageConnected => 'Connected';
  @override
  String get netTitle => 'Internet';
  @override
  String get netToggle => 'Use the internet';
  @override
  String get netMobileToggle => 'Photos and voice over mobile data too';
  @override
  String get netInfo => 'When the phone has internet, messages also travel via public relays – encrypted, even to contacts far away. The relay cannot see what you write. But it does see your IP address and the rough area, and can tell which devices write to each other. Without internet everything keeps working over radio.';
  @override
  String get netProtectOff => 'In quiet and hidden protection mode the internet stays off.';
  @override
  String netLine(int up, int total) => up == 0 ? 'Internet: no relay reachable' : 'Internet: $up of $total relays connected';
  @override
  String get netLineOff => 'Internet off';
  @override
  List<String> get relayStates => const ['off', 'connecting', 'connected', 'failing'];
  @override
  String get logNetOn => 'Internet on';
  @override
  String get logNetOff => 'Internet off';
  @override
  String logNet(int up, int total) => 'Internet: $up/$total relays';
  @override
  String get groupTag => 'group';
  @override
  String get groupInvite => 'Invitation to a group';
  @override
  String members(int n) => n == 1 ? '1 member' : '$n members';
  @override
  String get groupOpen => 'Open';
  @override
  String get groupJoin => 'Join';
  @override
  String logGroupRemoved(String who) => 'Removed from a group by $who';
  @override
  String get newGroup => 'New group';
  @override
  String get groupName => 'Group name';
  @override
  String get groupInviteWho => 'Who to invite?';
  @override
  String get groupCreate => 'Create';
  @override
  String get groupAdmin => 'Admin';
  @override
  String get groupInviteBtn => 'Invite';
  @override
  String get groupLeave => 'Leave';
  @override
  String groupLeaveAsk(String name) => 'Leave "$name"? The history will be deleted on this phone.';
  @override
  String get makeAdmin => 'Make admin';
  @override
  String get removeMember => 'Remove';
  @override
  String removeAsk(String who) => 'Remove $who from the group? Everyone else gets a new key.';
  @override
  String get groupRemovedNote => 'You are no longer in this group.';
  @override
  String get deleteChat => 'Delete chat';
  @override
  String groupDelivered(int d, int n) => 'arrived at $d of $n';
  @override
  String groupRead(int r, int n) => 'read by $r of $n';
  @override
  String get receiptNotYet => 'not yet';
  @override
  String get groupFull => 'The group is full (16).';
  @override
  String get groupNearbyHint => 'Not a contact yet? You can add people nearby here – compare the code first.';
  @override
  String groupInvited(String who) => 'Invitation sent to $who';
  @override
  String get groupNoContacts => 'All contacts are already in.';
  @override
  String get groupCatchUp => 'Your phone fetches missed messages from the last 7 days from the other members.';
  @override
  String get groupInfoSem => 'Group members and settings';
  @override
  String get iosHint => 'iPhone: most reliable with the app open. In the background it finds other iPhones poorly, Android phones fine.';
  @override
  String get mapsInfo => 'Streets, paths and places for when there is no network. Map data © OpenStreetMap contributors, loaded via OpenFreeMap.';
  @override
  String get mapsNoWeb => 'Loading maps only works in the app, not in the browser.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB download · ~$kept MB on the phone';
  @override
  String get mapsWhere => '[ GPS: Where am I? ]';
  @override
  String stageArea(String town) => 'Around $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'everything: buildings, street names, shops, stops', 'state': 'all roads and paths with names', 'country': 'all roads, many paths, places', 'coarse': 'coarse: motorways and cities'};
  @override
  Map<String, String> get stageNames => const {'area': 'area', 'state': 'region', 'country': 'country', 'coarse': 'coarse'};
  @override
  String get mapsNoGps => 'No GPS. Choose countries:';
  @override
  Map<String, String> get continents => const {'africa': 'Africa', 'antarctica': 'Antarctica', 'asia': 'Asia', 'europe': 'Europe', 'northamerica': 'North America', 'oceania': 'Oceania', 'seas': 'Seas', 'southamerica': 'South America'};
  @override
  String stageCoarse(String continent) => 'Choose countries in $continent …';
  @override
  String get mapsAll => 'all';
  @override
  String mapsLoadBtn(int mb) => '[ Load · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'No Wi-Fi: loads as soon as Wi-Fi is there (or allow mobile data below).';
  @override
  String get mapsPrivacy => 'While loading, OpenFreeMap sees which area you load – like any online map. Nothing else leaves the phone.';
  @override
  String get mapsNone => 'No map loaded yet. The base map (countries, coasts, regions) is always included.';
  @override
  String get mapsNewHead => 'Load a map';
  @override
  Map<String, String> get jobStates => const {'running': 'loading', 'waitwifi': 'waiting for Wi-Fi', 'waitnet': 'waiting for internet', 'paused': 'paused', 'failed': 'loading failed – try again later'};
  @override
  String get mapsPause => '[ Pause ]';
  @override
  String get mapsResume => '[ Continue ]';
  @override
  String get mapsCancel => '[ Cancel ]';
  @override
  String mapsStand(String date) => 'Data from $date';
  @override
  String get mapsSend => '[ Pass on ]';
  @override
  String get mapsRefresh => '[ Update ]';
  @override
  String get mapsDelete => '[ Delete ]';
  @override
  String get mapsNearbyInfo => 'A phone nearby taps “Pass on” at a map. You need to be on the same Wi-Fi or in its hotspot (Settings > Share app).';
  @override
  String get mapsSearch => '[ Search ]';
  @override
  String get mapsSearching => '[ Searching … ]';
  @override
  String get mapsNoneNearby => 'No maps found. Are you on the same Wi-Fi?';
  @override
  String get mapsGet => '[ Load ]';
  @override
  String get mapsGot => 'loaded';
  @override
  String get mapsSendTitle => 'Pass on map';
  @override
  String get mapsSendInfo => 'The map is now shared. The other phone needs to be on the same Wi-Fi or in your hotspot (Settings > Share app). There: Settings > Offline maps > From phones nearby > Search.';
  @override
  String get mapsStop => '[ Done ]';
  @override
  String statusPeers(int n) => '$n Peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'Battery: $p%';
  @override
  String get notfallTitle => 'Emergency & SOS';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'First setup';
  @override
  String get sosHold => 'Press and hold (3s)';
  @override
  String get sosHoldSub => 'Sends SOS with GPS to everyone';
  @override
  String get quickTitle => 'Quick message (1 byte / multi-lang)';
  @override
  String get rescueBtn => 'Rescue search';
  @override
  String modeActive(String m) => '$m mode active:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'Background & battery';
  @override
  String get pageLora => 'LoRa & Meshtastic';
  @override
  String get pageShare => 'Share offline';
  @override
  String get pageContact => 'Contact & keys';
  @override
  String get pageMaps => 'Offline maps';
  @override
  String get pageMesh => 'Mesh & nodes';
  @override
  String get pageSafe => 'Safe & search';
  @override
  String get pageSearch => 'Locate (rescue)';
  @override
  String get transports => 'Transports';
  @override
  String meshLine(int n, int h) => 'Peers in range: $n · active hops: 1-$h';
  @override
  String get peersTitle => 'Peers in range';
  @override
  String get relayTitle => 'Mesh Relay Status';
  @override
  String get relayOn => 'Active';
  @override
  String get relayOff => 'Off';
  @override
  String relayInfo(int n, int k) => 'Sent: $n pkts · buffered: $k pkts';
  @override
  String get meshLegend => '=== direct · ··· via others';
  @override
  String get safeSection => 'Send status message';
  @override
  String get seekSection => 'People search';
  @override
  String get seekLabel => 'Search:';
  @override
  String get nameLabel => 'Name:';
  @override
  String get inputLabel => 'Input:';
  @override
  String get statusLabel => 'Status:';
  @override
  String get statusNone => 'Nothing reported yet';
  @override
  String get peopleCount => 'People:';
  @override
  String get buriedActive => 'Buried mode active';
  @override
  String get buriedCall => 'SOS:';
  @override
  String buriedCallInfo(int n, String at) => 'sent $n× · next at $at';
  @override
  String get buriedEnergy => 'Battery & power';
  @override
  String get buriedEco => '[ screen dark · radio throttled ]';
  @override
  String get tipsTitle => 'What to do:';
  @override
  String get searchShort => 'Track: buried phones nearby';
  @override
  String get signalLabel => 'Signal';
  @override
  String get distLabel => 'Distance';
  @override
  String get trendLabel => 'Trend';
  @override
  String get detectedTitle => 'Detected emergency calls';
  @override
  String get setupWelcome => 'Welcome to OffGrid - mesh messenger';
  @override
  String get langHead => 'Language';
  @override
  String get nameHead => 'Your name & handle';
  @override
  String get keyLine => 'Generating key...';
  @override
  String get logoLine => 'Logo style:';
  @override
  String get mapHead => 'Load an offline map first?';
  @override
  String get finish => 'Finish & start';
  @override
  String get mapsSource => 'Map source: OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'Size:';
  @override
  String get installed => 'Installed [ok]';
  @override
  String get ready => 'Ready';
  @override
  String get mapTransfer => 'Wi-Fi map transfer (mesh)';
  @override
  String get wifiOnly => 'Download on Wi-Fi only (not mobile)';
  @override
  String get shareLead => 'No internet? Pass the app on directly:';
  @override
  String get shareStart => '[ start sharing ]';
  @override
  String get shareStep1 => '1. Join the Wi-Fi';
  @override
  String get shareStep2 => '2. Open in the browser';
  @override
  String shareNet(String s) => 'Network: $s';
  @override
  String sharePass(String s) => 'Password: $s';
  @override
  String get guestHead => 'Browser guest access (og-web)';
  @override
  String get fpLabel => 'Fingerprint (Ed25519):';
  @override
  String get fpCheck => '[ check fingerprint ]';
  @override
  String fpCompare(String mine) => 'Compare the codes on both phones. The other phone must show this code. Your own code: $mine';
  @override
  String get verified => '[x] VERIFIED';
  @override
  String get unverified => '[!] UNVERIFIED';
  @override
  String get verifyBtn => '[✓ confirm: met in person]';
  @override
  String get cryptoTitle => 'Crypto data:';
  @override
  String get cryptoInfo => 'X25519 key exchange: active\nChaCha20-Poly1305: end to end';
  @override
  String get radioModule => 'External Radio Module';
  @override
  String get noModule => 'No LoRa module connected';
  @override
  String get outdated => 'Older version, please update';
  @override
  String loraRows(int air, int queued, int held) => 'Airtime: $air % used\nQueue: $queued pkts\nHeld: $held pkts';
  @override
  String get bridgeTitle => 'Meshtastic Bridge';
  @override
  String get trafficTitle => 'Radio Traffic & Telemetry';
  @override
  String trafficInfo(int n, String b) => 'Sent: $n pkts · $b';
  @override
  String get bgService => 'Background Service';
  @override
  String get batteryTitle => 'Battery & Endurance';
  @override
  String get batteryLevel => 'Battery level';
  @override
  String get queueTitle => 'Packet Queue Summary';
  @override
  String queueInfo(int k) => 'Buffer: $k pkts (valid 24h)';
  @override
  String get queuePrio => 'Priority:';
  @override
  String get queueOrder => ' > text > rest';
  @override
  String get langSelector => 'Language Selector';
  @override
  String get voiceBox => 'Voice Codec2 & Audio';
  @override
  String get voiceBoxInfo => 'Codec: Codec2 (150 byte/s)\nBitrate: 1200 bps\nMax length: 30 s';
  @override
  String get logoPicker => 'Sticker & Logo Picker';
  @override
  String get activeLogo => 'Active logo:';
  @override
  List<List<String>> get protectPoints => const [['Others nearby can see you.', 'Relays mesh messages.', 'Confirms receipt and reading.'], ['Passive, does not advertise.', 'Relays mesh messages.', 'No read receipts.'], ['Receive only, no advertising.', 'Relays nothing.', 'Your name stays hidden.']];
  @override
  List<String> get guestPoints => const ['Android downloads the .apk directly', 'iOS/browser runs right in the web', 'Full mesh node via WebAssembly'];
  @override
  String get quickSend => '[ Send to contact ]';
  @override
  String get quickTo => 'To whom?';
  @override
  String quickSent(String who) => 'Quick message sent to $who';
  @override
  String get sosKind => 'Type of emergency';
  @override
  String get activeTag => '(active)';
  @override
  String get foundLabel => 'Found:';
  @override
  String get bgPause => '[ Pause background service ]';
  @override
  String get bgResume => '[ Start background service ]';
  @override
  String queueWaiting(int n) => 'Waiting to send: $n msgs';
  @override
  String get audioTest => 'Audio test:';
  @override
  String get playTest => 'Play test';
  @override
  String get photoQuality => 'Photo & ASCII Quality';
  @override
  String get resolution => 'Columns:';
  @override
  String get rendering => 'Rendering:';
  @override
  String get moduleHint => 'A module with OffGrid firmware (Heltec V3, XIAO S3) connects over Bluetooth by itself.';
  @override
  String get wipeChat => '[ Quick wipe: destroy chat (3s) ]';

  @override
  String get blocked => 'blocked';

  @override
  String get blockedNote => 'Blocked: private messages do not get through, SOS calls do.';

  @override
  String get unblock => 'Unblock';

  @override
  String get deleteContact => '[ Delete contact (3s) ]';

  @override
  String get blockContact => '[ Block contact (3s) ]';

  @override
  String get unblockContact => '[ Unblock contact (3s) ]';
  @override
  String get youHere => 'You are here';
  @override
  String get pageLink => 'Contact link';
  @override
  String get linkLead => 'Find each other without meeting: send your link through another app or let someone scan your code.';
  @override
  String get linkMine => 'My link';
  @override
  String get linkMineInfo => 'Anyone with this link can write to you. Only give it to people who should.';
  @override
  String get linkShare => '[ Share link ]';
  @override
  String get linkCopy => '[ Copy link ]';
  @override
  String get copied => 'Copied.';
  @override
  String linkShareText(String url) => 'My contact on OffGrid: $url';
  @override
  String get linkAdd => 'Add a contact';
  @override
  String get linkPasteHint => 'Paste the link here';
  @override
  String get linkAddBtn => '[ Add ]';
  @override
  String get linkScan => '[ Photograph a QR code ]';
  @override
  String get linkPic => '[ QR code from a picture ]';
  @override
  String get linkBad => 'That is not a complete contact link. Copy the whole link again.';
  @override
  String get linkNoQr => 'No QR code found. Move closer and hold the phone still.';
  @override
  String get linkOwn => 'That is your own link.';
  @override
  String linkKnown(String who) => '$who is already your contact.';
  @override
  String linkAddBody(String fp) => 'Code: $fp\n\nA link can be swapped on its way. You can only be sure once you compare your codes, for example on the phone.';
  @override
  String get linkNetOff => 'The internet is off under "Me". Your contact only hears from you once you are connected by radio.';
  @override
  String get linkWaits => 'Waiting for a reply';
  @override
  String get linkWaitNote => 'Waiting for a reply. Your contact sees you as soon as their phone can be reached.';
  @override
  String get linkUsed => 'Used your contact link';
  @override
  String get linkUsedNote => 'Used your contact link · Not verified';
  @override
  String get linkRenew => '[ Make a new link (3s) ]';
  @override
  String get linkRenewInfo => 'The old link then stops working. Your contacts stay.';
  @override
  String get linkRenewed => 'New link. The old one no longer works.';
  @override
  String get block => 'Block';
  @override
  String get msgMenu => 'Message';
  @override
  String get reply => 'Reply';
  @override
  String get copyText => 'Copy text';
  @override
  String get delete => 'Delete';
  @override
  String get deleteInfo => 'Deleting only removes the message on your phone.';
  @override
  String get deleteStops => 'Deleting also stops sending. If the message is already on its way, it may still arrive.';
  @override
  String replyTo(String who) => 'Reply to $who';
  @override
  String get replyGone => 'Message no longer here';
  @override
  String get replyStop => 'Cancel reply';
  @override
  String get searchChats => 'Search chats';
  @override
  String get findTag => 'Search';
  @override
  String get searchHint => 'Word or name';
  @override
  String get findNone => 'Nothing found.';
  @override
  String get chatBox => 'This chat';
  @override
  String get muteToggle => 'Muted: no notifications (SOS always)';
  @override
  String get muted => 'muted';
  @override
  String get ttlTitle => 'Messages delete themselves:';
  @override
  String get ttlNever => 'Never';
  @override
  String ttlAfter(String span) => 'After $span';
  @override
  String ttlSub(String span) => 'deletes after $span';
  @override
  String get ttlInfo => 'Applies to everyone in this chat, from the next message on. Time runs from sending, for the recipient from reading. Everyone needs the latest version of OffGrid. It cannot stop anyone from taking a photo.';
  @override
  String get pageBackup => 'Backup & new phone';
  @override
  String get backupLead => 'If you lose the phone, everything is gone without a backup: your name, your contacts, your chats. Keep the file somewhere else, not only on this phone.';
  @override
  String get backupMake => 'Make a backup';
  @override
  String get passHint => 'Password, at least 8 characters';
  @override
  String get passAgain => 'Repeat the password';
  @override
  String get passShort => 'The password needs at least 8 characters.';
  @override
  String get passDiffers => 'The two passwords do not match.';
  @override
  String get passInfo => 'Write the password down. Without it the file can never be opened again.';
  @override
  String get backupSave => '[ Save as a file ]';
  @override
  String get backupShare => '[ Send to another app ]';
  @override
  String get backupWorking => 'One moment ...';
  @override
  String get backupSaved => 'Backup saved.';
  @override
  String get backupFailed => 'That did not work. Please try again.';
  @override
  String get backupNotIn => 'Not included: messages that delete themselves, downloaded maps and the calculator code.';
  @override
  String get restoreTitle => 'Restore a backup';
  @override
  String get restoreInfo => 'On the new phone: choose the file, enter the password, done.';
  @override
  String get restorePick => '[ Choose file ]';
  @override
  String get restorePass => 'Password of the backup';
  @override
  String get restoreOpen => '[ Open ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'Backup of $name from $date\nContacts: $contacts · Chats: $chats';
  @override
  String get restoreWarn => 'Everything in OffGrid on this phone will be replaced and is then gone.';
  @override
  String get restoreOnce => 'After that, use only one phone. Delete OffGrid on the old one, or messages will get lost.';
  @override
  String get restoreBtn => '[ Restore (3s) ]';
  @override
  String get restoreDone => 'Backup restored.';
  @override
  List<String> get restoreErrors => const ['This is not an OffGrid backup.', 'The backup comes from a newer version. Update the app first.', 'The password is wrong, or the file is damaged.'];
  @override
  String get setupRestore => '[ I have a backup ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minute', 'minutes'), ('hour', 'hours'), ('day', 'days'), ('week', 'weeks')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'Messages now stay' : 'Messages now delete themselves after ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'Settings';
  @override
  String get grpGeneral => 'General';
  @override
  String get grpSecurity => 'Security';
  @override
  String get grpConnect => 'Connection';
  @override
  String get grpMaps => 'Maps';
  @override
  String get grpMore => 'More';
  @override
  String get setLang => 'Language';
  @override
  String get setCalc => 'Calculator mode';
  @override
  String get setShake => '5× shake wipes everything';
  @override
  String get valOn => 'on';
  @override
  String get valOff => 'off';
  @override
  String get notConnected => 'not connected';
  @override
  String get pageLegend => 'Symbols & legend';
  @override
  String get legendPlaces => 'Important places';
  @override
  String get legendWays => 'Ways & areas';
  @override
  String get legendMarks => 'From you and others';
  @override
  String get legendHow => 'Long-press the map: set a point such as water, danger or meeting point. The closer you zoom in, the more symbols and names appear.';
  @override
  String get setPower => 'Notifications & battery';
  @override
  String get setShare => 'Share app';
  @override
  String get wipeShort => 'Erases everything on this phone at once';
  @override
  String get pageMedia => 'Photo & voice';
  @override
  String get pageName => 'Name & logo';
  @override
  String get linkQr => 'Contact link & QR code';
  @override
  String get meshSettings => 'Set up connections';
  @override
  String get mapsExact => 'Load in detail (all roads, large)';
  @override
  String get mapsOldHint => 'Older map: updating adds street names, buildings and more places.';
  @override
  String mapsCount(int n) => '$n loaded';
  @override
  String mapNoCountry(String c) => 'Detailed map missing: $c';
  @override
  String mapOldCountry(String c) => 'New, more detailed map: $c';
  @override
  List<String> get legendPoi => const ['Hospital', 'Station', 'Police', 'Fire station', 'Pharmacy', 'Drinking water', 'Shelter', 'Mountain peak', 'Campsite', 'Tram stop', 'Supermarket, shop', 'Toilet', 'Petrol station', 'School, university', 'Doctor', 'Bakery', 'ATM, bank', 'Bus stop', 'Charging station'];
  @override
  List<String> get legendLines => const ['Motorway', 'Main road', 'Secondary road', 'Side street', 'Path, track', 'Railway', 'Water', 'Forest', 'Buildings'];

  // karte: suchen
  @override
  String get mapSearch => 'Search';
  @override
  String get mapSearchLabel => 'Search:';
  @override
  String get mapSearchHint => 'Place, street, pharmacy …';
  @override
  String get findNear => 'Nearby';
  @override
  String get findPlaces => 'Places';
  @override
  String get findStreets => 'Streets';
  @override
  String get findSpots => 'Points';
  @override
  String get findStreet => 'Street';
  @override
  String get findNote => 'Distances are as the crow flies. Source: your downloaded map.';
  @override
  String get findFromCenter => 'Your position is unknown: distances from the centre of the map.';
  @override
  String get findWorking => 'Reading your maps …';
  @override
  String get findNothing => 'Nothing found. For streets further away add the town, e.g. “High Street Oxford”.';
  @override
  String findExactHave(String c) => 'Pharmacies, toilets, shops and side streets are only in the detailed local map. You have it for: $c.';
  @override
  String get findExactNone => 'Pharmacies, toilets, shops and side streets are only in the detailed local map. It is still missing here.';
  @override
  String get findLoadHere => '[ Get detailed local map ]';
  @override
  String findLoadAt(String c) => '[ Get map around $c ]';
  @override
  String get findLoadOther => '[ Get another area ]';
  @override
  String get findLoadAsk => 'Search for the place and tap it, then you can get the map around it.';
  @override
  String get beeline => 'as the crow flies';
  @override
  String findSent(String n) => 'Sent to $n';
  @override
  List<String> get findPlaceKinds => const ['City', 'Town', 'Village', 'District', 'Lake'];
  @override
  List<String> get findWords => const ['Clinic,Emergency,ER', 'Train,Railway,Subway,Metro,Tube', 'Cops', 'Fire', 'Chemist,Drugstore,Medicine', 'Water,Fountain', 'Hut', 'Summit,Mountain', 'Camping,Tent', 'Tram,Streetcar', 'Shop,Grocery,Store,Market', 'WC,Restroom,Bathroom,Loo', 'Gas station,Petrol,Gas,Fuel', 'College', 'Physician,GP,Clinic', 'Bread', 'Cash,Money,Bank', 'Bus', 'EV,Electric,Charger'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'Live location';
  @override
  String get liveOver => 'Live location ended';
  @override
  String get liveSend => 'Send location';
  @override
  String get liveOnce => 'Just once, now';
  @override
  String get liveFor => 'Or keep sharing for';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who sees on the map where you are. Ends by itself at $t, or any time before with “stop”. Uses a little more battery.';
  @override
  String liveAboutGroup(String who, String t) => 'Everyone in $who sees on the map where you are. Ends by itself at $t, or any time before with “stop”. Uses a little more battery.';
  @override
  String get liveHidden => 'You can’t keep sharing while you are invisible.';
  @override
  String get liveShare => 'Share';
  @override
  String get liveStop => 'stop';
  @override
  String liveLeft(String t) => '$t left';
  @override
  String liveUntil(String t) => 'until $t';
  @override
  String liveLast(String ago) => 'Last sent: $ago';
  @override
  String liveTo(String who) => 'Live to $who';
  @override
  String liveEnded(String t) => 'Ended at $t';
  @override
  String liveSilent(String who) => 'No answer yet. If $who has an older version, new positions won’t arrive.';
}
