// ERZEUGT von tool/lower_strings.dart aus s_es.dart - nicht von Hand aendern.
// ignore_for_file: type=lint
import 'strings.dart';

class SEsLower implements S {
  const SEsLower();
  @override
  Lang get lang => Lang.es;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'atrás';
  @override
  String get backBtn => '[ atrás ]';
  @override
  String get send => 'enviar';
  @override
  String get ok => 'ok';
  @override
  String get close => 'cerrar';
  @override
  String get you => 'tú';
  @override
  String get none => 'ninguno';
  @override
  String get chat => 'chat';
  @override
  String get searchingGps => 'buscando gps ...';
  @override
  String get noGps => 'sin gps';
  @override
  String get noGpsLong => 'sin gps: permite la ubicación e inténtalo al aire libre';
  @override
  String hops(int n) => '$n salto${n == 1 ? '' : 's'}';
  @override
  String get now => 'ahora';
  @override
  String inMin(int m) => 'en $m min';
  @override
  String inHours(int h) => 'en $h h';
  @override
  String agoMin(int m) => 'hace $m min';
  @override
  String agoHours(int h) => 'hace $h h';
  @override
  List<String> get compass => const ['n', 'ne', 'e', 'se', 's', 'so', 'o', 'no'];
  @override
  String get nearYou => 'junto a ti';
  @override
  String fromYou(String dist, String dir) => '$dist al $dir de ti';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'mensajería sin red';
  @override
  String get bootKeys => 'claves Ed25519/X25519';
  @override
  String get bootPack => 'og-pack 1 (mezcla contextual)';
  @override
  String get bootReady => 'listo';
  @override
  String get bootOn => 'activo';
  @override
  String get bootSlogan => '¿sin red? sin problema.';
  @override
  String get startApp => 'iniciar app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 chats', '2 mapa', '3 malla', '4 yo'];
  @override
  String get sosSemantic => 'llamada de emergencia';
  @override
  String get sosReceived => 'emergencia recibida';
  @override
  String get tap => 'tocar';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contacto${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'aún no hay contactos.';
  @override
  String get noContactsHint => 'quedad en persona, abrid offgrid los dos\ny añadíos en 3 malla.';
  @override
  String get whoNearby => '[ ¿quién está cerca? ]';
  @override
  String get typing => 'escribiendo ...';
  @override
  String get noMessage => 'aún no hay mensajes';
  @override
  String chatWith(String name, int unread) => 'chat con $name${unread > 0 ? ', $unread sin leer' : ''}';
  @override
  String get receiptLegend => '~ esperando  > en camino  >> entregado  >>> leído  x no entregado';
  @override
  List<String> get receipts => const ['esperando', 'en camino', 'entregado', 'leído', 'no entregado'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'no hay sensores disponibles';
  @override
  String get sendFailed => 'error al enviar';
  @override
  String get stickerSem => 'sticker';
  @override
  String get attachSem => 'adjunto';
  @override
  String get messageHint => 'escribe un mensaje...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars caracteres -> og-pack $packed b -> radio $air b';
  @override
  List<String> get stickerNames => const [
        'saludo', 'pulgar arriba', 'gracias', 'risa', 'triste', 'corazón', 'abrazo', 'me da igual', 'cansado', 'asombro', 'genial', '¿eh?', //
        'en camino', 'tienda', 'fuego', 'comida', 'agua', 'café', 'esperando', 'casa', 'coche', 'bici', 'por aquí', 'montaña', //
        'sol', 'lluvia', 'tormenta', 'nieve', 'noche', 'árbol', 'radio', 'sin batería', 'red', 'sos', 'primeros auxilios', 'hasta pronto',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'foto ascii';
  @override
  String get position => '[*] posición';
  @override
  String get onMap => '> en el mapa';
  @override
  String get onMapSem => 'mostrar en el mapa';
  @override
  String get meetTitle => '>> punto de encuentro';
  @override
  String get noName => '(sin nombre)';
  @override
  String get sensors => '[~] sensores';
  @override
  String get battery => 'batería';
  @override
  String get pressure => 'presión';
  @override
  String get altitude => 'altitud';
  @override
  String get temperature => 'temperatura';
  @override
  String get humidity => 'humedad';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'foto ${w}x$h · $levels niveles${color ? ' · color' : ''}';
  @override
  String get unknownContent => '[contenido que esta versión no conoce]';
  @override
  String get poll => '? encuesta';
  @override
  String answerSem(String o) => 'respuesta $o';
  @override
  String get tapToVote => 'toca para votar';
  @override
  String votes(int n) => '$n voto${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ parar ]';
  @override
  String get playSem => 'reproducir mensaje de voz';
  @override
  String voiceInfo(String secs) => 'voz $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  emergencia', '[*] posición', '>> encuentro', '?  encuesta', '#  foto', ')) voz', '~  sensores'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'encuesta';
  @override
  String get question => 'pregunta';
  @override
  String answer(String letter) => 'respuesta $letter';
  @override
  String get addAnswer => '+ respuesta';
  @override
  String get meetHere => 'punto de encuentro aquí';
  @override
  String get meetHint => 'nombre, p. ej. puerta norte';
  @override
  String at(String time) => 'a las $time';
  @override
  String get photoAscii => 'foto en ascii';
  @override
  String get colorOn => 'color sí';
  @override
  String get colorOff => 'color no';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h caracteres · $bytes b por radio';
  @override
  String get photoBig => 'grande: mejor por bluetooth/wifi';
  @override
  String get voiceTitle => 'mensaje de voz';
  @override
  String get voiceIntro => 'máx. 30 s · Codec2 1200 bit/s (150 b por segundo)';
  @override
  String recording(int secs) => '● grabando  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b por radio';
  @override
  String get noMic => 'sin acceso al micrófono';
  @override
  String get recStart => '[ empezar a grabar ]';
  @override
  String get listen => '[ > escuchar ]';
  @override
  String get photo => 'foto';
  @override
  String get camera => '[ cámara ]';
  @override
  String get gallery => '[ galería ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[posición]';
  @override
  String get sumMeet => '[punto de encuentro]';
  @override
  String get sumPoll => '[encuesta]';
  @override
  String get sumVote => '[voto]';
  @override
  String get sumSensors => '[sensores]';
  @override
  String get sumPhoto => 'foto';
  @override
  String sumVoice(int secs) => '[voz $secs s]';
  @override
  String get sumContent => '[contenido]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> mapa';
  @override
  String get loadingMap => 'cargando mapa ...';
  @override
  String get zoomIn => 'acercar';
  @override
  String get zoomOut => 'alejar';
  @override
  String get toMe => 'a mi posición';
  @override
  String get meetDefault => 'punto de encuentro';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! emergencia';
  @override
  String get sosSendSem => 'enviar emergencia, mantener pulsado';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'enviado\n\notra vez:\nmantener';
  @override
  String get sentNoPos => 'enviado a todos – sin posición (sin gps)';
  @override
  String sentPos(String acc) => 'enviado a todos · posición ±$acc';
  @override
  String sosInNet(int n) => 'emergencias en la red: $n';
  @override
  List<String> get sosCodes => const ['ayuda', 'herido', 'médico', 'perdido', 'fuego', 'agua/comida', 'atrapado'];
  @override
  String get unknown => 'desconocido';
  @override
  String get positionUnknown => 'posición desconocida';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> yo';
  @override
  String get name => 'nombre';
  @override
  String get renameSem => 'cambiar nombre';
  @override
  String logoInfo(String style, String v) => 'logo: $style · v$v · 2 b, se envía una vez';
  @override
  String get logoStyle => 'estilo de logo';
  @override
  List<String> get logoNames => const [
        'orbe', 'pulso', 'cristal', 'flor', 'espiral', 'muaré', //
        'planeta', 'ojo', 'llama', 'estrella', 'ola', 'panal',
      ];
  @override
  String get newVariant => '[ # nueva variante ]';
  @override
  String get appearance => 'apariencia';
  @override
  String accentSem(String n) => 'color de acento $n';
  @override
  List<String> get accentNames => const ['fósforo', 'ámbar', 'cian', 'magenta', 'hielo'];
  @override
  String get animation => 'animación';
  @override
  String get scanlines => 'líneas de escaneo';
  @override
  String get language => 'idioma';
  @override
  String get languageAuto => 'como el móvil';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'radio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'enviado: $frames paquetes ($sent) · guardado para otros: $stored';
  @override
  String get logTitle => 'registro';
  @override
  String get searching => 'buscando';
  @override
  String get nearbyHint => 'otros móviles con offgrid\naparecen aquí (bluetooth activo o en la misma\nwifi / punto de acceso, app abierta).';
  @override
  String get contactHint => 'al añadir, comparad el código en ambos móviles. si coincide, estáis conectados de verdad.\n'
      'los dos tienen que añadirse. después funciona también a través de otros móviles (malla).';
  @override
  String get addContact => '+ contacto';
  @override
  String addTitle(String handle) => '> ¿añadir a $handle?';
  @override
  String addBody(String fp, String name, String mine) => 'comparad el código.\n'
      'en el otro móvil debe aparecer:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (tú)\n\n'
      'si no coincide, es otra persona.';
  @override
  String get cancel => 'cancelar';
  @override
  String get matches => 'coincide';
  @override
  String get wifi => 'wifi';
  @override
  String lastRate(String r) => 'último $r';
  @override
  String get enduranceToggle => 'modo resistencia';
  @override
  String get enduranceInfo => 'radio más ahorrativa (busca y anuncia con menos frecuencia), sin animaciones, la app despierta menos. los mensajes llegan algo más tarde. para muchas horas sin corriente.';
  @override
  String get enduranceOn => 'resistiendo';
  @override
  String get enduranceHint => 'batería baja – ¿activar el modo resistencia?';
  @override
  String get switchOn => 'activar';
  @override
  String wakesPerMin(int n) => 'despertares: $n× por minuto';
  @override
  String loraState(int airtime, int queued, int held) => 'módulo de radio conectado · tiempo de aire $airtime % usado · $queued mensajes en espera · $held guardados para ti';
  @override
  String get notOverLora => 'no va por lora – espera bluetooth o wifi';
  @override
  String get bigText => 'letra grande (125 %)';
  @override
  String get normalCaseToggle => 'mayúsculas y minúsculas';
  @override
  String get noWifi => 'sin wifi. enciende un router o el punto de acceso\nde un móvil, ambos en la misma red.';
  @override
  String myAddress(String a) => 'mi dirección  $a\n'
      'los móviles en la misma wifi se encuentran solos.\n'
      'si no: introduce la dirección del otro móvil.';
  @override
  String get connect => 'conectar';
  @override
  String get connected => 'conectado';
  @override
  String get unreachable => 'no accesible. ¿misma wifi? ¿dirección correcta?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'activo', 'apagado', 'no permitido', 'no disponible'];
  @override
  String status(String ble, String wifi, int near) => 'bluetooth $ble$wifi · $near cerca';
  @override
  String get wifiNoNet => 'wifi: sin red';
  @override
  String get wifiDirect => 'wifi directo';
  @override
  String get mtInfo => 'vincula una radio meshtastic: sos, "estoy a salvo", búsqueda y mensajes cortos viajan también por la red meshtastic, en un canal propio llamado "OffGrid". la app configura para ello un espacio de canal libre en la radio. otras radios meshtastic reenvían sin leer.';
  @override
  String get mtScan => '[ buscar radios ]';
  @override
  String get mtStop => '[ parar búsqueda ]';
  @override
  String get mtNone => 'aún no se encontró ninguna radio. ¿bluetooth activado en la radio?';
  @override
  String mtStatus(int state, String n, int s) => ['desconectado', 'conectando con $n ... (el pin está en la pantalla, si no 123456)', 'leyendo ajustes de $n ...', 'conectado: $n · canal OffGrid (espacio $s)', '$n: los 8 espacios de canal están ocupados. libera uno en la app meshtastic.'][state];
  @override
  String mtStats(int a, int b, int c) => 'enviados $a · recibidos $b · frenados $c';
  @override
  String get mtForget => 'desconectar';
  @override
  String logStarted(String h, String adv) => 'iniciado como $h ($adv)';
  @override
  String logContact(String h) => 'contacto: $h';
  @override
  String logHello(String h) => 'hola de $h';
  @override
  String logSos(String h) => '!sos de $h';
  @override
  String logConnecting(String n) => 'conectando con $n';
  @override
  String logWifiConnecting(String a) => 'conectando por wifi con $a';
  @override
  String logWifiUnreachable(String a) => 'wifi: $a no accesible';
  @override
  String logLink(int link, bool me, int chunk) => 'enlace $link (${me ? 'yo' : 'el otro'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'enlace $link cerrado';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> configuración';
  @override
  String get yourName => 'tu nombre';
  @override
  String get nameHint => 'p. ej. ana';
  @override
  String get done => '[ listo ]';
  @override
  String get viewDots => 'puntos';
  @override
  String get viewAscii => 'ascii';
  @override
  String get contrast => 'contraste';
  @override
  String get brightness => 'brillo';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Frases de emergencia';
  @override
  String get phraseHint => 'llega en el idioma de quien lo lee';
  @override
  List<String> get phraseCats => const ['situación', 'necesito', 'salud', 'peligro', 'respuesta'];
  @override
  String get phraseUnknown => 'frase';
  @override
  String phrasePicked(int n, int b) => '$n/8 elegidas · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'estoy bien',
        2: 'somos # personas',
        3: '# heridos',
        4: '# niños con nosotros',
        5: 'necesito ayuda',
        6: 'me quedo aquí',
        7: 'seguimos adelante',
        8: 'voy hacia ti',
        9: 'espero en el punto de encuentro',
        10: 'batería al # %',
        11: 'atrapado, no puedo salir',
        12: 'perdí a mi grupo',
        20: 'necesitamos agua',
        21: 'necesitamos comida',
        22: 'necesitamos medicinas',
        23: 'necesitamos un médico',
        24: 'necesitamos refugio',
        25: 'necesitamos mantas, ropa de abrigo',
        26: 'necesitamos electricidad para cargar',
        27: 'necesitamos transporte',
        28: 'necesitamos comida para bebé, pañales',
        40: 'hemorragia fuerte',
        41: 'hueso roto',
        42: 'dificultad para respirar',
        43: 'alguien está inconsciente',
        44: 'hay una embarazada',
        45: 'necesita medicación diaria (p. ej. insulina)',
        46: 'quemaduras',
        60: 'fuego',
        61: 'el agua sube',
        62: 'peligro de derrumbe',
        63: 'calle cortada',
        64: 'olor a gas',
        65: 'disparos o combates cerca',
        66: 'no vengan aquí',
        67: 'agua no potable',
        80: 'sí',
        81: 'no',
        82: 'entendido',
        83: 'la ayuda está en camino',
        84: 'llego en # minutos',
        85: '¿dónde estás?',
        86: 'quédate donde estás',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'a salvo';
  @override
  String get seekTag => 'búsqueda';
  @override
  List<String> get notfallTabs => const ['sos', 'a salvo', 'personas', 'localizar'];
  @override
  String get safeTitle => 'estoy a salvo';
  @override
  String get safeInfo => 'llega abiertamente a todos, infalsificable. quien busque tu nombre lo encontrará, también más tarde. posición solo aproximada y solo si quieres.';
  @override
  List<String> get safeStatus => const ['a salvo', 'herido leve', 'en un refugio', 'salgo de la zona', 'necesito ayuda, no urgente'];
  @override
  String get safePeople => 'personas';
  @override
  String safePeopleN(int n) => n == 0 ? 'solo' : n == 1 ? '1 persona' : '$n personas';
  @override
  String get safeName => 'nombre con el que te buscan';
  @override
  String get safeWithPos => 'enviar posición (~1 km)';
  @override
  String get safeSend => '[ actualizar / enviar estado ]';
  @override
  String safeSent(String t) => 'enviado · $t. enviarlo de nuevo lo reemplaza.';
  @override
  String get seekHint => 'buscar un nombre';
  @override
  String get seekSend => '[ buscar en la malla ]';
  @override
  String seekSent(String q) => 'búsqueda de "$q" enviada. las respuestas aparecen aquí.';
  @override
  String get seekTooShort => 'al menos 2 caracteres';
  @override
  String safeInNet(int n) => 'avisos en la malla ($n)';
  @override
  String seekingYou(String q) => 'alguien te busca ("$q")';
  @override
  String get seekingYouAct => 'toca: enviar "estoy a salvo"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'mensajería sin red. este teléfono comparte la app, sin internet.';
  @override
  String get webGetApk => '[ descargar la app para android ]';
  @override
  String get webApkHint => 'luego ábrela y permite "instalar apps desconocidas".';
  @override
  String get webOpenBrowser => '[ unirse ahora en el navegador ]';
  @override
  String get webBrowserHint => 'para iphone y todos los demás: mensajes, sos, "estoy a salvo", búsqueda. sin instalar, unos 250 KB.';
  @override
  String get webNothing => 'ahora no hay nada que descargar aquí.';
  @override
  String get guestTitle => 'acceso de emergencia';
  @override
  String get guestIntro => 'estás conectado a la malla offgrid a través de un teléfono cercano, sin internet. deja esta página abierta.';
  @override
  String get guestYourName => 'tu nombre (así te encuentran)';
  @override
  String get guestStart => '[ empezar ]';
  @override
  String get guestConnecting => 'conectando …';
  @override
  String guestConnected(String a) => 'conectado vía $a';
  @override
  String get guestLost => 'conexión perdida, reintentando …';
  @override
  String get guestWaiting => 'esperando al teléfono …';
  @override
  String guestChatWith(String a) => 'mensajes con $a';
  @override
  String get guestWrite => 'mensaje';
  @override
  String get guestTabChat => 'chat';
  @override
  String get guestNoGps => 'aquí el navegador no tiene gps. di en el chat dónde estás.';
  @override
  String get guestSosIdle => 'S O S\n\ntoca';
  @override
  String get guestSosArmed => 'toca otra vez:\nsos a todos';
  @override
  String get shareInfo => 'sin internet: otros teléfonos cargan la app desde este. android recibe la app completa, iphone y los demás una página de emergencia ligera en el navegador.';
  @override
  String get shareHotspot => '[ crear wifi propio ]';
  @override
  String get shareNoNet => 'sin wifi. crea un wifi propio o activa el punto de acceso en ajustes.';
  @override
  String shareStats(int a, int b, int c) => 'cargado: app $a× · navegador $b× · invitados conectados: $c';
  @override
  String shareHotspotFailed(String a) => 'el wifi propio no funciona ($a). activa el punto de acceso en ajustes.';
  @override
  String get shareOwnWifi => 'o todos en el mismo wifi / punto de acceso:';
  @override
  String get buriedBtn => '[ modo atrapado ]';
  @override
  String get buriedHint => '¿atrapado? envía señal de vida durante días, ahorra batería.';
  @override
  String get buriedTitle => 'ATRAPADO';
  @override
  String get buriedBeacon => 'envía señales de vida por BLE durante días';
  @override
  String buriedBattery(int pct, String left) => 'batería: $pct% · dura ~$left';
  @override
  String get buriedNoBattery => 'batería: desconocida';
  @override
  String duration(int d, int h) => d > 1 ? '$d días $h h' : d == 1 ? '1 día $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['golpea en vez de gritar: ahorra fuerzas', 'protege boca y nariz del polvo', 'mantén el móvil caliente junto al cuerpo', '¿oyes a rescatistas? golpea, luego llama'];
  @override
  String get buriedSendNow => '[ enviar sos ahora ]';
  @override
  String get buriedStop => '[ terminar: mantener pulsado (3s) ]';
  @override
  String sosRepeats(int n) => '$n× llamado';
  @override
  String logBuriedOn(String adv) => 'modo atrapado activo ($adv)';
  @override
  String get logBuriedOff => 'modo atrapado inactivo';
  @override
  String logBuriedSeen(String n, int rssi) => '!! persona atrapada cerca: $n ($rssi dBm)';
  @override
  String get searchTitle => 'modo de búsqueda';
  @override
  String get searchInfo => 'muestra móviles atrapados cerca. camina despacio, sostén el móvil quieto: cuanto más fuerte la señal, más cerca. bluetooth busca rápido y gasta más batería.';
  @override
  String get searchSoundOn => '[ sonido: sí ]';
  @override
  String get searchSoundOff => '[ sonido: no ]';
  @override
  String get searchNone => 'aún ningún móvil atrapado al alcance (bluetooth llega a unos 10–30 m, menos entre escombros).';
  @override
  String get searchWarmer => 'más cerca ++';
  @override
  String get searchColder => 'más lejos --';
  @override
  String get searchSteady => 'igual';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'hace $s s';
  @override
  String get searchFoundBtn => '[ marcar como encontrado ]';
  @override
  String searchFoundBy(String who, String at) => 'encontrado por $who · $at';
  @override
  String logFound(String a, String b) => 'encontrado: $a (por $b)';
  @override
  String get protectTitle => 'protección de radio';
  @override
  List<String> get protectModes => const ['normal', 'discreto', 'invisible'];
  @override
  String get protectWarn => 'con honestidad: toda radio se puede localizar. incluso "invisible" emite en cuanto escribes o te conectas.';
  @override
  String get wipeBtn => '[ borrar todo: mantener (3s) ]';
  @override
  String get wipeInfo => 'borra al instante clave, contactos, chats y ajustes. no se puede deshacer.';
  @override
  String logProtect(String m) => 'modo protegido: $m';
  @override
  List<String> get markKinds => const ['agua', 'comida', 'refugio', 'médico', 'luz/cargar', 'red', 'punto de encuentro', 'peligro', 'cortado', 'fuego', 'inundado', 'derrumbe'];
  @override
  String get markHint => 'Mantener pulsado: marcar un punto\n(+ agua, ! peligro, punto de reunión)';
  @override
  String get markAddTitle => 'añadir punto aquí – visible para todos:';
  @override
  String markSent(String k) => '"$k" enviado';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'confirmado por $yes${known > 0 ? ' · $known ${known == 1 ? 'contacto' : 'contactos'}' : ''}${no > 0 ? ' · $no: ya no es cierto' : ''} · último $ago';
  @override
  String markLeft(String d) => 'válido $d más';
  @override
  String get markYes => '[ es cierto ]';
  @override
  String get markNo => '[ ya no ]';
  @override
  String get bgInfo => 'si no, android cierra la app en segundo plano al cabo de un rato. así offgrid muestra una notificación fija y sigue reenviando mensajes, aunque la app esté cerrada. gasta algo de batería.';
  @override
  String bgText(int n) => 'transmitiendo en segundo plano · $n cerca';
  @override
  String get bgBuried => 'modo atrapado: enviando señales de vida';
  @override
  String get protectBlink => 'visible un momento cada 60 s';
  @override
  String get calcTitle => 'calculadora';
  @override
  String get calcBtn => '[ camuflaje: modo calculadora ]';
  @override
  String get calcInfo => 'la app parece entonces una calculadora (calcula de verdad) y sigue transmitiendo. para volver: teclea el código y pulsa =. la calculadora sigue tras reiniciar hasta que llegue el código. mientras tanto no hay avisos de mensajes nuevos ni de llamadas de emergencia.';
  @override
  String get calcCodeHint => 'código (4–8 cifras)';
  @override
  String get calcStart => '[ iniciar ]';
  @override
  String get calcBadCode => 'el código necesita 4–8 cifras';

  @override
  List<String> get radioIssues => const ['el bluetooth está apagado – no se pueden enviar mensajes', 'offgrid no puede usar bluetooth – no se pueden enviar mensajes', 'este dispositivo no tiene bluetooth – los mensajes solo van por wifi', 'este navegador no tiene bluetooth – usa chrome o edge, o el wifi de un móvil offgrid', 'conecta el navegador por bluetooth a un móvil offgrid o un módulo lora cercano'];

  @override
  List<String> get radioFixes => const ['activar', 'permitir', '', '', 'conectar'];

  @override
  String get sosWaiting => 'S O S\n\nesperando\nconexión';

  @override
  String sosQueued(String? acc) => "aún no enviado: ningún dispositivo al alcance. tu sos saldrá automáticamente en cuanto haya uno cerca${acc == null ? ' (sin posición)' : ' · posición ±$acc'}";

  @override
  String get startFailed => 'offgrid no pudo iniciarse. cierra y vuelve a abrir la app; si no funciona, reinstálala.';

  @override
  String sosHeard(int n) => n == 0 ? 'aún no se muestra en ningún otro dispositivo' : 'mostrado en $n dispositivo${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n en camino';

  @override
  String sosEta(int m) => 'aprox. $m min';

  @override
  String get sosEtaNone => 'sin hora';

  @override
  String sosBattery(int b) => 'batería $b %';

  @override
  String get sosRepeatInfo => 'se repite cada 5 min con posición y batería hasta que lo termines';

  @override
  String get sosEnd => 'terminar sos';

  @override
  String get sosEndHint => 'envía a todos el fin de alarma («estoy a salvo»)';

  @override
  String sosEnded(String time) => 'fin de alarma $time · a salvo';

  @override
  String get sosComeBtn => 'voy';

  @override
  String get sosComeChange => 'cambiar hora';

  @override
  String get sosReplyBtn => 'responder';

  @override
  String get sosMapBtn => 'mapa';

  @override
  String get sosComeTitle => '¿cuándo llegas? todos ven que vas.';

  @override
  String get sosComeWithPos => 'enviar también mi ubicación';

  @override
  String sosYouComing(String eta) => 'vas en camino · $eta';

  @override
  String get sosContactNote => 'de un sos · no verificado · desaparece 72 h después del fin de alarma';

  @override
  String get sosContactKeep => 'conservar';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'por paquete: cabecera 10 b · pista 2 b · suma de control 16 b';
  @override
  String logoShort(String style) => 'logo: $style';
  @override
  String get encrypted => 'cifrado';
  @override
  String get techToggle => 'datos técnicos';
  @override
  String get techTitle => 'técnica';
  @override
  String get helpTitle => 'ayuda';
  @override
  Map<String, String> get help => const {
        'hop': 'un salto de móvil a móvil. "2 hops" significa que el mensaje pasó por otros dos móviles.',
        'malla': 'la red de todos los móviles cercanos. cada uno reenvía mensajes, también para desconocidos: así funciona sin internet ni red móvil.',
        'cifrado': 'solo vosotros dos podéis leer el mensaje, ni siquiera los móviles intermedios.',
        'infalsificable': 'cada mensaje lleva una firma digital. nadie puede enviar nada en tu nombre ni cambiarlo.',
        'lora': 'radio a varios kilómetros con un pequeño aparato extra. muy lenta: solo texto, sin fotos ni voz.',
        'tiempo de aire': 'las radios solo pueden emitir parte del tiempo. el número muestra cuánto usa ahora el aparato lora.',
        'og-pack': 'la app comprime el texto antes de enviarlo, para que pase más rápido por la radio.',
        'byte (b)': 'medida de tamaño. cuantos menos bytes, más rápido llega un mensaje.',
        'entrega': '~ esperando: aún en tu móvil. > en camino: otro aparato lo lleva. >> entregado: en el móvil del destinatario. >>> leído: abierto (si lo comparte). x no entregado: abandonado tras 24 h. toca un mensaje para ver su recorrido.',
        'internet': 'si el móvil tiene wifi o datos, los mensajes van además por relés públicos (intermediarios en internet). se guardan hasta 24 h por si el destinatario no está conectado. las llamadas de emergencia llegan también a todos en la zona.',
        'grupo': 'hasta 16 personas con una clave común. cualquier miembro puede invitar; los admins pueden quitar. tu móvil recupera de los demás los mensajes perdidos de los últimos 7 días.',
        'mapas': 'calles, caminos y lugares para cuando no hay red, por niveles: alrededores (también edificios, tiendas y paradas), región (todas las calles y caminos con nombre), país (todas las calles), aproximado. se cargan vía OpenFreeMap (OpenStreetMap), por defecto solo con wifi. puedes pasar los mapas cargados a móviles cercanos.',
        'enlace de contacto': 'permite que alguien te añada sin veros: con un enlace por otra app o con un código qr. contiene tu nombre y tu clave pública. un enlace nuevo anula el anterior.',
        'borrado automático': 'los mensajes desaparecen tras el tiempo elegido en todos los móviles del chat. para quien envía corre desde el envío; para quien recibe, desde la lectura.',
        'copia': 'un archivo cifrado con tu identidad, tus contactos y tus chats. con él te cambias a un móvil nuevo.',
      };
  @override
  List<String> get strengthWords => const ['débil', 'media', 'fuerte'];
  @override
  String signal(String word) => 'señal $word';
  @override
  String peilTarget(String who) => 'señal: $who';
  @override
  String get peilStart => 'sostén el móvil delante del pecho y gira despacio una vuelta completa (unos 20 s). tu cuerpo tapa la señal por detrás: así la app encuentra la dirección.';
  @override
  String get peilStartBtn => '[ buscar dirección ]';
  @override
  String peilTurning(int deg) => 'sigue girando despacio … $deg° de 360°';
  @override
  String get peilUnclear => 'sin dirección clara: la señal es igual de fuerte alrededor. avanza unos metros y vuelve a girar.';
  @override
  String get peilGo => 'camina despacio hacia donde apunta la flecha. si la señal baja claramente, la app te avisa.';
  @override
  String get peilRecheck => 'la señal se debilita. detente y vuelve a comprobar la dirección.';
  @override
  String get peilAgainBtn => '[ girar otra vez ]';
  @override
  String get peilNear => 'muy cerca: busca despacio, llama, golpea, escucha.';
  @override
  String get peilNoCompass => 'este aparato no tiene brújula: sigue la señal, más fuerte es más cerca.';
  @override
  String get peilPick => '[ seguir ]';
  @override
  String get peilSem => 'flecha de dirección';
  @override
  String get waitNoOne => 'aún no hay ningún móvil al alcance. acércate a otros o sube más alto: el mensaje sale solo.';
  @override
  String longWay(String name) => 'aún no ha llegado. la red lo sigue llevando hasta 24 h, hasta que $name esté al alcance.';
  @override
  String failedInfo(String name) => 'no se pudo llegar a $name en 24 h.';
  @override
  String get resendBtn => '[ enviar de nuevo ]';
  @override
  String get receiptTitle => 'entrega';
  @override
  String get receiptSentAt => 'enviado';
  @override
  String get lageTitle => 'situación';
  @override
  String lageLink(int n) => n == 0 ? 'nadie al alcance – los mensajes esperan' : n == 1 ? '1 móvil cerca' : '$n móviles cerca';
  @override
  String lageSos(int n) => n == 0 ? 'ninguna llamada de emergencia cerca' : n == 1 ? '1 llamada de emergencia cerca · toca' : '$n llamadas de emergencia cerca · toca';
  @override
  String lageOk(int n) => '$n a salvo';
  @override
  String lageHelp(int n) => n == 1 ? '1 necesita ayuda' : '$n necesitan ayuda';
  @override
  String lageNone(int n) => '$n sin noticias';
  @override
  String get lagePeople => 'mi gente';
  @override
  String get lageNoNews => 'sin noticias';
  @override
  String lageLastHeard(String time) => 'última señal $time';
  @override
  String lageSafeDone(String time) => 'a salvo desde $time · cambiar';
  @override
  String get lageConnected => 'conectado';
  @override
  String get netTitle => 'internet';
  @override
  String get netToggle => 'usar internet';
  @override
  String get netMobileToggle => 'fotos y voz también por datos móviles';
  @override
  String get netInfo => 'si el móvil tiene internet, los mensajes viajan además por relés públicos – cifrados, incluso a contactos lejanos. el relé no ve lo que escribes. pero sí ve tu dirección ip y la zona aproximada, y puede saber qué dispositivos se escriben. sin internet todo sigue por radio.';
  @override
  String get netProtectOff => 'en el modo de protección silencioso e invisible, internet queda apagado.';
  @override
  String netLine(int up, int total) => up == 0 ? 'internet: ningún relé disponible' : 'internet: $up de $total relés conectados';
  @override
  String get netLineOff => 'internet apagado';
  @override
  List<String> get relayStates => const ['apagado', 'conectando', 'conectado', 'con fallos'];
  @override
  String get logNetOn => 'internet encendido';
  @override
  String get logNetOff => 'internet apagado';
  @override
  String logNet(int up, int total) => 'internet: $up/$total relés';
  @override
  String get groupTag => 'grupo';
  @override
  String get groupInvite => 'invitación a un grupo';
  @override
  String members(int n) => n == 1 ? '1 miembro' : '$n miembros';
  @override
  String get groupOpen => 'abrir';
  @override
  String get groupJoin => 'unirse';
  @override
  String logGroupRemoved(String who) => '$who te ha quitado de un grupo';
  @override
  String get newGroup => 'nuevo grupo';
  @override
  String get groupName => 'nombre del grupo';
  @override
  String get groupInviteWho => '¿a quién invitar?';
  @override
  String get groupCreate => 'crear';
  @override
  String get groupAdmin => 'admin';
  @override
  String get groupInviteBtn => 'invitar';
  @override
  String get groupLeave => 'salir';
  @override
  String groupLeaveAsk(String name) => '¿salir de «$name»? el historial se borrará en este móvil.';
  @override
  String get makeAdmin => 'hacer admin';
  @override
  String get removeMember => 'quitar';
  @override
  String removeAsk(String who) => '¿quitar a $who del grupo? todos los demás reciben una clave nueva.';
  @override
  String get groupRemovedNote => 'ya no estás en este grupo.';
  @override
  String get deleteChat => 'borrar chat';
  @override
  String groupDelivered(int d, int n) => 'ha llegado a $d de $n';
  @override
  String groupRead(int r, int n) => 'leído por $r de $n';
  @override
  String get receiptNotYet => 'todavía no';
  @override
  String get groupFull => 'el grupo está lleno (16).';
  @override
  String get groupNearbyHint => '¿aún no es contacto? aquí puedes añadir a quien esté cerca; antes compara el código.';
  @override
  String groupInvited(String who) => 'invitación enviada a $who';
  @override
  String get groupNoContacts => 'todos los contactos ya están dentro.';
  @override
  String get groupCatchUp => 'tu móvil recupera de los demás miembros los mensajes perdidos de los últimos 7 días.';
  @override
  String get groupInfoSem => 'miembros y ajustes del grupo';
  @override
  String get iosHint => 'iphone: lo más fiable es con la app abierta. en segundo plano encuentra mal otros iphone; los android, sí.';
  @override
  String get mapsInfo => 'calles, caminos y lugares para cuando no hay red. datos del mapa © colaboradores de OpenStreetMap, cargados vía OpenFreeMap.';
  @override
  String get mapsNoWeb => 'cargar mapas solo funciona en la app, no en el navegador.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB de descarga · ~$kept MB en el móvil';
  @override
  String get mapsWhere => '[ gps: ¿dónde estoy? ]';
  @override
  String stageArea(String town) => 'alrededores de $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'todo: edificios, nombres de calles, tiendas, paradas', 'state': 'todas las calles y caminos con nombre', 'country': 'todas las calles, muchos caminos, lugares', 'coarse': 'aproximado: autopistas y ciudades'};
  @override
  Map<String, String> get stageNames => const {'area': 'alrededores', 'state': 'región', 'country': 'país', 'coarse': 'aproximado'};
  @override
  String get mapsNoGps => 'sin gps. elige países:';
  @override
  Map<String, String> get continents => const {'africa': 'áfrica', 'antarctica': 'antártida', 'asia': 'asia', 'europe': 'europa', 'northamerica': 'américa del norte', 'oceania': 'oceanía', 'seas': 'mares', 'southamerica': 'américa del sur'};
  @override
  String stageCoarse(String continent) => 'elegir países de $continent …';
  @override
  String get mapsAll => 'todos';
  @override
  String mapsLoadBtn(int mb) => '[ cargar · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'sin wifi: se carga en cuanto haya wifi (o permite datos móviles abajo).';
  @override
  String get mapsPrivacy => 'al cargar, OpenFreeMap ve qué zona cargas, como con cualquier mapa en línea. nada más sale del móvil.';
  @override
  String get mapsNone => 'aún no hay ningún mapa cargado. el mapa base (países, costas, regiones) siempre está incluido.';
  @override
  String get mapsNewHead => 'cargar mapa';
  @override
  Map<String, String> get jobStates => const {'running': 'cargando', 'waitwifi': 'esperando wifi', 'waitnet': 'esperando internet', 'paused': 'en pausa', 'failed': 'error al cargar: inténtalo más tarde'};
  @override
  String get mapsPause => '[ pausar ]';
  @override
  String get mapsResume => '[ seguir ]';
  @override
  String get mapsCancel => '[ cancelar ]';
  @override
  String mapsStand(String date) => 'datos del $date';
  @override
  String get mapsSend => '[ pasar ]';
  @override
  String get mapsRefresh => '[ actualizar ]';
  @override
  String get mapsDelete => '[ borrar ]';
  @override
  String get mapsNearbyInfo => 'un móvil cercano toca “pasar” en un mapa. tenéis que estar en el mismo wifi o en su punto de acceso (ajustes > compartir app).';
  @override
  String get mapsSearch => '[ buscar ]';
  @override
  String get mapsSearching => '[ buscando … ]';
  @override
  String get mapsNoneNearby => 'no se encontraron mapas. ¿estáis en el mismo wifi?';
  @override
  String get mapsGet => '[ cargar ]';
  @override
  String get mapsGot => 'cargado';
  @override
  String get mapsSendTitle => 'pasar mapa';
  @override
  String get mapsSendInfo => 'el mapa ya está compartido. el otro móvil tiene que estar en el mismo wifi o en tu punto de acceso (ajustes > compartir app). allí: ajustes > mapas sin conexión > de móviles cercanos > buscar.';
  @override
  String get mapsStop => '[ listo ]';
  @override
  String statusPeers(int n) => '$n peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'batería: $p%';
  @override
  String get notfallTitle => 'emergencia y sos';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'primer inicio';
  @override
  String get sosHold => 'mantener pulsado (3s)';
  @override
  String get sosHoldSub => 'envía sos con gps a todos';
  @override
  String get quickTitle => 'mensaje rápido (1 byte / multi-lang)';
  @override
  String get rescueBtn => 'modo rescate';
  @override
  String modeActive(String m) => 'modo $m activo:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'segundo plano y batería';
  @override
  String get pageLora => 'lora & meshtastic';
  @override
  String get pageShare => 'compartir sin red';
  @override
  String get pageContact => 'contacto y claves';
  @override
  String get pageMaps => 'mapas sin conexión';
  @override
  String get pageMesh => 'mesh y nodos';
  @override
  String get pageSafe => 'a salvo y buscar';
  @override
  String get pageSearch => 'localizar (rescate)';
  @override
  String get transports => 'transports';
  @override
  String meshLine(int n, int h) => 'peers cerca: $n · saltos activos: 1-$h';
  @override
  String get peersTitle => 'peers cerca';
  @override
  String get relayTitle => 'mesh relay status';
  @override
  String get relayOn => 'active';
  @override
  String get relayOff => 'off';
  @override
  String relayInfo(int n, int k) => 'enviados: $n paq. · en búfer: $k';
  @override
  String get meshLegend => '=== directo · ··· a través de otros';
  @override
  String get safeSection => 'enviar mensaje de estado';
  @override
  String get seekSection => 'buscar personas en la red';
  @override
  String get seekLabel => 'buscar:';
  @override
  String get nameLabel => 'nombre:';
  @override
  String get inputLabel => 'entrada:';
  @override
  String get statusLabel => 'estado:';
  @override
  String get statusNone => 'aún sin informe';
  @override
  String get peopleCount => 'personas:';
  @override
  String get buriedActive => 'modo sepultado activo';
  @override
  String get buriedCall => 'sos:';
  @override
  String buriedCallInfo(int n, String at) => 'enviado $n× · siguiente $at';
  @override
  String get buriedEnergy => 'batería y energía';
  @override
  String get buriedEco => '[ pantalla oscura · radio reducida ]';
  @override
  String get tipsTitle => 'consejos:';
  @override
  String get searchShort => 'localizar: móviles sepultados cerca';
  @override
  String get signalLabel => 'señal';
  @override
  String get distLabel => 'distancia';
  @override
  String get trendLabel => 'tendencia';
  @override
  String get detectedTitle => 'llamadas detectadas';
  @override
  String get setupWelcome => 'bienvenido a offgrid - mesh messenger';
  @override
  String get langHead => 'idioma / language';
  @override
  String get nameHead => 'tu nombre y alias';
  @override
  String get keyLine => 'generando clave...';
  @override
  String get logoLine => 'estilo de logo:';
  @override
  String get mapHead => '¿cargar un mapa sin conexión?';
  @override
  String get finish => 'listo y empezar';
  @override
  String get mapsSource => 'fuente: OpenStreetMap vía OpenFreeMap';
  @override
  String get sizeLabel => 'tamaño:';
  @override
  String get installed => 'instalado [ok]';
  @override
  String get ready => 'listo';
  @override
  String get mapTransfer => 'transferencia de mapas (mesh)';
  @override
  String get wifiOnly => 'descargar solo con wifi (no móvil)';
  @override
  String get shareLead => '¿sin internet? pasa la app directamente:';
  @override
  String get shareStart => '[ empezar a compartir ]';
  @override
  String get shareStep1 => '1. conectar al wifi';
  @override
  String get shareStep2 => '2. abrir en el navegador';
  @override
  String shareNet(String s) => 'red: $s';
  @override
  String sharePass(String s) => 'contraseña: $s';
  @override
  String get guestHead => 'acceso de invitado (og-web)';
  @override
  String get fpLabel => 'huella (Ed25519):';
  @override
  String get fpCheck => '[ comprobar huella ]';
  @override
  String fpCompare(String mine) => 'comparad los códigos en ambos móviles. el otro debe mostrar este código. tu código: $mine';
  @override
  String get verified => '[x] verificado';
  @override
  String get unverified => '[!] SIN VERIFICAR';
  @override
  String get verifyBtn => '[✓ confirmar: en persona]';
  @override
  String get cryptoTitle => 'datos criptográficos:';
  @override
  String get cryptoInfo => 'intercambio X25519: activo\nChaCha20-Poly1305: extremo a extremo';
  @override
  String get radioModule => 'external radio module';
  @override
  String get noModule => 'ningún módulo lora conectado';
  @override
  String get outdated => 'versión antigua, actualiza la app';
  @override
  String loraRows(int air, int queued, int held) => 'tiempo de emisión: $air %\ncola: $queued paq.\nguardados: $held paq.';
  @override
  String get bridgeTitle => 'meshtastic bridge';
  @override
  String get trafficTitle => 'radio traffic & telemetry';
  @override
  String trafficInfo(int n, String b) => 'enviados: $n paq. · $b';
  @override
  String get bgService => 'background service';
  @override
  String get batteryTitle => 'battery & endurance';
  @override
  String get batteryLevel => 'batería';
  @override
  String get queueTitle => 'packet queue summary';
  @override
  String queueInfo(int k) => 'búfer: $k paq. (válido 24h)';
  @override
  String get queuePrio => 'prioridad:';
  @override
  String get queueOrder => ' > texto > resto';
  @override
  String get langSelector => 'language selector';
  @override
  String get voiceBox => 'voice Codec2 & audio';
  @override
  String get voiceBoxInfo => 'códec: Codec2 (150 byte/s)\nbitrate: 1200 bps\nduración máx.: 30 s';
  @override
  String get logoPicker => 'sticker & logo picker';
  @override
  String get activeLogo => 'logo activo:';
  @override
  List<List<String>> get protectPoints => const [['Otros cerca pueden verte.', 'Reenvía mensajes del mesh.', 'Confirma recepción y lectura.'], ['Pasivo, no se anuncia.', 'Reenvía mensajes del mesh.', 'Sin confirmación de lectura.'], ['Solo recibe, no se anuncia.', 'No reenvía nada.', 'Tu nombre queda oculto.']];
  @override
  List<String> get guestPoints => const ['android descarga la .apk directamente', 'ios/navegador funciona en la web', 'nodo mesh completo vía webassembly'];
  @override
  String get quickSend => '[ enviar a contacto ]';
  @override
  String get quickTo => '¿a quién?';
  @override
  String quickSent(String who) => 'mensaje rápido enviado a $who';
  @override
  String get sosKind => 'tipo de emergencia';
  @override
  String get activeTag => '(activo)';
  @override
  String get foundLabel => 'encontrado:';
  @override
  String get bgPause => '[ pausar segundo plano ]';
  @override
  String get bgResume => '[ iniciar segundo plano ]';
  @override
  String queueWaiting(int n) => 'pendientes de envío: $n';
  @override
  String get audioTest => 'prueba de audio:';
  @override
  String get playTest => 'probar';
  @override
  String get photoQuality => 'photo & ascii quality';
  @override
  String get resolution => 'columnas:';
  @override
  String get rendering => 'vista:';
  @override
  String get moduleHint => 'un módulo con firmware offgrid (Heltec V3, XIAO S3) se conecta solo por bluetooth.';
  @override
  String get wipeChat => '[ borrado rápido: destruir chat (3s) ]';

  @override
  String get blocked => 'bloqueado';

  @override
  String get blockedNote => 'bloqueado: los mensajes privados no llegan, los sos sí.';

  @override
  String get unblock => 'permitir';

  @override
  String get deleteContact => '[ eliminar contacto (3s) ]';

  @override
  String get blockContact => '[ bloquear contacto (3s) ]';

  @override
  String get unblockContact => '[ desbloquear contacto (3s) ]';
  @override
  String get youHere => 'estás aquí';
  @override
  String get pageLink => 'enlace de contacto';
  @override
  String get linkLead => 'para encontraros sin veros en persona: envía tu enlace por otra app o deja que escaneen tu código.';
  @override
  String get linkMine => 'mi enlace';
  @override
  String get linkMineInfo => 'quien tenga este enlace puede escribirte. dáselo solo a quien deba tenerlo.';
  @override
  String get linkShare => '[ compartir enlace ]';
  @override
  String get linkCopy => '[ copiar enlace ]';
  @override
  String get copied => 'copiado.';
  @override
  String linkShareText(String url) => 'mi contacto en offgrid: $url';
  @override
  String get linkAdd => 'añadir un contacto';
  @override
  String get linkPasteHint => 'pega aquí el enlace';
  @override
  String get linkAddBtn => '[ añadir ]';
  @override
  String get linkScan => '[ fotografiar un código qr ]';
  @override
  String get linkPic => '[ código qr de una imagen ]';
  @override
  String get linkBad => 'no es un enlace de contacto completo. cópialo entero otra vez.';
  @override
  String get linkNoQr => 'no se reconoce ningún código qr. acércate y mantén el móvil quieto.';
  @override
  String get linkOwn => 'es tu propio enlace.';
  @override
  String linkKnown(String who) => '$who ya es tu contacto.';
  @override
  String linkAddBody(String fp) => 'código: $fp\n\nun enlace puede ser cambiado por el camino. solo es seguro cuando comparéis vuestros códigos, por ejemplo por teléfono.';
  @override
  String get linkNetOff => 'internet está apagado en "yo". tu contacto solo sabrá de ti cuando estéis conectados por radio.';
  @override
  String get linkWaits => 'espera respuesta';
  @override
  String get linkWaitNote => 'espera respuesta. tu contacto te verá en cuanto su móvil esté accesible.';
  @override
  String get linkUsed => 'usó tu enlace de contacto';
  @override
  String get linkUsedNote => 'usó tu enlace de contacto · no verificado';
  @override
  String get linkRenew => '[ crear un enlace nuevo (3s) ]';
  @override
  String get linkRenewInfo => 'el enlace antiguo deja de funcionar. tus contactos se quedan.';
  @override
  String get linkRenewed => 'enlace nuevo. el antiguo ya no vale.';
  @override
  String get block => 'bloquear';
  @override
  String get msgMenu => 'mensaje';
  @override
  String get reply => 'responder';
  @override
  String get copyText => 'copiar texto';
  @override
  String get delete => 'borrar';
  @override
  String get deleteInfo => 'borrar solo quita el mensaje de tu móvil.';
  @override
  String get deleteStops => 'borrar también detiene el envío. si el mensaje ya está en camino, aún puede llegar.';
  @override
  String replyTo(String who) => 'respuesta a $who';
  @override
  String get replyGone => 'el mensaje ya no está';
  @override
  String get replyStop => 'cancelar respuesta';
  @override
  String get searchChats => 'buscar en los chats';
  @override
  String get findTag => 'buscar';
  @override
  String get searchHint => 'palabra o nombre';
  @override
  String get findNone => 'no se encontró nada.';
  @override
  String get chatBox => 'este chat';
  @override
  String get muteToggle => 'silencio: sin avisos (sos siempre)';
  @override
  String get muted => 'silencio';
  @override
  String get ttlTitle => 'los mensajes se borran:';
  @override
  String get ttlNever => 'nunca';
  @override
  String ttlAfter(String span) => 'tras $span';
  @override
  String ttlSub(String span) => 'borra tras $span';
  @override
  String get ttlInfo => 'vale para todos en este chat, desde el próximo mensaje. el tiempo corre desde el envío; para quien lo recibe, desde la lectura. todos necesitan la última versión de offgrid. no impide que alguien haga una foto.';
  @override
  String get pageBackup => 'copia y cambio de móvil';
  @override
  String get backupLead => 'si pierdes el móvil, sin copia se pierde todo: tu nombre, tus contactos, tus chats. guarda el archivo en otro lugar, no solo en este móvil.';
  @override
  String get backupMake => 'hacer una copia';
  @override
  String get passHint => 'contraseña, mínimo 8 caracteres';
  @override
  String get passAgain => 'repite la contraseña';
  @override
  String get passShort => 'la contraseña necesita al menos 8 caracteres.';
  @override
  String get passDiffers => 'las dos contraseñas no coinciden.';
  @override
  String get passInfo => 'apunta la contraseña. sin ella, el archivo no se podrá abrir nunca más.';
  @override
  String get backupSave => '[ guardar como archivo ]';
  @override
  String get backupShare => '[ pasar a otra app ]';
  @override
  String get backupWorking => 'un momento ...';
  @override
  String get backupSaved => 'copia guardada.';
  @override
  String get backupFailed => 'no ha funcionado. inténtalo otra vez.';
  @override
  String get backupNotIn => 'no incluye: mensajes que se borran solos, mapas descargados ni el código de la calculadora.';
  @override
  String get restoreTitle => 'restaurar una copia';
  @override
  String get restoreInfo => 'en el móvil nuevo: elige el archivo, pon la contraseña y listo.';
  @override
  String get restorePick => '[ elegir archivo ]';
  @override
  String get restorePass => 'contraseña de la copia';
  @override
  String get restoreOpen => '[ abrir ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'copia de $name del $date\ncontactos: $contacts · chats: $chats';
  @override
  String get restoreWarn => 'lo que hay ahora en offgrid en este móvil se reemplaza y se pierde.';
  @override
  String get restoreOnce => 'después usa solo un móvil. borra offgrid en el antiguo o se perderán mensajes.';
  @override
  String get restoreBtn => '[ restaurar (3s) ]';
  @override
  String get restoreDone => 'copia restaurada.';
  @override
  List<String> get restoreErrors => const ['esto no es una copia de offgrid.', 'la copia es de una versión más nueva. actualiza primero la app.', 'la contraseña no es correcta o el archivo está dañado.'];
  @override
  String get setupRestore => '[ tengo una copia ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minuto', 'minutos'), ('hora', 'horas'), ('día', 'días'), ('semana', 'semanas')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'los mensajes ahora se conservan' : 'los mensajes ahora se borran tras ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'ajustes';
  @override
  String get grpGeneral => 'general';
  @override
  String get grpSecurity => 'seguridad';
  @override
  String get grpConnect => 'conexión';
  @override
  String get grpMaps => 'mapas';
  @override
  String get grpMore => 'más';
  @override
  String get setLang => 'idioma';
  @override
  String get setCalc => 'modo calculadora';
  @override
  String get setShake => '5× agitar borra todo';
  @override
  String get valOn => 'sí';
  @override
  String get valOff => 'no';
  @override
  String get notConnected => 'no conectado';
  @override
  String get pageLegend => 'símbolos y leyenda';
  @override
  String get legendPlaces => 'lugares importantes';
  @override
  String get legendWays => 'vías y zonas';
  @override
  String get legendMarks => 'de ti y de otros';
  @override
  String get legendHow => 'mantén pulsado el mapa: marca un punto, p. ej. agua, peligro o punto de encuentro. cuanto más acercas, más símbolos y nombres aparecen.';
  @override
  String get setPower => 'avisos y batería';
  @override
  String get setShare => 'compartir app';
  @override
  String get wipeShort => 'borra al instante todo en este móvil';
  @override
  String get pageMedia => 'foto y voz';
  @override
  String get pageName => 'nombre y logo';
  @override
  String get linkQr => 'enlace de contacto y código qr';
  @override
  String get meshSettings => 'ajustar conexiones';
  @override
  String get mapsExact => 'cargar en detalle (todas las calles, grande)';
  @override
  String get mapsOldHint => 'mapa antiguo: al actualizar llegan nombres de calles, edificios y más lugares.';
  @override
  String mapsCount(int n) => '$n cargados';
  @override
  String mapNoCountry(String c) => 'falta el mapa detallado: $c';
  @override
  String mapOldCountry(String c) => 'mapa nuevo y más detallado: $c';
  @override
  List<String> get legendPoi => const ['hospital', 'estación', 'policía', 'bomberos', 'farmacia', 'agua potable', 'refugio', 'cima', 'camping', 'tranvía', 'supermercado, tienda', 'aseo', 'gasolinera', 'escuela, universidad', 'médico', 'panadería', 'cajero, banco', 'parada de autobús', 'punto de recarga'];
  @override
  List<String> get legendLines => const ['autopista, autovía', 'carretera principal', 'carretera secundaria', 'calle', 'camino, sendero', 'vía férrea', 'agua', 'bosque', 'edificios'];

  // karte: suchen
  @override
  String get mapSearch => 'buscar';
  @override
  String get mapSearchLabel => 'buscar:';
  @override
  String get mapSearchHint => 'lugar, calle, farmacia …';
  @override
  String get findNear => 'cerca';
  @override
  String get findPlaces => 'lugares';
  @override
  String get findStreets => 'calles';
  @override
  String get findSpots => 'sitios';
  @override
  String get findStreet => 'calle';
  @override
  String get findNote => 'distancia en línea recta. fuente: tu mapa descargado.';
  @override
  String get findFromCenter => 'tu ubicación no se conoce: distancia desde el centro del mapa.';
  @override
  String get findWorking => 'leyendo tus mapas …';
  @override
  String get findNothing => 'nada encontrado. para calles más lejos añade el lugar, p. ej. «calle mayor madrid».';
  @override
  String findExactHave(String c) => 'farmacias, baños, tiendas y calles pequeñas solo están en el mapa detallado de la zona. lo tienes para: $c.';
  @override
  String get findExactNone => 'farmacias, baños, tiendas y calles pequeñas solo están en el mapa detallado de la zona. aquí todavía falta.';
  @override
  String get findLoadHere => '[ descargar mapa de la zona ]';
  @override
  String findLoadAt(String c) => '[ descargar zona de $c ]';
  @override
  String get findLoadOther => '[ descargar otra zona ]';
  @override
  String get findLoadAsk => 'busca el lugar y tócalo; luego puedes descargar su zona.';
  @override
  String get beeline => 'en línea recta';
  @override
  String findSent(String n) => 'enviado a $n';
  @override
  List<String> get findPlaceKinds => const ['ciudad', 'ciudad', 'pueblo', 'barrio', 'lago'];
  @override
  List<String> get findWords => const ['clínica,urgencias', 'tren,metro', 'comisaría', 'fuego', 'medicinas,medicamentos', 'agua,fuente', 'cabaña', 'montaña,pico', 'acampada', 'tranvía', 'tienda,mercado,compras,comida', 'wc,aseo,servicio,lavabo', 'gasolina,diésel', 'colegio,universidad', 'doctor,consulta', 'pan', 'dinero,efectivo,banco', 'autobús,bus', 'electricidad'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'ubicación en vivo';
  @override
  String get liveOver => 'ubicación terminada';
  @override
  String get liveSend => 'enviar ubicación';
  @override
  String get liveOnce => 'solo una vez, ahora';
  @override
  String get liveFor => 'o compartir durante';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who ve en el mapa dónde estás. termina solo a las $t, o antes con «terminar». gasta algo más de batería.';
  @override
  String liveAboutGroup(String who, String t) => 'todos en $who ven en el mapa dónde estás. termina solo a las $t, o antes con «terminar». gasta algo más de batería.';
  @override
  String get liveHidden => 'no puedes compartir de forma continua mientras eres invisible.';
  @override
  String get liveShare => 'compartir';
  @override
  String get liveStop => 'terminar';
  @override
  String liveLeft(String t) => 'quedan $t';
  @override
  String liveUntil(String t) => 'hasta las $t';
  @override
  String liveLast(String ago) => 'último envío: $ago';
  @override
  String liveTo(String who) => 'en vivo a $who';
  @override
  String liveEnded(String t) => 'terminó a las $t';
  @override
  String liveSilent(String who) => 'aún sin respuesta. si $who tiene una versión antigua, no llegarán nuevas posiciones.';
}
