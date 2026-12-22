// ERZEUGT von tool/lower_strings.dart aus s_fr.dart - nicht von Hand aendern.
// ignore_for_file: type=lint
import 'strings.dart';

class SFrLower implements S {
  const SFrLower();
  @override
  Lang get lang => Lang.fr;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'retour';
  @override
  String get backBtn => '[ retour ]';
  @override
  String get send => 'envoyer';
  @override
  String get ok => 'ok';
  @override
  String get close => 'fermer';
  @override
  String get you => 'toi';
  @override
  String get none => 'aucun';
  @override
  String get chat => 'chat';
  @override
  String get searchingGps => 'recherche gps ...';
  @override
  String get noGps => 'pas de gps';
  @override
  String get noGpsLong => 'pas de gps : autorise la localisation et essaie dehors';
  @override
  String hops(int n) => '$n saut${n == 1 ? '' : 's'}';
  @override
  String get now => 'maintenant';
  @override
  String inMin(int m) => 'dans $m min';
  @override
  String inHours(int h) => 'dans $h h';
  @override
  String agoMin(int m) => 'il y a $m min';
  @override
  String agoHours(int h) => 'il y a $h h';
  @override
  List<String> get compass => const ['n', 'ne', 'e', 'se', 's', 'so', 'o', 'no'];
  @override
  String get nearYou => 'près de toi';
  @override
  String fromYou(String dist, String dir) => '$dist au $dir de toi';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'messagerie sans réseau';
  @override
  String get bootKeys => 'clés Ed25519/X25519';
  @override
  String get bootPack => 'og-pack 1 (mélange contextuel)';
  @override
  String get bootReady => 'prêt';
  @override
  String get bootOn => 'actif';
  @override
  String get bootSlogan => 'pas de réseau ? pas de problème.';
  @override
  String get startApp => 'démarrer l\'app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 chats', '2 carte', '3 maillage', '4 moi'];
  @override
  String get sosSemantic => 'appel d\'urgence';
  @override
  String get sosReceived => 'appel d\'urgence reçu';
  @override
  String get tap => 'toucher';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contact${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'pas encore de contacts.';
  @override
  String get noContactsHint => 'retrouvez-vous, ouvrez tous les deux offgrid\net ajoutez-vous sous 3 maillage.';
  @override
  String get whoNearby => '[ qui est à proximité ? ]';
  @override
  String get typing => 'écrit ...';
  @override
  String get noMessage => 'pas encore de message';
  @override
  String chatWith(String name, int unread) => 'chat avec $name${unread > 0 ? ', $unread non lu${unread == 1 ? '' : 's'}' : ''}';
  @override
  String get receiptLegend => '~ en attente  > en route  >> arrivé  >>> lu  x non arrivé';
  @override
  List<String> get receipts => const ['en attente', 'en route', 'arrivé', 'lu', 'non arrivé'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'aucun capteur disponible';
  @override
  String get sendFailed => 'échec de l\'envoi';
  @override
  String get stickerSem => 'sticker';
  @override
  String get attachSem => 'pièce jointe';
  @override
  String get messageHint => 'écris un message...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars caractères -> og-pack $packed o -> radio $air o';
  @override
  List<String> get stickerNames => const [
        'salut', 'pouce levé', 'merci', 'rire', 'triste', 'cœur', 'câlin', 'bof', 'fatigué', 'bluffé', 'cool', 'hein ?', //
        'en route', 'tente', 'feu', 'repas', 'eau', 'café', 'attendre', 'maison', 'voiture', 'vélo', 'par ici', 'montagne', //
        'soleil', 'pluie', 'orage', 'neige', 'nuit', 'arbre', 'radio', 'batterie vide', 'réseau', 'sos', 'premiers secours', 'à bientôt',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'photo ascii';
  @override
  String get position => '[*] position';
  @override
  String get onMap => '> sur la carte';
  @override
  String get onMapSem => 'afficher sur la carte';
  @override
  String get meetTitle => '>> point de rendez-vous';
  @override
  String get noName => '(sans nom)';
  @override
  String get sensors => '[~] capteurs';
  @override
  String get battery => 'batterie';
  @override
  String get pressure => 'pression';
  @override
  String get altitude => 'altitude';
  @override
  String get temperature => 'température';
  @override
  String get humidity => 'humidité';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'photo ${w}x$h · $levels niveaux${color ? ' · couleur' : ''}';
  @override
  String get unknownContent => '[contenu inconnu de cette version]';
  @override
  String get poll => '? sondage';
  @override
  String answerSem(String o) => 'réponse $o';
  @override
  String get tapToVote => 'toucher pour voter';
  @override
  String votes(int n) => '$n vote${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ stop ]';
  @override
  String get playSem => 'écouter le message vocal';
  @override
  String voiceInfo(String secs) => 'voix $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  urgence', '[*] position', '>> rendez-vous', '?  sondage', '#  photo', ')) voix', '~  capteurs'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'sondage';
  @override
  String get question => 'question';
  @override
  String answer(String letter) => 'réponse $letter';
  @override
  String get addAnswer => '+ réponse';
  @override
  String get meetHere => 'rendez-vous ici';
  @override
  String get meetHint => 'nom, p. ex. porte nord';
  @override
  String at(String time) => 'à $time';
  @override
  String get photoAscii => 'photo en ascii';
  @override
  String get colorOn => 'couleur oui';
  @override
  String get colorOff => 'couleur non';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h caractères · $bytes o par radio';
  @override
  String get photoBig => 'gros : mieux par bluetooth/wifi';
  @override
  String get voiceTitle => 'message vocal';
  @override
  String get voiceIntro => 'max. 30 s · Codec2 1200 bit/s (150 o par seconde)';
  @override
  String recording(int secs) => '● enregistrement  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes o par radio';
  @override
  String get noMic => 'pas d\'accès au micro';
  @override
  String get recStart => '[ enregistrer ]';
  @override
  String get listen => '[ > écouter ]';
  @override
  String get photo => 'photo';
  @override
  String get camera => '[ appareil photo ]';
  @override
  String get gallery => '[ galerie ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[position]';
  @override
  String get sumMeet => '[rendez-vous]';
  @override
  String get sumPoll => '[sondage]';
  @override
  String get sumVote => '[vote]';
  @override
  String get sumSensors => '[capteurs]';
  @override
  String get sumPhoto => 'photo';
  @override
  String sumVoice(int secs) => '[voix $secs s]';
  @override
  String get sumContent => '[contenu]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> carte';
  @override
  String get loadingMap => 'chargement de la carte ...';
  @override
  String get zoomIn => 'zoomer';
  @override
  String get zoomOut => 'dézoomer';
  @override
  String get toMe => 'vers moi';
  @override
  String get meetDefault => 'rendez-vous';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! urgence';
  @override
  String get sosSendSem => 'envoyer l\'urgence, appui long';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'envoyé\n\nencore :\nappui long';
  @override
  String get sentNoPos => 'envoyé à tous – sans position (pas de gps)';
  @override
  String sentPos(String acc) => 'envoyé à tous · position ±$acc';
  @override
  String sosInNet(int n) => 'urgences dans le réseau: $n';
  @override
  List<String> get sosCodes => const ['aide', 'blessé', 'médical', 'perdu', 'feu', 'eau/nourriture', 'coincé'];
  @override
  String get unknown => 'inconnu';
  @override
  String get positionUnknown => 'position inconnue';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> moi';
  @override
  String get name => 'nom';
  @override
  String get renameSem => 'changer le nom';
  @override
  String logoInfo(String style, String v) => 'logo : $style · v$v · 2 o, envoyé une fois';
  @override
  String get logoStyle => 'style de logo';
  @override
  List<String> get logoNames => const [
        'orbe', 'pouls', 'cristal', 'fleur', 'spirale', 'moiré', //
        'planète', 'œil', 'flamme', 'étoile', 'vague', 'alvéoles',
      ];
  @override
  String get newVariant => '[ # nouvelle variante ]';
  @override
  String get appearance => 'apparence';
  @override
  String accentSem(String n) => 'couleur d\'accent $n';
  @override
  List<String> get accentNames => const ['phosphore', 'ambre', 'cyan', 'magenta', 'glace'];
  @override
  String get animation => 'animation';
  @override
  String get scanlines => 'lignes de balayage';
  @override
  String get language => 'langue';
  @override
  String get languageAuto => 'comme le téléphone';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'radio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'envoyé : $frames paquets ($sent) · gardé pour d\'autres : $stored';
  @override
  String get logTitle => 'journal';
  @override
  String get searching => 'recherche';
  @override
  String get nearbyHint => 'les autres téléphones avec offgrid\napparaissent ici (bluetooth actif ou même\nwifi / partage de connexion, app ouverte).';
  @override
  String get contactHint => 'comparez le code sur les deux téléphones en l\'ajoutant. s\'il correspond, vous êtes vraiment connectés.\n'
      'les deux doivent s\'ajouter. ensuite ça marche aussi via d\'autres téléphones (maillage).';
  @override
  String get addContact => '+ contact';
  @override
  String addTitle(String handle) => '> ajouter $handle ?';
  @override
  String addBody(String fp, String name, String mine) => 'comparez le code.\n'
      'l\'autre téléphone doit afficher :\n\n'
      '  $fp   ($name)\n'
      '  $mine   (toi)\n\n'
      'si ça ne correspond pas, c\'est quelqu\'un d\'autre.';
  @override
  String get cancel => 'annuler';
  @override
  String get matches => 'c\'est bon';
  @override
  String get wifi => 'wifi';
  @override
  String lastRate(String r) => 'dernier $r';
  @override
  String get enduranceToggle => 'mode endurance';
  @override
  String get enduranceInfo => 'radio plus économe (cherche et s\'annonce moins souvent), pas d\'animations, l\'app se réveille moins souvent. les messages arrivent un peu plus tard. pour de longues heures sans courant.';
  @override
  String get enduranceOn => 'endurance';
  @override
  String get enduranceHint => 'batterie faible – activer le mode endurance ?';
  @override
  String get switchOn => 'activer';
  @override
  String wakesPerMin(int n) => 'réveils : $n× par minute';
  @override
  String loraState(int airtime, int queued, int held) => 'module radio connecté · temps d\'émission $airtime % utilisé · $queued messages en attente · $held gardés pour toi';
  @override
  String get notOverLora => 'ne passe pas par lora – attend bluetooth ou wifi';
  @override
  String get bigText => 'grand texte (125 %)';
  @override
  String get normalCaseToggle => 'majuscules et minuscules';
  @override
  String get noWifi => 'pas de wifi. allume un routeur ou le partage\nde connexion d\'un téléphone, même réseau.';
  @override
  String myAddress(String a) => 'mon adresse  $a\n'
      'les téléphones du même wifi se trouvent seuls.\n'
      'sinon : saisir l\'adresse de l\'autre téléphone.';
  @override
  String get connect => 'connecter';
  @override
  String get connected => 'connecté';
  @override
  String get unreachable => 'injoignable. même wifi ? adresse correcte ?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'actif', 'éteint', 'non autorisé', 'absent'];
  @override
  String status(String ble, String wifi, int near) => 'bluetooth $ble$wifi · $near à proximité';
  @override
  String get wifiNoNet => 'wifi : pas de réseau';
  @override
  String get wifiDirect => 'wifi direct';
  @override
  String get mtInfo => 'associer une radio meshtastic : sos, « je suis en sécurité », recherche et messages courts passent alors aussi par le réseau meshtastic, dans un canal à part nommé « OffGrid ». l’app configure pour cela un emplacement de canal libre sur la radio. les autres radios meshtastic relaient sans lire.';
  @override
  String get mtScan => '[ chercher des radios ]';
  @override
  String get mtStop => '[ arrêter la recherche ]';
  @override
  String get mtNone => 'aucune radio trouvée pour l’instant. bluetooth activé sur la radio ?';
  @override
  String mtStatus(int state, String n, int s) => ['déconnecté', 'connexion à $n ... (le code pin est sur l’écran, sinon 123456)', 'lecture des réglages de $n ...', 'connecté : $n · canal OffGrid (emplacement $s)', '$n : les 8 emplacements de canal sont pris. libères-en un dans l’app meshtastic.'][state];
  @override
  String mtStats(int a, int b, int c) => 'envoyés $a · reçus $b · freinés $c';
  @override
  String get mtForget => 'déconnecter';
  @override
  String logStarted(String h, String adv) => 'démarré comme $h ($adv)';
  @override
  String logContact(String h) => 'contact : $h';
  @override
  String logHello(String h) => 'bonjour de $h';
  @override
  String logSos(String h) => '!sos de $h';
  @override
  String logConnecting(String n) => 'connexion à $n';
  @override
  String logWifiConnecting(String a) => 'connexion wifi à $a';
  @override
  String logWifiUnreachable(String a) => 'wifi : $a injoignable';
  @override
  String logLink(int link, bool me, int chunk) => 'lien $link (${me ? 'moi' : 'l\'autre'}, $chunk o)';
  @override
  String logLinkDown(int link) => 'lien $link fermé';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> configuration';
  @override
  String get yourName => 'ton nom';
  @override
  String get nameHint => 'p. ex. anna';
  @override
  String get done => '[ terminé ]';
  @override
  String get viewDots => 'points';
  @override
  String get viewAscii => 'ascii';
  @override
  String get contrast => 'contraste';
  @override
  String get brightness => 'luminosité';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Phrases d\'urgence';
  @override
  String get phraseHint => 'arrive dans la langue de celui qui le lit';
  @override
  List<String> get phraseCats => const ['situation', 'besoin', 'santé', 'danger', 'réponse'];
  @override
  String get phraseUnknown => 'phrase';
  @override
  String phrasePicked(int n, int b) => '$n/8 choisies · $b o';
  @override
  Map<int, String> get phrases => const {
        1: 'je vais bien',
        2: 'nous sommes # personnes',
        3: '# blessés',
        4: '# enfants avec nous',
        5: 'besoin d\'aide',
        6: 'je reste ici',
        7: 'nous continuons',
        8: 'j\'arrive vers toi',
        9: 'j\'attends au point de rendez-vous',
        10: 'batterie à # %',
        11: 'coincé, impossible de sortir',
        12: 'j\'ai perdu mon groupe',
        20: 'besoin d\'eau',
        21: 'besoin de nourriture',
        22: 'besoin de médicaments',
        23: 'besoin d\'un médecin',
        24: 'besoin d\'un abri',
        25: 'besoin de couvertures, vêtements chauds',
        26: 'besoin d\'électricité pour recharger',
        27: 'besoin de transport',
        28: 'besoin de lait pour bébé, couches',
        40: 'saignement important',
        41: 'fracture',
        42: 'difficulté à respirer',
        43: 'quelqu\'un est inconscient',
        44: 'une femme enceinte avec nous',
        45: 'traitement quotidien nécessaire (ex. insuline)',
        46: 'brûlures',
        60: 'feu',
        61: 'l\'eau monte',
        62: 'risque d\'effondrement',
        63: 'route bloquée',
        64: 'odeur de gaz',
        65: 'tirs ou combats à proximité',
        66: 'ne venez pas ici',
        67: 'eau non potable',
        80: 'oui',
        81: 'non',
        82: 'compris',
        83: 'les secours arrivent',
        84: 'là dans # minutes',
        85: 'où es-tu ?',
        86: 'reste où tu es',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'en sécurité';
  @override
  String get seekTag => 'recherche';
  @override
  List<String> get notfallTabs => const ['urgence', 'sécurité', 'personnes', 'localiser'];
  @override
  String get safeTitle => 'je suis en sécurité';
  @override
  String get safeInfo => 'va ouvertement à tous, infalsifiable. quiconque cherche ton nom le trouvera, même plus tard. position seulement approximative et seulement si tu veux.';
  @override
  List<String> get safeStatus => const ['en sécurité', 'légèrement blessé', 'dans un abri', 'je quitte la zone', 'besoin d\'aide, pas urgent'];
  @override
  String get safePeople => 'personnes';
  @override
  String safePeopleN(int n) => n == 0 ? 'seul' : n == 1 ? '1 personne' : '$n personnes';
  @override
  String get safeName => 'nom sous lequel on te cherche';
  @override
  String get safeWithPos => 'joindre la position (~1 km)';
  @override
  String get safeSend => '[ mettre à jour / envoyer ]';
  @override
  String safeSent(String t) => 'envoyé · $t. renvoyer le remplace.';
  @override
  String get seekHint => 'chercher un nom';
  @override
  String get seekSend => '[ chercher dans le maillage ]';
  @override
  String seekSent(String q) => 'recherche de "$q" envoyée. les réponses apparaissent ici.';
  @override
  String get seekTooShort => 'au moins 2 caractères';
  @override
  String safeInNet(int n) => 'messages dans le maillage ($n)';
  @override
  String seekingYou(String q) => 'quelqu\'un te cherche ("$q")';
  @override
  String get seekingYouAct => 'touche : envoyer "je suis en sécurité"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'messagerie sans réseau. ce téléphone partage l\'appli, sans internet.';
  @override
  String get webGetApk => '[ télécharger l\'appli android ]';
  @override
  String get webApkHint => 'ensuite l\'ouvrir et autoriser « installer des applis inconnues ».';
  @override
  String get webOpenBrowser => '[ participer tout de suite dans le navigateur ]';
  @override
  String get webBrowserHint => 'pour iphone et tous les autres : messages, sos, « je suis en sécurité », recherche. sans installation, env. 250 ko.';
  @override
  String get webNothing => 'rien à télécharger ici pour le moment.';
  @override
  String get guestTitle => 'accès d\'urgence';
  @override
  String get guestIntro => 'tu es connecté au maillage offgrid via un téléphone proche, sans internet. garde cette page ouverte.';
  @override
  String get guestYourName => 'ton nom (pour qu\'on te trouve)';
  @override
  String get guestStart => '[ go ]';
  @override
  String get guestConnecting => 'connexion …';
  @override
  String guestConnected(String a) => 'connecté via $a';
  @override
  String get guestLost => 'connexion perdue, nouvel essai …';
  @override
  String get guestWaiting => 'en attente du téléphone …';
  @override
  String guestChatWith(String a) => 'messages avec $a';
  @override
  String get guestWrite => 'message';
  @override
  String get guestTabChat => 'chat';
  @override
  String get guestNoGps => 'pas de gps dans le navigateur ici. dis dans le chat où tu es.';
  @override
  String get guestSosIdle => 'S O S\n\ntouche';
  @override
  String get guestSosArmed => 'touche encore :\nsos à tous';
  @override
  String get shareInfo => 'sans internet : d\'autres téléphones chargent l\'appli depuis celui-ci. android reçoit l\'appli complète, iphone et les autres une page d\'urgence légère dans le navigateur.';
  @override
  String get shareHotspot => '[ lancer son propre wifi ]';
  @override
  String get shareNoNet => 'pas de wifi. lance ton propre wifi ou active le point d\'accès dans les réglages.';
  @override
  String shareStats(int a, int b, int c) => 'chargé : appli $a× · navigateur $b× · invités connectés : $c';
  @override
  String shareHotspotFailed(String a) => 'le wifi propre ne marche pas ($a). active le point d\'accès dans les réglages.';
  @override
  String get shareOwnWifi => 'ou tout le monde sur le même wifi / point d\'accès :';
  @override
  String get buriedBtn => '[ mode coincé ]';
  @override
  String get buriedHint => 'coincé ? envoie un signe de vie pendant des jours, économise la batterie.';
  @override
  String get buriedTitle => 'COINCÉ';
  @override
  String get buriedBeacon => 'envoie des signes de vie par BLE pendant des jours';
  @override
  String buriedBattery(int pct, String left) => 'batterie : $pct% · tient ~$left';
  @override
  String get buriedNoBattery => 'batterie : inconnue';
  @override
  String duration(int d, int h) => d > 1 ? '$d jours $h h' : d == 1 ? '1 jour $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['frappe au lieu de crier : économise tes forces', 'protège bouche et nez de la poussière', 'garde le téléphone au chaud contre toi', 'tu entends des secours ? frappe, puis appelle'];
  @override
  String get buriedSendNow => '[ envoyer sos maintenant ]';
  @override
  String get buriedStop => '[ arrêter : appui long (3s) ]';
  @override
  String sosRepeats(int n) => 'appelé $n×';
  @override
  String logBuriedOn(String adv) => 'mode coincé actif ($adv)';
  @override
  String get logBuriedOff => 'mode coincé arrêté';
  @override
  String logBuriedSeen(String n, int rssi) => '!! personne coincée à proximité : $n ($rssi dBm)';
  @override
  String get searchTitle => 'mode recherche';
  @override
  String get searchInfo => 'montre les téléphones coincés à proximité. marche lentement, tiens le téléphone immobile : plus le signal est fort, plus c\'est proche. le bluetooth cherche vite et use plus de batterie.';
  @override
  String get searchSoundOn => '[ son : oui ]';
  @override
  String get searchSoundOff => '[ son : non ]';
  @override
  String get searchNone => 'aucun téléphone coincé à portée pour l\'instant (le bluetooth porte à 10–30 m environ, moins à travers les décombres).';
  @override
  String get searchWarmer => 'plus chaud ++';
  @override
  String get searchColder => 'plus froid --';
  @override
  String get searchSteady => 'stable';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'il y a $s s';
  @override
  String get searchFoundBtn => '[ marquer comme trouvé ]';
  @override
  String searchFoundBy(String who, String at) => 'trouvé par $who · $at';
  @override
  String logFound(String a, String b) => 'trouvé : $a (par $b)';
  @override
  String get protectTitle => 'protection radio';
  @override
  List<String> get protectModes => const ['normal', 'discret', 'invisible'];
  @override
  String get protectWarn => 'honnêtement : toute émission radio est localisable. même "invisible" émet dès que tu écris ou te connectes.';
  @override
  String get wipeBtn => '[ tout effacer : appui long (3s) ]';
  @override
  String get wipeInfo => 'efface tout de suite clé, contacts, discussions et réglages. irréversible.';
  @override
  String logProtect(String m) => 'mode protégé : $m';
  @override
  List<String> get markKinds => const ['eau', 'nourriture', 'abri', 'médecin', 'courant/charge', 'réseau', 'point de rassemblement', 'danger', 'bloqué', 'feu', 'inondé', 'effondrement'];
  @override
  String get markHint => 'Appui long : poser un point\n(+ eau, ! danger, point de rencontre)';
  @override
  String get markAddTitle => 'ajouter un point ici – visible par tous :';
  @override
  String markSent(String k) => '« $k » envoyé';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'confirmé par $yes${known > 0 ? ' · $known ${known == 1 ? 'contact' : 'contacts'}' : ''}${no > 0 ? ' · $no : plus vrai' : ''} · dernier $ago';
  @override
  String markLeft(String d) => 'valable encore $d';
  @override
  String get markYes => '[ c\'est vrai ]';
  @override
  String get markNo => '[ plus vrai ]';
  @override
  String get bgInfo => 'sinon android arrête l\'app en arrière-plan au bout d\'un moment. ainsi offgrid affiche une notification permanente et continue de relayer les messages, même app fermée. use un peu de batterie.';
  @override
  String bgText(int n) => 'relais en arrière-plan · $n à proximité';
  @override
  String get bgBuried => 'mode coincé : signes de vie en cours';
  @override
  String get protectBlink => 'visible brièvement toutes les 60 s';
  @override
  String get calcTitle => 'calculatrice';
  @override
  String get calcBtn => '[ camouflage : mode calculatrice ]';
  @override
  String get calcInfo => 'l\'app ressemble alors à une calculatrice (qui calcule vraiment) et continue de relayer. pour revenir : tape le code puis =. la calculatrice reste même après un redémarrage jusqu\'au code. pendant ce temps, aucune notification de message ni d\'appel d\'urgence.';
  @override
  String get calcCodeHint => 'code (4–8 chiffres)';
  @override
  String get calcStart => '[ démarrer ]';
  @override
  String get calcBadCode => 'le code doit avoir 4–8 chiffres';

  @override
  List<String> get radioIssues => const ["le bluetooth est désactivé – impossible d'envoyer des messages", "offgrid n'a pas accès au bluetooth – impossible d'envoyer des messages", "cet appareil n'a pas de bluetooth – les messages passent seulement par le wifi", "ce navigateur n'a pas de bluetooth – utilisez chrome ou edge, ou le wifi d'un téléphone offgrid", 'connectez le navigateur en bluetooth à un téléphone offgrid ou un module lora à proximité'];

  @override
  List<String> get radioFixes => const ['activer', 'autoriser', '', '', 'connecter'];

  @override
  String get sosWaiting => 'S O S\n\nen attente\nde connexion';

  @override
  String sosQueued(String? acc) => "pas encore envoyé : aucun appareil à portée. votre sos partira automatiquement dès qu'un appareil sera proche${acc == null ? ' (sans position)' : ' · position ±$acc'}";

  @override
  String get startFailed => "offgrid n'a pas pu démarrer. fermez et rouvrez l'app ; si cela ne suffit pas, réinstallez-la.";

  @override
  String sosHeard(int n) => n == 0 ? 'encore affiché sur aucun autre appareil' : 'affiché sur $n appareil${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n en route';

  @override
  String sosEta(int m) => 'env. $m min';

  @override
  String get sosEtaNone => 'sans heure';

  @override
  String sosBattery(int b) => 'batterie $b %';

  @override
  String get sosRepeatInfo => 'se répète toutes les 5 min avec position et batterie jusqu\'à ce que vous y mettiez fin';

  @override
  String get sosEnd => 'terminer le sos';

  @override
  String get sosEndHint => 'envoie à tous la fin d\'alerte (« je suis en sécurité »)';

  @override
  String sosEnded(String time) => 'fin d\'alerte $time · en sécurité';

  @override
  String get sosComeBtn => 'j\'arrive';

  @override
  String get sosComeChange => 'changer l\'heure';

  @override
  String get sosReplyBtn => 'répondre';

  @override
  String get sosMapBtn => 'carte';

  @override
  String get sosComeTitle => 'quand serez-vous là ? tout le monde voit que vous venez.';

  @override
  String get sosComeWithPos => 'envoyer aussi ma position';

  @override
  String sosYouComing(String eta) => 'vous êtes en route · $eta';

  @override
  String get sosContactNote => 'issu d\'un sos · non vérifié · disparaît 72 h après la fin d\'alerte';

  @override
  String get sosContactKeep => 'garder';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'par paquet : en-tête 10 o · indice 2 o · somme de contrôle 16 o';
  @override
  String logoShort(String style) => 'logo : $style';
  @override
  String get encrypted => 'chiffré';
  @override
  String get techToggle => 'détails techniques';
  @override
  String get techTitle => 'technique';
  @override
  String get helpTitle => 'aide';
  @override
  Map<String, String> get help => const {
        'hop': 'un saut de téléphone à téléphone. « 2 hops » : le message est passé par deux autres téléphones.',
        'maillage': 'le réseau de tous les téléphones proches. chacun relaie les messages, même pour des inconnus : ça marche sans internet ni réseau mobile.',
        'chiffré': 'vous seuls pouvez lire le message, pas même les téléphones entre vous.',
        'infalsifiable': 'chaque message porte une signature numérique. personne ne peut envoyer quelque chose en ton nom ni le modifier.',
        'lora': 'radio sur plusieurs kilomètres avec un petit appareil en plus. très lente : texte seulement, ni photos ni voix.',
        'temps d\'émission': 'les radios ne peuvent émettre qu\'une partie du temps. le nombre montre combien l\'appareil lora en utilise.',
        'og-pack': 'l\'appli compresse le texte avant l\'envoi, pour qu\'il passe plus vite par la radio.',
        'octet (o)': 'mesure de taille. moins il y a d\'octets, plus le message arrive vite.',
        'remise': '~ en attente : encore sur ton téléphone. > en route : un autre appareil le transporte. >> arrivé : sur le téléphone du destinataire. >>> lu : ouvert (s\'il le partage). x non arrivé : abandonné après 24 h. touche un message pour voir son parcours.',
        'internet': 'si le téléphone a le wifi ou les données mobiles, les messages passent aussi par des relais publics (intermédiaires sur internet). ils y restent jusqu\'à 24 h si le destinataire est hors ligne. les appels d\'urgence atteignent aussi tout le monde dans la zone.',
        'groupe': 'jusqu\'à 16 personnes avec une clé commune. chaque membre peut inviter ; les admins peuvent retirer. ton téléphone récupère auprès des autres les messages manqués des 7 derniers jours.',
        'cartes': 'rues, chemins et lieux pour quand il n\'y a pas de réseau, par niveaux : environs (aussi bâtiments, magasins et arrêts), région (toutes les rues et chemins avec noms), pays (toutes les rues), grossier. chargées via OpenFreeMap (OpenStreetMap), par défaut seulement en wifi. tu peux transmettre les cartes chargées aux téléphones proches.',
        'lien de contact': 'permet à quelqu\'un de t\'ajouter sans se rencontrer : par un lien via une autre app ou par un code qr. il contient ton nom et ta clé publique. un nouveau lien annule l\'ancien.',
        'effacement automatique': 'les messages disparaissent après le temps choisi sur tous les téléphones de la discussion. pour l\'expéditeur dès l\'envoi, pour le destinataire dès la lecture.',
        'sauvegarde': 'un fichier chiffré avec ton identité, tes contacts et tes discussions. il sert à passer à un nouveau téléphone.',
      };
  @override
  List<String> get strengthWords => const ['faible', 'moyen', 'fort'];
  @override
  String signal(String word) => 'signal $word';
  @override
  String peilTarget(String who) => 'signal : $who';
  @override
  String get peilStart => 'tiens le téléphone devant la poitrine et tourne lentement d\'un tour complet (environ 20 s). ton corps masque le signal par derrière : c\'est ainsi que l\'appli trouve la direction.';
  @override
  String get peilStartBtn => '[ trouver la direction ]';
  @override
  String peilTurning(int deg) => 'continue à tourner lentement … $deg° sur 360°';
  @override
  String get peilUnclear => 'pas de direction claire : le signal est aussi fort partout. avance de quelques mètres et tourne encore.';
  @override
  String get peilGo => 'avance lentement dans le sens de la flèche. si le signal faiblit nettement, l\'appli te le dit.';
  @override
  String get peilRecheck => 'le signal faiblit. arrête-toi et vérifie de nouveau la direction.';
  @override
  String get peilAgainBtn => '[ tourner encore ]';
  @override
  String get peilNear => 'tout près : cherche lentement, appelle, frappe, écoute.';
  @override
  String get peilNoCompass => 'pas de boussole sur cet appareil : suis le signal, plus fort veut dire plus près.';
  @override
  String get peilPick => '[ suivre ]';
  @override
  String get peilSem => 'flèche de direction';
  @override
  String get waitNoOne => 'aucun téléphone à portée pour l\'instant. rapproche-toi des autres ou monte plus haut – le message partira tout seul.';
  @override
  String longWay(String name) => 'pas encore arrivé. le réseau le transporte jusqu\'à 24 h, jusqu\'à ce que $name soit joignable.';
  @override
  String failedInfo(String name) => '$name n\'a pas pu être joint en 24 h.';
  @override
  String get resendBtn => '[ renvoyer ]';
  @override
  String get receiptTitle => 'remise';
  @override
  String get receiptSentAt => 'envoyé';
  @override
  String get lageTitle => 'situation';
  @override
  String lageLink(int n) => n == 0 ? 'personne à portée – les messages attendent' : n == 1 ? '1 téléphone à proximité' : '$n téléphones à proximité';
  @override
  String lageSos(int n) => n == 0 ? 'aucun appel d\'urgence à proximité' : n == 1 ? '1 appel d\'urgence à proximité · toucher' : '$n appels d\'urgence à proximité · toucher';
  @override
  String lageOk(int n) => '$n en sécurité';
  @override
  String lageHelp(int n) => n == 1 ? '1 a besoin d\'aide' : '$n ont besoin d\'aide';
  @override
  String lageNone(int n) => '$n sans nouvelles';
  @override
  String get lagePeople => 'mes proches';
  @override
  String get lageNoNews => 'pas de nouvelles';
  @override
  String lageLastHeard(String time) => 'dernier signe $time';
  @override
  String lageSafeDone(String time) => 'signalé en sécurité $time · modifier';
  @override
  String get lageConnected => 'connecté';
  @override
  String get netTitle => 'internet';
  @override
  String get netToggle => 'utiliser internet';
  @override
  String get netMobileToggle => 'photos et voix aussi via les données mobiles';
  @override
  String get netInfo => 'quand le téléphone a internet, les messages passent aussi par des relais publics – chiffrés, même vers des contacts lointains. le relais ne voit pas ce que tu écris. mais il voit ton adresse ip et la zone approximative, et peut savoir quels appareils s\'écrivent. sans internet, tout continue par radio.';
  @override
  String get netProtectOff => 'en mode de protection discret et invisible, internet reste coupé.';
  @override
  String netLine(int up, int total) => up == 0 ? 'internet : aucun relais joignable' : 'internet : $up relais sur $total connectés';
  @override
  String get netLineOff => 'internet coupé';
  @override
  List<String> get relayStates => const ['coupé', 'connexion', 'connecté', 'en panne'];
  @override
  String get logNetOn => 'internet activé';
  @override
  String get logNetOff => 'internet coupé';
  @override
  String logNet(int up, int total) => 'internet : $up/$total relais';
  @override
  String get groupTag => 'groupe';
  @override
  String get groupInvite => 'invitation dans un groupe';
  @override
  String members(int n) => n == 1 ? '1 membre' : '$n membres';
  @override
  String get groupOpen => 'ouvrir';
  @override
  String get groupJoin => 'rejoindre';
  @override
  String logGroupRemoved(String who) => 'retiré d\'un groupe par $who';
  @override
  String get newGroup => 'nouveau groupe';
  @override
  String get groupName => 'nom du groupe';
  @override
  String get groupInviteWho => 'qui inviter ?';
  @override
  String get groupCreate => 'créer';
  @override
  String get groupAdmin => 'admin';
  @override
  String get groupInviteBtn => 'inviter';
  @override
  String get groupLeave => 'quitter';
  @override
  String groupLeaveAsk(String name) => 'quitter « $name » ? l\'historique sera effacé sur ce téléphone.';
  @override
  String get makeAdmin => 'nommer admin';
  @override
  String get removeMember => 'retirer';
  @override
  String removeAsk(String who) => 'retirer $who du groupe ? tous les autres reçoivent une nouvelle clé.';
  @override
  String get groupRemovedNote => 'tu ne fais plus partie de ce groupe.';
  @override
  String get deleteChat => 'supprimer le chat';
  @override
  String groupDelivered(int d, int n) => 'arrivé chez $d sur $n';
  @override
  String groupRead(int r, int n) => 'lu par $r sur $n';
  @override
  String get receiptNotYet => 'pas encore';
  @override
  String get groupFull => 'le groupe est complet (16).';
  @override
  String get groupNearbyHint => 'pas encore contact ? tu peux ajouter ici les personnes proches – compare d\'abord le code.';
  @override
  String groupInvited(String who) => 'invitation envoyée à $who';
  @override
  String get groupNoContacts => 'tous les contacts sont déjà dedans.';
  @override
  String get groupCatchUp => 'ton téléphone récupère auprès des autres membres les messages manqués des 7 derniers jours.';
  @override
  String get groupInfoSem => 'membres et réglages du groupe';
  @override
  String get iosHint => 'iphone : le plus fiable avec l\'app ouverte. en arrière-plan, il trouve mal les autres iphone, les android sans souci.';
  @override
  String get mapsInfo => 'rues, chemins et lieux pour quand il n\'y a pas de réseau. données © contributeurs OpenStreetMap, chargées via OpenFreeMap.';
  @override
  String get mapsNoWeb => 'le chargement des cartes ne fonctionne que dans l\'appli, pas dans le navigateur.';
  @override
  String mapsSize(int dl, int kept) => '~$dl mo à charger · ~$kept mo sur le téléphone';
  @override
  String get mapsWhere => '[ gps : où suis-je ? ]';
  @override
  String stageArea(String town) => 'environs de $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'tout : bâtiments, noms de rues, magasins, arrêts', 'state': 'toutes les rues et chemins avec noms', 'country': 'toutes les rues, beaucoup de chemins, lieux', 'coarse': 'grossier : autoroutes et villes'};
  @override
  Map<String, String> get stageNames => const {'area': 'environs', 'state': 'région', 'country': 'pays', 'coarse': 'grossier'};
  @override
  String get mapsNoGps => 'pas de gps. choisis des pays :';
  @override
  Map<String, String> get continents => const {'africa': 'afrique', 'antarctica': 'antarctique', 'asia': 'asie', 'europe': 'europe', 'northamerica': 'amérique du nord', 'oceania': 'océanie', 'seas': 'mers', 'southamerica': 'amérique du sud'};
  @override
  String stageCoarse(String continent) => 'choisir des pays en $continent …';
  @override
  String get mapsAll => 'tous';
  @override
  String mapsLoadBtn(int mb) => '[ charger · ~$mb mo ]';
  @override
  String get mapsWaitWifi => 'pas de wifi : le chargement démarre dès qu\'il y a du wifi (ou autorise les données mobiles plus bas).';
  @override
  String get mapsPrivacy => 'pendant le chargement, OpenFreeMap voit quelle zone tu charges, comme pour toute carte en ligne. rien d\'autre ne sort du téléphone.';
  @override
  String get mapsNone => 'aucune carte chargée. la carte de base (pays, côtes, régions) est toujours incluse.';
  @override
  String get mapsNewHead => 'charger une carte';
  @override
  Map<String, String> get jobStates => const {'running': 'chargement', 'waitwifi': 'attend le wifi', 'waitnet': 'attend internet', 'paused': 'en pause', 'failed': 'erreur de chargement – réessaie plus tard'};
  @override
  String get mapsPause => '[ pause ]';
  @override
  String get mapsResume => '[ continuer ]';
  @override
  String get mapsCancel => '[ annuler ]';
  @override
  String mapsStand(String date) => 'données du $date';
  @override
  String get mapsSend => '[ transmettre ]';
  @override
  String get mapsRefresh => '[ mettre à jour ]';
  @override
  String get mapsDelete => '[ supprimer ]';
  @override
  String get mapsNearbyInfo => 'un téléphone proche touche “ transmettre ” sur une carte. vous devez être sur le même wifi ou dans son point d\'accès (réglages > partager l\'appli).';
  @override
  String get mapsSearch => '[ chercher ]';
  @override
  String get mapsSearching => '[ recherche … ]';
  @override
  String get mapsNoneNearby => 'aucune carte trouvée. êtes-vous sur le même wifi ?';
  @override
  String get mapsGet => '[ charger ]';
  @override
  String get mapsGot => 'chargée';
  @override
  String get mapsSendTitle => 'transmettre la carte';
  @override
  String get mapsSendInfo => 'la carte est maintenant partagée. l\'autre téléphone doit être sur le même wifi ou dans ton point d\'accès (réglages > partager l\'appli). là-bas : réglages > cartes hors ligne > depuis des téléphones proches > chercher.';
  @override
  String get mapsStop => '[ terminé ]';
  @override
  String statusPeers(int n) => '$n pair${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'batterie $p %';
  @override
  String get notfallTitle => 'urgence & sos';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'première fois';
  @override
  String get sosHold => 'appui long (3s)';
  @override
  String get sosHoldSub => 'envoie un sos avec gps à tous';
  @override
  String get quickTitle => 'message rapide (1 octet / multi-lang)';
  @override
  String get rescueBtn => 'mode secours';
  @override
  String modeActive(String m) => 'mode $m actif :';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'arrière-plan et batterie';
  @override
  String get pageLora => 'lora & meshtastic';
  @override
  String get pageShare => 'partager sans réseau';
  @override
  String get pageContact => 'contact et clés';
  @override
  String get pageMaps => 'cartes hors ligne';
  @override
  String get pageMesh => 'mesh et nœuds';
  @override
  String get pageSafe => 'en sécurité et recherche';
  @override
  String get pageSearch => 'localiser (secours)';
  @override
  String get transports => 'transports';
  @override
  String meshLine(int n, int h) => 'pairs à portée : $n · sauts actifs : 1-$h';
  @override
  String get peersTitle => 'pairs à portée';
  @override
  String get relayTitle => 'mesh relay status';
  @override
  String get relayOn => 'active';
  @override
  String get relayOff => 'off';
  @override
  String relayInfo(int n, int k) => 'envoyés : $n paq. · en tampon : $k';
  @override
  String get meshLegend => '=== direct · ··· via d’autres';
  @override
  String get safeSection => 'envoyer un message de statut';
  @override
  String get seekSection => 'recherche de personnes';
  @override
  String get seekLabel => 'recherche :';
  @override
  String get nameLabel => 'nom :';
  @override
  String get inputLabel => 'saisie :';
  @override
  String get statusLabel => 'statut :';
  @override
  String get statusNone => 'rien signalé';
  @override
  String get peopleCount => 'personnes :';
  @override
  String get buriedActive => 'mode enseveli actif';
  @override
  String get buriedCall => 'sos :';
  @override
  String buriedCallInfo(int n, String at) => 'envoyé $n× · prochain à $at';
  @override
  String get buriedEnergy => 'batterie et énergie';
  @override
  String get buriedEco => '[ écran sombre · radio réduite ]';
  @override
  String get tipsTitle => 'conseils :';
  @override
  String get searchShort => 'repérer : téléphones ensevelis proches';
  @override
  String get signalLabel => 'signal';
  @override
  String get distLabel => 'distance';
  @override
  String get trendLabel => 'tendance';
  @override
  String get detectedTitle => 'appels détectés';
  @override
  String get setupWelcome => 'bienvenue sur offgrid - mesh messenger';
  @override
  String get langHead => 'langue / language';
  @override
  String get nameHead => 'ton nom et alias';
  @override
  String get keyLine => 'génération de la clé...';
  @override
  String get logoLine => 'style de logo :';
  @override
  String get mapHead => 'charger une carte hors ligne ?';
  @override
  String get finish => 'terminer et démarrer';
  @override
  String get mapsSource => 'source : OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'taille :';
  @override
  String get installed => 'installé [ok]';
  @override
  String get ready => 'prêt';
  @override
  String get mapTransfer => 'transfert de cartes (mesh)';
  @override
  String get wifiOnly => 'télécharger en wi-fi seulement';
  @override
  String get shareLead => 'pas d’internet ? partage l’app directement :';
  @override
  String get shareStart => '[ démarrer le partage ]';
  @override
  String get shareStep1 => '1. rejoindre le wi-fi';
  @override
  String get shareStep2 => '2. ouvrir dans le navigateur';
  @override
  String shareNet(String s) => 'réseau : $s';
  @override
  String sharePass(String s) => 'mot de passe : $s';
  @override
  String get guestHead => 'accès invité (og-web)';
  @override
  String get fpLabel => 'empreinte (Ed25519) :';
  @override
  String get fpCheck => '[ vérifier l’empreinte ]';
  @override
  String fpCompare(String mine) => 'comparez les codes sur les deux téléphones. l’autre doit afficher ce code. ton code : $mine';
  @override
  String get verified => '[x] vérifié';
  @override
  String get unverified => '[!] NON VÉRIFIÉ';
  @override
  String get verifyBtn => '[✓ confirmer : vu en personne]';
  @override
  String get cryptoTitle => 'données crypto :';
  @override
  String get cryptoInfo => 'échange X25519 : actif\nChaCha20-Poly1305 : de bout en bout';
  @override
  String get radioModule => 'external radio module';
  @override
  String get noModule => 'aucun module lora connecté';
  @override
  String get outdated => 'version ancienne, mets-la à jour';
  @override
  String loraRows(int air, int queued, int held) => 'temps d’émission : $air %\nfile : $queued paq.\nconservés : $held paq.';
  @override
  String get bridgeTitle => 'meshtastic bridge';
  @override
  String get trafficTitle => 'radio traffic & telemetry';
  @override
  String trafficInfo(int n, String b) => 'envoyés : $n paq. · $b';
  @override
  String get bgService => 'background service';
  @override
  String get batteryTitle => 'battery & endurance';
  @override
  String get batteryLevel => 'batterie';
  @override
  String get queueTitle => 'packet queue summary';
  @override
  String queueInfo(int k) => 'tampon : $k paq. (valable 24h)';
  @override
  String get queuePrio => 'priorité :';
  @override
  String get queueOrder => ' > texte > reste';
  @override
  String get langSelector => 'language selector';
  @override
  String get voiceBox => 'voice Codec2 & audio';
  @override
  String get voiceBoxInfo => 'codec : Codec2 (150 octets/s)\ndébit : 1200 bps\ndurée max. : 30 s';
  @override
  String get logoPicker => 'sticker & logo picker';
  @override
  String get activeLogo => 'logo actif :';
  @override
  List<List<String>> get protectPoints => const [['Les autres proches te voient.', 'Relaie les messages du mesh.', 'Confirme réception et lecture.'], ['Passif, ne s’annonce pas.', 'Relaie les messages du mesh.', 'Pas d’accusé de lecture.'], ['Réception seule, sans annonce.', 'Ne relaie rien.', 'Ton nom reste caché.']];
  @override
  List<String> get guestPoints => const ['android télécharge le .apk', 'ios/navigateur tourne sur le web', 'nœud mesh complet via webassembly'];
  @override
  String get quickSend => '[ envoyer à un contact ]';
  @override
  String get quickTo => 'à qui ?';
  @override
  String quickSent(String who) => 'message rapide envoyé à $who';
  @override
  String get sosKind => 'type d\'urgence';
  @override
  String get activeTag => '(actif)';
  @override
  String get foundLabel => 'trouvé :';
  @override
  String get bgPause => '[ suspendre l\'arrière-plan ]';
  @override
  String get bgResume => '[ démarrer l\'arrière-plan ]';
  @override
  String queueWaiting(int n) => 'en attente d’envoi : $n';
  @override
  String get audioTest => 'test audio :';
  @override
  String get playTest => 'tester';
  @override
  String get photoQuality => 'photo & ascii quality';
  @override
  String get resolution => 'colonnes :';
  @override
  String get rendering => 'rendu :';
  @override
  String get moduleHint => 'un module avec le firmware offgrid (Heltec V3, XIAO S3) se connecte tout seul en bluetooth.';
  @override
  String get wipeChat => '[ effacer : détruire le chat (3s) ]';

  @override
  String get blocked => 'bloqué';

  @override
  String get blockedNote => 'bloqué : les messages privés n\'arrivent pas, les sos si.';

  @override
  String get unblock => 'débloquer';

  @override
  String get deleteContact => '[ supprimer le contact (3s) ]';

  @override
  String get blockContact => '[ bloquer le contact (3s) ]';

  @override
  String get unblockContact => '[ débloquer le contact (3s) ]';
  @override
  String get youHere => 'tu es ici';
  @override
  String get pageLink => 'lien de contact';
  @override
  String get linkLead => 'pour vous trouver sans vous rencontrer : envoie ton lien par une autre app ou fais scanner ton code.';
  @override
  String get linkMine => 'mon lien';
  @override
  String get linkMineInfo => 'toute personne qui a ce lien peut t\'écrire. ne le donne qu\'aux bonnes personnes.';
  @override
  String get linkShare => '[ partager le lien ]';
  @override
  String get linkCopy => '[ copier le lien ]';
  @override
  String get copied => 'copié.';
  @override
  String linkShareText(String url) => 'mon contact sur offgrid : $url';
  @override
  String get linkAdd => 'ajouter un contact';
  @override
  String get linkPasteHint => 'colle le lien ici';
  @override
  String get linkAddBtn => '[ ajouter ]';
  @override
  String get linkScan => '[ photographier un code qr ]';
  @override
  String get linkPic => '[ code qr d\'une image ]';
  @override
  String get linkBad => 'ce lien de contact n\'est pas complet. copie-le en entier.';
  @override
  String get linkNoQr => 'aucun code qr reconnu. approche-toi et tiens le téléphone immobile.';
  @override
  String get linkOwn => 'c\'est ton propre lien.';
  @override
  String linkKnown(String who) => '$who est déjà ton contact.';
  @override
  String linkAddBody(String fp) => 'code : $fp\n\nun lien peut être échangé en route. le contact n\'est sûr que si vous comparez vos codes, par exemple au téléphone.';
  @override
  String get linkNetOff => 'internet est coupé dans « moi ». ton contact n\'aura de tes nouvelles que par radio.';
  @override
  String get linkWaits => 'en attente de réponse';
  @override
  String get linkWaitNote => 'en attente de réponse. ton contact te verra dès que son téléphone sera joignable.';
  @override
  String get linkUsed => 'a utilisé ton lien de contact';
  @override
  String get linkUsedNote => 'a utilisé ton lien de contact · non vérifié';
  @override
  String get linkRenew => '[ créer un nouveau lien (3s) ]';
  @override
  String get linkRenewInfo => 'l\'ancien lien ne marche plus. tes contacts restent.';
  @override
  String get linkRenewed => 'nouveau lien. l\'ancien n\'est plus valable.';
  @override
  String get block => 'bloquer';
  @override
  String get msgMenu => 'message';
  @override
  String get reply => 'répondre';
  @override
  String get copyText => 'copier le texte';
  @override
  String get delete => 'supprimer';
  @override
  String get deleteInfo => 'supprimer n\'efface le message que sur ton téléphone.';
  @override
  String get deleteStops => 'supprimer arrête aussi l\'envoi. si le message est déjà en route, il peut quand même arriver.';
  @override
  String replyTo(String who) => 'réponse à $who';
  @override
  String get replyGone => 'message disparu';
  @override
  String get replyStop => 'annuler la réponse';
  @override
  String get searchChats => 'chercher dans les discussions';
  @override
  String get findTag => 'chercher';
  @override
  String get searchHint => 'mot ou nom';
  @override
  String get findNone => 'rien trouvé.';
  @override
  String get chatBox => 'cette discussion';
  @override
  String get muteToggle => 'muet : aucune notification (sos toujours)';
  @override
  String get muted => 'muet';
  @override
  String get ttlTitle => 'les messages s\'effacent :';
  @override
  String get ttlNever => 'jamais';
  @override
  String ttlAfter(String span) => 'après $span';
  @override
  String ttlSub(String span) => 'efface après $span';
  @override
  String get ttlInfo => 'vaut pour tous dans cette discussion, dès le prochain message. le temps court dès l\'envoi, chez le destinataire dès la lecture. tous ont besoin de la dernière version d\'offgrid. cela n\'empêche pas de prendre une photo.';
  @override
  String get pageBackup => 'sauvegarde et nouveau téléphone';
  @override
  String get backupLead => 'si tu perds le téléphone, sans sauvegarde tout est perdu : ton nom, tes contacts, tes discussions. garde le fichier ailleurs, pas seulement sur ce téléphone.';
  @override
  String get backupMake => 'faire une sauvegarde';
  @override
  String get passHint => 'mot de passe, 8 caractères minimum';
  @override
  String get passAgain => 'répète le mot de passe';
  @override
  String get passShort => 'le mot de passe doit avoir au moins 8 caractères.';
  @override
  String get passDiffers => 'les deux mots de passe sont différents.';
  @override
  String get passInfo => 'note le mot de passe. sans lui, le fichier ne pourra plus jamais être ouvert.';
  @override
  String get backupSave => '[ enregistrer un fichier ]';
  @override
  String get backupShare => '[ donner à une autre app ]';
  @override
  String get backupWorking => 'un instant ...';
  @override
  String get backupSaved => 'sauvegarde enregistrée.';
  @override
  String get backupFailed => 'cela n\'a pas marché. réessaie.';
  @override
  String get backupNotIn => 'non inclus : les messages qui s\'effacent, les cartes téléchargées et le code de la calculatrice.';
  @override
  String get restoreTitle => 'restaurer une sauvegarde';
  @override
  String get restoreInfo => 'sur le nouveau téléphone : choisis le fichier, entre le mot de passe, c\'est tout.';
  @override
  String get restorePick => '[ choisir le fichier ]';
  @override
  String get restorePass => 'mot de passe de la sauvegarde';
  @override
  String get restoreOpen => '[ ouvrir ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'sauvegarde de $name du $date\ncontacts : $contacts · discussions : $chats';
  @override
  String get restoreWarn => 'tout ce qui est dans offgrid sur ce téléphone sera remplacé et perdu.';
  @override
  String get restoreOnce => 'ensuite, n\'utilise plus qu\'un téléphone. supprime offgrid sur l\'ancien, sinon des messages se perdront.';
  @override
  String get restoreBtn => '[ restaurer (3s) ]';
  @override
  String get restoreDone => 'sauvegarde restaurée.';
  @override
  List<String> get restoreErrors => const ['ce n\'est pas une sauvegarde offgrid.', 'la sauvegarde vient d\'une version plus récente. mets d\'abord l\'app à jour.', 'le mot de passe est faux, ou le fichier est abîmé.'];
  @override
  String get setupRestore => '[ j\'ai une sauvegarde ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minute', 'minutes'), ('heure', 'heures'), ('jour', 'jours'), ('semaine', 'semaines')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'les messages sont maintenant conservés' : 'les messages s\'effacent maintenant après ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'réglages';
  @override
  String get grpGeneral => 'général';
  @override
  String get grpSecurity => 'sécurité';
  @override
  String get grpConnect => 'connexion';
  @override
  String get grpMaps => 'cartes';
  @override
  String get grpMore => 'plus';
  @override
  String get setLang => 'langue';
  @override
  String get setCalc => 'mode calculatrice';
  @override
  String get setShake => '5× secouer efface tout';
  @override
  String get valOn => 'oui';
  @override
  String get valOff => 'non';
  @override
  String get notConnected => 'non connecté';
  @override
  String get pageLegend => 'symboles et légende';
  @override
  String get legendPlaces => 'lieux importants';
  @override
  String get legendWays => 'voies et surfaces';
  @override
  String get legendMarks => 'de toi et des autres';
  @override
  String get legendHow => 'appui long sur la carte : placer un point, p. ex. eau, danger ou point de rassemblement. plus tu zoomes, plus de symboles et de noms apparaissent.';
  @override
  String get setPower => 'notifications et batterie';
  @override
  String get setShare => 'partager l\'appli';
  @override
  String get wipeShort => 'efface tout de suite tout sur ce téléphone';
  @override
  String get pageMedia => 'photo et voix';
  @override
  String get pageName => 'nom et logo';
  @override
  String get linkQr => 'lien de contact et code qr';
  @override
  String get meshSettings => 'régler les connexions';
  @override
  String get mapsExact => 'charger en détail (toutes les rues, lourd)';
  @override
  String get mapsOldHint => 'carte plus ancienne : la mise à jour apporte noms de rues, bâtiments et plus de lieux.';
  @override
  String mapsCount(int n) => '$n chargées';
  @override
  String mapNoCountry(String c) => 'carte détaillée absente : $c';
  @override
  String mapOldCountry(String c) => 'nouvelle carte plus détaillée : $c';
  @override
  List<String> get legendPoi => const ['hôpital', 'gare', 'police', 'pompiers', 'pharmacie', 'eau potable', 'abri', 'sommet', 'camping', 'tramway', 'supermarché, magasin', 'toilettes', 'station-service', 'école, université', 'médecin', 'boulangerie', 'distributeur, banque', 'arrêt de bus', 'borne de recharge'];
  @override
  List<String> get legendLines => const ['autoroute, voie rapide', 'route principale', 'route secondaire', 'rue', 'chemin, sentier', 'voie ferrée', 'eau', 'forêt', 'bâtiments'];

  // karte: suchen
  @override
  String get mapSearch => 'chercher';
  @override
  String get mapSearchLabel => 'chercher:';
  @override
  String get mapSearchHint => 'lieu, rue, pharmacie …';
  @override
  String get findNear => 'à proximité';
  @override
  String get findPlaces => 'lieux';
  @override
  String get findStreets => 'rues';
  @override
  String get findSpots => 'points';
  @override
  String get findStreet => 'rue';
  @override
  String get findNote => 'distance à vol d’oiseau. source : ta carte téléchargée.';
  @override
  String get findFromCenter => 'ta position est inconnue : distance depuis le centre de la carte.';
  @override
  String get findWorking => 'lecture de tes cartes …';
  @override
  String get findNothing => 'rien trouvé. pour une rue plus loin, ajoute la ville, p. ex. « rue nationale lille ».';
  @override
  String findExactHave(String c) => 'pharmacies, toilettes, magasins et petites rues ne sont que dans la carte détaillée des environs. tu l’as pour : $c.';
  @override
  String get findExactNone => 'pharmacies, toilettes, magasins et petites rues ne sont que dans la carte détaillée des environs. ici, elle manque encore.';
  @override
  String get findLoadHere => '[ charger la carte détaillée ]';
  @override
  String findLoadAt(String c) => '[ charger autour de $c ]';
  @override
  String get findLoadOther => '[ charger une autre zone ]';
  @override
  String get findLoadAsk => 'cherche le lieu et touche-le, tu pourras alors charger ses environs.';
  @override
  String get beeline => 'à vol d’oiseau';
  @override
  String findSent(String n) => 'envoyé à $n';
  @override
  List<String> get findPlaceKinds => const ['ville', 'ville', 'village', 'quartier', 'lac'];
  @override
  List<String> get findWords => const ['clinique,urgences', 'train,métro,rer', 'gendarmerie,commissariat', 'incendie', 'médicaments', 'eau,fontaine', 'cabane,refuge', 'montagne,sommet', 'tente', 'tram', 'magasin,épicerie,courses,marché', 'wc', 'essence,diesel', 'lycée,université', 'docteur,cabinet', 'pain', 'argent,banque,dab', 'bus', 'électricité'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'position en direct';
  @override
  String get liveOver => 'position terminée';
  @override
  String get liveSend => 'envoyer la position';
  @override
  String get liveOnce => 'une seule fois';
  @override
  String get liveFor => 'ou partager pendant';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who voit sur la carte où tu es. s’arrête tout seul à $t, ou avant avec « arrêter ». utilise un peu plus de batterie.';
  @override
  String liveAboutGroup(String who, String t) => 'tous dans $who voient sur la carte où tu es. s’arrête tout seul à $t, ou avant avec « arrêter ». utilise un peu plus de batterie.';
  @override
  String get liveHidden => 'le partage continu est impossible tant que tu es invisible.';
  @override
  String get liveShare => 'partager';
  @override
  String get liveStop => 'arrêter';
  @override
  String liveLeft(String t) => 'encore $t';
  @override
  String liveUntil(String t) => 'jusqu’à $t';
  @override
  String liveLast(String ago) => 'dernier envoi : $ago';
  @override
  String liveTo(String who) => 'en direct à $who';
  @override
  String liveEnded(String t) => 'terminé à $t';
  @override
  String liveSilent(String who) => 'pas encore de réponse. si $who a une ancienne version, les nouvelles positions n’arrivent pas.';
}
