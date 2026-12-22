import 'strings.dart';

class SEs implements S {
  const SEs();
  @override
  Lang get lang => Lang.es;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'Atrás';
  @override
  String get backBtn => '[ Atrás ]';
  @override
  String get send => 'Enviar';
  @override
  String get ok => 'OK';
  @override
  String get close => 'Cerrar';
  @override
  String get you => 'Tú';
  @override
  String get none => 'Ninguno';
  @override
  String get chat => 'Chat';
  @override
  String get searchingGps => 'Buscando GPS ...';
  @override
  String get noGps => 'Sin GPS';
  @override
  String get noGpsLong => 'Sin GPS: permite la ubicación e inténtalo al aire libre';
  @override
  String hops(int n) => '$n salto${n == 1 ? '' : 's'}';
  @override
  String get now => 'Ahora';
  @override
  String inMin(int m) => 'En $m min';
  @override
  String inHours(int h) => 'En $h h';
  @override
  String agoMin(int m) => 'Hace $m min';
  @override
  String agoHours(int h) => 'Hace $h h';
  @override
  List<String> get compass => const ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'];
  @override
  String get nearYou => 'Junto a ti';
  @override
  String fromYou(String dist, String dir) => '$dist al $dir de ti';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'Mensajería sin red';
  @override
  String get bootKeys => 'Claves Ed25519/X25519';
  @override
  String get bootPack => 'OG-Pack 1 (mezcla contextual)';
  @override
  String get bootReady => 'Listo';
  @override
  String get bootOn => 'Activo';
  @override
  String get bootSlogan => '¿Sin red? Sin problema.';
  @override
  String get startApp => 'Iniciar app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 Chats', '2 Mapa', '3 Malla', '4 Yo'];
  @override
  String get sosSemantic => 'Llamada de emergencia';
  @override
  String get sosReceived => 'Emergencia recibida';
  @override
  String get tap => 'Tocar';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contacto${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'Aún no hay contactos.';
  @override
  String get noContactsHint => 'Quedad en persona, abrid OffGrid los dos\ny añadíos en 3 malla.';
  @override
  String get whoNearby => '[ ¿Quién está cerca? ]';
  @override
  String get typing => 'Escribiendo ...';
  @override
  String get noMessage => 'Aún no hay mensajes';
  @override
  String chatWith(String name, int unread) => 'Chat con $name${unread > 0 ? ', $unread sin leer' : ''}';
  @override
  String get receiptLegend => '~ Esperando  > en camino  >> entregado  >>> leído  x no entregado';
  @override
  List<String> get receipts => const ['Esperando', 'En camino', 'Entregado', 'Leído', 'No entregado'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'No hay sensores disponibles';
  @override
  String get sendFailed => 'Error al enviar';
  @override
  String get stickerSem => 'Sticker';
  @override
  String get attachSem => 'Adjunto';
  @override
  String get messageHint => 'Escribe un mensaje...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars caracteres -> OG-Pack $packed b -> radio $air b';
  @override
  List<String> get stickerNames => const [
        'Saludo', 'Pulgar arriba', 'Gracias', 'Risa', 'Triste', 'Corazón', 'Abrazo', 'Me da igual', 'Cansado', 'Asombro', 'Genial', '¿Eh?', //
        'En camino', 'Tienda', 'Fuego', 'Comida', 'Agua', 'Café', 'Esperando', 'Casa', 'Coche', 'Bici', 'Por aquí', 'Montaña', //
        'Sol', 'Lluvia', 'Tormenta', 'Nieve', 'Noche', 'Árbol', 'Radio', 'Sin batería', 'Red', 'SOS', 'Primeros auxilios', 'Hasta pronto',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'Foto ASCII';
  @override
  String get position => '[*] posición';
  @override
  String get onMap => '> En el mapa';
  @override
  String get onMapSem => 'Mostrar en el mapa';
  @override
  String get meetTitle => '>> Punto de encuentro';
  @override
  String get noName => '(Sin nombre)';
  @override
  String get sensors => '[~] sensores';
  @override
  String get battery => 'Batería';
  @override
  String get pressure => 'Presión';
  @override
  String get altitude => 'Altitud';
  @override
  String get temperature => 'Temperatura';
  @override
  String get humidity => 'Humedad';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'Foto ${w}x$h · $levels niveles${color ? ' · Color' : ''}';
  @override
  String get unknownContent => '[Contenido que esta versión no conoce]';
  @override
  String get poll => '? Encuesta';
  @override
  String answerSem(String o) => 'Respuesta $o';
  @override
  String get tapToVote => 'Toca para votar';
  @override
  String votes(int n) => '$n voto${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ Parar ]';
  @override
  String get playSem => 'Reproducir mensaje de voz';
  @override
  String voiceInfo(String secs) => 'Voz $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  Emergencia', '[*] posición', '>> Encuentro', '?  Encuesta', '#  Foto', ')) voz', '~  Sensores'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'Encuesta';
  @override
  String get question => 'Pregunta';
  @override
  String answer(String letter) => 'Respuesta $letter';
  @override
  String get addAnswer => '+ Respuesta';
  @override
  String get meetHere => 'Punto de encuentro aquí';
  @override
  String get meetHint => 'Nombre, p. Ej. Puerta norte';
  @override
  String at(String time) => 'A las $time';
  @override
  String get photoAscii => 'Foto en ASCII';
  @override
  String get colorOn => 'Color sí';
  @override
  String get colorOff => 'Color no';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h caracteres · $bytes b por radio';
  @override
  String get photoBig => 'Grande: mejor por Bluetooth/WiFi';
  @override
  String get voiceTitle => 'Mensaje de voz';
  @override
  String get voiceIntro => 'Máx. 30 s · Codec2 1200 bit/s (150 b por segundo)';
  @override
  String recording(int secs) => '● Grabando  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b por radio';
  @override
  String get noMic => 'Sin acceso al micrófono';
  @override
  String get recStart => '[ Empezar a grabar ]';
  @override
  String get listen => '[ > Escuchar ]';
  @override
  String get photo => 'Foto';
  @override
  String get camera => '[ Cámara ]';
  @override
  String get gallery => '[ Galería ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[Posición]';
  @override
  String get sumMeet => '[Punto de encuentro]';
  @override
  String get sumPoll => '[Encuesta]';
  @override
  String get sumVote => '[Voto]';
  @override
  String get sumSensors => '[Sensores]';
  @override
  String get sumPhoto => 'Foto';
  @override
  String sumVoice(int secs) => '[Voz $secs s]';
  @override
  String get sumContent => '[Contenido]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> Mapa';
  @override
  String get loadingMap => 'Cargando mapa ...';
  @override
  String get zoomIn => 'Acercar';
  @override
  String get zoomOut => 'Alejar';
  @override
  String get toMe => 'A mi posición';
  @override
  String get meetDefault => 'Punto de encuentro';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! Emergencia';
  @override
  String get sosSendSem => 'Enviar emergencia, mantener pulsado';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'Enviado\n\nOtra vez:\nmantener';
  @override
  String get sentNoPos => 'Enviado a todos – sin posición (sin GPS)';
  @override
  String sentPos(String acc) => 'Enviado a todos · Posición ±$acc';
  @override
  String sosInNet(int n) => 'Emergencias en la red: $n';
  @override
  List<String> get sosCodes => const ['Ayuda', 'Herido', 'Médico', 'Perdido', 'Fuego', 'Agua/comida', 'Atrapado'];
  @override
  String get unknown => 'Desconocido';
  @override
  String get positionUnknown => 'Posición desconocida';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> Yo';
  @override
  String get name => 'Nombre';
  @override
  String get renameSem => 'Cambiar nombre';
  @override
  String logoInfo(String style, String v) => 'Logo: $style · V$v · 2 b, se envía una vez';
  @override
  String get logoStyle => 'Estilo de logo';
  @override
  List<String> get logoNames => const [
        'Orbe', 'Pulso', 'Cristal', 'Flor', 'Espiral', 'Muaré', //
        'Planeta', 'Ojo', 'Llama', 'Estrella', 'Ola', 'Panal',
      ];
  @override
  String get newVariant => '[ # Nueva variante ]';
  @override
  String get appearance => 'Apariencia';
  @override
  String accentSem(String n) => 'Color de acento $n';
  @override
  List<String> get accentNames => const ['Fósforo', 'Ámbar', 'Cian', 'Magenta', 'Hielo'];
  @override
  String get animation => 'Animación';
  @override
  String get scanlines => 'Líneas de escaneo';
  @override
  String get language => 'Idioma';
  @override
  String get languageAuto => 'Como el móvil';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'Radio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'Enviado: $frames paquetes ($sent) · guardado para otros: $stored';
  @override
  String get logTitle => 'Registro';
  @override
  String get searching => 'Buscando';
  @override
  String get nearbyHint => 'Otros móviles con OffGrid\naparecen aquí (Bluetooth activo o en la misma\nWiFi / punto de acceso, app abierta).';
  @override
  String get contactHint => 'Al añadir, comparad el código en ambos móviles. Si coincide, estáis conectados de verdad.\n'
      'Los dos tienen que añadirse. Después funciona también a través de otros móviles (malla).';
  @override
  String get addContact => '+ Contacto';
  @override
  String addTitle(String handle) => '> ¿Añadir a $handle?';
  @override
  String addBody(String fp, String name, String mine) => 'Comparad el código.\n'
      'En el otro móvil debe aparecer:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (tú)\n\n'
      'Si no coincide, es otra persona.';
  @override
  String get cancel => 'Cancelar';
  @override
  String get matches => 'Coincide';
  @override
  String get wifi => 'WiFi';
  @override
  String lastRate(String r) => 'Último $r';
  @override
  String get enduranceToggle => 'Modo resistencia';
  @override
  String get enduranceInfo => 'Radio más ahorrativa (busca y anuncia con menos frecuencia), sin animaciones, la app despierta menos. Los mensajes llegan algo más tarde. Para muchas horas sin corriente.';
  @override
  String get enduranceOn => 'Resistiendo';
  @override
  String get enduranceHint => 'Batería baja – ¿activar el modo resistencia?';
  @override
  String get switchOn => 'Activar';
  @override
  String wakesPerMin(int n) => 'Despertares: $n× por minuto';
  @override
  String loraState(int airtime, int queued, int held) => 'Módulo de radio conectado · tiempo de aire $airtime % usado · $queued mensajes en espera · $held guardados para ti';
  @override
  String get notOverLora => 'No va por LoRa – espera Bluetooth o WiFi';
  @override
  String get bigText => 'Letra grande (125 %)';
  @override
  String get normalCaseToggle => 'Mayúsculas y minúsculas';
  @override
  String get noWifi => 'Sin WiFi. Enciende un router o el punto de acceso\nde un móvil, ambos en la misma red.';
  @override
  String myAddress(String a) => 'Mi dirección  $a\n'
      'Los móviles en la misma WiFi se encuentran solos.\n'
      'Si no: introduce la dirección del otro móvil.';
  @override
  String get connect => 'Conectar';
  @override
  String get connected => 'Conectado';
  @override
  String get unreachable => 'No accesible. ¿misma WiFi? ¿dirección correcta?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'Activo', 'Apagado', 'No permitido', 'No disponible'];
  @override
  String status(String ble, String wifi, int near) => 'Bluetooth $ble$wifi · $near cerca';
  @override
  String get wifiNoNet => 'WiFi: sin red';
  @override
  String get wifiDirect => 'WiFi directo';
  @override
  String get mtInfo => 'Vincula una radio Meshtastic: SOS, "Estoy a salvo", búsqueda y mensajes cortos viajan también por la red Meshtastic, en un canal propio llamado "OffGrid". La app configura para ello un espacio de canal libre en la radio. Otras radios Meshtastic reenvían sin leer.';
  @override
  String get mtScan => '[ Buscar radios ]';
  @override
  String get mtStop => '[ Parar búsqueda ]';
  @override
  String get mtNone => 'Aún no se encontró ninguna radio. ¿Bluetooth activado en la radio?';
  @override
  String mtStatus(int state, String n, int s) => ['Desconectado', 'Conectando con $n ... (el PIN está en la pantalla, si no 123456)', 'Leyendo ajustes de $n ...', 'Conectado: $n · Canal OffGrid (espacio $s)', '$n: los 8 espacios de canal están ocupados. Libera uno en la app Meshtastic.'][state];
  @override
  String mtStats(int a, int b, int c) => 'Enviados $a · Recibidos $b · Frenados $c';
  @override
  String get mtForget => 'Desconectar';
  @override
  String logStarted(String h, String adv) => 'Iniciado como $h ($adv)';
  @override
  String logContact(String h) => 'Contacto: $h';
  @override
  String logHello(String h) => 'Hola de $h';
  @override
  String logSos(String h) => '!SOS de $h';
  @override
  String logConnecting(String n) => 'Conectando con $n';
  @override
  String logWifiConnecting(String a) => 'Conectando por WiFi con $a';
  @override
  String logWifiUnreachable(String a) => 'WiFi: $a no accesible';
  @override
  String logLink(int link, bool me, int chunk) => 'Enlace $link (${me ? 'yo' : 'el otro'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'Enlace $link cerrado';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> Configuración';
  @override
  String get yourName => 'Tu nombre';
  @override
  String get nameHint => 'P. ej. Ana';
  @override
  String get done => '[ Listo ]';
  @override
  String get viewDots => 'Puntos';
  @override
  String get viewAscii => 'ASCII';
  @override
  String get contrast => 'Contraste';
  @override
  String get brightness => 'Brillo';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Frases de emergencia';
  @override
  String get phraseHint => 'Llega en el idioma de quien lo lee';
  @override
  List<String> get phraseCats => const ['Situación', 'Necesito', 'Salud', 'Peligro', 'Respuesta'];
  @override
  String get phraseUnknown => 'Frase';
  @override
  String phrasePicked(int n, int b) => '$n/8 elegidas · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'Estoy bien',
        2: 'Somos # personas',
        3: '# Heridos',
        4: '# Niños con nosotros',
        5: 'Necesito ayuda',
        6: 'Me quedo aquí',
        7: 'Seguimos adelante',
        8: 'Voy hacia ti',
        9: 'Espero en el punto de encuentro',
        10: 'Batería al # %',
        11: 'Atrapado, no puedo salir',
        12: 'Perdí a mi grupo',
        20: 'Necesitamos agua',
        21: 'Necesitamos comida',
        22: 'Necesitamos medicinas',
        23: 'Necesitamos un médico',
        24: 'Necesitamos refugio',
        25: 'Necesitamos mantas, ropa de abrigo',
        26: 'Necesitamos electricidad para cargar',
        27: 'Necesitamos transporte',
        28: 'Necesitamos comida para bebé, pañales',
        40: 'Hemorragia fuerte',
        41: 'Hueso roto',
        42: 'Dificultad para respirar',
        43: 'Alguien está inconsciente',
        44: 'Hay una embarazada',
        45: 'Necesita medicación diaria (p. Ej. Insulina)',
        46: 'Quemaduras',
        60: 'Fuego',
        61: 'El agua sube',
        62: 'Peligro de derrumbe',
        63: 'Calle cortada',
        64: 'Olor a gas',
        65: 'Disparos o combates cerca',
        66: 'No vengan aquí',
        67: 'Agua no potable',
        80: 'Sí',
        81: 'No',
        82: 'Entendido',
        83: 'La ayuda está en camino',
        84: 'Llego en # minutos',
        85: '¿Dónde estás?',
        86: 'Quédate donde estás',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'A salvo';
  @override
  String get seekTag => 'Búsqueda';
  @override
  List<String> get notfallTabs => const ['SOS', 'A salvo', 'Personas', 'Localizar'];
  @override
  String get safeTitle => 'Estoy a salvo';
  @override
  String get safeInfo => 'Llega abiertamente a todos, infalsificable. Quien busque tu nombre lo encontrará, también más tarde. Posición solo aproximada y solo si quieres.';
  @override
  List<String> get safeStatus => const ['A salvo', 'Herido leve', 'En un refugio', 'Salgo de la zona', 'Necesito ayuda, no urgente'];
  @override
  String get safePeople => 'Personas';
  @override
  String safePeopleN(int n) => n == 0 ? 'Solo' : n == 1 ? '1 Persona' : '$n personas';
  @override
  String get safeName => 'Nombre con el que te buscan';
  @override
  String get safeWithPos => 'Enviar posición (~1 km)';
  @override
  String get safeSend => '[ actualizar / enviar estado ]';
  @override
  String safeSent(String t) => 'Enviado · $t. Enviarlo de nuevo lo reemplaza.';
  @override
  String get seekHint => 'Buscar un nombre';
  @override
  String get seekSend => '[ Buscar en la malla ]';
  @override
  String seekSent(String q) => 'Búsqueda de "$q" enviada. Las respuestas aparecen aquí.';
  @override
  String get seekTooShort => 'Al menos 2 caracteres';
  @override
  String safeInNet(int n) => 'Avisos en la malla ($n)';
  @override
  String seekingYou(String q) => 'Alguien te busca ("$q")';
  @override
  String get seekingYouAct => 'Toca: enviar "Estoy a salvo"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'Mensajería sin red. Este teléfono comparte la app, sin internet.';
  @override
  String get webGetApk => '[ Descargar la app para Android ]';
  @override
  String get webApkHint => 'Luego ábrela y permite "Instalar apps desconocidas".';
  @override
  String get webOpenBrowser => '[ Unirse ahora en el navegador ]';
  @override
  String get webBrowserHint => 'Para iPhone y todos los demás: mensajes, SOS, "Estoy a salvo", búsqueda. Sin instalar, unos 250 KB.';
  @override
  String get webNothing => 'Ahora no hay nada que descargar aquí.';
  @override
  String get guestTitle => 'Acceso de emergencia';
  @override
  String get guestIntro => 'Estás conectado a la malla OffGrid a través de un teléfono cercano, sin internet. Deja esta página abierta.';
  @override
  String get guestYourName => 'Tu nombre (así te encuentran)';
  @override
  String get guestStart => '[ Empezar ]';
  @override
  String get guestConnecting => 'Conectando …';
  @override
  String guestConnected(String a) => 'Conectado vía $a';
  @override
  String get guestLost => 'Conexión perdida, reintentando …';
  @override
  String get guestWaiting => 'Esperando al teléfono …';
  @override
  String guestChatWith(String a) => 'Mensajes con $a';
  @override
  String get guestWrite => 'Mensaje';
  @override
  String get guestTabChat => 'Chat';
  @override
  String get guestNoGps => 'Aquí el navegador no tiene GPS. Di en el chat dónde estás.';
  @override
  String get guestSosIdle => 'S O S\n\nToca';
  @override
  String get guestSosArmed => 'Toca otra vez:\nSOS a todos';
  @override
  String get shareInfo => 'Sin internet: otros teléfonos cargan la app desde este. Android recibe la app completa, iPhone y los demás una página de emergencia ligera en el navegador.';
  @override
  String get shareHotspot => '[ Crear WiFi propio ]';
  @override
  String get shareNoNet => 'Sin WiFi. Crea un WiFi propio o activa el punto de acceso en ajustes.';
  @override
  String shareStats(int a, int b, int c) => 'Cargado: app $a× · Navegador $b× · Invitados conectados: $c';
  @override
  String shareHotspotFailed(String a) => 'El WiFi propio no funciona ($a). Activa el punto de acceso en ajustes.';
  @override
  String get shareOwnWifi => 'O todos en el mismo WiFi / punto de acceso:';
  @override
  String get buriedBtn => '[ Modo atrapado ]';
  @override
  String get buriedHint => '¿Atrapado? Envía señal de vida durante días, ahorra batería.';
  @override
  String get buriedTitle => 'ATRAPADO';
  @override
  String get buriedBeacon => 'Envía señales de vida por BLE durante días';
  @override
  String buriedBattery(int pct, String left) => 'Batería: $pct% · Dura ~$left';
  @override
  String get buriedNoBattery => 'Batería: desconocida';
  @override
  String duration(int d, int h) => d > 1 ? '$d días $h h' : d == 1 ? '1 día $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['Golpea en vez de gritar: ahorra fuerzas', 'Protege boca y nariz del polvo', 'Mantén el móvil caliente junto al cuerpo', '¿Oyes a rescatistas? Golpea, luego llama'];
  @override
  String get buriedSendNow => '[ Enviar SOS ahora ]';
  @override
  String get buriedStop => '[ terminar: mantener pulsado (3s) ]';
  @override
  String sosRepeats(int n) => '$n× llamado';
  @override
  String logBuriedOn(String adv) => 'Modo atrapado activo ($adv)';
  @override
  String get logBuriedOff => 'Modo atrapado inactivo';
  @override
  String logBuriedSeen(String n, int rssi) => '!! Persona atrapada cerca: $n ($rssi dBm)';
  @override
  String get searchTitle => 'Modo de búsqueda';
  @override
  String get searchInfo => 'Muestra móviles atrapados cerca. Camina despacio, sostén el móvil quieto: cuanto más fuerte la señal, más cerca. Bluetooth busca rápido y gasta más batería.';
  @override
  String get searchSoundOn => '[ Sonido: sí ]';
  @override
  String get searchSoundOff => '[ Sonido: no ]';
  @override
  String get searchNone => 'Aún ningún móvil atrapado al alcance (Bluetooth llega a unos 10–30 m, menos entre escombros).';
  @override
  String get searchWarmer => 'Más cerca ++';
  @override
  String get searchColder => 'Más lejos --';
  @override
  String get searchSteady => 'Igual';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'Hace $s s';
  @override
  String get searchFoundBtn => '[ marcar como encontrado ]';
  @override
  String searchFoundBy(String who, String at) => 'Encontrado por $who · $at';
  @override
  String logFound(String a, String b) => 'Encontrado: $a (por $b)';
  @override
  String get protectTitle => 'Protección de radio';
  @override
  List<String> get protectModes => const ['Normal', 'Discreto', 'Invisible'];
  @override
  String get protectWarn => 'Con honestidad: toda radio se puede localizar. Incluso "Invisible" emite en cuanto escribes o te conectas.';
  @override
  String get wipeBtn => '[ borrar todo: mantener (3s) ]';
  @override
  String get wipeInfo => 'Borra al instante clave, contactos, chats y ajustes. No se puede deshacer.';
  @override
  String logProtect(String m) => 'Modo protegido: $m';
  @override
  List<String> get markKinds => const ['Agua', 'Comida', 'Refugio', 'Médico', 'Luz/cargar', 'Red', 'Punto de encuentro', 'Peligro', 'Cortado', 'Fuego', 'Inundado', 'Derrumbe'];
  @override
  String get markHint => 'Mantener pulsado: marcar un punto\n(+ agua, ! peligro, punto de reunión)';
  @override
  String get markAddTitle => 'Añadir punto aquí – visible para todos:';
  @override
  String markSent(String k) => '"$k" enviado';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'Confirmado por $yes${known > 0 ? ' · $known ${known == 1 ? 'contacto' : 'contactos'}' : ''}${no > 0 ? ' · $no: ya no es cierto' : ''} · Último $ago';
  @override
  String markLeft(String d) => 'Válido $d más';
  @override
  String get markYes => '[ Es cierto ]';
  @override
  String get markNo => '[ Ya no ]';
  @override
  String get bgInfo => 'Si no, Android cierra la app en segundo plano al cabo de un rato. Así OffGrid muestra una notificación fija y sigue reenviando mensajes, aunque la app esté cerrada. Gasta algo de batería.';
  @override
  String bgText(int n) => 'Transmitiendo en segundo plano · $n cerca';
  @override
  String get bgBuried => 'Modo atrapado: enviando señales de vida';
  @override
  String get protectBlink => 'Visible un momento cada 60 s';
  @override
  String get calcTitle => 'Calculadora';
  @override
  String get calcBtn => '[ camuflaje: modo calculadora ]';
  @override
  String get calcInfo => 'La app parece entonces una calculadora (calcula de verdad) y sigue transmitiendo. Para volver: teclea el código y pulsa =. La calculadora sigue tras reiniciar hasta que llegue el código. Mientras tanto no hay avisos de mensajes nuevos ni de llamadas de emergencia.';
  @override
  String get calcCodeHint => 'Código (4–8 cifras)';
  @override
  String get calcStart => '[ Iniciar ]';
  @override
  String get calcBadCode => 'El código necesita 4–8 cifras';

  @override
  List<String> get radioIssues => const ['El Bluetooth está apagado – no se pueden enviar mensajes', 'OffGrid no puede usar Bluetooth – no se pueden enviar mensajes', 'Este dispositivo no tiene Bluetooth – los mensajes solo van por WiFi', 'Este navegador no tiene Bluetooth – USA Chrome o edge, o el WiFi de un móvil OffGrid', 'Conecta el navegador por Bluetooth a un móvil OffGrid o un módulo LoRa cercano'];

  @override
  List<String> get radioFixes => const ['Activar', 'Permitir', '', '', 'Conectar'];

  @override
  String get sosWaiting => 'S O S\n\nEsperando\nconexión';

  @override
  String sosQueued(String? acc) => "Aún no enviado: ningún dispositivo al alcance. Tu SOS saldrá automáticamente en cuanto haya uno cerca${acc == null ? ' (sin posición)' : ' · Posición ±$acc'}";

  @override
  String get startFailed => 'OffGrid no pudo iniciarse. Cierra y vuelve a abrir la app; si no funciona, reinstálala.';

  @override
  String sosHeard(int n) => n == 0 ? 'Aún no se muestra en ningún otro dispositivo' : 'Mostrado en $n dispositivo${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n en camino';

  @override
  String sosEta(int m) => 'Aprox. $m min';

  @override
  String get sosEtaNone => 'Sin hora';

  @override
  String sosBattery(int b) => 'Batería $b %';

  @override
  String get sosRepeatInfo => 'Se repite cada 5 min con posición y batería hasta que lo termines';

  @override
  String get sosEnd => 'Terminar SOS';

  @override
  String get sosEndHint => 'Envía a todos el fin de alarma («Estoy a salvo»)';

  @override
  String sosEnded(String time) => 'Fin de alarma $time · A salvo';

  @override
  String get sosComeBtn => 'Voy';

  @override
  String get sosComeChange => 'Cambiar hora';

  @override
  String get sosReplyBtn => 'Responder';

  @override
  String get sosMapBtn => 'Mapa';

  @override
  String get sosComeTitle => '¿Cuándo llegas? Todos ven que vas.';

  @override
  String get sosComeWithPos => 'Enviar también mi ubicación';

  @override
  String sosYouComing(String eta) => 'Vas en camino · $eta';

  @override
  String get sosContactNote => 'De un SOS · No verificado · Desaparece 72 h después del fin de alarma';

  @override
  String get sosContactKeep => 'Conservar';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'Por paquete: cabecera 10 b · pista 2 b · suma de control 16 b';
  @override
  String logoShort(String style) => 'Logo: $style';
  @override
  String get encrypted => 'cifrado';
  @override
  String get techToggle => 'Datos técnicos';
  @override
  String get techTitle => 'Técnica';
  @override
  String get helpTitle => 'Ayuda';
  @override
  Map<String, String> get help => const {
        'Hop': 'Un salto de móvil a móvil. "2 hops" significa que el mensaje pasó por otros dos móviles.',
        'Malla': 'La red de todos los móviles cercanos. Cada uno reenvía mensajes, también para desconocidos: así funciona sin internet ni red móvil.',
        'Cifrado': 'Solo vosotros dos podéis leer el mensaje, ni siquiera los móviles intermedios.',
        'Infalsificable': 'Cada mensaje lleva una firma digital. Nadie puede enviar nada en tu nombre ni cambiarlo.',
        'LoRa': 'Radio a varios kilómetros con un pequeño aparato extra. Muy lenta: solo texto, sin fotos ni voz.',
        'Tiempo de aire': 'Las radios solo pueden emitir parte del tiempo. El número muestra cuánto usa ahora el aparato LoRa.',
        'OG-Pack': 'La app comprime el texto antes de enviarlo, para que pase más rápido por la radio.',
        'Byte (b)': 'Medida de tamaño. Cuantos menos bytes, más rápido llega un mensaje.',
        'Entrega': '~ Esperando: aún en tu móvil. > En camino: otro aparato lo lleva. >> Entregado: en el móvil del destinatario. >>> Leído: abierto (si lo comparte). x No entregado: abandonado tras 24 h. Toca un mensaje para ver su recorrido.',
        'Internet': 'Si el móvil tiene wifi o datos, los mensajes van además por relés públicos (intermediarios en internet). Se guardan hasta 24 h por si el destinatario no está conectado. Las llamadas de emergencia llegan también a todos en la zona.',
        'Grupo': 'Hasta 16 personas con una clave común. Cualquier miembro puede invitar; los admins pueden quitar. Tu móvil recupera de los demás los mensajes perdidos de los últimos 7 días.',
        'Mapas': 'Calles, caminos y lugares para cuando no hay red, por niveles: alrededores (también edificios, tiendas y paradas), región (todas las calles y caminos con nombre), país (todas las calles), aproximado. Se cargan vía OpenFreeMap (OpenStreetMap), por defecto solo con wifi. Puedes pasar los mapas cargados a móviles cercanos.',
        'Enlace de contacto': 'Permite que alguien te añada sin veros: con un enlace por otra app o con un código QR. Contiene tu nombre y tu clave pública. Un enlace nuevo anula el anterior.',
        'Borrado automático': 'Los mensajes desaparecen tras el tiempo elegido en todos los móviles del chat. Para quien envía corre desde el envío; para quien recibe, desde la lectura.',
        'Copia': 'Un archivo cifrado con tu identidad, tus contactos y tus chats. Con él te cambias a un móvil nuevo.',
      };
  @override
  List<String> get strengthWords => const ['débil', 'media', 'fuerte'];
  @override
  String signal(String word) => 'Señal $word';
  @override
  String peilTarget(String who) => 'Señal: $who';
  @override
  String get peilStart => 'Sostén el móvil delante del pecho y gira despacio una vuelta completa (unos 20 s). Tu cuerpo tapa la señal por detrás: así la app encuentra la dirección.';
  @override
  String get peilStartBtn => '[ Buscar dirección ]';
  @override
  String peilTurning(int deg) => 'Sigue girando despacio … $deg° de 360°';
  @override
  String get peilUnclear => 'Sin dirección clara: la señal es igual de fuerte alrededor. Avanza unos metros y vuelve a girar.';
  @override
  String get peilGo => 'Camina despacio hacia donde apunta la flecha. Si la señal baja claramente, la app te avisa.';
  @override
  String get peilRecheck => 'La señal se debilita. Detente y vuelve a comprobar la dirección.';
  @override
  String get peilAgainBtn => '[ Girar otra vez ]';
  @override
  String get peilNear => 'Muy cerca: busca despacio, llama, golpea, escucha.';
  @override
  String get peilNoCompass => 'Este aparato no tiene brújula: sigue la señal, más fuerte es más cerca.';
  @override
  String get peilPick => '[ Seguir ]';
  @override
  String get peilSem => 'Flecha de dirección';
  @override
  String get waitNoOne => 'Aún no hay ningún móvil al alcance. Acércate a otros o sube más alto: el mensaje sale solo.';
  @override
  String longWay(String name) => 'Aún no ha llegado. La red lo sigue llevando hasta 24 h, hasta que $name esté al alcance.';
  @override
  String failedInfo(String name) => 'No se pudo llegar a $name en 24 h.';
  @override
  String get resendBtn => '[ Enviar de nuevo ]';
  @override
  String get receiptTitle => 'Entrega';
  @override
  String get receiptSentAt => 'Enviado';
  @override
  String get lageTitle => 'Situación';
  @override
  String lageLink(int n) => n == 0 ? 'Nadie al alcance – los mensajes esperan' : n == 1 ? '1 móvil cerca' : '$n móviles cerca';
  @override
  String lageSos(int n) => n == 0 ? 'Ninguna llamada de emergencia cerca' : n == 1 ? '1 llamada de emergencia cerca · toca' : '$n llamadas de emergencia cerca · toca';
  @override
  String lageOk(int n) => '$n a salvo';
  @override
  String lageHelp(int n) => n == 1 ? '1 necesita ayuda' : '$n necesitan ayuda';
  @override
  String lageNone(int n) => '$n sin noticias';
  @override
  String get lagePeople => 'Mi gente';
  @override
  String get lageNoNews => 'Sin noticias';
  @override
  String lageLastHeard(String time) => 'última señal $time';
  @override
  String lageSafeDone(String time) => 'A salvo desde $time · cambiar';
  @override
  String get lageConnected => 'Conectado';
  @override
  String get netTitle => 'Internet';
  @override
  String get netToggle => 'Usar internet';
  @override
  String get netMobileToggle => 'Fotos y voz también por datos móviles';
  @override
  String get netInfo => 'Si el móvil tiene internet, los mensajes viajan además por relés públicos – cifrados, incluso a contactos lejanos. El relé no ve lo que escribes. Pero sí ve tu dirección IP y la zona aproximada, y puede saber qué dispositivos se escriben. Sin internet todo sigue por radio.';
  @override
  String get netProtectOff => 'En el modo de protección silencioso e invisible, internet queda apagado.';
  @override
  String netLine(int up, int total) => up == 0 ? 'Internet: ningún relé disponible' : 'Internet: $up de $total relés conectados';
  @override
  String get netLineOff => 'Internet apagado';
  @override
  List<String> get relayStates => const ['apagado', 'conectando', 'conectado', 'con fallos'];
  @override
  String get logNetOn => 'Internet encendido';
  @override
  String get logNetOff => 'Internet apagado';
  @override
  String logNet(int up, int total) => 'Internet: $up/$total relés';
  @override
  String get groupTag => 'grupo';
  @override
  String get groupInvite => 'Invitación a un grupo';
  @override
  String members(int n) => n == 1 ? '1 miembro' : '$n miembros';
  @override
  String get groupOpen => 'Abrir';
  @override
  String get groupJoin => 'Unirse';
  @override
  String logGroupRemoved(String who) => '$who te ha quitado de un grupo';
  @override
  String get newGroup => 'Nuevo grupo';
  @override
  String get groupName => 'Nombre del grupo';
  @override
  String get groupInviteWho => '¿A quién invitar?';
  @override
  String get groupCreate => 'Crear';
  @override
  String get groupAdmin => 'Admin';
  @override
  String get groupInviteBtn => 'Invitar';
  @override
  String get groupLeave => 'Salir';
  @override
  String groupLeaveAsk(String name) => '¿Salir de «$name»? El historial se borrará en este móvil.';
  @override
  String get makeAdmin => 'Hacer admin';
  @override
  String get removeMember => 'Quitar';
  @override
  String removeAsk(String who) => '¿Quitar a $who del grupo? Todos los demás reciben una clave nueva.';
  @override
  String get groupRemovedNote => 'Ya no estás en este grupo.';
  @override
  String get deleteChat => 'Borrar chat';
  @override
  String groupDelivered(int d, int n) => 'ha llegado a $d de $n';
  @override
  String groupRead(int r, int n) => 'leído por $r de $n';
  @override
  String get receiptNotYet => 'todavía no';
  @override
  String get groupFull => 'El grupo está lleno (16).';
  @override
  String get groupNearbyHint => '¿Aún no es contacto? Aquí puedes añadir a quien esté cerca; antes compara el código.';
  @override
  String groupInvited(String who) => 'Invitación enviada a $who';
  @override
  String get groupNoContacts => 'Todos los contactos ya están dentro.';
  @override
  String get groupCatchUp => 'Tu móvil recupera de los demás miembros los mensajes perdidos de los últimos 7 días.';
  @override
  String get groupInfoSem => 'Miembros y ajustes del grupo';
  @override
  String get iosHint => 'iPhone: lo más fiable es con la app abierta. En segundo plano encuentra mal otros iPhone; los Android, sí.';
  @override
  String get mapsInfo => 'Calles, caminos y lugares para cuando no hay red. Datos del mapa © colaboradores de OpenStreetMap, cargados vía OpenFreeMap.';
  @override
  String get mapsNoWeb => 'Cargar mapas solo funciona en la app, no en el navegador.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB de descarga · ~$kept MB en el móvil';
  @override
  String get mapsWhere => '[ GPS: ¿Dónde estoy? ]';
  @override
  String stageArea(String town) => 'Alrededores de $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'todo: edificios, nombres de calles, tiendas, paradas', 'state': 'todas las calles y caminos con nombre', 'country': 'todas las calles, muchos caminos, lugares', 'coarse': 'aproximado: autopistas y ciudades'};
  @override
  Map<String, String> get stageNames => const {'area': 'alrededores', 'state': 'región', 'country': 'país', 'coarse': 'aproximado'};
  @override
  String get mapsNoGps => 'Sin GPS. Elige países:';
  @override
  Map<String, String> get continents => const {'africa': 'África', 'antarctica': 'Antártida', 'asia': 'Asia', 'europe': 'Europa', 'northamerica': 'América del Norte', 'oceania': 'Oceanía', 'seas': 'Mares', 'southamerica': 'América del Sur'};
  @override
  String stageCoarse(String continent) => 'Elegir países de $continent …';
  @override
  String get mapsAll => 'todos';
  @override
  String mapsLoadBtn(int mb) => '[ Cargar · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'Sin wifi: se carga en cuanto haya wifi (o permite datos móviles abajo).';
  @override
  String get mapsPrivacy => 'Al cargar, OpenFreeMap ve qué zona cargas, como con cualquier mapa en línea. Nada más sale del móvil.';
  @override
  String get mapsNone => 'Aún no hay ningún mapa cargado. El mapa base (países, costas, regiones) siempre está incluido.';
  @override
  String get mapsNewHead => 'Cargar mapa';
  @override
  Map<String, String> get jobStates => const {'running': 'cargando', 'waitwifi': 'esperando wifi', 'waitnet': 'esperando internet', 'paused': 'en pausa', 'failed': 'error al cargar: inténtalo más tarde'};
  @override
  String get mapsPause => '[ Pausar ]';
  @override
  String get mapsResume => '[ Seguir ]';
  @override
  String get mapsCancel => '[ Cancelar ]';
  @override
  String mapsStand(String date) => 'Datos del $date';
  @override
  String get mapsSend => '[ Pasar ]';
  @override
  String get mapsRefresh => '[ Actualizar ]';
  @override
  String get mapsDelete => '[ Borrar ]';
  @override
  String get mapsNearbyInfo => 'Un móvil cercano toca “Pasar” en un mapa. Tenéis que estar en el mismo wifi o en su punto de acceso (Ajustes > Compartir app).';
  @override
  String get mapsSearch => '[ Buscar ]';
  @override
  String get mapsSearching => '[ Buscando … ]';
  @override
  String get mapsNoneNearby => 'No se encontraron mapas. ¿Estáis en el mismo wifi?';
  @override
  String get mapsGet => '[ Cargar ]';
  @override
  String get mapsGot => 'cargado';
  @override
  String get mapsSendTitle => 'Pasar mapa';
  @override
  String get mapsSendInfo => 'El mapa ya está compartido. El otro móvil tiene que estar en el mismo wifi o en tu punto de acceso (Ajustes > Compartir app). Allí: Ajustes > Mapas sin conexión > De móviles cercanos > Buscar.';
  @override
  String get mapsStop => '[ Listo ]';
  @override
  String statusPeers(int n) => '$n Peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'Batería: $p%';
  @override
  String get notfallTitle => 'Emergencia y SOS';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'Primer inicio';
  @override
  String get sosHold => 'Mantener pulsado (3s)';
  @override
  String get sosHoldSub => 'Envía SOS con GPS a todos';
  @override
  String get quickTitle => 'Mensaje rápido (1 byte / multi-lang)';
  @override
  String get rescueBtn => 'Modo rescate';
  @override
  String modeActive(String m) => 'Modo $m activo:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'Segundo plano y batería';
  @override
  String get pageLora => 'LoRa & Meshtastic';
  @override
  String get pageShare => 'Compartir sin red';
  @override
  String get pageContact => 'Contacto y claves';
  @override
  String get pageMaps => 'Mapas sin conexión';
  @override
  String get pageMesh => 'Mesh y nodos';
  @override
  String get pageSafe => 'A salvo y buscar';
  @override
  String get pageSearch => 'Localizar (rescate)';
  @override
  String get transports => 'Transports';
  @override
  String meshLine(int n, int h) => 'Peers cerca: $n · saltos activos: 1-$h';
  @override
  String get peersTitle => 'Peers cerca';
  @override
  String get relayTitle => 'Mesh Relay Status';
  @override
  String get relayOn => 'Active';
  @override
  String get relayOff => 'Off';
  @override
  String relayInfo(int n, int k) => 'Enviados: $n paq. · en búfer: $k';
  @override
  String get meshLegend => '=== directo · ··· a través de otros';
  @override
  String get safeSection => 'Enviar mensaje de estado';
  @override
  String get seekSection => 'Buscar personas en la red';
  @override
  String get seekLabel => 'Buscar:';
  @override
  String get nameLabel => 'Nombre:';
  @override
  String get inputLabel => 'Entrada:';
  @override
  String get statusLabel => 'Estado:';
  @override
  String get statusNone => 'Aún sin informe';
  @override
  String get peopleCount => 'Personas:';
  @override
  String get buriedActive => 'Modo sepultado activo';
  @override
  String get buriedCall => 'SOS:';
  @override
  String buriedCallInfo(int n, String at) => 'enviado $n× · siguiente $at';
  @override
  String get buriedEnergy => 'Batería y energía';
  @override
  String get buriedEco => '[ pantalla oscura · radio reducida ]';
  @override
  String get tipsTitle => 'Consejos:';
  @override
  String get searchShort => 'Localizar: móviles sepultados cerca';
  @override
  String get signalLabel => 'Señal';
  @override
  String get distLabel => 'Distancia';
  @override
  String get trendLabel => 'Tendencia';
  @override
  String get detectedTitle => 'Llamadas detectadas';
  @override
  String get setupWelcome => 'Bienvenido a OffGrid - mesh messenger';
  @override
  String get langHead => 'Idioma / Language';
  @override
  String get nameHead => 'Tu nombre y alias';
  @override
  String get keyLine => 'Generando clave...';
  @override
  String get logoLine => 'Estilo de logo:';
  @override
  String get mapHead => '¿Cargar un mapa sin conexión?';
  @override
  String get finish => 'Listo y empezar';
  @override
  String get mapsSource => 'Fuente: OpenStreetMap vía OpenFreeMap';
  @override
  String get sizeLabel => 'Tamaño:';
  @override
  String get installed => 'Instalado [ok]';
  @override
  String get ready => 'Listo';
  @override
  String get mapTransfer => 'Transferencia de mapas (mesh)';
  @override
  String get wifiOnly => 'Descargar solo con wifi (no móvil)';
  @override
  String get shareLead => '¿Sin internet? Pasa la app directamente:';
  @override
  String get shareStart => '[ empezar a compartir ]';
  @override
  String get shareStep1 => '1. Conectar al wifi';
  @override
  String get shareStep2 => '2. Abrir en el navegador';
  @override
  String shareNet(String s) => 'Red: $s';
  @override
  String sharePass(String s) => 'Contraseña: $s';
  @override
  String get guestHead => 'Acceso de invitado (og-web)';
  @override
  String get fpLabel => 'Huella (Ed25519):';
  @override
  String get fpCheck => '[ comprobar huella ]';
  @override
  String fpCompare(String mine) => 'Comparad los códigos en ambos móviles. El otro debe mostrar este código. Tu código: $mine';
  @override
  String get verified => '[x] VERIFICADO';
  @override
  String get unverified => '[!] SIN VERIFICAR';
  @override
  String get verifyBtn => '[✓ confirmar: en persona]';
  @override
  String get cryptoTitle => 'Datos criptográficos:';
  @override
  String get cryptoInfo => 'Intercambio X25519: activo\nChaCha20-Poly1305: extremo a extremo';
  @override
  String get radioModule => 'External Radio Module';
  @override
  String get noModule => 'Ningún módulo LoRa conectado';
  @override
  String get outdated => 'Versión antigua, actualiza la app';
  @override
  String loraRows(int air, int queued, int held) => 'Tiempo de emisión: $air %\nCola: $queued paq.\nGuardados: $held paq.';
  @override
  String get bridgeTitle => 'Meshtastic Bridge';
  @override
  String get trafficTitle => 'Radio Traffic & Telemetry';
  @override
  String trafficInfo(int n, String b) => 'Enviados: $n paq. · $b';
  @override
  String get bgService => 'Background Service';
  @override
  String get batteryTitle => 'Battery & Endurance';
  @override
  String get batteryLevel => 'Batería';
  @override
  String get queueTitle => 'Packet Queue Summary';
  @override
  String queueInfo(int k) => 'Búfer: $k paq. (válido 24h)';
  @override
  String get queuePrio => 'Prioridad:';
  @override
  String get queueOrder => ' > texto > resto';
  @override
  String get langSelector => 'Language Selector';
  @override
  String get voiceBox => 'Voice Codec2 & Audio';
  @override
  String get voiceBoxInfo => 'Códec: Codec2 (150 byte/s)\nBitrate: 1200 bps\nDuración máx.: 30 s';
  @override
  String get logoPicker => 'Sticker & Logo Picker';
  @override
  String get activeLogo => 'Logo activo:';
  @override
  List<List<String>> get protectPoints => const [['Otros cerca pueden verte.', 'Reenvía mensajes del mesh.', 'Confirma recepción y lectura.'], ['Pasivo, no se anuncia.', 'Reenvía mensajes del mesh.', 'Sin confirmación de lectura.'], ['Solo recibe, no se anuncia.', 'No reenvía nada.', 'Tu nombre queda oculto.']];
  @override
  List<String> get guestPoints => const ['Android descarga la .apk directamente', 'iOS/navegador funciona en la web', 'Nodo mesh completo vía WebAssembly'];
  @override
  String get quickSend => '[ Enviar a contacto ]';
  @override
  String get quickTo => '¿A quién?';
  @override
  String quickSent(String who) => 'Mensaje rápido enviado a $who';
  @override
  String get sosKind => 'Tipo de emergencia';
  @override
  String get activeTag => '(activo)';
  @override
  String get foundLabel => 'Encontrado:';
  @override
  String get bgPause => '[ Pausar segundo plano ]';
  @override
  String get bgResume => '[ Iniciar segundo plano ]';
  @override
  String queueWaiting(int n) => 'Pendientes de envío: $n';
  @override
  String get audioTest => 'Prueba de audio:';
  @override
  String get playTest => 'Probar';
  @override
  String get photoQuality => 'Photo & ASCII Quality';
  @override
  String get resolution => 'Columnas:';
  @override
  String get rendering => 'Vista:';
  @override
  String get moduleHint => 'Un módulo con firmware OffGrid (Heltec V3, XIAO S3) se conecta solo por Bluetooth.';
  @override
  String get wipeChat => '[ Borrado rápido: destruir chat (3s) ]';

  @override
  String get blocked => 'bloqueado';

  @override
  String get blockedNote => 'Bloqueado: los mensajes privados no llegan, los SOS sí.';

  @override
  String get unblock => 'Permitir';

  @override
  String get deleteContact => '[ Eliminar contacto (3s) ]';

  @override
  String get blockContact => '[ Bloquear contacto (3s) ]';

  @override
  String get unblockContact => '[ Desbloquear contacto (3s) ]';
  @override
  String get youHere => 'Estás aquí';
  @override
  String get pageLink => 'Enlace de contacto';
  @override
  String get linkLead => 'Para encontraros sin veros en persona: envía tu enlace por otra app o deja que escaneen tu código.';
  @override
  String get linkMine => 'Mi enlace';
  @override
  String get linkMineInfo => 'Quien tenga este enlace puede escribirte. Dáselo solo a quien deba tenerlo.';
  @override
  String get linkShare => '[ Compartir enlace ]';
  @override
  String get linkCopy => '[ Copiar enlace ]';
  @override
  String get copied => 'Copiado.';
  @override
  String linkShareText(String url) => 'Mi contacto en OffGrid: $url';
  @override
  String get linkAdd => 'Añadir un contacto';
  @override
  String get linkPasteHint => 'Pega aquí el enlace';
  @override
  String get linkAddBtn => '[ Añadir ]';
  @override
  String get linkScan => '[ Fotografiar un código QR ]';
  @override
  String get linkPic => '[ Código QR de una imagen ]';
  @override
  String get linkBad => 'No es un enlace de contacto completo. Cópialo entero otra vez.';
  @override
  String get linkNoQr => 'No se reconoce ningún código QR. Acércate y mantén el móvil quieto.';
  @override
  String get linkOwn => 'Es tu propio enlace.';
  @override
  String linkKnown(String who) => '$who ya es tu contacto.';
  @override
  String linkAddBody(String fp) => 'Código: $fp\n\nUn enlace puede ser cambiado por el camino. Solo es seguro cuando comparéis vuestros códigos, por ejemplo por teléfono.';
  @override
  String get linkNetOff => 'Internet está apagado en "Yo". Tu contacto solo sabrá de ti cuando estéis conectados por radio.';
  @override
  String get linkWaits => 'Espera respuesta';
  @override
  String get linkWaitNote => 'Espera respuesta. Tu contacto te verá en cuanto su móvil esté accesible.';
  @override
  String get linkUsed => 'Usó tu enlace de contacto';
  @override
  String get linkUsedNote => 'Usó tu enlace de contacto · No verificado';
  @override
  String get linkRenew => '[ Crear un enlace nuevo (3s) ]';
  @override
  String get linkRenewInfo => 'El enlace antiguo deja de funcionar. Tus contactos se quedan.';
  @override
  String get linkRenewed => 'Enlace nuevo. El antiguo ya no vale.';
  @override
  String get block => 'Bloquear';
  @override
  String get msgMenu => 'Mensaje';
  @override
  String get reply => 'Responder';
  @override
  String get copyText => 'Copiar texto';
  @override
  String get delete => 'Borrar';
  @override
  String get deleteInfo => 'Borrar solo quita el mensaje de tu móvil.';
  @override
  String get deleteStops => 'Borrar también detiene el envío. Si el mensaje ya está en camino, aún puede llegar.';
  @override
  String replyTo(String who) => 'Respuesta a $who';
  @override
  String get replyGone => 'El mensaje ya no está';
  @override
  String get replyStop => 'Cancelar respuesta';
  @override
  String get searchChats => 'Buscar en los chats';
  @override
  String get findTag => 'Buscar';
  @override
  String get searchHint => 'Palabra o nombre';
  @override
  String get findNone => 'No se encontró nada.';
  @override
  String get chatBox => 'Este chat';
  @override
  String get muteToggle => 'Silencio: sin avisos (SOS siempre)';
  @override
  String get muted => 'silencio';
  @override
  String get ttlTitle => 'Los mensajes se borran:';
  @override
  String get ttlNever => 'Nunca';
  @override
  String ttlAfter(String span) => 'Tras $span';
  @override
  String ttlSub(String span) => 'borra tras $span';
  @override
  String get ttlInfo => 'Vale para todos en este chat, desde el próximo mensaje. El tiempo corre desde el envío; para quien lo recibe, desde la lectura. Todos necesitan la última versión de OffGrid. No impide que alguien haga una foto.';
  @override
  String get pageBackup => 'Copia y cambio de móvil';
  @override
  String get backupLead => 'Si pierdes el móvil, sin copia se pierde todo: tu nombre, tus contactos, tus chats. Guarda el archivo en otro lugar, no solo en este móvil.';
  @override
  String get backupMake => 'Hacer una copia';
  @override
  String get passHint => 'Contraseña, mínimo 8 caracteres';
  @override
  String get passAgain => 'Repite la contraseña';
  @override
  String get passShort => 'La contraseña necesita al menos 8 caracteres.';
  @override
  String get passDiffers => 'Las dos contraseñas no coinciden.';
  @override
  String get passInfo => 'Apunta la contraseña. Sin ella, el archivo no se podrá abrir nunca más.';
  @override
  String get backupSave => '[ Guardar como archivo ]';
  @override
  String get backupShare => '[ Pasar a otra app ]';
  @override
  String get backupWorking => 'Un momento ...';
  @override
  String get backupSaved => 'Copia guardada.';
  @override
  String get backupFailed => 'No ha funcionado. Inténtalo otra vez.';
  @override
  String get backupNotIn => 'No incluye: mensajes que se borran solos, mapas descargados ni el código de la calculadora.';
  @override
  String get restoreTitle => 'Restaurar una copia';
  @override
  String get restoreInfo => 'En el móvil nuevo: elige el archivo, pon la contraseña y listo.';
  @override
  String get restorePick => '[ Elegir archivo ]';
  @override
  String get restorePass => 'Contraseña de la copia';
  @override
  String get restoreOpen => '[ Abrir ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'Copia de $name del $date\nContactos: $contacts · Chats: $chats';
  @override
  String get restoreWarn => 'Lo que hay ahora en OffGrid en este móvil se reemplaza y se pierde.';
  @override
  String get restoreOnce => 'Después usa solo un móvil. Borra OffGrid en el antiguo o se perderán mensajes.';
  @override
  String get restoreBtn => '[ Restaurar (3s) ]';
  @override
  String get restoreDone => 'Copia restaurada.';
  @override
  List<String> get restoreErrors => const ['Esto no es una copia de OffGrid.', 'La copia es de una versión más nueva. Actualiza primero la app.', 'La contraseña no es correcta o el archivo está dañado.'];
  @override
  String get setupRestore => '[ Tengo una copia ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minuto', 'minutos'), ('hora', 'horas'), ('día', 'días'), ('semana', 'semanas')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'Los mensajes ahora se conservan' : 'Los mensajes ahora se borran tras ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'Ajustes';
  @override
  String get grpGeneral => 'General';
  @override
  String get grpSecurity => 'Seguridad';
  @override
  String get grpConnect => 'Conexión';
  @override
  String get grpMaps => 'Mapas';
  @override
  String get grpMore => 'Más';
  @override
  String get setLang => 'Idioma';
  @override
  String get setCalc => 'Modo calculadora';
  @override
  String get setShake => '5× agitar borra todo';
  @override
  String get valOn => 'sí';
  @override
  String get valOff => 'no';
  @override
  String get notConnected => 'no conectado';
  @override
  String get pageLegend => 'Símbolos y leyenda';
  @override
  String get legendPlaces => 'Lugares importantes';
  @override
  String get legendWays => 'Vías y zonas';
  @override
  String get legendMarks => 'De ti y de otros';
  @override
  String get legendHow => 'Mantén pulsado el mapa: marca un punto, p. ej. agua, peligro o punto de encuentro. Cuanto más acercas, más símbolos y nombres aparecen.';
  @override
  String get setPower => 'Avisos y batería';
  @override
  String get setShare => 'Compartir app';
  @override
  String get wipeShort => 'Borra al instante todo en este móvil';
  @override
  String get pageMedia => 'Foto y voz';
  @override
  String get pageName => 'Nombre y logo';
  @override
  String get linkQr => 'Enlace de contacto y código QR';
  @override
  String get meshSettings => 'Ajustar conexiones';
  @override
  String get mapsExact => 'Cargar en detalle (todas las calles, grande)';
  @override
  String get mapsOldHint => 'Mapa antiguo: al actualizar llegan nombres de calles, edificios y más lugares.';
  @override
  String mapsCount(int n) => '$n cargados';
  @override
  String mapNoCountry(String c) => 'Falta el mapa detallado: $c';
  @override
  String mapOldCountry(String c) => 'Mapa nuevo y más detallado: $c';
  @override
  List<String> get legendPoi => const ['Hospital', 'Estación', 'Policía', 'Bomberos', 'Farmacia', 'Agua potable', 'Refugio', 'Cima', 'Camping', 'Tranvía', 'Supermercado, tienda', 'Aseo', 'Gasolinera', 'Escuela, universidad', 'Médico', 'Panadería', 'Cajero, banco', 'Parada de autobús', 'Punto de recarga'];
  @override
  List<String> get legendLines => const ['Autopista, autovía', 'Carretera principal', 'Carretera secundaria', 'Calle', 'Camino, sendero', 'Vía férrea', 'Agua', 'Bosque', 'Edificios'];

  // karte: suchen
  @override
  String get mapSearch => 'Buscar';
  @override
  String get mapSearchLabel => 'Buscar:';
  @override
  String get mapSearchHint => 'Lugar, calle, farmacia …';
  @override
  String get findNear => 'Cerca';
  @override
  String get findPlaces => 'Lugares';
  @override
  String get findStreets => 'Calles';
  @override
  String get findSpots => 'Sitios';
  @override
  String get findStreet => 'Calle';
  @override
  String get findNote => 'Distancia en línea recta. Fuente: tu mapa descargado.';
  @override
  String get findFromCenter => 'Tu ubicación no se conoce: distancia desde el centro del mapa.';
  @override
  String get findWorking => 'Leyendo tus mapas …';
  @override
  String get findNothing => 'Nada encontrado. Para calles más lejos añade el lugar, p. ej. «Calle Mayor Madrid».';
  @override
  String findExactHave(String c) => 'Farmacias, baños, tiendas y calles pequeñas solo están en el mapa detallado de la zona. Lo tienes para: $c.';
  @override
  String get findExactNone => 'Farmacias, baños, tiendas y calles pequeñas solo están en el mapa detallado de la zona. Aquí todavía falta.';
  @override
  String get findLoadHere => '[ Descargar mapa de la zona ]';
  @override
  String findLoadAt(String c) => '[ Descargar zona de $c ]';
  @override
  String get findLoadOther => '[ Descargar otra zona ]';
  @override
  String get findLoadAsk => 'Busca el lugar y tócalo; luego puedes descargar su zona.';
  @override
  String get beeline => 'en línea recta';
  @override
  String findSent(String n) => 'Enviado a $n';
  @override
  List<String> get findPlaceKinds => const ['Ciudad', 'Ciudad', 'Pueblo', 'Barrio', 'Lago'];
  @override
  List<String> get findWords => const ['Clínica,Urgencias', 'Tren,Metro', 'Comisaría', 'Fuego', 'Medicinas,Medicamentos', 'Agua,Fuente', 'Cabaña', 'Montaña,Pico', 'Acampada', 'Tranvía', 'Tienda,Mercado,Compras,Comida', 'WC,Aseo,Servicio,Lavabo', 'Gasolina,Diésel', 'Colegio,Universidad', 'Doctor,Consulta', 'Pan', 'Dinero,Efectivo,Banco', 'Autobús,Bus', 'Electricidad'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'Ubicación en vivo';
  @override
  String get liveOver => 'Ubicación terminada';
  @override
  String get liveSend => 'Enviar ubicación';
  @override
  String get liveOnce => 'Solo una vez, ahora';
  @override
  String get liveFor => 'O compartir durante';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who ve en el mapa dónde estás. Termina solo a las $t, o antes con «terminar». Gasta algo más de batería.';
  @override
  String liveAboutGroup(String who, String t) => 'Todos en $who ven en el mapa dónde estás. Termina solo a las $t, o antes con «terminar». Gasta algo más de batería.';
  @override
  String get liveHidden => 'No puedes compartir de forma continua mientras eres invisible.';
  @override
  String get liveShare => 'Compartir';
  @override
  String get liveStop => 'terminar';
  @override
  String liveLeft(String t) => 'Quedan $t';
  @override
  String liveUntil(String t) => 'hasta las $t';
  @override
  String liveLast(String ago) => 'Último envío: $ago';
  @override
  String liveTo(String who) => 'En vivo a $who';
  @override
  String liveEnded(String t) => 'Terminó a las $t';
  @override
  String liveSilent(String who) => 'Aún sin respuesta. Si $who tiene una versión antigua, no llegarán nuevas posiciones.';
}
