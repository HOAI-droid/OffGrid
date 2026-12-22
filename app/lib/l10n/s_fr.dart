import 'strings.dart';

class SFr implements S {
  const SFr();
  @override
  Lang get lang => Lang.fr;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'Retour';
  @override
  String get backBtn => '[ Retour ]';
  @override
  String get send => 'Envoyer';
  @override
  String get ok => 'OK';
  @override
  String get close => 'Fermer';
  @override
  String get you => 'Toi';
  @override
  String get none => 'Aucun';
  @override
  String get chat => 'Chat';
  @override
  String get searchingGps => 'Recherche GPS ...';
  @override
  String get noGps => 'Pas de GPS';
  @override
  String get noGpsLong => 'Pas de GPS : autorise la localisation et essaie dehors';
  @override
  String hops(int n) => '$n saut${n == 1 ? '' : 's'}';
  @override
  String get now => 'Maintenant';
  @override
  String inMin(int m) => 'Dans $m min';
  @override
  String inHours(int h) => 'Dans $h h';
  @override
  String agoMin(int m) => 'Il y a $m min';
  @override
  String agoHours(int h) => 'Il y a $h h';
  @override
  List<String> get compass => const ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'];
  @override
  String get nearYou => 'Près de toi';
  @override
  String fromYou(String dist, String dir) => '$dist au $dir de toi';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'Messagerie sans réseau';
  @override
  String get bootKeys => 'Clés Ed25519/X25519';
  @override
  String get bootPack => 'OG-Pack 1 (mélange contextuel)';
  @override
  String get bootReady => 'Prêt';
  @override
  String get bootOn => 'Actif';
  @override
  String get bootSlogan => 'Pas de réseau ? Pas de problème.';
  @override
  String get startApp => 'Démarrer l\'app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 Chats', '2 Carte', '3 Maillage', '4 Moi'];
  @override
  String get sosSemantic => 'Appel d\'urgence';
  @override
  String get sosReceived => 'Appel d\'urgence reçu';
  @override
  String get tap => 'Toucher';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contact${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'Pas encore de contacts.';
  @override
  String get noContactsHint => 'Retrouvez-vous, ouvrez tous les deux OffGrid\net ajoutez-vous sous 3 maillage.';
  @override
  String get whoNearby => '[ Qui est à proximité ? ]';
  @override
  String get typing => 'Écrit ...';
  @override
  String get noMessage => 'Pas encore de message';
  @override
  String chatWith(String name, int unread) => 'Chat avec $name${unread > 0 ? ', $unread non lu${unread == 1 ? '' : 's'}' : ''}';
  @override
  String get receiptLegend => '~ En attente  > en route  >> arrivé  >>> lu  x non arrivé';
  @override
  List<String> get receipts => const ['En attente', 'En route', 'Arrivé', 'Lu', 'Non arrivé'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'Aucun capteur disponible';
  @override
  String get sendFailed => 'Échec de l\'envoi';
  @override
  String get stickerSem => 'Sticker';
  @override
  String get attachSem => 'Pièce jointe';
  @override
  String get messageHint => 'Écris un message...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars caractères -> OG-Pack $packed o -> radio $air o';
  @override
  List<String> get stickerNames => const [
        'Salut', 'Pouce levé', 'Merci', 'Rire', 'Triste', 'Cœur', 'Câlin', 'Bof', 'Fatigué', 'Bluffé', 'Cool', 'Hein ?', //
        'En route', 'Tente', 'Feu', 'Repas', 'Eau', 'Café', 'Attendre', 'Maison', 'Voiture', 'Vélo', 'Par ici', 'Montagne', //
        'Soleil', 'Pluie', 'Orage', 'Neige', 'Nuit', 'Arbre', 'Radio', 'Batterie vide', 'Réseau', 'SOS', 'Premiers secours', 'À bientôt',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'Photo ASCII';
  @override
  String get position => '[*] position';
  @override
  String get onMap => '> Sur la carte';
  @override
  String get onMapSem => 'Afficher sur la carte';
  @override
  String get meetTitle => '>> Point de rendez-vous';
  @override
  String get noName => '(Sans nom)';
  @override
  String get sensors => '[~] capteurs';
  @override
  String get battery => 'Batterie';
  @override
  String get pressure => 'Pression';
  @override
  String get altitude => 'Altitude';
  @override
  String get temperature => 'Température';
  @override
  String get humidity => 'Humidité';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'Photo ${w}x$h · $levels niveaux${color ? ' · Couleur' : ''}';
  @override
  String get unknownContent => '[Contenu inconnu de cette version]';
  @override
  String get poll => '? Sondage';
  @override
  String answerSem(String o) => 'Réponse $o';
  @override
  String get tapToVote => 'Toucher pour voter';
  @override
  String votes(int n) => '$n vote${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ Stop ]';
  @override
  String get playSem => 'Écouter le message vocal';
  @override
  String voiceInfo(String secs) => 'Voix $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  Urgence', '[*] position', '>> Rendez-vous', '?  Sondage', '#  Photo', ')) voix', '~  Capteurs'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'Sondage';
  @override
  String get question => 'Question';
  @override
  String answer(String letter) => 'Réponse $letter';
  @override
  String get addAnswer => '+ Réponse';
  @override
  String get meetHere => 'Rendez-vous ici';
  @override
  String get meetHint => 'Nom, p. Ex. porte nord';
  @override
  String at(String time) => 'À $time';
  @override
  String get photoAscii => 'Photo en ASCII';
  @override
  String get colorOn => 'Couleur oui';
  @override
  String get colorOff => 'Couleur non';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h caractères · $bytes o par radio';
  @override
  String get photoBig => 'Gros : mieux par Bluetooth/WiFi';
  @override
  String get voiceTitle => 'Message vocal';
  @override
  String get voiceIntro => 'Max. 30 s · Codec2 1200 bit/s (150 o par seconde)';
  @override
  String recording(int secs) => '● Enregistrement  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes o par radio';
  @override
  String get noMic => 'Pas d\'accès au micro';
  @override
  String get recStart => '[ Enregistrer ]';
  @override
  String get listen => '[ > Écouter ]';
  @override
  String get photo => 'Photo';
  @override
  String get camera => '[ Appareil photo ]';
  @override
  String get gallery => '[ Galerie ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[Position]';
  @override
  String get sumMeet => '[Rendez-vous]';
  @override
  String get sumPoll => '[Sondage]';
  @override
  String get sumVote => '[Vote]';
  @override
  String get sumSensors => '[Capteurs]';
  @override
  String get sumPhoto => 'Photo';
  @override
  String sumVoice(int secs) => '[Voix $secs s]';
  @override
  String get sumContent => '[Contenu]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> Carte';
  @override
  String get loadingMap => 'Chargement de la carte ...';
  @override
  String get zoomIn => 'Zoomer';
  @override
  String get zoomOut => 'Dézoomer';
  @override
  String get toMe => 'Vers moi';
  @override
  String get meetDefault => 'Rendez-vous';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! Urgence';
  @override
  String get sosSendSem => 'Envoyer l\'urgence, appui long';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'Envoyé\n\nEncore :\nappui long';
  @override
  String get sentNoPos => 'Envoyé à tous – sans position (pas de GPS)';
  @override
  String sentPos(String acc) => 'Envoyé à tous · Position ±$acc';
  @override
  String sosInNet(int n) => 'Urgences dans le réseau: $n';
  @override
  List<String> get sosCodes => const ['Aide', 'Blessé', 'Médical', 'Perdu', 'Feu', 'Eau/nourriture', 'Coincé'];
  @override
  String get unknown => 'Inconnu';
  @override
  String get positionUnknown => 'Position inconnue';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> Moi';
  @override
  String get name => 'Nom';
  @override
  String get renameSem => 'Changer le nom';
  @override
  String logoInfo(String style, String v) => 'Logo : $style · V$v · 2 o, envoyé une fois';
  @override
  String get logoStyle => 'Style de logo';
  @override
  List<String> get logoNames => const [
        'Orbe', 'Pouls', 'Cristal', 'Fleur', 'Spirale', 'Moiré', //
        'Planète', 'Œil', 'Flamme', 'Étoile', 'Vague', 'Alvéoles',
      ];
  @override
  String get newVariant => '[ # Nouvelle variante ]';
  @override
  String get appearance => 'Apparence';
  @override
  String accentSem(String n) => 'Couleur d\'accent $n';
  @override
  List<String> get accentNames => const ['Phosphore', 'Ambre', 'Cyan', 'Magenta', 'Glace'];
  @override
  String get animation => 'Animation';
  @override
  String get scanlines => 'Lignes de balayage';
  @override
  String get language => 'Langue';
  @override
  String get languageAuto => 'Comme le téléphone';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'Radio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'Envoyé : $frames paquets ($sent) · gardé pour d\'autres : $stored';
  @override
  String get logTitle => 'Journal';
  @override
  String get searching => 'Recherche';
  @override
  String get nearbyHint => 'Les autres téléphones avec OffGrid\napparaissent ici (Bluetooth actif ou même\nWiFi / partage de connexion, app ouverte).';
  @override
  String get contactHint => 'Comparez le code sur les deux téléphones en l\'ajoutant. S\'il correspond, vous êtes vraiment connectés.\n'
      'Les deux doivent s\'ajouter. Ensuite ça marche aussi via d\'autres téléphones (maillage).';
  @override
  String get addContact => '+ Contact';
  @override
  String addTitle(String handle) => '> Ajouter $handle ?';
  @override
  String addBody(String fp, String name, String mine) => 'Comparez le code.\n'
      'L\'autre téléphone doit afficher :\n\n'
      '  $fp   ($name)\n'
      '  $mine   (toi)\n\n'
      'Si ça ne correspond pas, c\'est quelqu\'un d\'autre.';
  @override
  String get cancel => 'Annuler';
  @override
  String get matches => 'C\'est bon';
  @override
  String get wifi => 'WiFi';
  @override
  String lastRate(String r) => 'Dernier $r';
  @override
  String get enduranceToggle => 'Mode endurance';
  @override
  String get enduranceInfo => 'Radio plus économe (cherche et s\'annonce moins souvent), pas d\'animations, l\'app se réveille moins souvent. Les messages arrivent un peu plus tard. Pour de longues heures sans courant.';
  @override
  String get enduranceOn => 'Endurance';
  @override
  String get enduranceHint => 'Batterie faible – activer le mode endurance ?';
  @override
  String get switchOn => 'Activer';
  @override
  String wakesPerMin(int n) => 'Réveils : $n× par minute';
  @override
  String loraState(int airtime, int queued, int held) => 'Module radio connecté · temps d\'émission $airtime % utilisé · $queued messages en attente · $held gardés pour toi';
  @override
  String get notOverLora => 'Ne passe pas par LoRa – attend Bluetooth ou WiFi';
  @override
  String get bigText => 'Grand texte (125 %)';
  @override
  String get normalCaseToggle => 'Majuscules et minuscules';
  @override
  String get noWifi => 'Pas de WiFi. Allume un routeur ou le partage\nde connexion d\'un téléphone, même réseau.';
  @override
  String myAddress(String a) => 'Mon adresse  $a\n'
      'Les téléphones du même WiFi se trouvent seuls.\n'
      'Sinon : saisir l\'adresse de l\'autre téléphone.';
  @override
  String get connect => 'Connecter';
  @override
  String get connected => 'Connecté';
  @override
  String get unreachable => 'Injoignable. Même WiFi ? Adresse correcte ?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'Actif', 'Éteint', 'Non autorisé', 'Absent'];
  @override
  String status(String ble, String wifi, int near) => 'Bluetooth $ble$wifi · $near à proximité';
  @override
  String get wifiNoNet => 'WiFi : pas de réseau';
  @override
  String get wifiDirect => 'WiFi direct';
  @override
  String get mtInfo => 'Associer une radio Meshtastic : SOS, « Je suis en sécurité », recherche et messages courts passent alors aussi par le réseau Meshtastic, dans un canal à part nommé « OffGrid ». L’app configure pour cela un emplacement de canal libre sur la radio. Les autres radios Meshtastic relaient sans lire.';
  @override
  String get mtScan => '[ Chercher des radios ]';
  @override
  String get mtStop => '[ Arrêter la recherche ]';
  @override
  String get mtNone => 'Aucune radio trouvée pour l’instant. Bluetooth activé sur la radio ?';
  @override
  String mtStatus(int state, String n, int s) => ['Déconnecté', 'Connexion à $n ... (le code PIN est sur l’écran, sinon 123456)', 'Lecture des réglages de $n ...', 'Connecté : $n · Canal OffGrid (emplacement $s)', '$n : les 8 emplacements de canal sont pris. Libères-en un dans l’app Meshtastic.'][state];
  @override
  String mtStats(int a, int b, int c) => 'Envoyés $a · Reçus $b · Freinés $c';
  @override
  String get mtForget => 'Déconnecter';
  @override
  String logStarted(String h, String adv) => 'Démarré comme $h ($adv)';
  @override
  String logContact(String h) => 'Contact : $h';
  @override
  String logHello(String h) => 'Bonjour de $h';
  @override
  String logSos(String h) => '!SOS de $h';
  @override
  String logConnecting(String n) => 'Connexion à $n';
  @override
  String logWifiConnecting(String a) => 'Connexion WiFi à $a';
  @override
  String logWifiUnreachable(String a) => 'WiFi : $a injoignable';
  @override
  String logLink(int link, bool me, int chunk) => 'Lien $link (${me ? 'moi' : 'l\'autre'}, $chunk o)';
  @override
  String logLinkDown(int link) => 'Lien $link fermé';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> Configuration';
  @override
  String get yourName => 'Ton nom';
  @override
  String get nameHint => 'P. ex. Anna';
  @override
  String get done => '[ Terminé ]';
  @override
  String get viewDots => 'Points';
  @override
  String get viewAscii => 'ASCII';
  @override
  String get contrast => 'Contraste';
  @override
  String get brightness => 'Luminosité';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Phrases d\'urgence';
  @override
  String get phraseHint => 'Arrive dans la langue de celui qui le lit';
  @override
  List<String> get phraseCats => const ['Situation', 'Besoin', 'Santé', 'Danger', 'Réponse'];
  @override
  String get phraseUnknown => 'Phrase';
  @override
  String phrasePicked(int n, int b) => '$n/8 choisies · $b o';
  @override
  Map<int, String> get phrases => const {
        1: 'Je vais bien',
        2: 'Nous sommes # personnes',
        3: '# Blessés',
        4: '# Enfants avec nous',
        5: 'Besoin d\'aide',
        6: 'Je reste ici',
        7: 'Nous continuons',
        8: 'J\'arrive vers toi',
        9: 'J\'attends au point de rendez-vous',
        10: 'Batterie à # %',
        11: 'Coincé, impossible de sortir',
        12: 'J\'ai perdu mon groupe',
        20: 'Besoin d\'eau',
        21: 'Besoin de nourriture',
        22: 'Besoin de médicaments',
        23: 'Besoin d\'un médecin',
        24: 'Besoin d\'un abri',
        25: 'Besoin de couvertures, vêtements chauds',
        26: 'Besoin d\'électricité pour recharger',
        27: 'Besoin de transport',
        28: 'Besoin de lait pour bébé, couches',
        40: 'Saignement important',
        41: 'Fracture',
        42: 'Difficulté à respirer',
        43: 'Quelqu\'un est inconscient',
        44: 'Une femme enceinte avec nous',
        45: 'Traitement quotidien nécessaire (ex. insuline)',
        46: 'Brûlures',
        60: 'Feu',
        61: 'L\'eau monte',
        62: 'Risque d\'effondrement',
        63: 'Route bloquée',
        64: 'Odeur de gaz',
        65: 'Tirs ou combats à proximité',
        66: 'Ne venez pas ici',
        67: 'Eau non potable',
        80: 'Oui',
        81: 'Non',
        82: 'Compris',
        83: 'Les secours arrivent',
        84: 'Là dans # minutes',
        85: 'Où es-tu ?',
        86: 'Reste où tu es',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'En sécurité';
  @override
  String get seekTag => 'Recherche';
  @override
  List<String> get notfallTabs => const ['Urgence', 'Sécurité', 'Personnes', 'Localiser'];
  @override
  String get safeTitle => 'Je suis en sécurité';
  @override
  String get safeInfo => 'Va ouvertement à tous, infalsifiable. Quiconque cherche ton nom le trouvera, même plus tard. Position seulement approximative et seulement si tu veux.';
  @override
  List<String> get safeStatus => const ['En sécurité', 'Légèrement blessé', 'Dans un abri', 'Je quitte la zone', 'Besoin d\'aide, pas urgent'];
  @override
  String get safePeople => 'Personnes';
  @override
  String safePeopleN(int n) => n == 0 ? 'Seul' : n == 1 ? '1 Personne' : '$n personnes';
  @override
  String get safeName => 'Nom sous lequel on te cherche';
  @override
  String get safeWithPos => 'Joindre la position (~1 km)';
  @override
  String get safeSend => '[ mettre à jour / envoyer ]';
  @override
  String safeSent(String t) => 'Envoyé · $t. Renvoyer le remplace.';
  @override
  String get seekHint => 'Chercher un nom';
  @override
  String get seekSend => '[ Chercher dans le maillage ]';
  @override
  String seekSent(String q) => 'Recherche de "$q" envoyée. Les réponses apparaissent ici.';
  @override
  String get seekTooShort => 'Au moins 2 caractères';
  @override
  String safeInNet(int n) => 'Messages dans le maillage ($n)';
  @override
  String seekingYou(String q) => 'Quelqu\'un te cherche ("$q")';
  @override
  String get seekingYouAct => 'Touche : envoyer "Je suis en sécurité"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'Messagerie sans réseau. Ce téléphone partage l\'appli, sans internet.';
  @override
  String get webGetApk => '[ Télécharger l\'appli Android ]';
  @override
  String get webApkHint => 'Ensuite l\'ouvrir et autoriser « Installer des applis inconnues ».';
  @override
  String get webOpenBrowser => '[ Participer tout de suite dans le navigateur ]';
  @override
  String get webBrowserHint => 'Pour iPhone et tous les autres : messages, SOS, « Je suis en sécurité », recherche. Sans installation, env. 250 ko.';
  @override
  String get webNothing => 'Rien à télécharger ici pour le moment.';
  @override
  String get guestTitle => 'Accès d\'urgence';
  @override
  String get guestIntro => 'Tu es connecté au maillage OffGrid via un téléphone proche, sans internet. Garde cette page ouverte.';
  @override
  String get guestYourName => 'Ton nom (pour qu\'on te trouve)';
  @override
  String get guestStart => '[ Go ]';
  @override
  String get guestConnecting => 'Connexion …';
  @override
  String guestConnected(String a) => 'Connecté via $a';
  @override
  String get guestLost => 'Connexion perdue, nouvel essai …';
  @override
  String get guestWaiting => 'En attente du téléphone …';
  @override
  String guestChatWith(String a) => 'Messages avec $a';
  @override
  String get guestWrite => 'Message';
  @override
  String get guestTabChat => 'Chat';
  @override
  String get guestNoGps => 'Pas de GPS dans le navigateur ici. Dis dans le chat où tu es.';
  @override
  String get guestSosIdle => 'S O S\n\nTouche';
  @override
  String get guestSosArmed => 'Touche encore :\nSOS à tous';
  @override
  String get shareInfo => 'Sans internet : d\'autres téléphones chargent l\'appli depuis celui-ci. Android reçoit l\'appli complète, iPhone et les autres une page d\'urgence légère dans le navigateur.';
  @override
  String get shareHotspot => '[ Lancer son propre WiFi ]';
  @override
  String get shareNoNet => 'Pas de WiFi. Lance ton propre WiFi ou active le point d\'accès dans les réglages.';
  @override
  String shareStats(int a, int b, int c) => 'Chargé : appli $a× · Navigateur $b× · Invités connectés : $c';
  @override
  String shareHotspotFailed(String a) => 'Le WiFi propre ne marche pas ($a). Active le point d\'accès dans les réglages.';
  @override
  String get shareOwnWifi => 'Ou tout le monde sur le même WiFi / point d\'accès :';
  @override
  String get buriedBtn => '[ Mode coincé ]';
  @override
  String get buriedHint => 'Coincé ? Envoie un signe de vie pendant des jours, économise la batterie.';
  @override
  String get buriedTitle => 'COINCÉ';
  @override
  String get buriedBeacon => 'Envoie des signes de vie par BLE pendant des jours';
  @override
  String buriedBattery(int pct, String left) => 'Batterie : $pct% · Tient ~$left';
  @override
  String get buriedNoBattery => 'Batterie : inconnue';
  @override
  String duration(int d, int h) => d > 1 ? '$d jours $h h' : d == 1 ? '1 jour $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['Frappe au lieu de crier : économise tes forces', 'Protège bouche et nez de la poussière', 'Garde le téléphone au chaud contre toi', 'Tu entends des secours ? Frappe, puis appelle'];
  @override
  String get buriedSendNow => '[ Envoyer SOS maintenant ]';
  @override
  String get buriedStop => '[ arrêter : appui long (3s) ]';
  @override
  String sosRepeats(int n) => 'Appelé $n×';
  @override
  String logBuriedOn(String adv) => 'Mode coincé actif ($adv)';
  @override
  String get logBuriedOff => 'Mode coincé arrêté';
  @override
  String logBuriedSeen(String n, int rssi) => '!! Personne coincée à proximité : $n ($rssi dBm)';
  @override
  String get searchTitle => 'Mode recherche';
  @override
  String get searchInfo => 'Montre les téléphones coincés à proximité. Marche lentement, tiens le téléphone immobile : plus le signal est fort, plus c\'est proche. Le Bluetooth cherche vite et use plus de batterie.';
  @override
  String get searchSoundOn => '[ Son : oui ]';
  @override
  String get searchSoundOff => '[ Son : non ]';
  @override
  String get searchNone => 'Aucun téléphone coincé à portée pour l\'instant (le Bluetooth porte à 10–30 m environ, moins à travers les décombres).';
  @override
  String get searchWarmer => 'Plus chaud ++';
  @override
  String get searchColder => 'Plus froid --';
  @override
  String get searchSteady => 'Stable';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'Il y a $s s';
  @override
  String get searchFoundBtn => '[ marquer comme trouvé ]';
  @override
  String searchFoundBy(String who, String at) => 'Trouvé par $who · $at';
  @override
  String logFound(String a, String b) => 'Trouvé : $a (par $b)';
  @override
  String get protectTitle => 'Protection radio';
  @override
  List<String> get protectModes => const ['Normal', 'Discret', 'Invisible'];
  @override
  String get protectWarn => 'Honnêtement : toute émission radio est localisable. Même "Invisible" émet dès que tu écris ou te connectes.';
  @override
  String get wipeBtn => '[ tout effacer : appui long (3s) ]';
  @override
  String get wipeInfo => 'Efface tout de suite clé, contacts, discussions et réglages. Irréversible.';
  @override
  String logProtect(String m) => 'Mode protégé : $m';
  @override
  List<String> get markKinds => const ['Eau', 'Nourriture', 'Abri', 'Médecin', 'Courant/charge', 'Réseau', 'Point de rassemblement', 'Danger', 'Bloqué', 'Feu', 'Inondé', 'Effondrement'];
  @override
  String get markHint => 'Appui long : poser un point\n(+ eau, ! danger, point de rencontre)';
  @override
  String get markAddTitle => 'Ajouter un point ici – visible par tous :';
  @override
  String markSent(String k) => '« $k » envoyé';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'Confirmé par $yes${known > 0 ? ' · $known ${known == 1 ? 'contact' : 'contacts'}' : ''}${no > 0 ? ' · $no : plus vrai' : ''} · Dernier $ago';
  @override
  String markLeft(String d) => 'Valable encore $d';
  @override
  String get markYes => '[ C\'est vrai ]';
  @override
  String get markNo => '[ Plus vrai ]';
  @override
  String get bgInfo => 'Sinon Android arrête l\'app en arrière-plan au bout d\'un moment. Ainsi OffGrid affiche une notification permanente et continue de relayer les messages, même app fermée. Use un peu de batterie.';
  @override
  String bgText(int n) => 'Relais en arrière-plan · $n à proximité';
  @override
  String get bgBuried => 'Mode coincé : signes de vie en cours';
  @override
  String get protectBlink => 'Visible brièvement toutes les 60 s';
  @override
  String get calcTitle => 'Calculatrice';
  @override
  String get calcBtn => '[ camouflage : mode calculatrice ]';
  @override
  String get calcInfo => 'L\'app ressemble alors à une calculatrice (qui calcule vraiment) et continue de relayer. Pour revenir : tape le code puis =. La calculatrice reste même après un redémarrage jusqu\'au code. Pendant ce temps, aucune notification de message ni d\'appel d\'urgence.';
  @override
  String get calcCodeHint => 'Code (4–8 chiffres)';
  @override
  String get calcStart => '[ Démarrer ]';
  @override
  String get calcBadCode => 'Le code doit avoir 4–8 chiffres';

  @override
  List<String> get radioIssues => const ["Le Bluetooth est désactivé – impossible d'envoyer des messages", "OffGrid n'a pas accès au Bluetooth – impossible d'envoyer des messages", "Cet appareil n'a pas de Bluetooth – les messages passent seulement par le WiFi", "Ce navigateur n'a pas de Bluetooth – utilisez Chrome ou edge, ou le WiFi d'un téléphone OffGrid", 'Connectez le navigateur en Bluetooth à un téléphone OffGrid ou un module LoRa à proximité'];

  @override
  List<String> get radioFixes => const ['Activer', 'Autoriser', '', '', 'Connecter'];

  @override
  String get sosWaiting => 'S O S\n\nEn attente\nde connexion';

  @override
  String sosQueued(String? acc) => "Pas encore envoyé : aucun appareil à portée. Votre SOS partira automatiquement dès qu'un appareil sera proche${acc == null ? ' (sans position)' : ' · Position ±$acc'}";

  @override
  String get startFailed => "OffGrid n'a pas pu démarrer. Fermez et rouvrez l'app ; si cela ne suffit pas, réinstallez-la.";

  @override
  String sosHeard(int n) => n == 0 ? 'Encore affiché sur aucun autre appareil' : 'Affiché sur $n appareil${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n en route';

  @override
  String sosEta(int m) => 'Env. $m min';

  @override
  String get sosEtaNone => 'Sans heure';

  @override
  String sosBattery(int b) => 'Batterie $b %';

  @override
  String get sosRepeatInfo => 'Se répète toutes les 5 min avec position et batterie jusqu\'à ce que vous y mettiez fin';

  @override
  String get sosEnd => 'Terminer le SOS';

  @override
  String get sosEndHint => 'Envoie à tous la fin d\'alerte (« Je suis en sécurité »)';

  @override
  String sosEnded(String time) => 'Fin d\'alerte $time · En sécurité';

  @override
  String get sosComeBtn => 'J\'arrive';

  @override
  String get sosComeChange => 'Changer l\'heure';

  @override
  String get sosReplyBtn => 'Répondre';

  @override
  String get sosMapBtn => 'Carte';

  @override
  String get sosComeTitle => 'Quand serez-vous là ? Tout le monde voit que vous venez.';

  @override
  String get sosComeWithPos => 'Envoyer aussi ma position';

  @override
  String sosYouComing(String eta) => 'Vous êtes en route · $eta';

  @override
  String get sosContactNote => 'Issu d\'un SOS · Non vérifié · Disparaît 72 h après la fin d\'alerte';

  @override
  String get sosContactKeep => 'Garder';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'Par paquet : en-tête 10 o · indice 2 o · somme de contrôle 16 o';
  @override
  String logoShort(String style) => 'Logo : $style';
  @override
  String get encrypted => 'chiffré';
  @override
  String get techToggle => 'Détails techniques';
  @override
  String get techTitle => 'Technique';
  @override
  String get helpTitle => 'Aide';
  @override
  Map<String, String> get help => const {
        'Hop': 'Un saut de téléphone à téléphone. « 2 hops » : le message est passé par deux autres téléphones.',
        'Maillage': 'Le réseau de tous les téléphones proches. Chacun relaie les messages, même pour des inconnus : ça marche sans internet ni réseau mobile.',
        'Chiffré': 'Vous seuls pouvez lire le message, pas même les téléphones entre vous.',
        'Infalsifiable': 'Chaque message porte une signature numérique. Personne ne peut envoyer quelque chose en ton nom ni le modifier.',
        'LoRa': 'Radio sur plusieurs kilomètres avec un petit appareil en plus. Très lente : texte seulement, ni photos ni voix.',
        'Temps d\'émission': 'Les radios ne peuvent émettre qu\'une partie du temps. Le nombre montre combien l\'appareil LoRa en utilise.',
        'OG-Pack': 'L\'appli compresse le texte avant l\'envoi, pour qu\'il passe plus vite par la radio.',
        'Octet (o)': 'Mesure de taille. Moins il y a d\'octets, plus le message arrive vite.',
        'Remise': '~ En attente : encore sur ton téléphone. > En route : un autre appareil le transporte. >> Arrivé : sur le téléphone du destinataire. >>> Lu : ouvert (s\'il le partage). x Non arrivé : abandonné après 24 h. Touche un message pour voir son parcours.',
        'Internet': 'Si le téléphone a le wifi ou les données mobiles, les messages passent aussi par des relais publics (intermédiaires sur internet). Ils y restent jusqu\'à 24 h si le destinataire est hors ligne. Les appels d\'urgence atteignent aussi tout le monde dans la zone.',
        'Groupe': 'Jusqu\'à 16 personnes avec une clé commune. Chaque membre peut inviter ; les admins peuvent retirer. Ton téléphone récupère auprès des autres les messages manqués des 7 derniers jours.',
        'Cartes': 'Rues, chemins et lieux pour quand il n\'y a pas de réseau, par niveaux : environs (aussi bâtiments, magasins et arrêts), région (toutes les rues et chemins avec noms), pays (toutes les rues), grossier. Chargées via OpenFreeMap (OpenStreetMap), par défaut seulement en wifi. Tu peux transmettre les cartes chargées aux téléphones proches.',
        'Lien de contact': 'Permet à quelqu\'un de t\'ajouter sans se rencontrer : par un lien via une autre app ou par un code QR. Il contient ton nom et ta clé publique. Un nouveau lien annule l\'ancien.',
        'Effacement automatique': 'Les messages disparaissent après le temps choisi sur tous les téléphones de la discussion. Pour l\'expéditeur dès l\'envoi, pour le destinataire dès la lecture.',
        'Sauvegarde': 'Un fichier chiffré avec ton identité, tes contacts et tes discussions. Il sert à passer à un nouveau téléphone.',
      };
  @override
  List<String> get strengthWords => const ['faible', 'moyen', 'fort'];
  @override
  String signal(String word) => 'Signal $word';
  @override
  String peilTarget(String who) => 'Signal : $who';
  @override
  String get peilStart => 'Tiens le téléphone devant la poitrine et tourne lentement d\'un tour complet (environ 20 s). Ton corps masque le signal par derrière : c\'est ainsi que l\'appli trouve la direction.';
  @override
  String get peilStartBtn => '[ Trouver la direction ]';
  @override
  String peilTurning(int deg) => 'Continue à tourner lentement … $deg° sur 360°';
  @override
  String get peilUnclear => 'Pas de direction claire : le signal est aussi fort partout. Avance de quelques mètres et tourne encore.';
  @override
  String get peilGo => 'Avance lentement dans le sens de la flèche. Si le signal faiblit nettement, l\'appli te le dit.';
  @override
  String get peilRecheck => 'Le signal faiblit. Arrête-toi et vérifie de nouveau la direction.';
  @override
  String get peilAgainBtn => '[ Tourner encore ]';
  @override
  String get peilNear => 'Tout près : cherche lentement, appelle, frappe, écoute.';
  @override
  String get peilNoCompass => 'Pas de boussole sur cet appareil : suis le signal, plus fort veut dire plus près.';
  @override
  String get peilPick => '[ Suivre ]';
  @override
  String get peilSem => 'Flèche de direction';
  @override
  String get waitNoOne => 'Aucun téléphone à portée pour l\'instant. Rapproche-toi des autres ou monte plus haut – le message partira tout seul.';
  @override
  String longWay(String name) => 'Pas encore arrivé. Le réseau le transporte jusqu\'à 24 h, jusqu\'à ce que $name soit joignable.';
  @override
  String failedInfo(String name) => '$name n\'a pas pu être joint en 24 h.';
  @override
  String get resendBtn => '[ Renvoyer ]';
  @override
  String get receiptTitle => 'Remise';
  @override
  String get receiptSentAt => 'Envoyé';
  @override
  String get lageTitle => 'Situation';
  @override
  String lageLink(int n) => n == 0 ? 'Personne à portée – les messages attendent' : n == 1 ? '1 téléphone à proximité' : '$n téléphones à proximité';
  @override
  String lageSos(int n) => n == 0 ? 'Aucun appel d\'urgence à proximité' : n == 1 ? '1 appel d\'urgence à proximité · toucher' : '$n appels d\'urgence à proximité · toucher';
  @override
  String lageOk(int n) => '$n en sécurité';
  @override
  String lageHelp(int n) => n == 1 ? '1 a besoin d\'aide' : '$n ont besoin d\'aide';
  @override
  String lageNone(int n) => '$n sans nouvelles';
  @override
  String get lagePeople => 'Mes proches';
  @override
  String get lageNoNews => 'Pas de nouvelles';
  @override
  String lageLastHeard(String time) => 'dernier signe $time';
  @override
  String lageSafeDone(String time) => 'Signalé en sécurité $time · modifier';
  @override
  String get lageConnected => 'Connecté';
  @override
  String get netTitle => 'Internet';
  @override
  String get netToggle => 'Utiliser internet';
  @override
  String get netMobileToggle => 'Photos et voix aussi via les données mobiles';
  @override
  String get netInfo => 'Quand le téléphone a internet, les messages passent aussi par des relais publics – chiffrés, même vers des contacts lointains. Le relais ne voit pas ce que tu écris. Mais il voit ton adresse IP et la zone approximative, et peut savoir quels appareils s\'écrivent. Sans internet, tout continue par radio.';
  @override
  String get netProtectOff => 'En mode de protection discret et invisible, internet reste coupé.';
  @override
  String netLine(int up, int total) => up == 0 ? 'Internet : aucun relais joignable' : 'Internet : $up relais sur $total connectés';
  @override
  String get netLineOff => 'Internet coupé';
  @override
  List<String> get relayStates => const ['coupé', 'connexion', 'connecté', 'en panne'];
  @override
  String get logNetOn => 'Internet activé';
  @override
  String get logNetOff => 'Internet coupé';
  @override
  String logNet(int up, int total) => 'Internet : $up/$total relais';
  @override
  String get groupTag => 'groupe';
  @override
  String get groupInvite => 'Invitation dans un groupe';
  @override
  String members(int n) => n == 1 ? '1 membre' : '$n membres';
  @override
  String get groupOpen => 'Ouvrir';
  @override
  String get groupJoin => 'Rejoindre';
  @override
  String logGroupRemoved(String who) => 'Retiré d\'un groupe par $who';
  @override
  String get newGroup => 'Nouveau groupe';
  @override
  String get groupName => 'Nom du groupe';
  @override
  String get groupInviteWho => 'Qui inviter ?';
  @override
  String get groupCreate => 'Créer';
  @override
  String get groupAdmin => 'Admin';
  @override
  String get groupInviteBtn => 'Inviter';
  @override
  String get groupLeave => 'Quitter';
  @override
  String groupLeaveAsk(String name) => 'Quitter « $name » ? L\'historique sera effacé sur ce téléphone.';
  @override
  String get makeAdmin => 'Nommer admin';
  @override
  String get removeMember => 'Retirer';
  @override
  String removeAsk(String who) => 'Retirer $who du groupe ? Tous les autres reçoivent une nouvelle clé.';
  @override
  String get groupRemovedNote => 'Tu ne fais plus partie de ce groupe.';
  @override
  String get deleteChat => 'Supprimer le chat';
  @override
  String groupDelivered(int d, int n) => 'arrivé chez $d sur $n';
  @override
  String groupRead(int r, int n) => 'lu par $r sur $n';
  @override
  String get receiptNotYet => 'pas encore';
  @override
  String get groupFull => 'Le groupe est complet (16).';
  @override
  String get groupNearbyHint => 'Pas encore contact ? Tu peux ajouter ici les personnes proches – compare d\'abord le code.';
  @override
  String groupInvited(String who) => 'Invitation envoyée à $who';
  @override
  String get groupNoContacts => 'Tous les contacts sont déjà dedans.';
  @override
  String get groupCatchUp => 'Ton téléphone récupère auprès des autres membres les messages manqués des 7 derniers jours.';
  @override
  String get groupInfoSem => 'Membres et réglages du groupe';
  @override
  String get iosHint => 'iPhone : le plus fiable avec l\'app ouverte. En arrière-plan, il trouve mal les autres iPhone, les Android sans souci.';
  @override
  String get mapsInfo => 'Rues, chemins et lieux pour quand il n\'y a pas de réseau. Données © contributeurs OpenStreetMap, chargées via OpenFreeMap.';
  @override
  String get mapsNoWeb => 'Le chargement des cartes ne fonctionne que dans l\'appli, pas dans le navigateur.';
  @override
  String mapsSize(int dl, int kept) => '~$dl Mo à charger · ~$kept Mo sur le téléphone';
  @override
  String get mapsWhere => '[ GPS : Où suis-je ? ]';
  @override
  String stageArea(String town) => 'Environs de $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'tout : bâtiments, noms de rues, magasins, arrêts', 'state': 'toutes les rues et chemins avec noms', 'country': 'toutes les rues, beaucoup de chemins, lieux', 'coarse': 'grossier : autoroutes et villes'};
  @override
  Map<String, String> get stageNames => const {'area': 'environs', 'state': 'région', 'country': 'pays', 'coarse': 'grossier'};
  @override
  String get mapsNoGps => 'Pas de GPS. Choisis des pays :';
  @override
  Map<String, String> get continents => const {'africa': 'Afrique', 'antarctica': 'Antarctique', 'asia': 'Asie', 'europe': 'Europe', 'northamerica': 'Amérique du Nord', 'oceania': 'Océanie', 'seas': 'Mers', 'southamerica': 'Amérique du Sud'};
  @override
  String stageCoarse(String continent) => 'Choisir des pays en $continent …';
  @override
  String get mapsAll => 'tous';
  @override
  String mapsLoadBtn(int mb) => '[ Charger · ~$mb Mo ]';
  @override
  String get mapsWaitWifi => 'Pas de wifi : le chargement démarre dès qu\'il y a du wifi (ou autorise les données mobiles plus bas).';
  @override
  String get mapsPrivacy => 'Pendant le chargement, OpenFreeMap voit quelle zone tu charges, comme pour toute carte en ligne. Rien d\'autre ne sort du téléphone.';
  @override
  String get mapsNone => 'Aucune carte chargée. La carte de base (pays, côtes, régions) est toujours incluse.';
  @override
  String get mapsNewHead => 'Charger une carte';
  @override
  Map<String, String> get jobStates => const {'running': 'chargement', 'waitwifi': 'attend le wifi', 'waitnet': 'attend internet', 'paused': 'en pause', 'failed': 'erreur de chargement – réessaie plus tard'};
  @override
  String get mapsPause => '[ Pause ]';
  @override
  String get mapsResume => '[ Continuer ]';
  @override
  String get mapsCancel => '[ Annuler ]';
  @override
  String mapsStand(String date) => 'Données du $date';
  @override
  String get mapsSend => '[ Transmettre ]';
  @override
  String get mapsRefresh => '[ Mettre à jour ]';
  @override
  String get mapsDelete => '[ Supprimer ]';
  @override
  String get mapsNearbyInfo => 'Un téléphone proche touche “ Transmettre ” sur une carte. Vous devez être sur le même wifi ou dans son point d\'accès (Réglages > Partager l\'appli).';
  @override
  String get mapsSearch => '[ Chercher ]';
  @override
  String get mapsSearching => '[ Recherche … ]';
  @override
  String get mapsNoneNearby => 'Aucune carte trouvée. Êtes-vous sur le même wifi ?';
  @override
  String get mapsGet => '[ Charger ]';
  @override
  String get mapsGot => 'chargée';
  @override
  String get mapsSendTitle => 'Transmettre la carte';
  @override
  String get mapsSendInfo => 'La carte est maintenant partagée. L\'autre téléphone doit être sur le même wifi ou dans ton point d\'accès (Réglages > Partager l\'appli). Là-bas : Réglages > Cartes hors ligne > Depuis des téléphones proches > Chercher.';
  @override
  String get mapsStop => '[ Terminé ]';
  @override
  String statusPeers(int n) => '$n pair${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'Batterie $p %';
  @override
  String get notfallTitle => 'Urgence & SOS';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'Première fois';
  @override
  String get sosHold => 'Appui long (3s)';
  @override
  String get sosHoldSub => 'Envoie un SOS avec GPS à tous';
  @override
  String get quickTitle => 'Message rapide (1 octet / multi-lang)';
  @override
  String get rescueBtn => 'Mode secours';
  @override
  String modeActive(String m) => 'Mode $m actif :';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'Arrière-plan et batterie';
  @override
  String get pageLora => 'LoRa & Meshtastic';
  @override
  String get pageShare => 'Partager sans réseau';
  @override
  String get pageContact => 'Contact et clés';
  @override
  String get pageMaps => 'Cartes hors ligne';
  @override
  String get pageMesh => 'Mesh et nœuds';
  @override
  String get pageSafe => 'En sécurité et recherche';
  @override
  String get pageSearch => 'Localiser (secours)';
  @override
  String get transports => 'Transports';
  @override
  String meshLine(int n, int h) => 'Pairs à portée : $n · sauts actifs : 1-$h';
  @override
  String get peersTitle => 'Pairs à portée';
  @override
  String get relayTitle => 'Mesh Relay Status';
  @override
  String get relayOn => 'Active';
  @override
  String get relayOff => 'Off';
  @override
  String relayInfo(int n, int k) => 'Envoyés : $n paq. · en tampon : $k';
  @override
  String get meshLegend => '=== direct · ··· via d’autres';
  @override
  String get safeSection => 'Envoyer un message de statut';
  @override
  String get seekSection => 'Recherche de personnes';
  @override
  String get seekLabel => 'Recherche :';
  @override
  String get nameLabel => 'Nom :';
  @override
  String get inputLabel => 'Saisie :';
  @override
  String get statusLabel => 'Statut :';
  @override
  String get statusNone => 'Rien signalé';
  @override
  String get peopleCount => 'Personnes :';
  @override
  String get buriedActive => 'Mode enseveli actif';
  @override
  String get buriedCall => 'SOS :';
  @override
  String buriedCallInfo(int n, String at) => 'envoyé $n× · prochain à $at';
  @override
  String get buriedEnergy => 'Batterie et énergie';
  @override
  String get buriedEco => '[ écran sombre · radio réduite ]';
  @override
  String get tipsTitle => 'Conseils :';
  @override
  String get searchShort => 'Repérer : téléphones ensevelis proches';
  @override
  String get signalLabel => 'Signal';
  @override
  String get distLabel => 'Distance';
  @override
  String get trendLabel => 'Tendance';
  @override
  String get detectedTitle => 'Appels détectés';
  @override
  String get setupWelcome => 'Bienvenue sur OffGrid - mesh messenger';
  @override
  String get langHead => 'Langue / Language';
  @override
  String get nameHead => 'Ton nom et alias';
  @override
  String get keyLine => 'Génération de la clé...';
  @override
  String get logoLine => 'Style de logo :';
  @override
  String get mapHead => 'Charger une carte hors ligne ?';
  @override
  String get finish => 'Terminer et démarrer';
  @override
  String get mapsSource => 'Source : OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'Taille :';
  @override
  String get installed => 'Installé [ok]';
  @override
  String get ready => 'Prêt';
  @override
  String get mapTransfer => 'Transfert de cartes (mesh)';
  @override
  String get wifiOnly => 'Télécharger en Wi-Fi seulement';
  @override
  String get shareLead => 'Pas d’internet ? Partage l’app directement :';
  @override
  String get shareStart => '[ démarrer le partage ]';
  @override
  String get shareStep1 => '1. Rejoindre le Wi-Fi';
  @override
  String get shareStep2 => '2. Ouvrir dans le navigateur';
  @override
  String shareNet(String s) => 'Réseau : $s';
  @override
  String sharePass(String s) => 'Mot de passe : $s';
  @override
  String get guestHead => 'Accès invité (og-web)';
  @override
  String get fpLabel => 'Empreinte (Ed25519) :';
  @override
  String get fpCheck => '[ vérifier l’empreinte ]';
  @override
  String fpCompare(String mine) => 'Comparez les codes sur les deux téléphones. L’autre doit afficher ce code. Ton code : $mine';
  @override
  String get verified => '[x] VÉRIFIÉ';
  @override
  String get unverified => '[!] NON VÉRIFIÉ';
  @override
  String get verifyBtn => '[✓ confirmer : vu en personne]';
  @override
  String get cryptoTitle => 'Données crypto :';
  @override
  String get cryptoInfo => 'Échange X25519 : actif\nChaCha20-Poly1305 : de bout en bout';
  @override
  String get radioModule => 'External Radio Module';
  @override
  String get noModule => 'Aucun module LoRa connecté';
  @override
  String get outdated => 'Version ancienne, mets-la à jour';
  @override
  String loraRows(int air, int queued, int held) => 'Temps d’émission : $air %\nFile : $queued paq.\nConservés : $held paq.';
  @override
  String get bridgeTitle => 'Meshtastic Bridge';
  @override
  String get trafficTitle => 'Radio Traffic & Telemetry';
  @override
  String trafficInfo(int n, String b) => 'Envoyés : $n paq. · $b';
  @override
  String get bgService => 'Background Service';
  @override
  String get batteryTitle => 'Battery & Endurance';
  @override
  String get batteryLevel => 'Batterie';
  @override
  String get queueTitle => 'Packet Queue Summary';
  @override
  String queueInfo(int k) => 'Tampon : $k paq. (valable 24h)';
  @override
  String get queuePrio => 'Priorité :';
  @override
  String get queueOrder => ' > texte > reste';
  @override
  String get langSelector => 'Language Selector';
  @override
  String get voiceBox => 'Voice Codec2 & Audio';
  @override
  String get voiceBoxInfo => 'Codec : Codec2 (150 octets/s)\nDébit : 1200 bps\nDurée max. : 30 s';
  @override
  String get logoPicker => 'Sticker & Logo Picker';
  @override
  String get activeLogo => 'Logo actif :';
  @override
  List<List<String>> get protectPoints => const [['Les autres proches te voient.', 'Relaie les messages du mesh.', 'Confirme réception et lecture.'], ['Passif, ne s’annonce pas.', 'Relaie les messages du mesh.', 'Pas d’accusé de lecture.'], ['Réception seule, sans annonce.', 'Ne relaie rien.', 'Ton nom reste caché.']];
  @override
  List<String> get guestPoints => const ['Android télécharge le .apk', 'iOS/navigateur tourne sur le web', 'Nœud mesh complet via WebAssembly'];
  @override
  String get quickSend => '[ Envoyer à un contact ]';
  @override
  String get quickTo => 'À qui ?';
  @override
  String quickSent(String who) => 'Message rapide envoyé à $who';
  @override
  String get sosKind => 'Type d\'urgence';
  @override
  String get activeTag => '(actif)';
  @override
  String get foundLabel => 'Trouvé :';
  @override
  String get bgPause => '[ Suspendre l\'arrière-plan ]';
  @override
  String get bgResume => '[ Démarrer l\'arrière-plan ]';
  @override
  String queueWaiting(int n) => 'En attente d’envoi : $n';
  @override
  String get audioTest => 'Test audio :';
  @override
  String get playTest => 'Tester';
  @override
  String get photoQuality => 'Photo & ASCII Quality';
  @override
  String get resolution => 'Colonnes :';
  @override
  String get rendering => 'Rendu :';
  @override
  String get moduleHint => 'Un module avec le firmware OffGrid (Heltec V3, XIAO S3) se connecte tout seul en Bluetooth.';
  @override
  String get wipeChat => '[ Effacer : détruire le chat (3s) ]';

  @override
  String get blocked => 'bloqué';

  @override
  String get blockedNote => 'Bloqué : les messages privés n\'arrivent pas, les SOS si.';

  @override
  String get unblock => 'Débloquer';

  @override
  String get deleteContact => '[ Supprimer le contact (3s) ]';

  @override
  String get blockContact => '[ Bloquer le contact (3s) ]';

  @override
  String get unblockContact => '[ Débloquer le contact (3s) ]';
  @override
  String get youHere => 'Tu es ici';
  @override
  String get pageLink => 'Lien de contact';
  @override
  String get linkLead => 'Pour vous trouver sans vous rencontrer : envoie ton lien par une autre app ou fais scanner ton code.';
  @override
  String get linkMine => 'Mon lien';
  @override
  String get linkMineInfo => 'Toute personne qui a ce lien peut t\'écrire. Ne le donne qu\'aux bonnes personnes.';
  @override
  String get linkShare => '[ Partager le lien ]';
  @override
  String get linkCopy => '[ Copier le lien ]';
  @override
  String get copied => 'Copié.';
  @override
  String linkShareText(String url) => 'Mon contact sur OffGrid : $url';
  @override
  String get linkAdd => 'Ajouter un contact';
  @override
  String get linkPasteHint => 'Colle le lien ici';
  @override
  String get linkAddBtn => '[ Ajouter ]';
  @override
  String get linkScan => '[ Photographier un code QR ]';
  @override
  String get linkPic => '[ Code QR d\'une image ]';
  @override
  String get linkBad => 'Ce lien de contact n\'est pas complet. Copie-le en entier.';
  @override
  String get linkNoQr => 'Aucun code QR reconnu. Approche-toi et tiens le téléphone immobile.';
  @override
  String get linkOwn => 'C\'est ton propre lien.';
  @override
  String linkKnown(String who) => '$who est déjà ton contact.';
  @override
  String linkAddBody(String fp) => 'Code : $fp\n\nUn lien peut être échangé en route. Le contact n\'est sûr que si vous comparez vos codes, par exemple au téléphone.';
  @override
  String get linkNetOff => 'Internet est coupé dans « Moi ». Ton contact n\'aura de tes nouvelles que par radio.';
  @override
  String get linkWaits => 'En attente de réponse';
  @override
  String get linkWaitNote => 'En attente de réponse. Ton contact te verra dès que son téléphone sera joignable.';
  @override
  String get linkUsed => 'A utilisé ton lien de contact';
  @override
  String get linkUsedNote => 'A utilisé ton lien de contact · Non vérifié';
  @override
  String get linkRenew => '[ Créer un nouveau lien (3s) ]';
  @override
  String get linkRenewInfo => 'L\'ancien lien ne marche plus. Tes contacts restent.';
  @override
  String get linkRenewed => 'Nouveau lien. L\'ancien n\'est plus valable.';
  @override
  String get block => 'Bloquer';
  @override
  String get msgMenu => 'Message';
  @override
  String get reply => 'Répondre';
  @override
  String get copyText => 'Copier le texte';
  @override
  String get delete => 'Supprimer';
  @override
  String get deleteInfo => 'Supprimer n\'efface le message que sur ton téléphone.';
  @override
  String get deleteStops => 'Supprimer arrête aussi l\'envoi. Si le message est déjà en route, il peut quand même arriver.';
  @override
  String replyTo(String who) => 'Réponse à $who';
  @override
  String get replyGone => 'Message disparu';
  @override
  String get replyStop => 'Annuler la réponse';
  @override
  String get searchChats => 'Chercher dans les discussions';
  @override
  String get findTag => 'Chercher';
  @override
  String get searchHint => 'Mot ou nom';
  @override
  String get findNone => 'Rien trouvé.';
  @override
  String get chatBox => 'Cette discussion';
  @override
  String get muteToggle => 'Muet : aucune notification (SOS toujours)';
  @override
  String get muted => 'muet';
  @override
  String get ttlTitle => 'Les messages s\'effacent :';
  @override
  String get ttlNever => 'Jamais';
  @override
  String ttlAfter(String span) => 'Après $span';
  @override
  String ttlSub(String span) => 'efface après $span';
  @override
  String get ttlInfo => 'Vaut pour tous dans cette discussion, dès le prochain message. Le temps court dès l\'envoi, chez le destinataire dès la lecture. Tous ont besoin de la dernière version d\'OffGrid. Cela n\'empêche pas de prendre une photo.';
  @override
  String get pageBackup => 'Sauvegarde et nouveau téléphone';
  @override
  String get backupLead => 'Si tu perds le téléphone, sans sauvegarde tout est perdu : ton nom, tes contacts, tes discussions. Garde le fichier ailleurs, pas seulement sur ce téléphone.';
  @override
  String get backupMake => 'Faire une sauvegarde';
  @override
  String get passHint => 'Mot de passe, 8 caractères minimum';
  @override
  String get passAgain => 'Répète le mot de passe';
  @override
  String get passShort => 'Le mot de passe doit avoir au moins 8 caractères.';
  @override
  String get passDiffers => 'Les deux mots de passe sont différents.';
  @override
  String get passInfo => 'Note le mot de passe. Sans lui, le fichier ne pourra plus jamais être ouvert.';
  @override
  String get backupSave => '[ Enregistrer un fichier ]';
  @override
  String get backupShare => '[ Donner à une autre app ]';
  @override
  String get backupWorking => 'Un instant ...';
  @override
  String get backupSaved => 'Sauvegarde enregistrée.';
  @override
  String get backupFailed => 'Cela n\'a pas marché. Réessaie.';
  @override
  String get backupNotIn => 'Non inclus : les messages qui s\'effacent, les cartes téléchargées et le code de la calculatrice.';
  @override
  String get restoreTitle => 'Restaurer une sauvegarde';
  @override
  String get restoreInfo => 'Sur le nouveau téléphone : choisis le fichier, entre le mot de passe, c\'est tout.';
  @override
  String get restorePick => '[ Choisir le fichier ]';
  @override
  String get restorePass => 'Mot de passe de la sauvegarde';
  @override
  String get restoreOpen => '[ Ouvrir ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'Sauvegarde de $name du $date\nContacts : $contacts · Discussions : $chats';
  @override
  String get restoreWarn => 'Tout ce qui est dans OffGrid sur ce téléphone sera remplacé et perdu.';
  @override
  String get restoreOnce => 'Ensuite, n\'utilise plus qu\'un téléphone. Supprime OffGrid sur l\'ancien, sinon des messages se perdront.';
  @override
  String get restoreBtn => '[ Restaurer (3s) ]';
  @override
  String get restoreDone => 'Sauvegarde restaurée.';
  @override
  List<String> get restoreErrors => const ['Ce n\'est pas une sauvegarde OffGrid.', 'La sauvegarde vient d\'une version plus récente. Mets d\'abord l\'app à jour.', 'Le mot de passe est faux, ou le fichier est abîmé.'];
  @override
  String get setupRestore => '[ J\'ai une sauvegarde ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minute', 'minutes'), ('heure', 'heures'), ('jour', 'jours'), ('semaine', 'semaines')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'Les messages sont maintenant conservés' : 'Les messages s\'effacent maintenant après ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'Réglages';
  @override
  String get grpGeneral => 'Général';
  @override
  String get grpSecurity => 'Sécurité';
  @override
  String get grpConnect => 'Connexion';
  @override
  String get grpMaps => 'Cartes';
  @override
  String get grpMore => 'Plus';
  @override
  String get setLang => 'Langue';
  @override
  String get setCalc => 'Mode calculatrice';
  @override
  String get setShake => '5× secouer efface tout';
  @override
  String get valOn => 'oui';
  @override
  String get valOff => 'non';
  @override
  String get notConnected => 'non connecté';
  @override
  String get pageLegend => 'Symboles et légende';
  @override
  String get legendPlaces => 'Lieux importants';
  @override
  String get legendWays => 'Voies et surfaces';
  @override
  String get legendMarks => 'De toi et des autres';
  @override
  String get legendHow => 'Appui long sur la carte : placer un point, p. ex. eau, danger ou point de rassemblement. Plus tu zoomes, plus de symboles et de noms apparaissent.';
  @override
  String get setPower => 'Notifications et batterie';
  @override
  String get setShare => 'Partager l\'appli';
  @override
  String get wipeShort => 'Efface tout de suite tout sur ce téléphone';
  @override
  String get pageMedia => 'Photo et voix';
  @override
  String get pageName => 'Nom et logo';
  @override
  String get linkQr => 'Lien de contact et code QR';
  @override
  String get meshSettings => 'Régler les connexions';
  @override
  String get mapsExact => 'Charger en détail (toutes les rues, lourd)';
  @override
  String get mapsOldHint => 'Carte plus ancienne : la mise à jour apporte noms de rues, bâtiments et plus de lieux.';
  @override
  String mapsCount(int n) => '$n chargées';
  @override
  String mapNoCountry(String c) => 'Carte détaillée absente : $c';
  @override
  String mapOldCountry(String c) => 'Nouvelle carte plus détaillée : $c';
  @override
  List<String> get legendPoi => const ['Hôpital', 'Gare', 'Police', 'Pompiers', 'Pharmacie', 'Eau potable', 'Abri', 'Sommet', 'Camping', 'Tramway', 'Supermarché, magasin', 'Toilettes', 'Station-service', 'École, université', 'Médecin', 'Boulangerie', 'Distributeur, banque', 'Arrêt de bus', 'Borne de recharge'];
  @override
  List<String> get legendLines => const ['Autoroute, voie rapide', 'Route principale', 'Route secondaire', 'Rue', 'Chemin, sentier', 'Voie ferrée', 'Eau', 'Forêt', 'Bâtiments'];

  // karte: suchen
  @override
  String get mapSearch => 'Chercher';
  @override
  String get mapSearchLabel => 'Chercher:';
  @override
  String get mapSearchHint => 'Lieu, rue, pharmacie …';
  @override
  String get findNear => 'À proximité';
  @override
  String get findPlaces => 'Lieux';
  @override
  String get findStreets => 'Rues';
  @override
  String get findSpots => 'Points';
  @override
  String get findStreet => 'Rue';
  @override
  String get findNote => 'Distance à vol d’oiseau. Source : ta carte téléchargée.';
  @override
  String get findFromCenter => 'Ta position est inconnue : distance depuis le centre de la carte.';
  @override
  String get findWorking => 'Lecture de tes cartes …';
  @override
  String get findNothing => 'Rien trouvé. Pour une rue plus loin, ajoute la ville, p. ex. « rue Nationale Lille ».';
  @override
  String findExactHave(String c) => 'Pharmacies, toilettes, magasins et petites rues ne sont que dans la carte détaillée des environs. Tu l’as pour : $c.';
  @override
  String get findExactNone => 'Pharmacies, toilettes, magasins et petites rues ne sont que dans la carte détaillée des environs. Ici, elle manque encore.';
  @override
  String get findLoadHere => '[ Charger la carte détaillée ]';
  @override
  String findLoadAt(String c) => '[ Charger autour de $c ]';
  @override
  String get findLoadOther => '[ Charger une autre zone ]';
  @override
  String get findLoadAsk => 'Cherche le lieu et touche-le, tu pourras alors charger ses environs.';
  @override
  String get beeline => 'à vol d’oiseau';
  @override
  String findSent(String n) => 'Envoyé à $n';
  @override
  List<String> get findPlaceKinds => const ['Ville', 'Ville', 'Village', 'Quartier', 'Lac'];
  @override
  List<String> get findWords => const ['Clinique,Urgences', 'Train,Métro,RER', 'Gendarmerie,Commissariat', 'Incendie', 'Médicaments', 'Eau,Fontaine', 'Cabane,Refuge', 'Montagne,Sommet', 'Tente', 'Tram', 'Magasin,Épicerie,Courses,Marché', 'WC', 'Essence,Diesel', 'Lycée,Université', 'Docteur,Cabinet', 'Pain', 'Argent,Banque,DAB', 'Bus', 'Électricité'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'Position en direct';
  @override
  String get liveOver => 'Position terminée';
  @override
  String get liveSend => 'Envoyer la position';
  @override
  String get liveOnce => 'Une seule fois';
  @override
  String get liveFor => 'Ou partager pendant';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who voit sur la carte où tu es. S’arrête tout seul à $t, ou avant avec « arrêter ». Utilise un peu plus de batterie.';
  @override
  String liveAboutGroup(String who, String t) => 'Tous dans $who voient sur la carte où tu es. S’arrête tout seul à $t, ou avant avec « arrêter ». Utilise un peu plus de batterie.';
  @override
  String get liveHidden => 'Le partage continu est impossible tant que tu es invisible.';
  @override
  String get liveShare => 'Partager';
  @override
  String get liveStop => 'arrêter';
  @override
  String liveLeft(String t) => 'Encore $t';
  @override
  String liveUntil(String t) => 'jusqu’à $t';
  @override
  String liveLast(String ago) => 'Dernier envoi : $ago';
  @override
  String liveTo(String who) => 'En direct à $who';
  @override
  String liveEnded(String t) => 'Terminé à $t';
  @override
  String liveSilent(String who) => 'Pas encore de réponse. Si $who a une ancienne version, les nouvelles positions n’arrivent pas.';
}
