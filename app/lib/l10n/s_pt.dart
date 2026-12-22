import 'strings.dart';

class SPt implements S {
  const SPt();
  @override
  Lang get lang => Lang.pt;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'Voltar';
  @override
  String get backBtn => '[ Voltar ]';
  @override
  String get send => 'Enviar';
  @override
  String get ok => 'OK';
  @override
  String get close => 'Fechar';
  @override
  String get you => 'Você';
  @override
  String get none => 'Nenhum';
  @override
  String get chat => 'Chat';
  @override
  String get searchingGps => 'Procurando GPS ...';
  @override
  String get noGps => 'Sem GPS';
  @override
  String get noGpsLong => 'Sem GPS: permita a localização e tente ao ar livre';
  @override
  String hops(int n) => '$n salto${n == 1 ? '' : 's'}';
  @override
  String get now => 'Agora';
  @override
  String inMin(int m) => 'Em $m min';
  @override
  String inHours(int h) => 'Em $h h';
  @override
  String agoMin(int m) => 'Há $m min';
  @override
  String agoHours(int h) => 'Há $h h';
  @override
  List<String> get compass => const ['N', 'NE', 'L', 'SE', 'S', 'SO', 'O', 'NO'];
  @override
  String get nearYou => 'Perto de você';
  @override
  String fromYou(String dist, String dir) => '$dist a $dir de você';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'Mensageiro sem rede';
  @override
  String get bootKeys => 'Chaves Ed25519/X25519';
  @override
  String get bootPack => 'OG-Pack 1 (mistura de contexto)';
  @override
  String get bootReady => 'Pronto';
  @override
  String get bootOn => 'Ativo';
  @override
  String get bootSlogan => 'Sem rede? Sem problema.';
  @override
  String get startApp => 'Iniciar app';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 Chats', '2 Mapa', '3 Malha', '4 Eu'];
  @override
  String get sosSemantic => 'Chamada de emergência';
  @override
  String get sosReceived => 'Emergência recebida';
  @override
  String get tap => 'Tocar';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n contato${n == 1 ? '' : 's'}';
  @override
  String get noContacts => 'Ainda sem contatos.';
  @override
  String get noContactsHint => 'Encontrem-se, abram os dois o OffGrid\ne adicionem-se em 3 malha.';
  @override
  String get whoNearby => '[ Quem está por perto? ]';
  @override
  String get typing => 'Escrevendo ...';
  @override
  String get noMessage => 'Ainda sem mensagens';
  @override
  String chatWith(String name, int unread) => 'Chat com $name${unread > 0 ? ', $unread não lida${unread == 1 ? '' : 's'}' : ''}';
  @override
  String get receiptLegend => '~ Aguardando  > a caminho  >> entregue  >>> lida  x não entregue';
  @override
  List<String> get receipts => const ['Aguardando', 'A caminho', 'Entregue', 'Lida', 'Não entregue'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'Nenhum sensor disponível';
  @override
  String get sendFailed => 'Falha ao enviar';
  @override
  String get stickerSem => 'Figurinha';
  @override
  String get attachSem => 'Anexo';
  @override
  String get messageHint => 'Escreve uma mensagem...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars caracteres -> OG-Pack $packed b -> rádio $air b';
  @override
  List<String> get stickerNames => const [
        'Aceno', 'Joinha', 'Obrigado', 'Risada', 'Triste', 'Coração', 'Abraço', 'Tanto faz', 'Cansado', 'Uau', 'Legal', 'Hã?', //
        'A caminho', 'Barraca', 'Fogo', 'Comida', 'Água', 'Café', 'Esperando', 'Casa', 'Carro', 'Bicicleta', 'Por aqui', 'Montanha', //
        'Sol', 'Chuva', 'Tempestade', 'Neve', 'Noite', 'Árvore', 'Rádio', 'Sem bateria', 'Rede', 'SOS', 'Primeiros socorros', 'Até logo',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'Foto ASCII';
  @override
  String get position => '[*] posição';
  @override
  String get onMap => '> No mapa';
  @override
  String get onMapSem => 'Mostrar no mapa';
  @override
  String get meetTitle => '>> Ponto de encontro';
  @override
  String get noName => '(Sem nome)';
  @override
  String get sensors => '[~] sensores';
  @override
  String get battery => 'Bateria';
  @override
  String get pressure => 'Pressão';
  @override
  String get altitude => 'Altitude';
  @override
  String get temperature => 'Temperatura';
  @override
  String get humidity => 'Umidade';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'Foto ${w}x$h · $levels níveis${color ? ' · Cor' : ''}';
  @override
  String get unknownContent => '[Conteúdo que esta versão não conhece]';
  @override
  String get poll => '? Enquete';
  @override
  String answerSem(String o) => 'Resposta $o';
  @override
  String get tapToVote => 'Toque para votar';
  @override
  String votes(int n) => '$n voto${n == 1 ? '' : 's'}';
  @override
  String get stop => '[ Parar ]';
  @override
  String get playSem => 'Ouvir mensagem de voz';
  @override
  String voiceInfo(String secs) => 'Voz $secs s · Codec2';
  @override
  List<String> get attachMenu => const ['!  Emergência', '[*] posição', '>> Encontro', '?  Enquete', '#  Foto', ')) voz', '~  Sensores'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'Enquete';
  @override
  String get question => 'Pergunta';
  @override
  String answer(String letter) => 'Resposta $letter';
  @override
  String get addAnswer => '+ Resposta';
  @override
  String get meetHere => 'Ponto de encontro aqui';
  @override
  String get meetHint => 'Nome, p. Ex. portão norte';
  @override
  String at(String time) => 'Às $time';
  @override
  String get photoAscii => 'Foto em ASCII';
  @override
  String get colorOn => 'Cor sim';
  @override
  String get colorOff => 'Cor não';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h caracteres · $bytes b no rádio';
  @override
  String get photoBig => 'Grande: melhor por Bluetooth/Wi-Fi';
  @override
  String get voiceTitle => 'Mensagem de voz';
  @override
  String get voiceIntro => 'Máx. 30 s · Codec2 1200 bit/s (150 b por segundo)';
  @override
  String recording(int secs) => '● Gravando  $secs s';
  @override
  String voiceSize(String secs, int bytes) => '$secs s · $bytes b no rádio';
  @override
  String get noMic => 'Sem acesso ao microfone';
  @override
  String get recStart => '[ Começar a gravar ]';
  @override
  String get listen => '[ > Ouvir ]';
  @override
  String get photo => 'Foto';
  @override
  String get camera => '[ Câmera ]';
  @override
  String get gallery => '[ Galeria ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[Posição]';
  @override
  String get sumMeet => '[Ponto de encontro]';
  @override
  String get sumPoll => '[Enquete]';
  @override
  String get sumVote => '[Voto]';
  @override
  String get sumSensors => '[Sensores]';
  @override
  String get sumPhoto => 'Foto';
  @override
  String sumVoice(int secs) => '[Voz $secs s]';
  @override
  String get sumContent => '[Conteúdo]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> Mapa';
  @override
  String get loadingMap => 'Carregando mapa ...';
  @override
  String get zoomIn => 'Aproximar';
  @override
  String get zoomOut => 'Afastar';
  @override
  String get toMe => 'Até mim';
  @override
  String get meetDefault => 'Ponto de encontro';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! Emergência';
  @override
  String get sosSendSem => 'Enviar emergência, toque longo';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'Enviado\n\nDe novo:\ntoque longo';
  @override
  String get sentNoPos => 'Enviado a todos – sem posição (sem GPS)';
  @override
  String sentPos(String acc) => 'Enviado a todos · Posição ±$acc';
  @override
  String sosInNet(int n) => 'Emergências na rede: $n';
  @override
  List<String> get sosCodes => const ['Ajuda', 'Ferido', 'Médico', 'Perdido', 'Fogo', 'Água/comida', 'Soterrado'];
  @override
  String get unknown => 'Desconhecido';
  @override
  String get positionUnknown => 'Posição desconhecida';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> Eu';
  @override
  String get name => 'Nome';
  @override
  String get renameSem => 'Mudar nome';
  @override
  String logoInfo(String style, String v) => 'Logo: $style · V$v · 2 b, enviado uma vez';
  @override
  String get logoStyle => 'Estilo do logo';
  @override
  List<String> get logoNames => const [
        'Orbe', 'Pulso', 'Cristal', 'Flor', 'Espiral', 'Moiré', //
        'Planeta', 'Olho', 'Chama', 'Estrela', 'Onda', 'Favo',
      ];
  @override
  String get newVariant => '[ # Nova variante ]';
  @override
  String get appearance => 'Aparência';
  @override
  String accentSem(String n) => 'Cor de destaque $n';
  @override
  List<String> get accentNames => const ['Fósforo', 'Âmbar', 'Ciano', 'Magenta', 'Gelo'];
  @override
  String get animation => 'Animação';
  @override
  String get scanlines => 'Linhas de varredura';
  @override
  String get language => 'Idioma';
  @override
  String get languageAuto => 'Como o celular';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'Rádio';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'Enviado: $frames pacotes ($sent) · guardado para outros: $stored';
  @override
  String get logTitle => 'Registro';
  @override
  String get searching => 'Procurando';
  @override
  String get nearbyHint => 'Outros celulares com OffGrid\naparecem aqui (Bluetooth ligado ou no mesmo\nWi-Fi / hotspot, app aberto).';
  @override
  String get contactHint => 'Ao adicionar, comparem o código nos dois celulares. Se for igual, vocês estão mesmo conectados.\n'
      'Os dois precisam se adicionar. Depois funciona também através de outros celulares (malha).';
  @override
  String get addContact => '+ Contato';
  @override
  String addTitle(String handle) => '> Adicionar $handle?';
  @override
  String addBody(String fp, String name, String mine) => 'Comparem o código.\n'
      'No outro celular deve aparecer:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (você)\n\n'
      'Se não bater, é outra pessoa.';
  @override
  String get cancel => 'Cancelar';
  @override
  String get matches => 'Confere';
  @override
  String get wifi => 'Wi-Fi';
  @override
  String lastRate(String r) => 'Último $r';
  @override
  String get enduranceToggle => 'Modo resistência';
  @override
  String get enduranceInfo => 'Rádio mais económico (procura e anuncia com menos frequência), sem animações, a app acorda menos vezes. As mensagens chegam um pouco mais tarde. Para muitas horas sem energia.';
  @override
  String get enduranceOn => 'A resistir';
  @override
  String get enduranceHint => 'Bateria fraca – ligar o modo resistência?';
  @override
  String get switchOn => 'Ligar';
  @override
  String wakesPerMin(int n) => 'Despertares: $n× por minuto';
  @override
  String loraState(int airtime, int queued, int held) => 'Módulo de rádio conectado · tempo de antena $airtime % usado · $queued mensagens à espera · $held guardadas para você';
  @override
  String get notOverLora => 'Não vai por LoRa – à espera de Bluetooth ou WiFi';
  @override
  String get bigText => 'Letra grande (125 %)';
  @override
  String get normalCaseToggle => 'Maiúsculas e minúsculas';
  @override
  String get noWifi => 'Sem Wi-Fi. Ligue um roteador ou o hotspot\nde um celular, os dois na mesma rede.';
  @override
  String myAddress(String a) => 'Meu endereço  $a\n'
      'Celulares no mesmo Wi-Fi se encontram sozinhos.\n'
      'Senão: digite o endereço do outro celular.';
  @override
  String get connect => 'Conectar';
  @override
  String get connected => 'Conectado';
  @override
  String get unreachable => 'Inacessível. Mesmo Wi-Fi? Endereço certo?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'Ligado', 'Desligado', 'Não permitido', 'Indisponível'];
  @override
  String status(String ble, String wifi, int near) => 'Bluetooth $ble$wifi · $near por perto';
  @override
  String get wifiNoNet => 'Wi-Fi: sem rede';
  @override
  String get wifiDirect => 'Wi-Fi direto';
  @override
  String get mtInfo => 'Parear um rádio Meshtastic: SOS, "Estou em segurança", busca e mensagens curtas passam também pela rede Meshtastic, num canal próprio chamado "OffGrid". Para isso o app configura um espaço de canal livre no rádio. Outros rádios Meshtastic repassam sem ler.';
  @override
  String get mtScan => '[ Procurar rádios ]';
  @override
  String get mtStop => '[ Parar busca ]';
  @override
  String get mtNone => 'Nenhum rádio encontrado ainda. Bluetooth ligado no rádio?';
  @override
  String mtStatus(int state, String n, int s) => ['Desconectado', 'Conectando a $n ... (o PIN está no display, senão 123456)', 'Lendo configurações de $n ...', 'Conectado: $n · Canal OffGrid (espaço $s)', '$n: os 8 espaços de canal estão ocupados. Libere um no app Meshtastic.'][state];
  @override
  String mtStats(int a, int b, int c) => 'Enviadas $a · Recebidas $b · Freadas $c';
  @override
  String get mtForget => 'Desconectar';
  @override
  String logStarted(String h, String adv) => 'Iniciado como $h ($adv)';
  @override
  String logContact(String h) => 'Contato: $h';
  @override
  String logHello(String h) => 'Olá de $h';
  @override
  String logSos(String h) => '!SOS de $h';
  @override
  String logConnecting(String n) => 'Conectando com $n';
  @override
  String logWifiConnecting(String a) => 'Conectando por Wi-Fi com $a';
  @override
  String logWifiUnreachable(String a) => 'Wi-Fi: $a inacessível';
  @override
  String logLink(int link, bool me, int chunk) => 'Conexão $link (${me ? 'eu' : 'o outro'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'Conexão $link encerrada';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> Configuração';
  @override
  String get yourName => 'Seu nome';
  @override
  String get nameHint => 'P. ex. Ana';
  @override
  String get done => '[ Pronto ]';
  @override
  String get viewDots => 'Pontos';
  @override
  String get viewAscii => 'ASCII';
  @override
  String get contrast => 'Contraste';
  @override
  String get brightness => 'Brilho';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Frases de emergência';
  @override
  String get phraseHint => 'Chega no idioma de quem lê';
  @override
  List<String> get phraseCats => const ['Situação', 'Preciso', 'Saúde', 'Perigo', 'Resposta'];
  @override
  String get phraseUnknown => 'Frase';
  @override
  String phrasePicked(int n, int b) => '$n/8 escolhidas · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'Estou bem',
        2: 'Somos # pessoas',
        3: '# Feridos',
        4: '# Crianças conosco',
        5: 'Preciso de ajuda',
        6: 'Vou ficar aqui',
        7: 'Vamos seguir em frente',
        8: 'Estou indo até você',
        9: 'Esperando no ponto de encontro',
        10: 'Bateria em # %',
        11: 'Preso, não consigo sair',
        12: 'Perdi meu grupo',
        20: 'Precisamos de água',
        21: 'Precisamos de comida',
        22: 'Precisamos de remédios',
        23: 'Precisamos de um médico',
        24: 'Precisamos de abrigo',
        25: 'Precisamos de cobertores, roupas quentes',
        26: 'Precisamos de energia para carregar',
        27: 'Precisamos de transporte',
        28: 'Precisamos de comida de bebê, fraldas',
        40: 'Sangramento forte',
        41: 'Osso quebrado',
        42: 'Dificuldade para respirar',
        43: 'Alguém está inconsciente',
        44: 'Há uma grávida conosco',
        45: 'Precisa de remédio contínuo (ex. insulina)',
        46: 'Queimaduras',
        60: 'Fogo',
        61: 'A água está subindo',
        62: 'Risco de desabamento',
        63: 'Estrada bloqueada',
        64: 'Cheiro de gás',
        65: 'Tiros ou combates por perto',
        66: 'Não venham para cá',
        67: 'Água não potável',
        80: 'Sim',
        81: 'Não',
        82: 'Entendido',
        83: 'A ajuda está a caminho',
        84: 'Chego em # minutos',
        85: 'Onde você está?',
        86: 'Fique onde está',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'Seguro';
  @override
  String get seekTag => 'Busca';
  @override
  List<String> get notfallTabs => const ['SOS', 'Seguro', 'Pessoas', 'Localizar'];
  @override
  String get safeTitle => 'Estou em segurança';
  @override
  String get safeInfo => 'Vai abertamente para todos, à prova de falsificação. Quem procurar o teu nome encontra, mesmo mais tarde. Posição só aproximada e só se quiseres.';
  @override
  List<String> get safeStatus => const ['Em segurança', 'Ferido leve', 'Num abrigo', 'A sair da área', 'Preciso de ajuda, não urgente'];
  @override
  String get safePeople => 'Pessoas';
  @override
  String safePeopleN(int n) => n == 0 ? 'Sozinho' : n == 1 ? '1 Pessoa' : '$n pessoas';
  @override
  String get safeName => 'Nome pelo qual te procuram';
  @override
  String get safeWithPos => 'Enviar posição (~1 km)';
  @override
  String get safeSend => '[ atualizar / enviar estado ]';
  @override
  String safeSent(String t) => 'Enviado · $t. Enviar de novo substitui.';
  @override
  String get seekHint => 'Procurar um nome';
  @override
  String get seekSend => '[ Procurar na malha ]';
  @override
  String seekSent(String q) => 'Busca por "$q" enviada. As respostas aparecem aqui.';
  @override
  String get seekTooShort => 'Pelo menos 2 caracteres';
  @override
  String safeInNet(int n) => 'Avisos na malha ($n)';
  @override
  String seekingYou(String q) => 'Alguém procura por ti ("$q")';
  @override
  String get seekingYouAct => 'Toca: enviar "Estou em segurança"';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'Mensageiro sem rede. Este telemóvel partilha a app, sem internet.';
  @override
  String get webGetApk => '[ Descarregar a app Android ]';
  @override
  String get webApkHint => 'Depois abre e permite "Instalar apps desconhecidas".';
  @override
  String get webOpenBrowser => '[ Participar já no navegador ]';
  @override
  String get webBrowserHint => 'Para iPhone e todos os outros: mensagens, SOS, "Estou em segurança", busca. Sem instalar, cerca de 250 KB.';
  @override
  String get webNothing => 'Agora não há nada para descarregar aqui.';
  @override
  String get guestTitle => 'Acesso de emergência';
  @override
  String get guestIntro => 'Estás ligado à malha OffGrid através de um telemóvel próximo, sem internet. Deixa esta página aberta.';
  @override
  String get guestYourName => 'O teu nome (para te encontrarem)';
  @override
  String get guestStart => '[ Começar ]';
  @override
  String get guestConnecting => 'A ligar …';
  @override
  String guestConnected(String a) => 'Ligado via $a';
  @override
  String get guestLost => 'Ligação perdida, a tentar de novo …';
  @override
  String get guestWaiting => 'À espera do telemóvel …';
  @override
  String guestChatWith(String a) => 'Mensagens com $a';
  @override
  String get guestWrite => 'Mensagem';
  @override
  String get guestTabChat => 'Chat';
  @override
  String get guestNoGps => 'Aqui o navegador não tem GPS. Diz no chat onde estás.';
  @override
  String get guestSosIdle => 'S O S\n\nToca';
  @override
  String get guestSosArmed => 'Toca outra vez:\nSOS para todos';
  @override
  String get shareInfo => 'Sem internet: outros telemóveis carregam a app a partir deste. Android recebe a app completa, iPhone e os outros uma página de emergência leve no navegador.';
  @override
  String get shareHotspot => '[ Criar WiFi próprio ]';
  @override
  String get shareNoNet => 'Sem WiFi. Cria um WiFi próprio ou liga o hotspot nas definições.';
  @override
  String shareStats(int a, int b, int c) => 'Carregado: app $a× · Navegador $b× · Convidados ligados: $c';
  @override
  String shareHotspotFailed(String a) => 'O WiFi próprio não funciona ($a). Liga o hotspot nas definições.';
  @override
  String get shareOwnWifi => 'Ou todos no mesmo WiFi / hotspot:';
  @override
  String get buriedBtn => '[ Modo soterrado ]';
  @override
  String get buriedHint => 'Preso? Envia sinal de vida por dias, poupa bateria.';
  @override
  String get buriedTitle => 'SOTERRADO';
  @override
  String get buriedBeacon => 'Envia sinais de vida por BLE durante dias';
  @override
  String buriedBattery(int pct, String left) => 'Bateria: $pct% · Dura ~$left';
  @override
  String get buriedNoBattery => 'Bateria: desconhecida';
  @override
  String duration(int d, int h) => d > 1 ? '$d dias $h h' : d == 1 ? '1 dia $h h' : '$h h';
  @override
  List<String> get buriedTips => const ['Bata em vez de gritar: poupa forças', 'Proteja boca e nariz do pó', 'Mantenha o celular aquecido junto ao corpo', 'Ouviu socorristas? Bata, depois chame'];
  @override
  String get buriedSendNow => '[ Enviar SOS agora ]';
  @override
  String get buriedStop => '[ terminar: segurar (3s) ]';
  @override
  String sosRepeats(int n) => 'Chamou $n×';
  @override
  String logBuriedOn(String adv) => 'Modo soterrado ligado ($adv)';
  @override
  String get logBuriedOff => 'Modo soterrado desligado';
  @override
  String logBuriedSeen(String n, int rssi) => '!! Pessoa soterrada por perto: $n ($rssi dBm)';
  @override
  String get searchTitle => 'Modo de busca';
  @override
  String get searchInfo => 'Mostra celulares soterrados por perto. Ande devagar, segure o celular parado: quanto mais forte o sinal, mais perto. O Bluetooth busca rápido e gasta mais bateria.';
  @override
  String get searchSoundOn => '[ Som: sim ]';
  @override
  String get searchSoundOff => '[ Som: não ]';
  @override
  String get searchNone => 'Nenhum celular soterrado ao alcance ainda (Bluetooth alcança uns 10–30 m, menos entre escombros).';
  @override
  String get searchWarmer => 'Mais perto ++';
  @override
  String get searchColder => 'Mais longe --';
  @override
  String get searchSteady => 'Igual';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => 'Há $s s';
  @override
  String get searchFoundBtn => '[ marcar como encontrado ]';
  @override
  String searchFoundBy(String who, String at) => 'Encontrado por $who · $at';
  @override
  String logFound(String a, String b) => 'Encontrado: $a (por $b)';
  @override
  String get protectTitle => 'Proteção de rádio';
  @override
  List<String> get protectModes => const ['Normal', 'Discreto', 'Invisível'];
  @override
  String get protectWarn => 'Com honestidade: todo rádio pode ser localizado. Até "Invisível" transmite assim que você escreve ou se conecta.';
  @override
  String get wipeBtn => '[ apagar tudo: segurar (3s) ]';
  @override
  String get wipeInfo => 'Apaga na hora chave, contatos, conversas e ajustes. Não dá para desfazer.';
  @override
  String logProtect(String m) => 'Modo proteção: $m';
  @override
  List<String> get markKinds => const ['Água', 'Comida', 'Abrigo', 'Médico', 'Luz/carregar', 'Rede', 'Ponto de encontro', 'Perigo', 'Bloqueado', 'Fogo', 'Alagado', 'Desabamento'];
  @override
  String get markHint => 'Segurar: marcar um ponto\n(+ água, ! perigo, ponto de encontro)';
  @override
  String get markAddTitle => 'Adicionar ponto aqui – visível para todos:';
  @override
  String markSent(String k) => '"$k" enviado';
  @override
  String markInfo(int yes, int no, String ago, int known) => 'Confirmado por $yes${known > 0 ? ' · $known ${known == 1 ? 'contato' : 'contatos'}' : ''}${no > 0 ? ' · $no: não vale mais' : ''} · Último $ago';
  @override
  String markLeft(String d) => 'Vale mais $d';
  @override
  String get markYes => '[ É verdade ]';
  @override
  String get markNo => '[ Não vale mais ]';
  @override
  String get bgInfo => 'Senão o Android encerra o app em segundo plano depois de um tempo. Assim o OffGrid mostra uma notificação fixa e continua repassando mensagens, mesmo com o app fechado. Gasta um pouco de bateria.';
  @override
  String bgText(int n) => 'Transmitindo em segundo plano · $n por perto';
  @override
  String get bgBuried => 'Modo soterrado: enviando sinais de vida';
  @override
  String get protectBlink => 'Visível por um instante a cada 60 s';
  @override
  String get calcTitle => 'Calculadora';
  @override
  String get calcBtn => '[ disfarce: modo calculadora ]';
  @override
  String get calcInfo => 'O app passa a parecer uma calculadora (que calcula de verdade) e continua transmitindo. Para voltar: digite o código e aperte =. A calculadora continua mesmo após reiniciar, até o código. Enquanto isso, não há avisos de novas mensagens nem de chamados de emergência.';
  @override
  String get calcCodeHint => 'Código (4–8 dígitos)';
  @override
  String get calcStart => '[ Iniciar ]';
  @override
  String get calcBadCode => 'O código precisa de 4–8 dígitos';

  @override
  List<String> get radioIssues => const ['O Bluetooth está desligado – não é possível enviar mensagens', 'O OffGrid não pode usar o Bluetooth – não é possível enviar mensagens', 'Este aparelho não tem Bluetooth – as mensagens só vão por Wi-Fi', 'Este navegador não tem Bluetooth – use Chrome ou edge, ou o Wi-Fi de um celular com OffGrid', 'Conecte o navegador por Bluetooth a um celular com OffGrid ou um módulo LoRa por perto'];

  @override
  List<String> get radioFixes => const ['Ligar', 'Permitir', '', '', 'Conectar'];

  @override
  String get sosWaiting => 'S O S\n\nAguardando\nconexão';

  @override
  String sosQueued(String? acc) => "Ainda não enviado: nenhum aparelho ao alcance. Seu SOS sai automaticamente assim que houver um por perto${acc == null ? ' (sem posição)' : ' · Posição ±$acc'}";

  @override
  String get startFailed => 'O OffGrid não conseguiu iniciar. Feche e abra o app de novo; se não resolver, reinstale.';

  @override
  String sosHeard(int n) => n == 0 ? 'Ainda não exibido em nenhum outro aparelho' : 'Exibido em $n aparelho${n == 1 ? '' : 's'}';

  @override
  String sosOnTheWay(int n) => '$n a caminho';

  @override
  String sosEta(int m) => 'Aprox. $m min';

  @override
  String get sosEtaNone => 'Sem horário';

  @override
  String sosBattery(int b) => 'Bateria $b %';

  @override
  String get sosRepeatInfo => 'Repete a cada 5 min com posição e bateria até você encerrar';

  @override
  String get sosEnd => 'Encerrar SOS';

  @override
  String get sosEndHint => 'Envia a todos o fim do alerta (“estou em segurança”)';

  @override
  String sosEnded(String time) => 'Fim do alerta $time · Em segurança';

  @override
  String get sosComeBtn => 'Estou indo';

  @override
  String get sosComeChange => 'Mudar horário';

  @override
  String get sosReplyBtn => 'Responder';

  @override
  String get sosMapBtn => 'Mapa';

  @override
  String get sosComeTitle => 'Quando você chega? Todos veem que você está indo.';

  @override
  String get sosComeWithPos => 'Enviar também minha localização';

  @override
  String sosYouComing(String eta) => 'Você está a caminho · $eta';

  @override
  String get sosContactNote => 'De um SOS · Não verificado · Some 72 h após o fim do alerta';

  @override
  String get sosContactKeep => 'Manter';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'Por pacote: cabeçalho 10 b · dica 2 b · soma de verificação 16 b';
  @override
  String logoShort(String style) => 'Logo: $style';
  @override
  String get encrypted => 'criptografado';
  @override
  String get techToggle => 'Dados técnicos';
  @override
  String get techTitle => 'Técnica';
  @override
  String get helpTitle => 'Ajuda';
  @override
  Map<String, String> get help => const {
        'Hop': 'Um salto de celular para celular. "2 hops" quer dizer que a mensagem passou por outros dois celulares.',
        'Malha': 'A rede de todos os celulares por perto. Cada um repassa mensagens, também de desconhecidos: assim funciona sem internet nem rede móvel.',
        'Criptografado': 'Só vocês dois podem ler a mensagem, nem os celulares no meio.',
        'À prova de falsificação': 'Cada mensagem leva uma assinatura digital. Ninguém pode enviar algo em seu nome nem alterá-lo.',
        'LoRa': 'Rádio a vários quilômetros com um pequeno aparelho extra. Muito lento: só texto, sem fotos nem voz.',
        'Tempo de antena': 'Rádios só podem transmitir parte do tempo. O número mostra quanto disso o aparelho LoRa está usando.',
        'OG-Pack': 'O app compacta o texto antes de enviar, para passar mais rápido pelo rádio.',
        'Byte (b)': 'Medida de tamanho. Quanto menos bytes, mais rápido chega uma mensagem.',
        'Entrega': '~ Aguardando: ainda no seu celular. > A caminho: outro aparelho está levando. >> Entregue: no celular do destinatário. >>> Lida: aberta (se a pessoa mostrar isso). x Não entregue: desistido após 24 h. Toque numa mensagem para ver o percurso.',
        'Internet': 'Se o celular tem wi-fi ou dados móveis, as mensagens também vão por relés públicos (intermediários na internet). Ficam lá até 24 h caso o destinatário esteja offline. Chamadas de emergência também chegam a todos na área.',
        'Grupo': 'Até 16 pessoas com uma chave comum. Qualquer membro pode convidar; os admins podem remover. O teu telemóvel vai buscar aos outros as mensagens perdidas dos últimos 7 dias.',
        'Mapas': 'Ruas, caminhos e lugares para quando não há rede, em níveis: arredores (também prédios, lojas e paradas), região (todas as ruas e caminhos com nomes), país (todas as ruas), aproximado. Carregados via OpenFreeMap (OpenStreetMap), por padrão só no wi-fi. Você pode passar os mapas carregados para celulares próximos.',
        'Link de contato': 'Permite que alguém adicione você sem se encontrarem: por um link em outro app ou por um código QR. Contém seu nome e sua chave pública. Um novo link anula o antigo.',
        'Apagar sozinho': 'As mensagens somem após o tempo escolhido em todos os celulares da conversa. Para quem envia conta desde o envio; para quem recebe, desde a leitura.',
        'Backup': 'Um arquivo criptografado com sua identidade, seus contatos e suas conversas. Com ele você muda para um celular novo.',
      };
  @override
  List<String> get strengthWords => const ['fraco', 'médio', 'forte'];
  @override
  String signal(String word) => 'Sinal $word';
  @override
  String peilTarget(String who) => 'Sinal: $who';
  @override
  String get peilStart => 'Segure o celular na frente do peito e gire devagar uma volta inteira (uns 20 s). O seu corpo bloqueia o sinal por trás: é assim que o app encontra a direção.';
  @override
  String get peilStartBtn => '[ Achar a direção ]';
  @override
  String peilTurning(int deg) => 'Continue girando devagar … $deg° de 360°';
  @override
  String get peilUnclear => 'Sem direção clara: o sinal é igual em volta. Ande alguns metros e gire de novo.';
  @override
  String get peilGo => 'Ande devagar para onde a seta aponta. Se o sinal enfraquecer bem, o app avisa.';
  @override
  String get peilRecheck => 'O sinal está enfraquecendo. Pare e confira a direção de novo.';
  @override
  String get peilAgainBtn => '[ Girar de novo ]';
  @override
  String get peilNear => 'Muito perto: procure devagar, chame, bata, escute.';
  @override
  String get peilNoCompass => 'Este aparelho não tem bússola: siga o sinal, mais forte é mais perto.';
  @override
  String get peilPick => '[ Seguir ]';
  @override
  String get peilSem => 'Seta de direção';
  @override
  String get waitNoOne => 'Ainda nenhum celular ao alcance. Chegue mais perto de outras pessoas ou suba mais alto – a mensagem sai sozinha.';
  @override
  String longWay(String name) => 'Ainda não chegou. A rede continua levando a mensagem por até 24 h, até $name ficar ao alcance.';
  @override
  String failedInfo(String name) => 'Não foi possível alcançar $name em 24 h.';
  @override
  String get resendBtn => '[ Enviar de novo ]';
  @override
  String get receiptTitle => 'Entrega';
  @override
  String get receiptSentAt => 'Enviada';
  @override
  String get lageTitle => 'Situação';
  @override
  String lageLink(int n) => n == 0 ? 'Ninguém ao alcance – as mensagens aguardam' : n == 1 ? '1 celular por perto' : '$n celulares por perto';
  @override
  String lageSos(int n) => n == 0 ? 'Nenhuma chamada de emergência por perto' : n == 1 ? '1 chamada de emergência por perto · toque' : '$n chamadas de emergência por perto · toque';
  @override
  String lageOk(int n) => '$n em segurança';
  @override
  String lageHelp(int n) => n == 1 ? '1 precisa de ajuda' : '$n precisam de ajuda';
  @override
  String lageNone(int n) => '$n sem notícias';
  @override
  String get lagePeople => 'Minha gente';
  @override
  String get lageNoNews => 'Sem notícias';
  @override
  String lageLastHeard(String time) => 'último sinal $time';
  @override
  String lageSafeDone(String time) => 'Em segurança desde $time · alterar';
  @override
  String get lageConnected => 'Conectado';
  @override
  String get netTitle => 'Internet';
  @override
  String get netToggle => 'Usar a internet';
  @override
  String get netMobileToggle => 'Fotos e voz também pelos dados móveis';
  @override
  String get netInfo => 'Quando o celular tem internet, as mensagens também passam por relés públicos – criptografadas, até para contatos distantes. O relé não vê o que você escreve. Mas vê seu endereço IP e a região aproximada, e consegue saber quais aparelhos conversam entre si. Sem internet tudo continua pelo rádio.';
  @override
  String get netProtectOff => 'No modo de proteção discreto e invisível a internet fica desligada.';
  @override
  String netLine(int up, int total) => up == 0 ? 'Internet: nenhum relé disponível' : 'Internet: $up de $total relés conectados';
  @override
  String get netLineOff => 'Internet desligada';
  @override
  List<String> get relayStates => const ['desligado', 'conectando', 'conectado', 'com falha'];
  @override
  String get logNetOn => 'Internet ligada';
  @override
  String get logNetOff => 'Internet desligada';
  @override
  String logNet(int up, int total) => 'Internet: $up/$total relés';
  @override
  String get groupTag => 'grupo';
  @override
  String get groupInvite => 'Convite para um grupo';
  @override
  String members(int n) => n == 1 ? '1 membro' : '$n membros';
  @override
  String get groupOpen => 'Abrir';
  @override
  String get groupJoin => 'Entrar';
  @override
  String logGroupRemoved(String who) => 'Removido de um grupo por $who';
  @override
  String get newGroup => 'Novo grupo';
  @override
  String get groupName => 'Nome do grupo';
  @override
  String get groupInviteWho => 'Quem convidar?';
  @override
  String get groupCreate => 'Criar';
  @override
  String get groupAdmin => 'Admin';
  @override
  String get groupInviteBtn => 'Convidar';
  @override
  String get groupLeave => 'Sair';
  @override
  String groupLeaveAsk(String name) => 'Sair de «$name»? O histórico será apagado neste telemóvel.';
  @override
  String get makeAdmin => 'Tornar admin';
  @override
  String get removeMember => 'Remover';
  @override
  String removeAsk(String who) => 'Remover $who do grupo? Todos os outros recebem uma chave nova.';
  @override
  String get groupRemovedNote => 'Já não estás neste grupo.';
  @override
  String get deleteChat => 'Apagar chat';
  @override
  String groupDelivered(int d, int n) => 'chegou a $d de $n';
  @override
  String groupRead(int r, int n) => 'lida por $r de $n';
  @override
  String get receiptNotYet => 'ainda não';
  @override
  String get groupFull => 'O grupo está cheio (16).';
  @override
  String get groupNearbyHint => 'Ainda não é contacto? Aqui podes adicionar quem está perto – compara primeiro o código.';
  @override
  String groupInvited(String who) => 'Convite enviado a $who';
  @override
  String get groupNoContacts => 'Todos os contactos já estão no grupo.';
  @override
  String get groupCatchUp => 'O teu telemóvel vai buscar aos outros membros as mensagens perdidas dos últimos 7 dias.';
  @override
  String get groupInfoSem => 'Membros e definições do grupo';
  @override
  String get iosHint => 'iPhone: mais fiável com a app aberta. Em segundo plano encontra mal outros iPhones; os Android, sim.';
  @override
  String get mapsInfo => 'Ruas, caminhos e lugares para quando não há rede. Dados do mapa © colaboradores do OpenStreetMap, carregados via OpenFreeMap.';
  @override
  String get mapsNoWeb => 'Carregar mapas só funciona no app, não no navegador.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB para baixar · ~$kept MB no celular';
  @override
  String get mapsWhere => '[ GPS: Onde estou? ]';
  @override
  String stageArea(String town) => 'Arredores de $town (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'tudo: prédios, nomes de ruas, lojas, paradas', 'state': 'todas as ruas e caminhos com nomes', 'country': 'todas as ruas, muitos caminhos, lugares', 'coarse': 'aproximado: autoestradas e cidades'};
  @override
  Map<String, String> get stageNames => const {'area': 'arredores', 'state': 'região', 'country': 'país', 'coarse': 'aproximado'};
  @override
  String get mapsNoGps => 'Sem GPS. Escolha países:';
  @override
  Map<String, String> get continents => const {'africa': 'África', 'antarctica': 'Antártida', 'asia': 'Ásia', 'europe': 'Europa', 'northamerica': 'América do Norte', 'oceania': 'Oceania', 'seas': 'Mares', 'southamerica': 'América do Sul'};
  @override
  String stageCoarse(String continent) => 'Escolher países da $continent …';
  @override
  String get mapsAll => 'todos';
  @override
  String mapsLoadBtn(int mb) => '[ Carregar · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'Sem wi-fi: carrega assim que houver wi-fi (ou permita dados móveis abaixo).';
  @override
  String get mapsPrivacy => 'Ao carregar, o OpenFreeMap vê qual região você carrega, como em qualquer mapa online. Nada mais sai do celular.';
  @override
  String get mapsNone => 'Nenhum mapa carregado ainda. O mapa base (países, costas, regiões) está sempre incluído.';
  @override
  String get mapsNewHead => 'Carregar mapa';
  @override
  Map<String, String> get jobStates => const {'running': 'carregando', 'waitwifi': 'esperando wi-fi', 'waitnet': 'esperando internet', 'paused': 'pausado', 'failed': 'erro ao carregar – tente mais tarde'};
  @override
  String get mapsPause => '[ Pausar ]';
  @override
  String get mapsResume => '[ Continuar ]';
  @override
  String get mapsCancel => '[ Cancelar ]';
  @override
  String mapsStand(String date) => 'Dados de $date';
  @override
  String get mapsSend => '[ Passar ]';
  @override
  String get mapsRefresh => '[ Atualizar ]';
  @override
  String get mapsDelete => '[ Apagar ]';
  @override
  String get mapsNearbyInfo => 'Um celular próximo toca em “Passar” num mapa. Vocês precisam estar no mesmo wi-fi ou no hotspot dele (Configurações > Compartilhar app).';
  @override
  String get mapsSearch => '[ Procurar ]';
  @override
  String get mapsSearching => '[ Procurando … ]';
  @override
  String get mapsNoneNearby => 'Nenhum mapa encontrado. Vocês estão no mesmo wi-fi?';
  @override
  String get mapsGet => '[ Carregar ]';
  @override
  String get mapsGot => 'carregado';
  @override
  String get mapsSendTitle => 'Passar mapa';
  @override
  String get mapsSendInfo => 'O mapa agora está compartilhado. O outro celular precisa estar no mesmo wi-fi ou no seu hotspot (Configurações > Compartilhar app). Lá: Configurações > Mapas offline > De celulares próximos > Procurar.';
  @override
  String get mapsStop => '[ Pronto ]';
  @override
  String statusPeers(int n) => '$n peer${n == 1 ? '' : 's'}';
  @override
  String statusBattery(int p) => 'Bateria: $p%';
  @override
  String get notfallTitle => 'Emergência e SOS';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'Primeiro início';
  @override
  String get sosHold => 'Segurar (3s)';
  @override
  String get sosHoldSub => 'Envia SOS com GPS a todos';
  @override
  String get quickTitle => 'Mensagem rápida (1 byte / multi-lang)';
  @override
  String get rescueBtn => 'Modo resgate';
  @override
  String modeActive(String m) => 'Modo $m ativo:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'Segundo plano e bateria';
  @override
  String get pageLora => 'LoRa & Meshtastic';
  @override
  String get pageShare => 'Partilhar sem rede';
  @override
  String get pageContact => 'Contacto e chaves';
  @override
  String get pageMaps => 'Mapas offline';
  @override
  String get pageMesh => 'Mesh e nós';
  @override
  String get pageSafe => 'A salvo e procurar';
  @override
  String get pageSearch => 'Localizar (resgate)';
  @override
  String get transports => 'Transports';
  @override
  String meshLine(int n, int h) => 'Peers perto: $n · saltos ativos: 1-$h';
  @override
  String get peersTitle => 'Peers perto';
  @override
  String get relayTitle => 'Mesh Relay Status';
  @override
  String get relayOn => 'Active';
  @override
  String get relayOff => 'Off';
  @override
  String relayInfo(int n, int k) => 'Enviados: $n pac. · em buffer: $k';
  @override
  String get meshLegend => '=== direto · ··· através de outros';
  @override
  String get safeSection => 'Enviar mensagem de estado';
  @override
  String get seekSection => 'Procurar pessoas na rede';
  @override
  String get seekLabel => 'Procurar:';
  @override
  String get nameLabel => 'Nome:';
  @override
  String get inputLabel => 'Entrada:';
  @override
  String get statusLabel => 'Estado:';
  @override
  String get statusNone => 'Nada comunicado ainda';
  @override
  String get peopleCount => 'Pessoas:';
  @override
  String get buriedActive => 'Modo soterrado ativo';
  @override
  String get buriedCall => 'SOS:';
  @override
  String buriedCallInfo(int n, String at) => 'enviado $n× · próximo às $at';
  @override
  String get buriedEnergy => 'Bateria e energia';
  @override
  String get buriedEco => '[ ecrã escuro · rádio reduzido ]';
  @override
  String get tipsTitle => 'Conselhos:';
  @override
  String get searchShort => 'Localizar: telemóveis soterrados perto';
  @override
  String get signalLabel => 'Sinal';
  @override
  String get distLabel => 'Distância';
  @override
  String get trendLabel => 'Tendência';
  @override
  String get detectedTitle => 'Chamadas detetadas';
  @override
  String get setupWelcome => 'Bem-vindo ao OffGrid - mesh messenger';
  @override
  String get langHead => 'Idioma / Language';
  @override
  String get nameHead => 'O teu nome e alias';
  @override
  String get keyLine => 'A gerar chave...';
  @override
  String get logoLine => 'Estilo do logo:';
  @override
  String get mapHead => 'Carregar um mapa offline?';
  @override
  String get finish => 'Concluir e começar';
  @override
  String get mapsSource => 'Fonte: OpenStreetMap via OpenFreeMap';
  @override
  String get sizeLabel => 'Tamanho:';
  @override
  String get installed => 'Instalado [ok]';
  @override
  String get ready => 'Pronto';
  @override
  String get mapTransfer => 'Transferência de mapas (mesh)';
  @override
  String get wifiOnly => 'Descarregar só com Wi-Fi';
  @override
  String get shareLead => 'Sem internet? Passa a app diretamente:';
  @override
  String get shareStart => '[ começar a partilhar ]';
  @override
  String get shareStep1 => '1. Ligar ao Wi-Fi';
  @override
  String get shareStep2 => '2. Abrir no navegador';
  @override
  String shareNet(String s) => 'Rede: $s';
  @override
  String sharePass(String s) => 'Palavra-passe: $s';
  @override
  String get guestHead => 'Acesso de convidado (og-web)';
  @override
  String get fpLabel => 'Impressão digital (Ed25519):';
  @override
  String get fpCheck => '[ verificar impressão ]';
  @override
  String fpCompare(String mine) => 'Comparem os códigos nos dois telemóveis. O outro tem de mostrar este código. O teu código: $mine';
  @override
  String get verified => '[x] VERIFICADO';
  @override
  String get unverified => '[!] NÃO VERIFICADO';
  @override
  String get verifyBtn => '[✓ confirmar: em pessoa]';
  @override
  String get cryptoTitle => 'Dados criptográficos:';
  @override
  String get cryptoInfo => 'Troca X25519: ativa\nChaCha20-Poly1305: ponta a ponta';
  @override
  String get radioModule => 'External Radio Module';
  @override
  String get noModule => 'Nenhum módulo LoRa ligado';
  @override
  String get outdated => 'Versão antiga, atualize o app';
  @override
  String loraRows(int air, int queued, int held) => 'Tempo de emissão: $air %\nFila: $queued pac.\nGuardados: $held pac.';
  @override
  String get bridgeTitle => 'Meshtastic Bridge';
  @override
  String get trafficTitle => 'Radio Traffic & Telemetry';
  @override
  String trafficInfo(int n, String b) => 'Enviados: $n pac. · $b';
  @override
  String get bgService => 'Background Service';
  @override
  String get batteryTitle => 'Battery & Endurance';
  @override
  String get batteryLevel => 'Bateria';
  @override
  String get queueTitle => 'Packet Queue Summary';
  @override
  String queueInfo(int k) => 'Buffer: $k pac. (válido 24h)';
  @override
  String get queuePrio => 'Prioridade:';
  @override
  String get queueOrder => ' > texto > resto';
  @override
  String get langSelector => 'Language Selector';
  @override
  String get voiceBox => 'Voice Codec2 & Audio';
  @override
  String get voiceBoxInfo => 'Codec: Codec2 (150 byte/s)\nBitrate: 1200 bps\nDuração máx.: 30 s';
  @override
  String get logoPicker => 'Sticker & Logo Picker';
  @override
  String get activeLogo => 'Logo ativo:';
  @override
  List<List<String>> get protectPoints => const [['Outros por perto veem-te.', 'Reencaminha mensagens do mesh.', 'Confirma receção e leitura.'], ['Passivo, não se anuncia.', 'Reencaminha mensagens do mesh.', 'Sem confirmação de leitura.'], ['Só recebe, não se anuncia.', 'Não reencaminha nada.', 'O teu nome fica oculto.']];
  @override
  List<String> get guestPoints => const ['Android descarrega o .apk', 'iOS/navegador corre na web', 'Nó mesh completo via WebAssembly'];
  @override
  String get quickSend => '[ Enviar a contacto ]';
  @override
  String get quickTo => 'A quem?';
  @override
  String quickSent(String who) => 'Mensagem rápida enviada a $who';
  @override
  String get sosKind => 'Tipo de emergência';
  @override
  String get activeTag => '(ativo)';
  @override
  String get foundLabel => 'Encontrado:';
  @override
  String get bgPause => '[ Pausar segundo plano ]';
  @override
  String get bgResume => '[ Iniciar segundo plano ]';
  @override
  String queueWaiting(int n) => 'À espera de envio: $n';
  @override
  String get audioTest => 'Teste de áudio:';
  @override
  String get playTest => 'Testar';
  @override
  String get photoQuality => 'Photo & ASCII Quality';
  @override
  String get resolution => 'Colunas:';
  @override
  String get rendering => 'Exibição:';
  @override
  String get moduleHint => 'Um módulo com firmware OffGrid (Heltec V3, XIAO S3) liga-se sozinho por Bluetooth.';
  @override
  String get wipeChat => '[ Apagar já: destruir chat (3s) ]';

  @override
  String get blocked => 'bloqueado';

  @override
  String get blockedNote => 'Bloqueado: as mensagens privadas não chegam, os SOS sim.';

  @override
  String get unblock => 'Permitir';

  @override
  String get deleteContact => '[ Apagar contato (3s) ]';

  @override
  String get blockContact => '[ Bloquear contato (3s) ]';

  @override
  String get unblockContact => '[ Desbloquear contato (3s) ]';
  @override
  String get youHere => 'Estás aqui';
  @override
  String get pageLink => 'Link de contato';
  @override
  String get linkLead => 'Para se encontrarem sem se ver: envie seu link por outro app ou deixe alguém escanear seu código.';
  @override
  String get linkMine => 'Meu link';
  @override
  String get linkMineInfo => 'Quem tiver este link pode escrever para você. Dê só a quem deve ter.';
  @override
  String get linkShare => '[ Compartilhar link ]';
  @override
  String get linkCopy => '[ Copiar link ]';
  @override
  String get copied => 'Copiado.';
  @override
  String linkShareText(String url) => 'Meu contato no OffGrid: $url';
  @override
  String get linkAdd => 'Adicionar um contato';
  @override
  String get linkPasteHint => 'Cole o link aqui';
  @override
  String get linkAddBtn => '[ Adicionar ]';
  @override
  String get linkScan => '[ Fotografar um código QR ]';
  @override
  String get linkPic => '[ Código QR de uma imagem ]';
  @override
  String get linkBad => 'Este link de contato não está completo. Copie-o inteiro de novo.';
  @override
  String get linkNoQr => 'Nenhum código QR reconhecido. Chegue mais perto e segure o celular firme.';
  @override
  String get linkOwn => 'Este é o seu próprio link.';
  @override
  String linkKnown(String who) => '$who já é seu contato.';
  @override
  String linkAddBody(String fp) => 'Código: $fp\n\nUm link pode ser trocado no caminho. O contato só é seguro quando vocês comparam os códigos, por exemplo por telefone.';
  @override
  String get linkNetOff => 'A internet está desligada em "Eu". Seu contato só saberá de você quando houver ligação por rádio.';
  @override
  String get linkWaits => 'Aguardando resposta';
  @override
  String get linkWaitNote => 'Aguardando resposta. Seu contato verá você assim que o celular dele estiver acessível.';
  @override
  String get linkUsed => 'Usou seu link de contato';
  @override
  String get linkUsedNote => 'Usou seu link de contato · Não verificado';
  @override
  String get linkRenew => '[ Criar um novo link (3s) ]';
  @override
  String get linkRenewInfo => 'O link antigo deixa de funcionar. Seus contatos ficam.';
  @override
  String get linkRenewed => 'Novo link. O antigo não vale mais.';
  @override
  String get block => 'Bloquear';
  @override
  String get msgMenu => 'Mensagem';
  @override
  String get reply => 'Responder';
  @override
  String get copyText => 'Copiar texto';
  @override
  String get delete => 'Apagar';
  @override
  String get deleteInfo => 'Apagar só remove a mensagem do seu celular.';
  @override
  String get deleteStops => 'Apagar também para o envio. Se a mensagem já está a caminho, ainda pode chegar.';
  @override
  String replyTo(String who) => 'Resposta a $who';
  @override
  String get replyGone => 'A mensagem não está mais aqui';
  @override
  String get replyStop => 'Cancelar resposta';
  @override
  String get searchChats => 'Buscar nas conversas';
  @override
  String get findTag => 'Buscar';
  @override
  String get searchHint => 'Palavra ou nome';
  @override
  String get findNone => 'Nada encontrado.';
  @override
  String get chatBox => 'Esta conversa';
  @override
  String get muteToggle => 'Mudo: sem avisos (SOS sempre)';
  @override
  String get muted => 'mudo';
  @override
  String get ttlTitle => 'As mensagens se apagam:';
  @override
  String get ttlNever => 'Nunca';
  @override
  String ttlAfter(String span) => 'Após $span';
  @override
  String ttlSub(String span) => 'apaga após $span';
  @override
  String get ttlInfo => 'Vale para todos nesta conversa, a partir da próxima mensagem. O tempo conta desde o envio; para quem recebe, desde a leitura. Todos precisam da versão mais recente do OffGrid. Não impede que alguém tire uma foto.';
  @override
  String get pageBackup => 'Backup e troca de celular';
  @override
  String get backupLead => 'Se você perder o celular, sem backup tudo se perde: seu nome, seus contatos, suas conversas. Guarde o arquivo em outro lugar, não só neste celular.';
  @override
  String get backupMake => 'Fazer um backup';
  @override
  String get passHint => 'Senha, no mínimo 8 caracteres';
  @override
  String get passAgain => 'Repita a senha';
  @override
  String get passShort => 'A senha precisa de no mínimo 8 caracteres.';
  @override
  String get passDiffers => 'As duas senhas são diferentes.';
  @override
  String get passInfo => 'Anote a senha. Sem ela, o arquivo nunca mais poderá ser aberto.';
  @override
  String get backupSave => '[ Salvar como arquivo ]';
  @override
  String get backupShare => '[ Passar para outro app ]';
  @override
  String get backupWorking => 'Um momento ...';
  @override
  String get backupSaved => 'Backup salvo.';
  @override
  String get backupFailed => 'Não funcionou. Tente de novo.';
  @override
  String get backupNotIn => 'Não inclui: mensagens que se apagam sozinhas, mapas baixados e o código da calculadora.';
  @override
  String get restoreTitle => 'Restaurar um backup';
  @override
  String get restoreInfo => 'No celular novo: escolha o arquivo, digite a senha e pronto.';
  @override
  String get restorePick => '[ Escolher arquivo ]';
  @override
  String get restorePass => 'Senha do backup';
  @override
  String get restoreOpen => '[ Abrir ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => 'Backup de $name de $date\nContatos: $contacts · Conversas: $chats';
  @override
  String get restoreWarn => 'O que está agora no OffGrid neste celular será substituído e perdido.';
  @override
  String get restoreOnce => 'Depois use só um celular. Apague o OffGrid no antigo, senão mensagens se perdem.';
  @override
  String get restoreBtn => '[ Restaurar (3s) ]';
  @override
  String get restoreDone => 'Backup restaurado.';
  @override
  List<String> get restoreErrors => const ['Isto não é um backup do OffGrid.', 'O backup é de uma versão mais nova. Atualize primeiro o app.', 'A senha está errada ou o arquivo está danificado.'];
  @override
  String get setupRestore => '[ Tenho um backup ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('minuto', 'minutos'), ('hora', 'horas'), ('dia', 'dias'), ('semana', 'semanas')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'As mensagens agora ficam' : 'As mensagens agora se apagam após ${ttlSpan(min)}';

  // einstellungen, legende
  @override
  String get settingsTitle => 'Configurações';
  @override
  String get grpGeneral => 'Geral';
  @override
  String get grpSecurity => 'Segurança';
  @override
  String get grpConnect => 'Conexão';
  @override
  String get grpMaps => 'Mapas';
  @override
  String get grpMore => 'Mais';
  @override
  String get setLang => 'Idioma';
  @override
  String get setCalc => 'Modo calculadora';
  @override
  String get setShake => '5× agitar apaga tudo';
  @override
  String get valOn => 'sim';
  @override
  String get valOff => 'não';
  @override
  String get notConnected => 'não conectado';
  @override
  String get pageLegend => 'Símbolos e legenda';
  @override
  String get legendPlaces => 'Lugares importantes';
  @override
  String get legendWays => 'Vias e áreas';
  @override
  String get legendMarks => 'De você e de outros';
  @override
  String get legendHow => 'Toque longo no mapa: marque um ponto, p. ex. água, perigo ou ponto de encontro. Quanto mais zoom, mais símbolos e nomes aparecem.';
  @override
  String get setPower => 'Avisos e bateria';
  @override
  String get setShare => 'Compartilhar app';
  @override
  String get wipeShort => 'Apaga na hora tudo neste celular';
  @override
  String get pageMedia => 'Foto e voz';
  @override
  String get pageName => 'Nome e logo';
  @override
  String get linkQr => 'Link de contato e código QR';
  @override
  String get meshSettings => 'Configurar conexões';
  @override
  String get mapsExact => 'Carregar em detalhe (todas as ruas, grande)';
  @override
  String get mapsOldHint => 'Mapa antigo: atualizar traz nomes de ruas, prédios e mais lugares.';
  @override
  String mapsCount(int n) => '$n carregados';
  @override
  String mapNoCountry(String c) => 'Falta o mapa detalhado: $c';
  @override
  String mapOldCountry(String c) => 'Mapa novo e mais detalhado: $c';
  @override
  List<String> get legendPoi => const ['Hospital', 'Estação', 'Polícia', 'Bombeiros', 'Farmácia', 'Água potável', 'Abrigo', 'Pico', 'Camping', 'Bonde', 'Supermercado, loja', 'Banheiro', 'Posto de combustível', 'Escola, universidade', 'Médico', 'Padaria', 'Caixa eletrônico, banco', 'Ponto de ônibus', 'Ponto de recarga'];
  @override
  List<String> get legendLines => const ['Autoestrada', 'Estrada principal', 'Estrada secundária', 'Rua', 'Caminho, trilha', 'Ferrovia', 'Água', 'Floresta', 'Prédios'];

  // karte: suchen
  @override
  String get mapSearch => 'Buscar';
  @override
  String get mapSearchLabel => 'Buscar:';
  @override
  String get mapSearchHint => 'Lugar, rua, farmácia …';
  @override
  String get findNear => 'Por perto';
  @override
  String get findPlaces => 'Lugares';
  @override
  String get findStreets => 'Ruas';
  @override
  String get findSpots => 'Pontos';
  @override
  String get findStreet => 'Rua';
  @override
  String get findNote => 'Distância em linha reta. Fonte: seu mapa baixado.';
  @override
  String get findFromCenter => 'Sua localização não é conhecida: distância a partir do centro do mapa.';
  @override
  String get findWorking => 'Lendo seus mapas …';
  @override
  String get findNothing => 'Nada encontrado. Para ruas mais longe inclua a cidade, p. ex. «Rua Direita Porto».';
  @override
  String findExactHave(String c) => 'Farmácias, banheiros, lojas e ruas pequenas só estão no mapa detalhado da região. Você já tem para: $c.';
  @override
  String get findExactNone => 'Farmácias, banheiros, lojas e ruas pequenas só estão no mapa detalhado da região. Aqui ainda falta.';
  @override
  String get findLoadHere => '[ Baixar mapa da região ]';
  @override
  String findLoadAt(String c) => '[ Baixar região de $c ]';
  @override
  String get findLoadOther => '[ Baixar outra região ]';
  @override
  String get findLoadAsk => 'Busque o lugar e toque nele; depois você pode baixar a região.';
  @override
  String get beeline => 'em linha reta';
  @override
  String findSent(String n) => 'Enviado a $n';
  @override
  List<String> get findPlaceKinds => const ['Cidade', 'Cidade', 'Aldeia', 'Bairro', 'Lago'];
  @override
  List<String> get findWords => const ['Clínica,Urgência', 'Comboio,Trem,Metro', 'Esquadra,Delegacia', 'Fogo', 'Remédios,Medicamentos', 'Água,Fonte', 'Cabana', 'Montanha,Serra', 'Acampar,Tenda', 'Elétrico,Bonde', 'Loja,Mercado,Mercearia,Compras', 'WC,Banheiro,Sanitário', 'Gasolina,Posto', 'Universidade,Colégio', 'Doutor,Consultório', 'Pão', 'Dinheiro,Banco,Multibanco', 'Autocarro,Ônibus', 'Eletricidade'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'Localização ao vivo';
  @override
  String get liveOver => 'Localização encerrada';
  @override
  String get liveSend => 'Enviar localização';
  @override
  String get liveOnce => 'Só uma vez, agora';
  @override
  String get liveFor => 'Ou compartilhar por';
  @override
  String liveHours(int h) => '$h h';
  @override
  String liveAbout(String who, String t) => '$who vê no mapa onde você está. Termina sozinho às $t, ou antes com «encerrar». Gasta um pouco mais de bateria.';
  @override
  String liveAboutGroup(String who, String t) => 'Todos em $who veem no mapa onde você está. Termina sozinho às $t, ou antes com «encerrar». Gasta um pouco mais de bateria.';
  @override
  String get liveHidden => 'Não dá para compartilhar continuamente enquanto você está invisível.';
  @override
  String get liveShare => 'Compartilhar';
  @override
  String get liveStop => 'encerrar';
  @override
  String liveLeft(String t) => 'Faltam $t';
  @override
  String liveUntil(String t) => 'até $t';
  @override
  String liveLast(String ago) => 'Último envio: $ago';
  @override
  String liveTo(String who) => 'Ao vivo para $who';
  @override
  String liveEnded(String t) => 'Encerrado às $t';
  @override
  String liveSilent(String who) => 'Ainda sem resposta. Se $who tem uma versão antiga, novas posições não chegam.';
}
