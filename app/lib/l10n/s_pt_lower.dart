// ERZEUGT von tool/lower_strings.dart aus s_pt.dart - nicht von Hand aendern.
// ignore_for_file: type=lint
import 'strings.dart';

class SPtLower implements S {
  const SPtLower();
  @override
  Lang get lang => Lang.pt;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'voltar';
  @override
  String get backBtn => '[ voltar ]';
  @override
  String get send => 'enviar';
  @override
  String get ok => 'ok';
  @override
  String get close => 'fechar';
  @override
  String get you => 'você';
  @override
  String get none => 'nenhum';
  @override
  String get chat => 'chat';
  @override
  String get searchingGps => 'procurando gps ...';
  @override
  String get noGps => 'sem gps';
  @override
  String get noGpsLong => 'sem gps: permita a localização e tente ao ar livre';
  @override
  String hops(int n) => '$n salto${n == 1 ? '' : 's'}';
  @override
  String get now => 'agora';
  @override
  String inMin(int m) => 'em $m min';
  @override
  String inHours(int h) => 'em $h h';
  @override
  String agoMin(int m) => 'há $m min';
  @override
  String agoHours(int h) => 'há $h h';
  @override
  List<String> get compass => const ['n', 'ne', 'l', 'se', 's', 'so', 'o', 'no'];
  @override
  String get nearYou => 'perto de você';
  @override
  String fromYou(String dist, String dir) => '$dist a $dir de você';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'mensageiro sem rede';
  @override
  String get bootKeys => 'chaves Ed25519/X25519';
  @override
  String get bootPack => 'og-pack 1 (mistura de contexto)';
  @override
  String get bootReady => 'pronto';
  @override
  String get bootOn => 'ativo';
  @override
  String get bootSlogan => 'sem rede? sem problema.';
  @override
  String get startApp => 'iniciar app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 chats', '2 mapa', '3 malha', '4 eu'];
  @override
  String get sosSemantic => 'chamada de emergência';
  @override
  String get sosReceived => 'emergência recebida';
  @override
  String get tap => 'tocar';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contato${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'ainda sem contatos.';
  @override
  String get noContactsHint => 'encontrem-se, abram os dois o offgrid\ne adicionem-se em 3 malha.';
  @override
  String get whoNearby => '[ quem está por perto? ]';
  @override
  String get typing => 'escrevendo ...';
  @override
  String get noMessage => 'ainda sem mensagens';
  @override
  String chatWith(String name, int unread) => 'chat com $name${unread > 0 ? ', $unread não lida${unread == 1 ? '' : 's'}' : ''}';
  @override
  String get receiptLegend => '~ aguardando  > a caminho  >> entregue  >>> lida  x não entregue';
  @override
  List<String> get receipts => const ['aguardando', 'a caminho', 'entregue', 'lida', 'não entregue'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'nenhum sensor disponível';
  @override
  String get sendFailed => 'falha ao enviar';
  @override
  String get stickerSem => 'figurinha';
  @override
  String get attachSem => 'anexo';
  @override
  String get messageHint => 'escreve uma mensagem...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars caracteres -> og-pack $packed b -> rádio $air b';
  @override
  List<String> get stickerNames => const [
        'aceno', 'joinha', 'obrigado', 'risada', 'triste', 'coração', 'abraço', 'tanto faz', 'cansado', 'uau', 'legal', 'hã?', //
        'a caminho', 'barraca', 'fogo', 'comida', 'água', 'café', 'esperando', 'casa', 'carro', 'bicicleta', 'por aqui', 'montanha', //
        'sol', 'chuva', 'tempestade', 'neve', 'noite', 'árvore', 'rádio', 'sem bateria', 'rede', 'sos', 'primeiros socorros', 'até logo',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'foto ascii';
  @override
  String get position => '[*] posição';
  @override
  String get onMap => '> no mapa';
  @override
  String get onMapSem => 'mostrar no mapa';
  @override
  String get meetTitle => '>> ponto de encontro';
  @override
  String get noName => '(sem nome)';
  @override
  String get sensors => '[~] sensores';
  @override
  String get battery => 'bateria';
  @override
  String get pressure => 'pressão';
  @override
  String get altitude => 'altitude';
  @override
  String get temperature => 'temperatura';
  @override
  String get humidity => 'umidade';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'foto ${w}x$h · $levels níveis${color ? ' · cor' : ''}';
  @override
  String get unknownContent => '[conteúdo que esta versão não conhece]';
  @override
  String get poll => '? enquete';
  @override
  String answerSem(String o) => 'resposta $o';
  @override
  String get tapToVote => 'toque para votar';
  @override
  String votes(int n) => '$n voto${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ parar ]';
  @override
  String get playSem => 'ouvir mensagem de voz';
  @override
  String voiceInfo(String secs) => 'voz $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  emergência', '[*] posição', '>> encontro', '?  enquete', '#  foto', ')) voz', '~  sensores'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'enquete';
  @override
  String get question => 'pergunta';
  @override
  String answer(String letter) => 'resposta $letter';
  @override
  String get addAnswer => '+ resposta';
  @override
  String get meetHere => 'ponto de encontro aqui';
  @override
  String get meetHint => 'nome, p. ex. portão norte';
  @override
  String at(String time) => 'às $time';
  @override
  String get photoAscii => 'foto em ascii';
  @override
  String get colorOn => 'cor sim';
  @override
  String get colorOff => 'cor não';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h caracteres · $bytes b no rádio';
  @override
  String get photoBig => 'grande: melhor por bluetooth/wi-fi';
  @override
  String get voiceTitle => 'mensagem de voz';
  @override
  String get voiceIntro => 'máx. 30 s · Codec2 1200 bit/s (150 b por segundo)';
  @override
  String recording(int secs) => '● gravando  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b no rádio';
  @override
  String get noMic => 'sem acesso ao microfone';
  @override
  String get recStart => '[ começar a gravar ]';
  @override
  String get listen => '[ > ouvir ]';
  @override
  String get photo => 'foto';
  @override
  String get camera => '[ câmera ]';
  @override
  String get gallery => '[ galeria ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[posição]';
  @override
  String get sumMeet => '[ponto de encontro]';
  @override
  String get sumPoll => '[enquete]';
  @override
  String get sumVote => '[voto]';
  @override
  String get sumSensors => '[sensores]';
  @override
  String get sumPhoto => 'foto';
  @override
  String sumVoice(int secs) => '[voz $secs s]';
  @override
  String get sumContent => '[conteúdo]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> mapa';
  @override
  String get loadingMap => 'carregando mapa ...';
  @override
  String get zoomIn => 'aproximar';
  @override
  String get zoomOut => 'afastar';
  @override
  String get toMe => 'até mim';
  @override
  String get meetDefault => 'ponto de encontro';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! emergência';
  @override
  String get sosSendSem => 'enviar emergência, toque longo';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'enviado\n\nde novo:\ntoque longo';
  @override
  String get sentNoPos => 'enviado a todos – sem posição (sem gps)';
  @override
  String sentPos(String acc) => 'enviado a todos · posição ±$acc';
  @override
  String sosInNet(int n) => 'emergências na rede: $n';
  @override
  List<String> get sosCodes => const ['ajuda', 'ferido', 'médico', 'perdido', 'fogo', 'água/comida', 'soterrado'];
  @override
  String get unknown => 'desconhecido';
  @override
  String get positionUnknown => 'posição desconhecida';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> eu';
  @override
  String get name => 'nome';
  @override
  String get renameSem => 'mudar nome';
  @override
  String logoInfo(String style, String v) => 'logo: $style · v$v · 2 b, enviado uma vez';
  @override
  String get logoStyle => 'estilo do logo';
  @override
  List<String> get logoNames => const [
        'orbe', 'pulso', 'cristal', 'flor', 'espiral', 'moiré', //
        'planeta', 'olho', 'chama', 'estrela', 'onda', 'favo',
      ];
  @override
  String get newVariant => '[ # nova variante ]';
  @override
  String get appearance => 'aparência';
  @override
  String accentSem(String n) => 'cor de destaque $n';
  @override
  List<String> get accentNames => const ['fósforo', 'âmbar', 'ciano', 'magenta', 'gelo'];
  @override
  String get animation => 'animação';
  @override
  String get scanlines => 'linhas de varredura';
  @override
  String get language => 'idioma';
  @override
  String get languageAuto => 'como o celular';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'rádio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'enviado: $frames pacotes ($sent) · guardado para outros: $stored';
  @override
  String get logTitle => 'registro';
  @override
  String get searching => 'procurando';
  @override
  String get nearbyHint => 'outros celulares com offgrid\naparecem aqui (bluetooth ligado ou no mesmo\nwi-fi / hotspot, app aberto).';
  @override
  String get contactHint => 'ao adicionar, comparem o código nos dois celulares. se for igual, vocês estão mesmo conectados.\n'
      'os dois precisam se adicionar. depois funciona também através de outros celulares (malha).';
  @override
  String get addContact => '+ contato';
  @override
  String addTitle(String handle) => '> adicionar $handle?';
  @override
  String addBody(String fp, String name, String mine) => 'comparem o código.\n'
      'no outro celular deve aparecer:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (você)\n\n'
      'se não bater, é outra pessoa.';
  @override
  String get cancel => 'cancelar';
  @override
  String get matches => 'confere';
  @override
  String get wifi => 'wi-fi';
  @override
  String lastRate(String r) => 'último $r';
  @override
  String get enduranceToggle => 'modo resistência';
  @override
  String get enduranceInfo => 'rádio mais económico (procura e anuncia com menos frequência), sem animações, a app acorda menos vezes. as mensagens chegam um pouco mais tarde. para muitas horas sem energia.';
  @override
  String get enduranceOn => 'a resistir';
  @override
  String get enduranceHint => 'bateria fraca – ligar o modo resistência?';
  @override
  String get switchOn => 'ligar';
  @override
  String wakesPerMin(int n) => 'despertares: $n× por minuto';
  @override
  String loraState(int airtime, int queued, int held) => 'módulo de rádio conectado · tempo de antena $airtime % usado · $queued mensagens à espera · $held guardadas para você';
  @override
  String get notOverLora => 'não vai por lora – à espera de bluetooth ou wifi';
  @override
  String get bigText => 'letra grande (125 %)';
  @override
  String get normalCaseToggle => 'maiúsculas e minúsculas';
  @override
  String get noWifi => 'sem wi-fi. ligue um roteador ou o hotspot\nde um celular, os dois na mesma rede.';
  @override
  String myAddress(String a) => 'meu endereço  $a\n'
      'celulares no mesmo wi-fi se encontram sozinhos.\n'
      'senão: digite o endereço do outro celular.';
  @override
  String get connect => 'conectar';
  @override
  String get connected => 'conectado';
  @override
  String get unreachable => 'inacessível. mesmo wi-fi? endereço certo?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'ligado', 'desligado', 'não permitido', 'indisponível'];
  @override
  String status(String ble, String wifi, int near) => 'bluetooth $ble$wifi · $near por perto';
  @override
  String get wifiNoNet => 'wi-fi: sem rede';
  @override
  String get wifiDirect => 'wi-fi direto';
  @override
  String get mtInfo => 'parear um rádio meshtastic: sos, "estou em segurança", busca e mensagens curtas passam também pela rede meshtastic, num canal próprio chamado "OffGrid". para isso o app configura um espaço de canal livre no rádio. outros rádios meshtastic repassam sem ler.';
  @override
  String get mtScan => '[ procurar rádios ]';
  @override
  String get mtStop => '[ parar busca ]';
  @override
  String get mtNone => 'nenhum rádio encontrado ainda. bluetooth ligado no rádio?';
  @override
  String mtStatus(int state, String n, int s) => ['desconectado', 'conectando a $n ... (o pin está no display, senão 123456)', 'lendo configurações de $n ...', 'conectado: $n · canal OffGrid (espaço $s)', '$n: os 8 espaços de canal estão ocupados. libere um no app meshtastic.'][state];
  @override
  String mtStats(int a, int b, int c) => 'enviadas $a · recebidas $b · freadas $c';
  @override
  String get mtForget => 'desconectar';
  @override
  String logStarted(String h, String adv) => 'iniciado como $h ($adv)';
  @override
  String logContact(String h) => 'contato: $h';
  @override
  String logHello(String h) => 'olá de $h';
  @override
  String logSos(String h) => '!sos de $h';
  @override
  String logConnecting(String n) => 'conectando com $n';
  @override
  String logWifiConnecting(String a) => 'conectando por wi-fi com $a';
  @override
  String logWifiUnreachable(String a) => 'wi-fi: $a inacessível';
  @override
  String logLink(int link, bool me, int chunk) => 'conexão $link (${me ? 'eu' : 'o outro'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'conexão $link encerrada';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> configuração';
  @override
  String get yourName => 'seu nome';
  @override
  String get nameHint => 'p. ex. ana';
  @override
  String get done => '[ pronto ]';
  @override
  String get viewDots => 'pontos';
  @override
  String get viewAscii => 'ascii';
  @override
  String get contrast => 'contraste';
  @override
  String get brightness => 'brilho';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Frases de emergência';
  @override
  String get phraseHint => 'chega no idioma de quem lê';
  @override
  List<String> get phraseCats => const ['situação', 'preciso', 'saúde', 'perigo', 'resposta'];
  @override
  String get phraseUnknown => 'frase';
  @override
  String phrasePicked(int n, int b) => '$n/8 escolhidas · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'estou bem',
        2: 'somos # pessoas',
        3: '# feridos',
        4: '# crianças conosco',
        5: 'preciso de ajuda',
        6: 'vou ficar aqui',
        7: 'vamos seguir em frente',
        8: 'estou indo até você',
        9: 'esperando no ponto de encontro',
        10: 'bateria em # %',
        11: 'preso, não consigo sair',
        12: 'perdi meu grupo',
        20: 'precisamos de água',
        21: 'precisamos de comida',
        22: 'precisamos de remédios',
        23: 'precisamos de um médico',
        24: 'precisamos de abrigo',
        25: 'precisamos de cobertores, roupas quentes',
        26: 'precisamos de energia para carregar',
        27: 'precisamos de transporte',
        28: 'precisamos de comida de bebê, fraldas',
        40: 'sangramento forte',
        41: 'osso quebrado',
        42: 'dificuldade para respirar',
        43: 'alguém está inconsciente',
        44: 'há uma grávida conosco',
        45: 'precisa de remédio contínuo (ex. insulina)',
        46: 'queimaduras',
        60: 'fogo',
        61: 'a água está subindo',
        62: 'risco de desabamento',
        63: 'estrada bloqueada',
        64: 'cheiro de gás',
        65: 'tiros ou combates por perto',
        66: 'não venham para cá',
        67: 'água não potável',
        80: 'sim',
        81: 'não',
        82: 'entendido',
        83: 'a ajuda está a caminho',
        84: 'chego em # minutos',
        85: 'onde você está?',
        86: 'fique onde está',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'seguro';
  @override
  String get seekTag => 'busca';
  @override
  List<String> get notfallTabs => const ['sos', 'seguro', 'pessoas', 'localizar'];
  @override
  String get safeTitle => 'estou em segurança';
  @override
  String get safeInfo => 'vai abertamente para todos, à prova de falsificação. quem procurar o teu nome encontra, mesmo mais tarde. posição só aproximada e só se quiseres.';
  @override
  List<String> get safeStatus => const ['em segurança', 'ferido leve', 'num abrigo', 'a sair da área', 'preciso de ajuda, não urgente'];
  @override
  String get safePeople => 'pessoas';
  @override
  String safePeopleN(int n) => n == 0 ? 'sozinho' : n == 1 ? '1 pessoa' : '$n pessoas';
  @override
  String get safeName => 'nome pelo qual te procuram';
  @override
  String get safeWithPos => 'enviar posição (~1 km)';
  @override
  String get safeSend => '[ atualizar / enviar estado ]';
  @override
  String safeSent(String t) => 'enviado · $t. enviar de novo substitui.';
  @override
  String get seekHint => 'procurar um nome';
  @override
  String get seekSend => '[ procurar na malha ]';
  @override
  String seekSent(String q) => 'busca por "$q" enviada. as respostas aparecem aqui.';
  @override
  String get seekTooShort => 'pelo menos 2 caracteres';
  @override
  String safeInNet(int n) => 'avisos na malha ($n)';
  @override
  String seekingYou(String q) => 'alguém procura por ti ("$q")';
  @override
  String get seekingYouAct => 'toca: enviar "estou em segurança"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'mensageiro sem rede. este telemóvel partilha a app, sem internet.';
  @override
  String get webGetApk => '[ descarregar a app android ]';
  @override
  String get webApkHint => 'depois abre e permite "instalar apps desconhecidas".';
  @override
  String get webOpenBrowser => '[ participar já no navegador ]';
  @override
  String get webBrowserHint => 'para iphone e todos os outros: mensagens, sos, "estou em segurança", busca. sem instalar, cerca de 250 KB.';
  @override
  String get webNothing => 'agora não há nada para descarregar aqui.';
  @override
  String get guestTitle => 'acesso de emergência';
  @override
  String get guestIntro => 'estás ligado à malha offgrid através de um telemóvel próximo, sem internet. deixa esta página aberta.';
  @override
  String get guestYourName => 'o teu nome (para te encontrarem)';
  @override
  String get guestStart => '[ começar ]';
  @override
  String get guestConnecting => 'a ligar …';
  @override
  String guestConnected(String a) => 'ligado via $a';
  @override
  String get guestLost => 'ligação perdida, a tentar de novo …';
  @override
  String get guestWaiting => 'à espera do telemóvel …';
  @override
  String guestChatWith(String a) => 'mensagens com $a';
  @override
  String get guestWrite => 'mensagem';
  @override
  String get guestTabChat => 'chat';
  @override
  String get guestNoGps => 'aqui o navegador não tem gps. diz no chat onde estás.';
  @override
  String get guestSosIdle => 'S O S\n\ntoca';
  @override
  String get guestSosArmed => 'toca outra vez:\nsos para todos';
  @override
  String get shareInfo => 'sem internet: outros telemóveis carregam a app a partir deste. android recebe a app completa, iphone e os outros uma página de emergência leve no navegador.';
  @override
  String get shareHotspot => '[ criar wifi próprio ]';
  @override
  String get shareNoNet => 'sem wifi. cria um wifi próprio ou liga o hotspot nas definições.';
  @override
  String shareStats(int a, int b, int c) => 'carregado: app $a× · navegador $b× · convidados ligados: $c';
  @override
  String shareHotspotFailed(String a) => 'o wifi próprio não funciona ($a). liga o hotspot nas definições.';
  @override
  String get shareOwnWifi => 'ou todos no mesmo wifi / hotspot:';
  @override
  String get buriedBtn => '[ modo soterrado ]';
  @override
  String get buriedHint => 'preso? envia sinal de vida por dias, poupa bateria.';
  @override
  String get buriedTitle => 'SOTERRADO';
  @override
  String get buriedBeacon => 'envia sinais de vida por BLE durante dias';
  @override
  String buriedBattery(int pct, String left) => 'bateria: $pct% · dura ~$left';
  @override
  String get buriedNoBattery => 'bateria: desconhecida';
  @override
  String duration(int d, int h) => d > 1 ? '$d dias $h h' : d == 1 ? '1 dia $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['bata em vez de gritar: poupa forças', 'proteja boca e nariz do pó', 'mantenha o celular aquecido junto ao corpo', 'ouviu socorristas? bata, depois chame'];
  @override
  String get buriedSendNow => '[ enviar sos agora ]';
  @override
  String get buriedStop => '[ terminar: segurar (3s) ]';
  @override
  String sosRepeats(int n) => 'chamou $n×';
  @override
  String logBuriedOn(String adv) => 'modo soterrado ligado ($adv)';
  @override
  String get logBuriedOff => 'modo soterrado desligado';
  @override
  String logBuriedSeen(String n, int rssi) => '!! pessoa soterrada por perto: $n ($rssi dBm)';
  @override
  String get searchTitle => 'modo de busca';
  @override
  String get searchInfo => 'mostra celulares soterrados por perto. ande devagar, segure o celular parado: quanto mais forte o sinal, mais perto. o bluetooth busca rápido e gasta mais bateria.';
  @override
  String get searchSoundOn => '[ som: sim ]';
  @override
  String get searchSoundOff => '[ som: não ]';
  @override
  String get searchNone => 'nenhum celular soterrado ao alcance ainda (bluetooth alcança uns 10–30 m, menos entre escombros).';
  @override
  String get searchWarmer => 'mais perto ++';
  @override
  String get searchColder => 'mais longe --';
  @override
  String get searchSteady => 'igual';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'há $s s';
  @override
  String get searchFoundBtn => '[ marcar como encontrado ]';
  @override
  String searchFoundBy(String who, String at) => 'encontrado por $who · $at';
  @override
  String logFound(String a, String b) => 'encontrado: $a (por $b)';
  @override
  String get protectTitle => 'proteção de rádio';
  @override
  List<String> get protectModes => const ['normal', 'discreto', 'invisível'];
  @override
  String get protectWarn => 'com honestidade: todo rádio pode ser localizado. até "invisível" transmite assim que você escreve ou se conecta.';
  @override
  String get wipeBtn => '[ apagar tudo: segurar (3s) ]';
  @override
  String get wipeInfo => 'apaga na hora chave, contatos, conversas e ajustes. não dá para desfazer.';
  @override
  String logProtect(String m) => 'modo proteção: $m';
  @override
  List<String> get markKinds => const ['água', 'comida', 'abrigo', 'médico', 'luz/carregar', 'rede', 'ponto de encontro', 'perigo', 'bloqueado', 'fogo', 'alagado', 'desabamento'];
  @override
  String get markHint => 'Segurar: marcar um ponto\n(+ água, ! perigo, ponto de encontro)';
  @override
  String get markAddTitle => 'adicionar ponto aqui – visível para todos:';
  @override
  String markSent(String k) => '"$k" enviado';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'confirmado por $yes${known > 0 ? ' · $known ${known == 1 ? 'contato' : 'contatos'}' : ''}${no > 0 ? ' · $no: não vale mais' : ''} · último $ago';
  @override
  String markLeft(String d) => 'vale mais $d';
  @override
  String get markYes => '[ é verdade ]';
  @override
  String get markNo => '[ não vale mais ]';
  @override
  String get bgInfo => 'senão o android encerra o app em segundo plano depois de um tempo. assim o offgrid mostra uma notificação fixa e continua repassando mensagens, mesmo com o app fechado. gasta um pouco de bateria.';
  @override
  String bgText(int n) => 'transmitindo em segundo plano · $n por perto';
  @override
  String get bgBuried => 'modo soterrado: enviando sinais de vida';
  @override
  String get protectBlink => 'visível por um instante a cada 60 s';
  @override
  String get calcTitle => 'calculadora';
  @override
  String get calcBtn => '[ disfarce: modo calculadora ]';
  @override
  String get calcInfo => 'o app passa a parecer uma calculadora (que calcula de verdade) e continua transmitindo. para voltar: digite o código e aperte =. a calculadora continua mesmo após reiniciar, até o código. enquanto isso, não há avisos de novas mensagens nem de chamados de emergência.';
  @override
  String get calcCodeHint => 'código (4–8 dígitos)';
  @override
  String get calcStart => '[ iniciar ]';
  @override
  String get calcBadCode => 'o código precisa de 4–8 dígitos';

  @override
  List<String> get radioIssues => const ['o bluetooth está desligado – não é possível enviar mensagens', 'o offgrid não pode usar o bluetooth – não é possível enviar mensagens', 'este aparelho não tem bluetooth – as mensagens só vão por wi-fi', 'este navegador não tem bluetooth – use chrome ou edge, ou o wi-fi de um celular com offgrid', 'conecte o navegador por bluetooth a um celular com offgrid ou um módulo lora por perto'];

  @override
  List<String> get radioFixes => const ['ligar', 'permitir', '', '', 'conectar'];

  @override
  String get sosWaiting => 'S O S\n\naguardando\nconexão';

  @override
  String sosQueued(String? acc) => "ainda não enviado: nenhum aparelho ao alcance. seu sos sai automaticamente assim que houver um por perto${acc == null ? ' (sem posição)' : ' · posição ±$acc'}";

  @override
  String get startFailed => 'o offgrid não conseguiu iniciar. feche e abra o app de novo; se não resolver, reinstale.';

  @override
  String sosHeard(int n) => n == 0 ? 'ainda não exibido em nenhum outro aparelho' : 'exibido em $n aparelho${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n a caminho';

  @override
  String sosEta(int m) => 'aprox. $m min';

  @override
  String get sosEtaNone => 'sem horário';

  @override
  String sosBattery(int b) => 'bateria $b %';

  @override
  String get sosRepeatInfo => 'repete a cada 5 min com posição e bateria até você encerrar';

  @override
  String get sosEnd => 'encerrar sos';

  @override
  String get sosEndHint => 'envia a todos o fim do alerta (“estou em segurança”)';

  @override
  String sosEnded(String time) => 'fim do alerta $time · em segurança';

  @override
  String get sosComeBtn => 'estou indo';

  @override
  String get sosComeChange => 'mudar horário';

  @override
  String get sosReplyBtn => 'responder';

  @override
  String get sosMapBtn => 'mapa';

  @override
  String get sosComeTitle => 'quando você chega? todos veem que você está indo.';

  @override
  String get sosComeWithPos => 'enviar também minha localização';

  @override
  String sosYouComing(String eta) => 'você está a caminho · $eta';

  @override
  String get sosContactNote => 'de um sos · não verificado · some 72 h após o fim do alerta';

  @override
  String get sosContactKeep => 'manter';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'por pacote: cabeçalho 10 b · dica 2 b · soma de verificação 16 b';
  @override
  String logoShort(String style) => 'logo: $style';
  @override
  String get encrypted => 'criptografado';
  @override
  String get techToggle => 'dados técnicos';
  @override
  String get techTitle => 'técnica';
  @override
  String get helpTitle => 'ajuda';
  @override
  Map<String, String> get help => const {
        'hop': 'um salto de celular para celular. "2 hops" quer dizer que a mensagem passou por outros dois celulares.',
        'malha': 'a rede de todos os celulares por perto. cada um repassa mensagens, também de desconhecidos: assim funciona sem internet nem rede móvel.',
        'criptografado': 'só vocês dois podem ler a mensagem, nem os celulares no meio.',
        'à prova de falsificação': 'cada mensagem leva uma assinatura digital. ninguém pode enviar algo em seu nome nem alterá-lo.',
        'lora': 'rádio a vários quilômetros com um pequeno aparelho extra. muito lento: só texto, sem fotos nem voz.',
        'tempo de antena': 'rádios só podem transmitir parte do tempo. o número mostra quanto disso o aparelho lora está usando.',
        'og-pack': 'o app compacta o texto antes de enviar, para passar mais rápido pelo rádio.',
        'byte (b)': 'medida de tamanho. quanto menos bytes, mais rápido chega uma mensagem.',
        'entrega': '~ aguardando: ainda no seu celular. > a caminho: outro aparelho está levando. >> entregue: no celular do destinatário. >>> lida: aberta (se a pessoa mostrar isso). x não entregue: desistido após 24 h. toque numa mensagem para ver o percurso.',
        'internet': 'se o celular tem wi-fi ou dados móveis, as mensagens também vão por relés públicos (intermediários na internet). ficam lá até 24 h caso o destinatário esteja offline. chamadas de emergência também chegam a todos na área.',
        'grupo': 'até 16 pessoas com uma chave comum. qualquer membro pode convidar; os admins podem remover. o teu telemóvel vai buscar aos outros as mensagens perdidas dos últimos 7 dias.',
        'mapas': 'ruas, caminhos e lugares para quando não há rede, em níveis: arredores (também prédios, lojas e paradas), região (todas as ruas e caminhos com nomes), país (todas as ruas), aproximado. carregados via OpenFreeMap (OpenStreetMap), por padrão só no wi-fi. você pode passar os mapas carregados para celulares próximos.',
        'link de contato': 'permite que alguém adicione você sem se encontrarem: por um link em outro app ou por um código qr. contém seu nome e sua chave pública. um novo link anula o antigo.',
        'apagar sozinho': 'as mensagens somem após o tempo escolhido em todos os celulares da conversa. para quem envia conta desde o envio; para quem recebe, desde a leitura.',
        'backup': 'um arquivo criptografado com sua identidade, seus contatos e suas conversas. com ele você muda para um celular novo.',
      };
  @override
  List<String> get strengthWords => const ['fraco', 'médio', 'forte'];
  @override
  String signal(String word) => 'sinal $word';
  @override
  String peilTarget(String who) => 'sinal: $who';
  @override
  String get peilStart => 'segure o celular na frente do peito e gire devagar uma volta inteira (uns 20 s). o seu corpo bloqueia o sinal por trás: é assim que o app encontra a direção.';
  @override
  String get peilStartBtn => '[ achar a direção ]';
  @override
  String peilTurning(int deg) => 'continue girando devagar … $deg° de 360°';
  @override
  String get peilUnclear => 'sem direção clara: o sinal é igual em volta. ande alguns metros e gire de novo.';
  @override
  String get peilGo => 'ande devagar para onde a seta aponta. se o sinal enfraquecer bem, o app avisa.';
  @override
  String get peilRecheck => 'o sinal está enfraquecendo. pare e confira a direção de novo.';
  @override
  String get peilAgainBtn => '[ girar de novo ]';
  @override
  String get peilNear => 'muito perto: procure devagar, chame, bata, escute.';
  @override
  String get peilNoCompass => 'este aparelho não tem bússola: siga o sinal, mais forte é mais perto.';
  @override
  String get peilPick => '[ seguir ]';
  @override
  String get peilSem => 'seta de direção';
  @override
  String get waitNoOne => 'ainda nenhum celular ao alcance. chegue mais perto de outras pessoas ou suba mais alto – a mensagem sai sozinha.';
  @override
  String longWay(String name) => 'ainda não chegou. a rede continua levando a mensagem por até 24 h, até $name ficar ao alcance.';
  @override
  String failedInfo(String name) => 'não foi possível alcançar $name em 24 h.';
  @override
  String get resendBtn => '[ enviar de novo ]';
  @override
  String get receiptTitle => 'entrega';
  @override
  String get receiptSentAt => 'enviada';
  @override
  String get lageTitle => 'situação';
  @override
  String lageLink(int n) => n == 0 ? 'ninguém ao alcance – as mensagens aguardam' : n == 1 ? '1 celular por perto' : '$n celulares por perto';
  @override
  String lageSos(int n) => n == 0 ? 'nenhuma chamada de emergência por perto' : n == 1 ? '1 chamada de emergência por perto · toque' : '$n chamadas de emergência por perto · toque';
  @override
  String lageOk(int n) => '$n em segurança';
  @override
  String lageHelp(int n) => n == 1 ? '1 precisa de ajuda' : '$n precisam de ajuda';
  @override
  String lageNone(int n) => '$n sem notícias';
  @override
  String get lagePeople => 'minha gente';
  @override
  String get lageNoNews => 'sem notícias';
  @override
  String lageLastHeard(String time) => 'último sinal $time';
  @override
  String lageSafeDone(String time) => 'em segurança desde $time · alterar';
  @override
  String get lageConnected => 'conectado';
  @override
  String get netTitle => 'internet';
  @override
  String get netToggle => 'usar a internet';
  @override
  String get netMobileToggle => 'fotos e voz também pelos dados móveis';
  @override
  String get netInfo => 'quando o celular tem internet, as mensagens também passam por relés públicos – criptografadas, até para contatos distantes. o relé não vê o que você escreve. mas vê seu endereço ip e a região aproximada, e consegue saber quais aparelhos conversam entre si. sem internet tudo continua pelo rádio.';
  @override
  String get netProtectOff => 'no modo de proteção discreto e invisível a internet fica desligada.';
  @override
  String netLine(int up, int total) => up == 0 ? 'internet: nenhum relé disponível' : 'internet: $up de $total relés conectados';
  @override
  String get netLineOff => 'internet desligada';
  @override
  List<String> get relayStates => const ['desligado', 'conectando', 'conectado', 'com falha'];
  @override
  String get logNetOn => 'internet ligada';
  @override
  String get logNetOff => 'internet desligada';
  @override
  String logNet(int up, int total) => 'internet: $up/$total relés';
  @override
  String get groupTag => 'grupo';
  @override
  String get groupInvite => 'convite para um grupo';
  @override
  String members(int n) => n == 1 ? '1 membro' : '$n membros';
  @override
  String get groupOpen => 'abrir';
  @override
  String get groupJoin => 'entrar';
  @override
  String logGroupRemoved(String who) => 'removido de um grupo por $who';
  @override
  String get newGroup => 'novo grupo';
  @override
  String get groupName => 'nome do grupo';
  @override
  String get groupInviteWho => 'quem convidar?';
  @override
  String get groupCreate => 'criar';
  @override
  String get groupAdmin => 'admin';
  @override
  String get groupInviteBtn => 'convidar';
  @override
  String get groupLeave => 'sair';
  @override
  String groupLeaveAsk(String name) => 'sair de «$name»? o histórico será apagado neste telemóvel.';
  @override
  String get makeAdmin => 'tornar admin';
  @override
  String get removeMember => 'remover';
  @override
  String removeAsk(String who) => 'remover $who do grupo? todos os outros recebem uma chave nova.';
  @override
  String get groupRemovedNote => 'já não estás neste grupo.';
  @override
  String get deleteChat => 'apagar chat';
  @override
  String groupDelivered(int d, int n) => 'chegou a $d de $n';
  @override
  String groupRead(int r, int n) => 'lida por $r de $n';
  @override
  String get receiptNotYet => 'ainda não';
  @override
  String get groupFull => 'o grupo está cheio (16).';
  @override
  String get groupNearbyHint => 'ainda não é contacto? aqui podes adicionar quem está perto – compara primeiro o código.';
  @override
  String groupInvited(String who) => 'convite enviado a $who';
  @override
  String get groupNoContacts => 'todos os contactos já estão no grupo.';
  @override
  String get groupCatchUp => 'o teu telemóvel vai buscar aos outros membros as mensagens perdidas dos últimos 7 dias.';
  @override
  String get groupInfoSem => 'membros e definições do grupo';
  @override
  String get iosHint => 'iphone: mais fiável com a app aberta. em segundo plano encontra mal outros iphones; os android, sim.';
  @override
  String get mapsInfo => 'ruas, caminhos e lugares para quando não há rede. dados do mapa © colaboradores do OpenStreetMap, carregados via OpenFreeMap.';
  @override
  String get mapsNoWeb => 'carregar mapas só funciona no app, não no navegador.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB para baixar · ~$kept MB no celular';
  @override
  String get mapsWhere => '[ gps: onde estou? ]';
  @override
  String stageArea(String town) => 'arredores de $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'tudo: prédios, nomes de ruas, lojas, paradas', 'state': 'todas as ruas e caminhos com nomes', 'country': 'todas as ruas, muitos caminhos, lugares', 'coarse': 'aproximado: autoestradas e cidades'};
  @override
  Map<String, String> get stageNames => const {'area': 'arredores', 'state': 'região', 'country': 'país', 'coarse': 'aproximado'};
  @override
  String get mapsNoGps => 'sem gps. escolha países:';
  @override
  Map<String, String> get continents => const {'africa': 'áfrica', 'antarctica': 'antártida', 'asia': 'ásia', 'europe': 'europa', 'northamerica': 'américa do norte', 'oceania': 'oceania', 'seas': 'mares', 'southamerica': 'américa do sul'};
  @override
  String stageCoarse(String continent) => 'escolher países da $continent …';
  @override
  String get mapsAll => 'todos';
  @override
  String mapsLoadBtn(int mb) => '[ carregar · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'sem wi-fi: carrega assim que houver wi-fi (ou permita dados móveis abaixo).';
  @override
  String get mapsPrivacy => 'ao carregar, o OpenFreeMap vê qual região você carrega, como em qualquer mapa online. nada mais sai do celular.';
  @override
  String get mapsNone => 'nenhum mapa carregado ainda. o mapa base (países, costas, regiões) está sempre incluído.';
  @override
  String get mapsNewHead => 'carregar mapa';
  @override
  Map<String, String> get jobStates => const {'running': 'carregando', 'waitwifi': 'esperando wi-fi', 'waitnet': 'esperando internet', 'paused': 'pausado', 'failed': 'erro ao carregar – tente mais tarde'};
  @override
  String get mapsPause => '[ pausar ]';
  @override
  String get mapsResume => '[ continuar ]';
  @override
  String get mapsCancel => '[ cancelar ]';
  @override
  String mapsStand(String date) => 'dados de $date';
  @override
  String get mapsSend => '[ passar ]';
  @override
  String get mapsRefresh => '[ atualizar ]';
  @override
  String get mapsDelete => '[ apagar ]';
  @override
  String get mapsNearbyInfo => 'um celular próximo toca em “passar” num mapa. vocês precisam estar no mesmo wi-fi ou no hotspot dele (configurações > compartilhar app).';
  @override
  String get mapsSearch => '[ procurar ]';
  @override
  String get mapsSearching => '[ procurando … ]';
  @override
  String get mapsNoneNearby => 'nenhum mapa encontrado. vocês estão no mesmo wi-fi?';
  @override
  String get mapsGet => '[ carregar ]';
  @override
  String get mapsGot => 'carregado';
  @override
  String get mapsSendTitle => 'passar mapa';
  @override
  String get mapsSendInfo => 'o mapa agora está compartilhado. o outro celular precisa estar no mesmo wi-fi ou no seu hotspot (configurações > compartilhar app). lá: configurações > mapas offline > de celulares próximos > procurar.';
  @override
  String get mapsStop => '[ pronto ]';
  @override
  String statusPeers(int n) => '$n peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'bateria: $p%';
  @override
  String get notfallTitle => 'emergência e sos';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'primeiro início';
  @override
  String get sosHold => 'segurar (3s)';
  @override
  String get sosHoldSub => 'envia sos com gps a todos';
  @override
  String get quickTitle => 'mensagem rápida (1 byte / multi-lang)';
  @override
  String get rescueBtn => 'modo resgate';
  @override
  String modeActive(String m) => 'modo $m ativo:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'segundo plano e bateria';
  @override
  String get pageLora => 'lora & meshtastic';
  @override
  String get pageShare => 'partilhar sem rede';
  @override
  String get pageContact => 'contacto e chaves';
  @override
  String get pageMaps => 'mapas offline';
  @override
  String get pageMesh => 'mesh e nós';
  @override
  String get pageSafe => 'a salvo e procurar';
  @override
  String get pageSearch => 'localizar (resgate)';
  @override
  String get transports => 'transports';
  @override
  String meshLine(int n, int h) => 'peers perto: $n · saltos ativos: 1-$h';
  @override
  String get peersTitle => 'peers perto';
  @override
  String get relayTitle => 'mesh relay status';
  @override
  String get relayOn => 'active';
  @override
  String get relayOff => 'off';
  @override
  String relayInfo(int n, int k) => 'enviados: $n pac. · em buffer: $k';
  @override
  String get meshLegend => '=== direto · ··· através de outros';
  @override
  String get safeSection => 'enviar mensagem de estado';
  @override
  String get seekSection => 'procurar pessoas na rede';
  @override
  String get seekLabel => 'procurar:';
  @override
  String get nameLabel => 'nome:';
  @override
  String get inputLabel => 'entrada:';
  @override
  String get statusLabel => 'estado:';
  @override
  String get statusNone => 'nada comunicado ainda';
  @override
  String get peopleCount => 'pessoas:';
  @override
  String get buriedActive => 'modo soterrado ativo';
  @override
  String get buriedCall => 'sos:';
  @override
  String buriedCallInfo(int n, String at) => 'enviado $n× · próximo às $at';
  @override
  String get buriedEnergy => 'bateria e energia';
  @override
  String get buriedEco => '[ ecrã escuro · rádio reduzido ]';
  @override
  String get tipsTitle => 'conselhos:';
  @override
  String get searchShort => 'localizar: telemóveis soterrados perto';
  @override
  String get signalLabel => 'sinal';
  @override
  String get distLabel => 'distância';
  @override
  String get trendLabel => 'tendência';
  @override
  String get detectedTitle => 'chamadas detetadas';
  @override
  String get setupWelcome => 'bem-vindo ao offgrid - mesh messenger';
  @override
  String get langHead => 'idioma / language';
  @override
  String get nameHead => 'o teu nome e alias';
  @override
  String get keyLine => 'a gerar chave...';
  @override
  String get logoLine => 'estilo do logo:';
  @override
  String get mapHead => 'carregar um mapa offline?';
  @override
  String get finish => 'concluir e começar';
  @override
  String get mapsSource => 'fonte: OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'tamanho:';
  @override
  String get installed => 'instalado [ok]';
  @override
  String get ready => 'pronto';
  @override
  String get mapTransfer => 'transferência de mapas (mesh)';
  @override
  String get wifiOnly => 'descarregar só com wi-fi';
  @override
  String get shareLead => 'sem internet? passa a app diretamente:';
  @override
  String get shareStart => '[ começar a partilhar ]';
  @override
  String get shareStep1 => '1. ligar ao wi-fi';
  @override
  String get shareStep2 => '2. abrir no navegador';
  @override
  String shareNet(String s) => 'rede: $s';
  @override
  String sharePass(String s) => 'palavra-passe: $s';
  @override
  String get guestHead => 'acesso de convidado (og-web)';
  @override
  String get fpLabel => 'impressão digital (Ed25519):';
  @override
  String get fpCheck => '[ verificar impressão ]';
  @override
  String fpCompare(String mine) => 'comparem os códigos nos dois telemóveis. o outro tem de mostrar este código. o teu código: $mine';
  @override
  String get verified => '[x] verificado';
  @override
  String get unverified => '[!] NÃO VERIFICADO';
  @override
  String get verifyBtn => '[✓ confirmar: em pessoa]';
  @override
  String get cryptoTitle => 'dados criptográficos:';
  @override
  String get cryptoInfo => 'troca X25519: ativa\nChaCha20-Poly1305: ponta a ponta';
  @override
  String get radioModule => 'external radio module';
  @override
  String get noModule => 'nenhum módulo lora ligado';
  @override
  String get outdated => 'versão antiga, atualize o app';
  @override
  String loraRows(int air, int queued, int held) => 'tempo de emissão: $air %\nfila: $queued pac.\nguardados: $held pac.';
  @override
  String get bridgeTitle => 'meshtastic bridge';
  @override
  String get trafficTitle => 'radio traffic & telemetry';
  @override
  String trafficInfo(int n, String b) => 'enviados: $n pac. · $b';
  @override
  String get bgService => 'background service';
  @override
  String get batteryTitle => 'battery & endurance';
  @override
  String get batteryLevel => 'bateria';
  @override
  String get queueTitle => 'packet queue summary';
  @override
  String queueInfo(int k) => 'buffer: $k pac. (válido 24h)';
  @override
  String get queuePrio => 'prioridade:';
  @override
  String get queueOrder => ' > texto > resto';
  @override
  String get langSelector => 'language selector';
  @override
  String get voiceBox => 'voice Codec2 & audio';
  @override
  String get voiceBoxInfo => 'codec: Codec2 (150 byte/s)\nbitrate: 1200 bps\nduração máx.: 30 s';
  @override
  String get logoPicker => 'sticker & logo picker';
  @override
  String get activeLogo => 'logo ativo:';
  @override
  List<List<String>> get protectPoints => const [['Outros por perto veem-te.', 'Reencaminha mensagens do mesh.', 'Confirma receção e leitura.'], ['Passivo, não se anuncia.', 'Reencaminha mensagens do mesh.', 'Sem confirmação de leitura.'], ['Só recebe, não se anuncia.', 'Não reencaminha nada.', 'O teu nome fica oculto.']];
  @override
  List<String> get guestPoints => const ['android descarrega o .apk', 'ios/navegador corre na web', 'nó mesh completo via webassembly'];
  @override
  String get quickSend => '[ enviar a contacto ]';
  @override
  String get quickTo => 'a quem?';
  @override
  String quickSent(String who) => 'mensagem rápida enviada a $who';
  @override
  String get sosKind => 'tipo de emergência';
  @override
  String get activeTag => '(ativo)';
  @override
  String get foundLabel => 'encontrado:';
  @override
  String get bgPause => '[ pausar segundo plano ]';
  @override
  String get bgResume => '[ iniciar segundo plano ]';
  @override
  String queueWaiting(int n) => 'à espera de envio: $n';
  @override
  String get audioTest => 'teste de áudio:';
  @override
  String get playTest => 'testar';
  @override
  String get photoQuality => 'photo & ascii quality';
  @override
  String get resolution => 'colunas:';
  @override
  String get rendering => 'exibição:';
  @override
  String get moduleHint => 'um módulo com firmware offgrid (Heltec V3, XIAO S3) liga-se sozinho por bluetooth.';
  @override
  String get wipeChat => '[ apagar já: destruir chat (3s) ]';

  @override
  String get blocked => 'bloqueado';

  @override
  String get blockedNote => 'bloqueado: as mensagens privadas não chegam, os sos sim.';

  @override
  String get unblock => 'permitir';

  @override
  String get deleteContact => '[ apagar contato (3s) ]';

  @override
  String get blockContact => '[ bloquear contato (3s) ]';

  @override
  String get unblockContact => '[ desbloquear contato (3s) ]';
  @override
  String get youHere => 'estás aqui';
  @override
  String get pageLink => 'link de contato';
  @override
  String get linkLead => 'para se encontrarem sem se ver: envie seu link por outro app ou deixe alguém escanear seu código.';
  @override
  String get linkMine => 'meu link';
  @override
  String get linkMineInfo => 'quem tiver este link pode escrever para você. dê só a quem deve ter.';
  @override
  String get linkShare => '[ compartilhar link ]';
  @override
  String get linkCopy => '[ copiar link ]';
  @override
  String get copied => 'copiado.';
  @override
  String linkShareText(String url) => 'meu contato no offgrid: $url';
  @override
  String get linkAdd => 'adicionar um contato';
  @override
  String get linkPasteHint => 'cole o link aqui';
  @override
  String get linkAddBtn => '[ adicionar ]';
  @override
  String get linkScan => '[ fotografar um código qr ]';
  @override
  String get linkPic => '[ código qr de uma imagem ]';
  @override
  String get linkBad => 'este link de contato não está completo. copie-o inteiro de novo.';
  @override
  String get linkNoQr => 'nenhum código qr reconhecido. chegue mais perto e segure o celular firme.';
  @override
  String get linkOwn => 'este é o seu próprio link.';
  @override
  String linkKnown(String who) => '$who já é seu contato.';
  @override
  String linkAddBody(String fp) => 'código: $fp\n\num link pode ser trocado no caminho. o contato só é seguro quando vocês comparam os códigos, por exemplo por telefone.';
  @override
  String get linkNetOff => 'a internet está desligada em "eu". seu contato só saberá de você quando houver ligação por rádio.';
  @override
  String get linkWaits => 'aguardando resposta';
  @override
  String get linkWaitNote => 'aguardando resposta. seu contato verá você assim que o celular dele estiver acessível.';
  @override
  String get linkUsed => 'usou seu link de contato';
  @override
  String get linkUsedNote => 'usou seu link de contato · não verificado';
  @override
  String get linkRenew => '[ criar um novo link (3s) ]';
  @override
  String get linkRenewInfo => 'o link antigo deixa de funcionar. seus contatos ficam.';
  @override
  String get linkRenewed => 'novo link. o antigo não vale mais.';
  @override
  String get block => 'bloquear';
  @override
  String get msgMenu => 'mensagem';
  @override
  String get reply => 'responder';
  @override
  String get copyText => 'copiar texto';
  @override
  String get delete => 'apagar';
  @override
  String get deleteInfo => 'apagar só remove a mensagem do seu celular.';
  @override
  String get deleteStops => 'apagar também para o envio. se a mensagem já está a caminho, ainda pode chegar.';
  @override
  String replyTo(String who) => 'resposta a $who';
  @override
  String get replyGone => 'a mensagem não está mais aqui';
  @override
  String get replyStop => 'cancelar resposta';
  @override
  String get searchChats => 'buscar nas conversas';
  @override
  String get findTag => 'buscar';
  @override
  String get searchHint => 'palavra ou nome';
  @override
  String get findNone => 'nada encontrado.';
  @override
  String get chatBox => 'esta conversa';
  @override
  String get muteToggle => 'mudo: sem avisos (sos sempre)';
  @override
  String get muted => 'mudo';
  @override
  String get ttlTitle => 'as mensagens se apagam:';
  @override
  String get ttlNever => 'nunca';
  @override
  String ttlAfter(String span) => 'após $span';
  @override
  String ttlSub(String span) => 'apaga após $span';
  @override
  String get ttlInfo => 'vale para todos nesta conversa, a partir da próxima mensagem. o tempo conta desde o envio; para quem recebe, desde a leitura. todos precisam da versão mais recente do offgrid. não impede que alguém tire uma foto.';
  @override
  String get pageBackup => 'backup e troca de celular';
  @override
  String get backupLead => 'se você perder o celular, sem backup tudo se perde: seu nome, seus contatos, suas conversas. guarde o arquivo em outro lugar, não só neste celular.';
  @override
  String get backupMake => 'fazer um backup';
  @override
  String get passHint => 'senha, no mínimo 8 caracteres';
  @override
  String get passAgain => 'repita a senha';
  @override
  String get passShort => 'a senha precisa de no mínimo 8 caracteres.';
  @override
  String get passDiffers => 'as duas senhas são diferentes.';
  @override
  String get passInfo => 'anote a senha. sem ela, o arquivo nunca mais poderá ser aberto.';
  @override
  String get backupSave => '[ salvar como arquivo ]';
  @override
  String get backupShare => '[ passar para outro app ]';
  @override
  String get backupWorking => 'um momento ...';
  @override
  String get backupSaved => 'backup salvo.';
  @override
  String get backupFailed => 'não funcionou. tente de novo.';
  @override
  String get backupNotIn => 'não inclui: mensagens que se apagam sozinhas, mapas baixados e o código da calculadora.';
  @override
  String get restoreTitle => 'restaurar um backup';
  @override
  String get restoreInfo => 'no celular novo: escolha o arquivo, digite a senha e pronto.';
  @override
  String get restorePick => '[ escolher arquivo ]';
  @override
  String get restorePass => 'senha do backup';
  @override
  String get restoreOpen => '[ abrir ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'backup de $name de $date\ncontatos: $contacts · conversas: $chats';
  @override
  String get restoreWarn => 'o que está agora no offgrid neste celular será substituído e perdido.';
  @override
  String get restoreOnce => 'depois use só um celular. apague o offgrid no antigo, senão mensagens se perdem.';
  @override
  String get restoreBtn => '[ restaurar (3s) ]';
  @override
  String get restoreDone => 'backup restaurado.';
  @override
  List<String> get restoreErrors => const ['isto não é um backup do offgrid.', 'o backup é de uma versão mais nova. atualize primeiro o app.', 'a senha está errada ou o arquivo está danificado.'];
  @override
  String get setupRestore => '[ tenho um backup ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minuto', 'minutos'), ('hora', 'horas'), ('dia', 'dias'), ('semana', 'semanas')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'as mensagens agora ficam' : 'as mensagens agora se apagam após ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'configurações';
  @override
  String get grpGeneral => 'geral';
  @override
  String get grpSecurity => 'segurança';
  @override
  String get grpConnect => 'conexão';
  @override
  String get grpMaps => 'mapas';
  @override
  String get grpMore => 'mais';
  @override
  String get setLang => 'idioma';
  @override
  String get setCalc => 'modo calculadora';
  @override
  String get setShake => '5× agitar apaga tudo';
  @override
  String get valOn => 'sim';
  @override
  String get valOff => 'não';
  @override
  String get notConnected => 'não conectado';
  @override
  String get pageLegend => 'símbolos e legenda';
  @override
  String get legendPlaces => 'lugares importantes';
  @override
  String get legendWays => 'vias e áreas';
  @override
  String get legendMarks => 'de você e de outros';
  @override
  String get legendHow => 'toque longo no mapa: marque um ponto, p. ex. água, perigo ou ponto de encontro. quanto mais zoom, mais símbolos e nomes aparecem.';
  @override
  String get setPower => 'avisos e bateria';
  @override
  String get setShare => 'compartilhar app';
  @override
  String get wipeShort => 'apaga na hora tudo neste celular';
  @override
  String get pageMedia => 'foto e voz';
  @override
  String get pageName => 'nome e logo';
  @override
  String get linkQr => 'link de contato e código qr';
  @override
  String get meshSettings => 'configurar conexões';
  @override
  String get mapsExact => 'carregar em detalhe (todas as ruas, grande)';
  @override
  String get mapsOldHint => 'mapa antigo: atualizar traz nomes de ruas, prédios e mais lugares.';
  @override
  String mapsCount(int n) => '$n carregados';
  @override
  String mapNoCountry(String c) => 'falta o mapa detalhado: $c';
  @override
  String mapOldCountry(String c) => 'mapa novo e mais detalhado: $c';
  @override
  List<String> get legendPoi => const ['hospital', 'estação', 'polícia', 'bombeiros', 'farmácia', 'água potável', 'abrigo', 'pico', 'camping', 'bonde', 'supermercado, loja', 'banheiro', 'posto de combustível', 'escola, universidade', 'médico', 'padaria', 'caixa eletrônico, banco', 'ponto de ônibus', 'ponto de recarga'];
  @override
  List<String> get legendLines => const ['autoestrada', 'estrada principal', 'estrada secundária', 'rua', 'caminho, trilha', 'ferrovia', 'água', 'floresta', 'prédios'];

  // karte: suchen
  @override
  String get mapSearch => 'buscar';
  @override
  String get mapSearchLabel => 'buscar:';
  @override
  String get mapSearchHint => 'lugar, rua, farmácia …';
  @override
  String get findNear => 'por perto';
  @override
  String get findPlaces => 'lugares';
  @override
  String get findStreets => 'ruas';
  @override
  String get findSpots => 'pontos';
  @override
  String get findStreet => 'rua';
  @override
  String get findNote => 'distância em linha reta. fonte: seu mapa baixado.';
  @override
  String get findFromCenter => 'sua localização não é conhecida: distância a partir do centro do mapa.';
  @override
  String get findWorking => 'lendo seus mapas …';
  @override
  String get findNothing => 'nada encontrado. para ruas mais longe inclua a cidade, p. ex. «rua direita porto».';
  @override
  String findExactHave(String c) => 'farmácias, banheiros, lojas e ruas pequenas só estão no mapa detalhado da região. você já tem para: $c.';
  @override
  String get findExactNone => 'farmácias, banheiros, lojas e ruas pequenas só estão no mapa detalhado da região. aqui ainda falta.';
  @override
  String get findLoadHere => '[ baixar mapa da região ]';
  @override
  String findLoadAt(String c) => '[ baixar região de $c ]';
  @override
  String get findLoadOther => '[ baixar outra região ]';
  @override
  String get findLoadAsk => 'busque o lugar e toque nele; depois você pode baixar a região.';
  @override
  String get beeline => 'em linha reta';
  @override
  String findSent(String n) => 'enviado a $n';
  @override
  List<String> get findPlaceKinds => const ['cidade', 'cidade', 'aldeia', 'bairro', 'lago'];
  @override
  List<String> get findWords => const ['clínica,urgência', 'comboio,trem,metro', 'esquadra,delegacia', 'fogo', 'remédios,medicamentos', 'água,fonte', 'cabana', 'montanha,serra', 'acampar,tenda', 'elétrico,bonde', 'loja,mercado,mercearia,compras', 'wc,banheiro,sanitário', 'gasolina,posto', 'universidade,colégio', 'doutor,consultório', 'pão', 'dinheiro,banco,multibanco', 'autocarro,ônibus', 'eletricidade'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'localização ao vivo';
  @override
  String get liveOver => 'localização encerrada';
  @override
  String get liveSend => 'enviar localização';
  @override
  String get liveOnce => 'só uma vez, agora';
  @override
  String get liveFor => 'ou compartilhar por';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who vê no mapa onde você está. termina sozinho às $t, ou antes com «encerrar». gasta um pouco mais de bateria.';
  @override
  String liveAboutGroup(String who, String t) => 'todos em $who veem no mapa onde você está. termina sozinho às $t, ou antes com «encerrar». gasta um pouco mais de bateria.';
  @override
  String get liveHidden => 'não dá para compartilhar continuamente enquanto você está invisível.';
  @override
  String get liveShare => 'compartilhar';
  @override
  String get liveStop => 'encerrar';
  @override
  String liveLeft(String t) => 'faltam $t';
  @override
  String liveUntil(String t) => 'até $t';
  @override
  String liveLast(String ago) => 'último envio: $ago';
  @override
  String liveTo(String who) => 'ao vivo para $who';
  @override
  String liveEnded(String t) => 'encerrado às $t';
  @override
  String liveSilent(String who) => 'ainda sem resposta. se $who tem uma versão antiga, novas posições não chegam.';
}
