// ERZEUGT von tool/lower_strings.dart aus s_tr.dart - nicht von Hand aendern.
// ignore_for_file: type=lint
import 'strings.dart';

// Hinweis: Tuerkisch hat i/İ und ı/I. Alle Texte sind schon klein geschrieben;
// nie toLowerCase() auf tuerkische Texte anwenden (aus "I" wuerde "i" statt "ı").
class STrLower implements S {
  const STrLower();
  @override
  Lang get lang => Lang.tr;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'geri';
  @override
  String get backBtn => '[ geri ]';
  @override
  String get send => 'gönder';
  @override
  String get ok => 'tamam';
  @override
  String get close => 'kapat';
  @override
  String get you => 'sen';
  @override
  String get none => 'yok';
  @override
  String get chat => 'sohbet';
  @override
  String get searchingGps => 'gps aranıyor ...';
  @override
  String get noGps => 'gps yok';
  @override
  String get noGpsLong => 'gps yok: konuma izin ver ve dışarıda dene';
  @override
  String hops(int n) => '$n atlama';
  @override
  String get now => 'şimdi';
  @override
  String inMin(int m) => '$m dk sonra';
  @override
  String inHours(int h) => '$h sa sonra';
  @override
  String agoMin(int m) => '$m dk önce';
  @override
  String agoHours(int h) => '$h sa önce';
  @override
  List<String> get compass => const ['k', 'kd', 'd', 'gd', 'g', 'gb', 'b', 'KB'];
  @override
  String get nearYou => 'yanında';
  @override
  String fromYou(String dist, String dir) => 'senden $dist $dir';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'şebekesiz mesajlaşma';
  @override
  String get bootKeys => 'anahtarlar Ed25519/X25519';
  @override
  String get bootPack => 'og-pack 1 (bağlam karışımı)';
  @override
  String get bootReady => 'hazır';
  @override
  String get bootOn => 'açık';
  @override
  String get bootSlogan => 'şebeke yok mu? sorun değil.';
  @override
  String get startApp => 'uygulamayı başlat';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 sohbet', '2 harita', '3 ağ', '4 ben'];
  @override
  String get sosSemantic => 'acil çağrı';
  @override
  String get sosReceived => 'acil çağrı alındı';
  @override
  String get tap => 'dokun';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n kişi';
  @override
  String get noContacts => 'henüz kişi yok.';
  @override
  String get noContactsHint => 'buluşun, ikiniz de offgrid\'i açın ve\n3 ağ altında birbirinizi ekleyin.';
  @override
  String get whoNearby => '[ yakında kim var? ]';
  @override
  String get typing => 'yazıyor ...';
  @override
  String get noMessage => 'henüz mesaj yok';
  @override
  String chatWith(String name, int unread) => '$name ile sohbet${unread > 0 ? ', $unread okunmamış' : ''}';
  @override
  String get receiptLegend => '~ bekliyor  > yolda  >> ulaştı  >>> okundu  x ulaşmadı';
  @override
  List<String> get receipts => const ['bekliyor', 'yolda', 'ulaştı', 'okundu', 'ulaşmadı'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'sensör yok';
  @override
  String get sendFailed => 'gönderilemedi';
  @override
  String get stickerSem => 'çıkartma';
  @override
  String get attachSem => 'ek';
  @override
  String get messageHint => 'mesaj yaz...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars karakter -> og-pack $packed b -> telsiz $air b';
  @override
  List<String> get stickerNames => const [
        'el sallama', 'başparmak', 'teşekkürler', 'gülme', 'üzgün', 'kalp', 'sarılma', 'boş ver', 'yorgun', 'şaşkın', 'havalı', 'hı?', //
        'yolda', 'çadır', 'ateş', 'yemek', 'su', 'kahve', 'bekleme', 'ev', 'araba', 'bisiklet', 'bu taraf', 'dağ', //
        'güneş', 'yağmur', 'fırtına', 'kar', 'gece', 'ağaç', 'telsiz', 'pil bitti', 'şebeke', 'sos', 'ilk yardım', 'görüşürüz',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'ascii fotoğraf';
  @override
  String get position => '[*] konum';
  @override
  String get onMap => '> haritada';
  @override
  String get onMapSem => 'haritada göster';
  @override
  String get meetTitle => '>> buluşma noktası';
  @override
  String get noName => '(isimsiz)';
  @override
  String get sensors => '[~] sensörler';
  @override
  String get battery => 'pil';
  @override
  String get pressure => 'basınç';
  @override
  String get altitude => 'yükseklik';
  @override
  String get temperature => 'sıcaklık';
  @override
  String get humidity => 'nem';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'fotoğraf ${w}x$h · $levels ton${color ? ' · renkli' : ''}';
  @override
  String get unknownContent => '[bu sürümün tanımadığı içerik]';
  @override
  String get poll => '? anket';
  @override
  String answerSem(String o) => 'cevap $o';
  @override
  String get tapToVote => 'oy vermek için dokun';
  @override
  String votes(int n) => '$n oy';
  @override
  String get stop => '[ dur ]';
  @override
  String get playSem => 'sesli mesajı oynat';
  @override
  String voiceInfo(String secs) => 'ses $secs sn · Codec2';
  @override
  List<String> get attachMenu => const ['!  acil', '[*] konum', '>> buluşma', '?  anket', '#  fotoğraf', ')) ses', '~  sensörler'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'anket';
  @override
  String get question => 'soru';
  @override
  String answer(String letter) => 'cevap $letter';
  @override
  String get addAnswer => '+ cevap';
  @override
  String get meetHere => 'buluşma noktası burası';
  @override
  String get meetHint => 'isim, örn. kuzey kapısı';
  @override
  String at(String time) => 'saat $time';
  @override
  String get photoAscii => 'ascii fotoğraf';
  @override
  String get colorOn => 'renk açık';
  @override
  String get colorOff => 'renk kapalı';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h karakter · telsizde $bytes b';
  @override
  String get photoBig => 'büyük: bluetooth/wifi ile daha iyi';
  @override
  String get voiceTitle => 'sesli mesaj';
  @override
  String get voiceIntro => 'en fazla 30 sn · Codec2 1200 bit/s (saniyede 150 b)';
  @override
  String recording(int secs) => '● kayıt  $secs sn';
  @override
  String voiceSize(String secs, int bytes) => '$secs sn · telsizde $bytes b';
  @override
  String get noMic => 'mikrofon izni yok';
  @override
  String get recStart => '[ kaydı başlat ]';
  @override
  String get listen => '[ > dinle ]';
  @override
  String get photo => 'fotoğraf';
  @override
  String get camera => '[ kamera ]';
  @override
  String get gallery => '[ galeri ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[konum]';
  @override
  String get sumMeet => '[buluşma noktası]';
  @override
  String get sumPoll => '[anket]';
  @override
  String get sumVote => '[oy]';
  @override
  String get sumSensors => '[sensörler]';
  @override
  String get sumPhoto => 'fotoğraf';
  @override
  String sumVoice(int secs) => '[ses $secs sn]';
  @override
  String get sumContent => '[içerik]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> harita';
  @override
  String get loadingMap => 'harita yükleniyor ...';
  @override
  String get zoomIn => 'yakınlaştır';
  @override
  String get zoomOut => 'uzaklaştır';
  @override
  String get toMe => 'bana git';
  @override
  String get meetDefault => 'buluşma noktası';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! acil durum';
  @override
  String get sosSendSem => 'acil çağrı gönder, uzun bas';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'gönderildi\n\ntekrar:\nuzun bas';
  @override
  String get sentNoPos => 'herkese gönderildi – konumsuz (gps yok)';
  @override
  String sentPos(String acc) => 'herkese gönderildi · konum ±$acc';
  @override
  String sosInNet(int n) => 'ağdaki acil çağrılar: $n';
  @override
  List<String> get sosCodes => const ['yardım', 'yaralı', 'tıbbi', 'kayıp', 'yangın', 'su/yemek', 'enkazda'];
  @override
  String get unknown => 'bilinmiyor';
  @override
  String get positionUnknown => 'konum bilinmiyor';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> ben';
  @override
  String get name => 'isim';
  @override
  String get renameSem => 'ismi değiştir';
  @override
  String logoInfo(String style, String v) => 'logo: $style · v$v · 2 b, bir kez gönderilir';
  @override
  String get logoStyle => 'logo stili';
  @override
  List<String> get logoNames => const [
        'küre', 'nabız', 'kristal', 'çiçek', 'sarmal', 'hare', //
        'gezegen', 'göz', 'alev', 'yıldız', 'dalga', 'petek',
      ];
  @override
  String get newVariant => '[ # yeni varyant ]';
  @override
  String get appearance => 'görünüm';
  @override
  String accentSem(String n) => 'vurgu rengi $n';
  @override
  List<String> get accentNames => const ['fosfor', 'kehribar', 'camgöbeği', 'eflatun', 'buz'];
  @override
  String get animation => 'animasyon';
  @override
  String get scanlines => 'tarama çizgileri';
  @override
  String get language => 'dil';
  @override
  String get languageAuto => 'telefondaki gibi';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'telsiz';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'gönderilen: $frames paket ($sent) · başkaları için saklanan: $stored';
  @override
  String get logTitle => 'kayıt';
  @override
  String get searching => 'aranıyor';
  @override
  String get nearbyHint => 'offgrid açık olan telefonlar\nburada görünür (bluetooth açık ya da aynı\nwifi / hotspot, uygulama açık).';
  @override
  String get contactHint => 'eklerken iki telefondaki kodu karşılaştırın. aynıysa gerçekten bağlısınız.\n'
      'ikiniz de birbirinizi eklemelisiniz. sonra başka telefonlar üzerinden de çalışır (ağ).';
  @override
  String get addContact => '+ kişi';
  @override
  String addTitle(String handle) => '> $handle eklensin mi?';
  @override
  String addBody(String fp, String name, String mine) => 'kodu karşılaştırın.\n'
      'diğer telefonda şu görünmeli:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (sen)\n\n'
      'uyuşmuyorsa başka biridir.';
  @override
  String get cancel => 'iptal';
  @override
  String get matches => 'uyuşuyor';
  @override
  String get wifi => 'wifi';
  @override
  String lastRate(String r) => 'son $r';
  @override
  String get enduranceToggle => 'dayanıklılık modu';
  @override
  String get enduranceInfo => 'telsiz daha tasarruflu (daha seyrek arar ve duyurur), animasyon yok, uygulama daha seyrek uyanır. mesajlar biraz daha geç gelir. elektriksiz uzun saatler için.';
  @override
  String get enduranceOn => 'dayanıklılık';
  @override
  String get enduranceHint => 'pil azaldı – dayanıklılık modu açılsın mı?';
  @override
  String get switchOn => 'aç';
  @override
  String wakesPerMin(int n) => 'uyanma: dakikada $n kez';
  @override
  String loraState(int airtime, int queued, int held) => 'telsiz modülü bağlı · yayın süresinin %$airtime kadarı kullanıldı · $queued mesaj bekliyor · $held mesaj senin için saklandı';
  @override
  String get notOverLora => 'lora üzerinden gitmez – bluetooth veya wifi bekleniyor';
  @override
  String get bigText => 'büyük yazı (%125)';
  @override
  String get normalCaseToggle => 'büyük ve küçük harf';
  @override
  String get noWifi => 'wifi yok. bir modem ya da telefon hotspot\'u aç,\niki telefon aynı ağda olsun.';
  @override
  String myAddress(String a) => 'adresim  $a\n'
      'aynı wifi\'deki telefonlar birbirini bulur.\n'
      'bulamazsa: diğer telefonun adresini gir.';
  @override
  String get connect => 'bağlan';
  @override
  String get connected => 'bağlandı';
  @override
  String get unreachable => 'ulaşılamıyor. aynı wifi mi? adres doğru mu?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'açık', 'kapalı', 'izin yok', 'yok'];
  @override
  String status(String ble, String wifi, int near) => 'bluetooth $ble$wifi · yakında $near';
  @override
  String get wifiNoNet => 'wifi: ağ yok';
  @override
  String get wifiDirect => 'doğrudan wifi';
  @override
  String get mtInfo => 'bir meshtastic telsizi eşleştir: sos, "güvendeyim", arama ve kısa mesajlar o zaman meshtastic ağı üzerinden de gider, "OffGrid" adlı kendi kanalında. uygulama bunun için telsizde boş bir kanal yeri ayarlar. diğer meshtastic telsizleri okumadan iletir.';
  @override
  String get mtScan => '[ telsiz ara ]';
  @override
  String get mtStop => '[ aramayı durdur ]';
  @override
  String get mtNone => 'henüz telsiz bulunamadı. telsizde bluetooth açık mı?';
  @override
  String mtStatus(int state, String n, int s) => ['bağlı değil', '$n cihazına bağlanıyor ... (pin ekranda, yoksa 123456)', '$n ayarları okunuyor ...', 'bağlı: $n · kanal OffGrid (yer $s)', '$n: 8 kanal yerinin hepsi dolu. meshtastic uygulamasında birini boşalt.'][state];
  @override
  String mtStats(int a, int b, int c) => 'gönderilen $a · alınan $b · frenlenen $c';
  @override
  String get mtForget => 'bağlantıyı kes';
  @override
  String logStarted(String h, String adv) => '$h olarak başladı ($adv)';
  @override
  String logContact(String h) => 'kişi: $h';
  @override
  String logHello(String h) => '$h selam verdi';
  @override
  String logSos(String h) => '!sos: $h';
  @override
  String logConnecting(String n) => '$n ile bağlanıyor';
  @override
  String logWifiConnecting(String a) => 'wifi ile $a bağlanıyor';
  @override
  String logWifiUnreachable(String a) => 'wifi: $a ulaşılamıyor';
  @override
  String logLink(int link, bool me, int chunk) => 'bağlantı $link (${me ? 'ben' : 'karşı taraf'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'bağlantı $link kesildi';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> kurulum';
  @override
  String get yourName => 'ismin';
  @override
  String get nameHint => 'örn. ayşe';
  @override
  String get done => '[ bitti ]';
  @override
  String get viewDots => 'noktalar';
  @override
  String get viewAscii => 'ascii';
  @override
  String get contrast => 'kontrast';
  @override
  String get brightness => 'parlaklık';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Acil durum cümleleri';
  @override
  String get phraseHint => 'okuyana kendi dilinde ulaşır';
  @override
  List<String> get phraseCats => const ['durum', 'ihtiyaç', 'sağlık', 'tehlike', 'cevap'];
  @override
  String get phraseUnknown => 'cümle';
  @override
  String phrasePicked(int n, int b) => '$n/8 seçildi · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'iyiyim',
        2: '# kişiyiz',
        3: '# yaralı',
        4: 'yanımızda # çocuk var',
        5: 'yardım lazım',
        6: 'burada kalıyorum',
        7: 'yola devam ediyoruz',
        8: 'sana doğru geliyorum',
        9: 'buluşma noktasında bekliyorum',
        10: 'pil: %#',
        11: 'mahsur kaldım, çıkamıyorum',
        12: 'grubumu kaybettim',
        20: 'su lazım',
        21: 'yiyecek lazım',
        22: 'ilaç lazım',
        23: 'doktor lazım',
        24: 'barınak lazım',
        25: 'battaniye, sıcak giysi lazım',
        26: 'şarj için elektrik lazım',
        27: 'ulaşım lazım',
        28: 'bebek maması, bez lazım',
        40: 'ağır kanama',
        41: 'kemik kırığı',
        42: 'nefes darlığı',
        43: 'biri bilinçsiz',
        44: 'yanımızda hamile biri var',
        45: 'düzenli ilaç gerekiyor (ör. insülin)',
        46: 'yanıklar',
        60: 'yangın',
        61: 'su yükseliyor',
        62: 'çökme tehlikesi',
        63: 'yol kapalı',
        64: 'gaz kokusu',
        65: 'yakında silah sesleri veya çatışma',
        66: 'buraya gelmeyin',
        67: 'su içilemez',
        80: 'evet',
        81: 'hayır',
        82: 'anlaşıldı',
        83: 'yardım geliyor',
        84: '# dakikaya oradayım',
        85: 'neredesin?',
        86: 'olduğun yerde kal',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'güvende';
  @override
  String get seekTag => 'arama';
  @override
  List<String> get notfallTabs => const ['acil', 'güvende', 'kişiler', 'bul'];
  @override
  String get safeTitle => 'güvendeyim';
  @override
  String get safeInfo => 'herkese açık gider, sahtesi yapılamaz. adını arayan herkes bulur, sonra da. konum sadece yaklaşık ve sadece istersen.';
  @override
  List<String> get safeStatus => const ['güvende', 'hafif yaralı', 'bir barınakta', 'bölgeden ayrılıyorum', 'yardım lazım, acil değil'];
  @override
  String get safePeople => 'kişi';
  @override
  String safePeopleN(int n) => n == 0 ? 'yalnız' : n == 1 ? '1 kişi' : '$n kişi';
  @override
  String get safeName => 'seni aradıkları isim';
  @override
  String get safeWithPos => 'konumu da gönder (~1 km)';
  @override
  String get safeSend => '[ durumu güncelle / gönder ]';
  @override
  String safeSent(String t) => 'gönderildi · $t. tekrar göndermek öncekinin yerine geçer.';
  @override
  String get seekHint => 'isim ara';
  @override
  String get seekSend => '[ ağda ara ]';
  @override
  String seekSent(String q) => '"$q" araması gönderildi. yanıtlar burada görünür.';
  @override
  String get seekTooShort => 'en az 2 karakter';
  @override
  String safeInNet(int n) => 'ağdaki bildirimler ($n)';
  @override
  String seekingYou(String q) => 'biri seni arıyor ("$q")';
  @override
  String get seekingYouAct => 'dokun: "güvendeyim" gönder';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'şebekesiz mesajlaşma. bu telefon uygulamayı internetsiz paylaşıyor.';
  @override
  String get webGetApk => '[ android uygulamasını indir ]';
  @override
  String get webApkHint => 'sonra aç ve "bilinmeyen uygulamaları yükle"ye izin ver.';
  @override
  String get webOpenBrowser => '[ hemen tarayıcıda katıl ]';
  @override
  String get webBrowserHint => 'iphone ve diğer herkes için: mesajlar, sos, "güvendeyim", arama. kurulum yok, yaklaşık 250 KB.';
  @override
  String get webNothing => 'şu an burada indirilecek bir şey yok.';
  @override
  String get guestTitle => 'acil erişim';
  @override
  String get guestIntro => 'yakındaki bir telefon üzerinden offgrid ağına bağlısın, internetsiz. bu sayfayı açık tut.';
  @override
  String get guestYourName => 'adın (başkaları seni böyle bulur)';
  @override
  String get guestStart => '[ başla ]';
  @override
  String get guestConnecting => 'bağlanıyor …';
  @override
  String guestConnected(String a) => '$a üzerinden bağlı';
  @override
  String get guestLost => 'bağlantı koptu, tekrar deneniyor …';
  @override
  String get guestWaiting => 'telefon bekleniyor …';
  @override
  String guestChatWith(String a) => '$a ile mesajlar';
  @override
  String get guestWrite => 'mesaj';
  @override
  String get guestTabChat => 'sohbet';
  @override
  String get guestNoGps => 'burada tarayıcıda gps yok. sohbette nerede olduğunu yaz.';
  @override
  String get guestSosIdle => 'S O S\n\ndokun';
  @override
  String get guestSosArmed => 'tekrar dokun:\nherkese sos';
  @override
  String get shareInfo => 'internetsiz: diğer telefonlar uygulamayı bu telefondan yükler. android tam uygulamayı, iphone ve diğerleri tarayıcıda hafif bir acil durum sayfasını alır.';
  @override
  String get shareHotspot => '[ kendi wifi\'ını başlat ]';
  @override
  String get shareNoNet => 'wifi yok. kendi wifi\'ını başlat veya ayarlardan hotspot\'u aç.';
  @override
  String shareStats(int a, int b, int c) => 'yüklendi: uygulama $a× · tarayıcı $b× · bağlı misafirler: $c';
  @override
  String shareHotspotFailed(String a) => 'kendi wifi çalışmıyor ($a). ayarlardan hotspot\'u aç.';
  @override
  String get shareOwnWifi => 'ya da herkes aynı wifi / hotspot\'ta:';
  @override
  String get buriedBtn => '[ enkaz modu ]';
  @override
  String get buriedHint => 'mahsur mu kaldın? günlerce yaşam sinyali gönderir, pil tasarrufu yapar.';
  @override
  String get buriedTitle => 'ENKAZ ALTINDA';
  @override
  String get buriedBeacon => 'günlerce BLE ile yaşam işareti gönderir';
  @override
  String buriedBattery(int pct, String left) => 'pil: %$pct · yaklaşık $left';
  @override
  String get buriedNoBattery => 'pil: bilinmiyor';
  @override
  String duration(int d, int h) => d > 1 ? '$d gün $h sa' : d == 1 ? '1 gün $h sa' : '$h sa';
  @override
  List<String> get buriedTips => const ['bağırmak yerine vur: güç kazandırır', 'ağız ve burnunu tozdan koru', 'telefonu vücudunda sıcak tut', 'kurtarıcıları duyarsan: vur, sonra seslen'];
  @override
  String get buriedSendNow => '[ şimdi sos gönder ]';
  @override
  String get buriedStop => '[ bitir: basılı tut (3s) ]';
  @override
  String sosRepeats(int n) => '$n× çağırdı';
  @override
  String logBuriedOn(String adv) => 'enkaz modu açık ($adv)';
  @override
  String get logBuriedOff => 'enkaz modu kapalı';
  @override
  String logBuriedSeen(String n, int rssi) => '!! yakında enkaz altında biri: $n ($rssi dBm)';
  @override
  String get searchTitle => 'kurtarma arama modu';
  @override
  String get searchInfo => 'yakındaki enkaz altındaki telefonları gösterir. yavaş yürü, telefonu sabit tut: sinyal ne kadar güçlüyse o kadar yakın. bluetooth şimdi hızlı arar ve daha çok pil harcar.';
  @override
  String get searchSoundOn => '[ ses: açık ]';
  @override
  String get searchSoundOff => '[ ses: kapalı ]';
  @override
  String get searchNone => 'henüz menzilde enkaz altında telefon yok (bluetooth yaklaşık 10–30 m ulaşır, enkazda daha az).';
  @override
  String get searchWarmer => 'yaklaşıyor ++';
  @override
  String get searchColder => 'uzaklaşıyor --';
  @override
  String get searchSteady => 'aynı';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => '$s sn önce';
  @override
  String get searchFoundBtn => '[ bulundu olarak işaretle ]';
  @override
  String searchFoundBy(String who, String at) => '$who buldu · $at';
  @override
  String logFound(String a, String b) => 'bulundu: $a ($b)';
  @override
  String get protectTitle => 'radyo koruması';
  @override
  List<String> get protectModes => const ['normal', 'sessiz', 'görünmez'];
  @override
  String get protectWarn => 'dürüst olalım: her telsiz yayını bulunabilir. "görünmez" de sen yazınca ya da bağlanınca yayın yapar.';
  @override
  String get wipeBtn => '[ hepsini sil: basılı tut (3s) ]';
  @override
  String get wipeInfo => 'anahtarı, kişileri, sohbetleri ve ayarları hemen siler. geri alınamaz.';
  @override
  String logProtect(String m) => 'koruma modu: $m';
  @override
  List<String> get markKinds => const ['su', 'yemek', 'barınak', 'doktor', 'elektrik/şarj', 'şebeke', 'toplanma yeri', 'tehlike', 'kapalı', 'yangın', 'sel', 'çökme'];
  @override
  String get markHint => 'Basılı tut: nokta koy\n(+ su, ! tehlike, toplanma yeri)';
  @override
  String get markAddTitle => 'buraya nokta ekle – herkes görür:';
  @override
  String markSent(String k) => '"$k" gönderildi';
  @override
  String markInfo(int yes, int no, String ago, int known) => '$yes kişi doğruladı${known > 0 ? ' · $known tanıdık' : ''}${no > 0 ? ' · $no: artık doğru değil' : ''} · son $ago';
  @override
  String markLeft(String d) => '$d daha geçerli';
  @override
  String get markYes => '[ doğru ]';
  @override
  String get markNo => '[ artık değil ]';
  @override
  String get bgInfo => 'aksi halde android uygulamayı arka planda bir süre sonra kapatır. böylece offgrid kalıcı bir bildirim gösterir ve uygulama kapalıyken de mesajları iletmeye devam eder. biraz pil harcar.';
  @override
  String bgText(int n) => 'arka planda iletiyor · yakında $n';
  @override
  String get bgBuried => 'enkaz modu: yaşam sinyali gönderiliyor';
  @override
  String get protectBlink => 'her 60 sn kısa süre görünür';
  @override
  String get calcTitle => 'hesap makinesi';
  @override
  String get calcBtn => '[ kılık: hesap makinesi ]';
  @override
  String get calcInfo => 'uygulama o zaman hesap makinesi gibi görünür (gerçekten hesaplar) ve iletmeye devam eder. geri dönmek için: kodu yaz ve = bas. yeniden başlatınca da kod girilene kadar hesap makinesi kalır. bu sırada yeni mesaj ve acil çağrı bildirimleri gelmez.';
  @override
  String get calcCodeHint => 'kod (4–8 rakam)';
  @override
  String get calcStart => '[ başlat ]';
  @override
  String get calcBadCode => 'kod 4–8 rakam olmalı';

  @override
  List<String> get radioIssues => const ['bluetooth kapalı – mesaj gönderilemiyor', 'offgrid bluetooth kullanamıyor – mesaj gönderilemiyor', 'bu cihazda bluetooth yok – mesajlar yalnızca wifi üzerinden gider', 'bu tarayıcıda bluetooth yok – chrome ya da edge kullan, ya da bir offgrid telefonunun wifi ağını', 'tarayıcıyı bluetooth ile yakındaki bir offgrid telefonuna ya da lora modülüne bağla'];

  @override
  List<String> get radioFixes => const ['aç', 'izin ver', '', '', 'bağlan'];

  @override
  String get sosWaiting => 'S O S\n\nbağlantı\nbekleniyor';

  @override
  String sosQueued(String? acc) => "henüz gönderilmedi: menzilde cihaz yok. sos'un yakında bir cihaz olur olmaz otomatik gider${acc == null ? ' (konumsuz)' : ' · konum ±$acc'}";

  @override
  String get startFailed => 'offgrid başlatılamadı. uygulamayı kapatıp yeniden aç; işe yaramazsa yeniden yükle.';

  @override
  String sosHeard(int n) => n == 0 ? 'henüz başka hiçbir cihazda gösterilmedi' : '$n cihazda gösterildi';

  @override
  String sosOnTheWay(int n) => '$n kişi yolda';

  @override
  String sosEta(int m) => 'yakl. $m dk';

  @override
  String get sosEtaNone => 'süresiz';

  @override
  String sosBattery(int b) => 'pil %$b';

  @override
  String get sosRepeatInfo => 'sen bitirene kadar her 5 dakikada konum ve pille tekrarlanır';

  @override
  String get sosEnd => 'sos\'u bitir';

  @override
  String get sosEndHint => 'herkese tehlike geçti mesajı gönderir („güvendeyim“)';

  @override
  String sosEnded(String time) => 'tehlike geçti $time · güvende';

  @override
  String get sosComeBtn => 'geliyorum';

  @override
  String get sosComeChange => 'süreyi değiştir';

  @override
  String get sosReplyBtn => 'yanıtla';

  @override
  String get sosMapBtn => 'harita';

  @override
  String get sosComeTitle => 'ne zaman orada olursun? herkes geldiğini görür.';

  @override
  String get sosComeWithPos => 'konumumu da gönder';

  @override
  String sosYouComing(String eta) => 'yoldasın · $eta';

  @override
  String get sosContactNote => 'bir sos\'tan · doğrulanmadı · tehlike geçtikten 72 saat sonra kaybolur';

  @override
  String get sosContactKeep => 'sakla';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'paket başına: başlık 10 b · ipucu 2 b · sağlama 16 b';
  @override
  String logoShort(String style) => 'logo: $style';
  @override
  String get encrypted => 'şifreli';
  @override
  String get techToggle => 'teknik bilgiler';
  @override
  String get techTitle => 'teknik';
  @override
  String get helpTitle => 'yardım';
  @override
  Map<String, String> get help => const {
        'hop': 'telefondan telefona bir atlama. "2 hop": mesaj iki başka telefon üzerinden geldi.',
        'ağ (mesh)': 'yakındaki tüm telefonların ağı. her biri mesajları iletir, yabancılar için de: böylece internet ve mobil şebeke olmadan çalışır.',
        'şifreli': 'mesajı yalnızca ikiniz okuyabilirsiniz, aradaki telefonlar bile okuyamaz.',
        'sahtesi yapılamaz': 'her mesaj dijital bir imza taşır. kimse senin adına bir şey gönderemez veya değiştiremez.',
        'lora': 'küçük ek bir cihazla kilometrelerce telsiz. çok yavaş: yalnızca metin, fotoğraf ve ses yok.',
        'yayın süresi': 'telsizler zamanın yalnızca bir kısmında yayın yapabilir. sayı, lora cihazının bunun ne kadarını kullandığını gösterir.',
        'og-pack': 'uygulama metni göndermeden önce küçültür, böylece telsizden daha hızlı geçer.',
        'bayt (b)': 'boyut ölçüsü. bayt ne kadar azsa mesaj o kadar hızlı ulaşır.',
        'teslimat': '~ bekliyor: hâlâ telefonunda. > yolda: başka bir cihaz taşıyor. >> ulaştı: alıcının telefonunda. >>> okundu: açıldı (paylaşıyorsa). x ulaşmadı: 24 saat sonra bırakıldı. geçmişi görmek için mesaja dokun.',
        'internet': 'telefonda wifi ya da mobil veri varsa mesajlar ayrıca herkese açık aktarıcılar (internetteki aracılar) üzerinden gider. alıcı çevrimdışıysa orada 24 saate kadar kalır. acil çağrılar bölgedeki herkese de ulaşır.',
        'grup': 'ortak bir anahtarla en fazla 16 kişi. her üye davet edebilir; yöneticiler çıkarabilir. telefonun son 7 günde kaçırılan mesajları diğerlerinden alır.',
        'haritalar': 'şebeke yokken yollar, patikalar ve yerler, kademeli: çevre (binalar, dükkânlar ve duraklar da), bölge (adlarıyla tüm yollar ve patikalar), ülke (tüm yollar), kaba. OpenFreeMap (OpenStreetMap) üzerinden yüklenir, varsayılan olarak sadece wi-fi\'de. yüklenen haritaları yakındaki telefonlara aktarabilirsin.',
        'kişi bağlantısı': 'buluşmadan birinin seni eklemesini sağlar: başka bir uygulamayla bağlantı ya da qr kod olarak. adını ve açık anahtarını içerir. yeni bağlantı eskisini geçersiz kılar.',
        'kendini silme': 'mesajlar seçilen süreden sonra sohbetteki tüm telefonlarda kaybolur. gönderende süre gönderince, alıcıda okuyunca başlar.',
        'yedek': 'kimliğini, kişilerini ve sohbetlerini içeren şifreli bir dosya. yeni telefona bununla geçersin.',
      };
  @override
  List<String> get strengthWords => const ['zayıf', 'orta', 'güçlü'];
  @override
  String signal(String word) => 'sinyal $word';
  @override
  String peilTarget(String who) => 'sinyal: $who';
  @override
  String get peilStart => 'telefonu göğsünün önünde tut ve yavaşça bir tam tur dön (yaklaşık 20 sn). vücudun sinyali arkadan keser: uygulama yönü böyle bulur.';
  @override
  String get peilStartBtn => '[ yönü bul ]';
  @override
  String peilTurning(int deg) => 'yavaşça dönmeye devam et … $deg° / 360°';
  @override
  String get peilUnclear => 'net bir yön yok: sinyal her yönde aynı. birkaç metre ilerle ve yeniden dön.';
  @override
  String get peilGo => 'okun gösterdiği yöne yavaşça yürü. sinyal belirgin şekilde zayıflarsa uygulama haber verir.';
  @override
  String get peilRecheck => 'sinyal zayıflıyor. dur ve yönü yeniden kontrol et.';
  @override
  String get peilAgainBtn => '[ yeniden dön ]';
  @override
  String get peilNear => 'çok yakın: yavaşça ara, seslen, vur, dinle.';
  @override
  String get peilNoCompass => 'bu cihazda pusula yok: sinyali takip et, daha güçlü daha yakın demek.';
  @override
  String get peilPick => '[ takip et ]';
  @override
  String get peilSem => 'yön oku';
  @override
  String get waitNoOne => 'henüz menzilde telefon yok. başkalarına yaklaş veya daha yükseğe çık – mesaj kendiliğinden gider.';
  @override
  String longWay(String name) => 'henüz ulaşmadı. ağ, $name ulaşılabilir olana kadar 24 saate kadar taşımaya devam eder.';
  @override
  String failedInfo(String name) => '$name 24 saat içinde ulaşılamadı.';
  @override
  String get resendBtn => '[ tekrar gönder ]';
  @override
  String get receiptTitle => 'teslimat';
  @override
  String get receiptSentAt => 'gönderildi';
  @override
  String get lageTitle => 'durum';
  @override
  String lageLink(int n) => n == 0 ? 'menzilde kimse yok – mesajlar bekliyor' : n == 1 ? '1 telefon yakında' : '$n telefon yakında';
  @override
  String lageSos(int n) => n == 0 ? 'yakında acil çağrı yok' : n == 1 ? '1 acil çağrı yakında · dokun' : '$n acil çağrı yakında · dokun';
  @override
  String lageOk(int n) => '$n güvende';
  @override
  String lageHelp(int n) => n == 1 ? '1 kişi yardım istiyor' : '$n kişi yardım istiyor';
  @override
  String lageNone(int n) => '$n kişiden haber yok';
  @override
  String get lagePeople => 'yakınlarım';
  @override
  String get lageNoNews => 'haber yok';
  @override
  String lageLastHeard(String time) => 'son sinyal $time';
  @override
  String lageSafeDone(String time) => 'güvende bildirildi $time · değiştir';
  @override
  String get lageConnected => 'bağlı';
  @override
  String get netTitle => 'internet';
  @override
  String get netToggle => 'interneti kullan';
  @override
  String get netMobileToggle => 'fotoğraf ve ses mobil veriyle de';
  @override
  String get netInfo => 'telefonda internet varsa mesajlar ayrıca herkese açık aktarıcılar üzerinden gider – şifreli, uzaktaki kişilere bile. aktarıcı ne yazdığını görmez. ama ip adresini ve yaklaşık bölgeyi görür, hangi cihazların yazıştığını anlayabilir. internet yoksa her şey telsizle devam eder.';
  @override
  String get netProtectOff => 'sessiz ve görünmez koruma modunda internet kapalı kalır.';
  @override
  String netLine(int up, int total) => up == 0 ? 'internet: ulaşılabilir aktarıcı yok' : 'internet: $total aktarıcıdan $up bağlı';
  @override
  String get netLineOff => 'internet kapalı';
  @override
  List<String> get relayStates => const ['kapalı', 'bağlanıyor', 'bağlı', 'arızalı'];
  @override
  String get logNetOn => 'internet açık';
  @override
  String get logNetOff => 'internet kapalı';
  @override
  String logNet(int up, int total) => 'internet: $up/$total aktarıcı';
  @override
  String get groupTag => 'grup';
  @override
  String get groupInvite => 'gruba davet';
  @override
  String members(int n) => '$n üye';
  @override
  String get groupOpen => 'aç';
  @override
  String get groupJoin => 'katıl';
  @override
  String logGroupRemoved(String who) => '$who seni bir gruptan çıkardı';
  @override
  String get newGroup => 'yeni grup';
  @override
  String get groupName => 'grup adı';
  @override
  String get groupInviteWho => 'kimi davet edelim?';
  @override
  String get groupCreate => 'kur';
  @override
  String get groupAdmin => 'yönetici';
  @override
  String get groupInviteBtn => 'davet et';
  @override
  String get groupLeave => 'ayrıl';
  @override
  String groupLeaveAsk(String name) => '„$name“ grubundan ayrılsın mı? geçmiş bu telefonda silinir.';
  @override
  String get makeAdmin => 'yönetici yap';
  @override
  String get removeMember => 'çıkar';
  @override
  String removeAsk(String who) => '$who gruptan çıkarılsın mı? diğer herkes yeni bir anahtar alır.';
  @override
  String get groupRemovedNote => 'artık bu grupta değilsin.';
  @override
  String get deleteChat => 'sohbeti sil';
  @override
  String groupDelivered(int d, int n) => '$n kişiden $d kişiye ulaştı';
  @override
  String groupRead(int r, int n) => '$n kişiden $r kişi okudu';
  @override
  String get receiptNotYet => 'henüz değil';
  @override
  String get groupFull => 'grup dolu (16).';
  @override
  String get groupNearbyHint => 'henüz kişi değil mi? yakındakileri buradan ekleyebilirsin – önce kodu karşılaştır.';
  @override
  String groupInvited(String who) => 'davet $who kişisine gönderildi';
  @override
  String get groupNoContacts => 'tüm kişiler zaten grupta.';
  @override
  String get groupCatchUp => 'telefonun son 7 günde kaçırılan mesajları diğer üyelerden alır.';
  @override
  String get groupInfoSem => 'grup üyeleri ve ayarları';
  @override
  String get iosHint => "iphone: en güvenilir hali uygulama açıkken. arka planda diğer iphone'ları zor bulur, android telefonları bulur.";
  @override
  String get mapsInfo => 'şebeke yokken yollar, patikalar ve yerler. harita verileri © OpenStreetMap katkıda bulunanları, OpenFreeMap üzerinden yüklenir.';
  @override
  String get mapsNoWeb => 'harita yükleme sadece uygulamada çalışır, tarayıcıda çalışmaz.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB indirme · telefonda ~$kept MB';
  @override
  String get mapsWhere => '[ gps: neredeyim? ]';
  @override
  String stageArea(String town) => '$town çevresi (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'her şey: binalar, yol adları, dükkânlar, duraklar', 'state': 'adlarıyla tüm yollar ve patikalar', 'country': 'tüm yollar, birçok patika, yerler', 'coarse': 'kaba: otoyollar ve şehirler'};
  @override
  Map<String, String> get stageNames => const {'area': 'çevre', 'state': 'bölge', 'country': 'ülke', 'coarse': 'kaba'};
  @override
  String get mapsNoGps => 'gps yok. ülke seç:';
  @override
  Map<String, String> get continents => const {'africa': 'afrika', 'antarctica': 'antarktika', 'asia': 'asya', 'europe': 'avrupa', 'northamerica': 'kuzey amerika', 'oceania': 'okyanusya', 'seas': 'denizler', 'southamerica': 'güney amerika'};
  @override
  String stageCoarse(String continent) => '$continent içinden ülke seç …';
  @override
  String get mapsAll => 'hepsi';
  @override
  String mapsLoadBtn(int mb) => '[ yükle · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'wi-fi yok: wi-fi olunca yüklenir (veya aşağıda mobil veriye izin ver).';
  @override
  String get mapsPrivacy => 'yükleme sırasında OpenFreeMap hangi bölgeyi yüklediğini görür, her çevrimiçi haritada olduğu gibi. başka hiçbir şey telefondan çıkmaz.';
  @override
  String get mapsNone => 'henüz harita yüklenmedi. temel harita (ülkeler, kıyılar, bölgeler) her zaman var.';
  @override
  String get mapsNewHead => 'harita yükle';
  @override
  Map<String, String> get jobStates => const {'running': 'yükleniyor', 'waitwifi': 'wi-fi bekleniyor', 'waitnet': 'internet bekleniyor', 'paused': 'durduruldu', 'failed': 'yükleme hatası – sonra tekrar dene'};
  @override
  String get mapsPause => '[ durdur ]';
  @override
  String get mapsResume => '[ devam ]';
  @override
  String get mapsCancel => '[ iptal ]';
  @override
  String mapsStand(String date) => 'veri tarihi $date';
  @override
  String get mapsSend => '[ aktar ]';
  @override
  String get mapsRefresh => '[ güncelle ]';
  @override
  String get mapsDelete => '[ sil ]';
  @override
  String get mapsNearbyInfo => 'yakındaki bir telefon bir haritada „aktar“a dokunur. aynı wi-fi\'de ya da onun hotspot\'unda olmalısınız (ayarlar > uygulamayı paylaş).';
  @override
  String get mapsSearch => '[ ara ]';
  @override
  String get mapsSearching => '[ aranıyor … ]';
  @override
  String get mapsNoneNearby => 'harita bulunamadı. aynı wi-fi\'de misiniz?';
  @override
  String get mapsGet => '[ yükle ]';
  @override
  String get mapsGot => 'yüklendi';
  @override
  String get mapsSendTitle => 'haritayı aktar';
  @override
  String get mapsSendInfo => 'harita artık paylaşılıyor. diğer telefon aynı wi-fi\'de ya da senin hotspot\'unda olmalı (ayarlar > uygulamayı paylaş). orada: ayarlar > çevrimdışı haritalar > yakındaki telefonlardan > ara.';
  @override
  String get mapsStop => '[ tamam ]';
  @override
  String statusPeers(int n) => '$n peer';
  @override
  String statusBattery(int p) => 'pil %$p';
  @override
  String get notfallTitle => 'acil durum & sos';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'ilk kurulum';
  @override
  String get sosHold => 'basılı tut (3s)';
  @override
  String get sosHoldSub => 'herkese gps ile sos gönderir';
  @override
  String get quickTitle => 'hızlı mesaj (1 bayt / çok dilli)';
  @override
  String get rescueBtn => 'kurtarma modu';
  @override
  String modeActive(String m) => '$m modu etkin:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'arka plan ve pil';
  @override
  String get pageLora => 'lora & meshtastic';
  @override
  String get pageShare => 'ağsız paylaş';
  @override
  String get pageContact => 'kişi ve anahtarlar';
  @override
  String get pageMaps => 'çevrimdışı haritalar';
  @override
  String get pageMesh => 'mesh ve düğümler';
  @override
  String get pageSafe => 'güvende ve arama';
  @override
  String get pageSearch => 'yer bul (kurtarma)';
  @override
  String get transports => 'transports';
  @override
  String meshLine(int n, int h) => 'yakındaki: $n · etkin atlama: 1-$h';
  @override
  String get peersTitle => 'menzildekiler';
  @override
  String get relayTitle => 'mesh relay status';
  @override
  String get relayOn => 'active';
  @override
  String get relayOff => 'off';
  @override
  String relayInfo(int n, int k) => 'gönderilen: $n pkt · bekleyen: $k';
  @override
  String get meshLegend => '=== doğrudan · ··· başkaları üzerinden';
  @override
  String get safeSection => 'durum mesajı gönder';
  @override
  String get seekSection => 'ağda kişi arama';
  @override
  String get seekLabel => 'ara:';
  @override
  String get nameLabel => 'isim:';
  @override
  String get inputLabel => 'giriş:';
  @override
  String get statusLabel => 'durum:';
  @override
  String get statusNone => 'henüz bildirim yok';
  @override
  String get peopleCount => 'kişi sayısı:';
  @override
  String get buriedActive => 'enkaz modu etkin';
  @override
  String get buriedCall => 'sos:';
  @override
  String buriedCallInfo(int n, String at) => '$n× gönderildi · sonraki $at';
  @override
  String get buriedEnergy => 'pil ve enerji';
  @override
  String get buriedEco => '[ ekran karanlık · radyo kısık ]';
  @override
  String get tipsTitle => 'ne yapmalı:';
  @override
  String get searchShort => 'ara: yakındaki enkaz altı telefonlar';
  @override
  String get signalLabel => 'sinyal';
  @override
  String get distLabel => 'mesafe';
  @override
  String get trendLabel => 'eğilim';
  @override
  String get detectedTitle => 'algılanan çağrılar';
  @override
  String get setupWelcome => 'offgrid’e hoş geldin - mesh messenger';
  @override
  String get langHead => 'dil / language';
  @override
  String get nameHead => 'adın ve takma adın';
  @override
  String get keyLine => 'anahtar üretiliyor...';
  @override
  String get logoLine => 'logo stili:';
  @override
  String get mapHead => 'çevrimdışı harita indirilsin mi?';
  @override
  String get finish => 'bitir ve başla';
  @override
  String get mapsSource => 'kaynak: OpenStreetMap, OpenFreeMap ile';
  @override
  String get sizeLabel => 'boyut:';
  @override
  String get installed => 'yüklü [ok]';
  @override
  String get ready => 'hazır';
  @override
  String get mapTransfer => 'harita aktarımı (mesh)';
  @override
  String get wifiOnly => 'yalnızca wi-fi ile indir';
  @override
  String get shareLead => 'internet yok mu? uygulamayı doğrudan ver:';
  @override
  String get shareStart => '[ paylaşımı başlat ]';
  @override
  String get shareStep1 => '1. wi-fi’ye bağlan';
  @override
  String get shareStep2 => '2. tarayıcıda aç';
  @override
  String shareNet(String s) => 'ağ: $s';
  @override
  String sharePass(String s) => 'parola: $s';
  @override
  String get guestHead => 'tarayıcı konuk erişimi (og-web)';
  @override
  String get fpLabel => 'parmak izi (Ed25519):';
  @override
  String get fpCheck => '[ parmak izini kontrol et ]';
  @override
  String fpCompare(String mine) => 'iki telefondaki kodları karşılaştırın. diğer telefonda bu kod görünmeli. senin kodun: $mine';
  @override
  String get verified => '[x] doğrulandi';
  @override
  String get unverified => '[!] DOĞRULANMADI';
  @override
  String get verifyBtn => '[✓ onayla: yüz yüze görüştük]';
  @override
  String get cryptoTitle => 'kripto verileri:';
  @override
  String get cryptoInfo => 'X25519 anahtar değişimi: etkin\nChaCha20-Poly1305: uçtan uca';
  @override
  String get radioModule => 'external radio module';
  @override
  String get noModule => 'lora modülü bağlı değil';
  @override
  String get outdated => 'eski sürüm, lütfen güncelle';
  @override
  String loraRows(int air, int queued, int held) => 'yayın süresi: % $air\nkuyruk: $queued pkt\nsaklanan: $held pkt';
  @override
  String get bridgeTitle => 'meshtastic bridge';
  @override
  String get trafficTitle => 'radio traffic & telemetry';
  @override
  String trafficInfo(int n, String b) => 'gönderilen: $n pkt · $b';
  @override
  String get bgService => 'background service';
  @override
  String get batteryTitle => 'battery & endurance';
  @override
  String get batteryLevel => 'pil düzeyi';
  @override
  String get queueTitle => 'packet queue summary';
  @override
  String queueInfo(int k) => 'tampon: $k pkt (24s geçerli)';
  @override
  String get queuePrio => 'öncelik:';
  @override
  String get queueOrder => ' > metin > diğer';
  @override
  String get langSelector => 'language selector';
  @override
  String get voiceBox => 'voice Codec2 & audio';
  @override
  String get voiceBoxInfo => 'kodek: Codec2 (150 bayt/s)\nbit hızı: 1200 bps\nen fazla: 30 s';
  @override
  String get logoPicker => 'sticker & logo picker';
  @override
  String get activeLogo => 'etkin logo:';
  @override
  List<List<String>> get protectPoints => const [['Yakındakiler seni görür.', 'Mesh mesajlarını iletir.', 'Alındı ve okundu bildirir.'], ['Pasif, kendini duyurmaz.', 'Mesh mesajlarını iletir.', 'Okundu bilgisi göndermez.'], ['Yalnızca alır, duyurmaz.', 'Hiçbir şey iletmez.', 'Adın gizli kalır.']];
  @override
  List<String> get guestPoints => const ['android .apk’yı doğrudan indirir', 'ios/tarayıcı web’de çalışır', 'webassembly ile tam mesh düğümü'];
  @override
  String get quickSend => '[ kişiye gönder ]';
  @override
  String get quickTo => 'kime?';
  @override
  String quickSent(String who) => 'hızlı mesaj gönderildi: $who';
  @override
  String get sosKind => 'acil durum türü';
  @override
  String get activeTag => '(etkin)';
  @override
  String get foundLabel => 'bulundu:';
  @override
  String get bgPause => '[ arka planı durdur ]';
  @override
  String get bgResume => '[ arka planı başlat ]';
  @override
  String queueWaiting(int n) => 'gönderilmeyi bekleyen: $n';
  @override
  String get audioTest => 'ses testi:';
  @override
  String get playTest => 'test sesi';
  @override
  String get photoQuality => 'photo & ascii quality';
  @override
  String get resolution => 'sütun:';
  @override
  String get rendering => 'görünüm:';
  @override
  String get moduleHint => 'offgrid yazılımlı bir modül (Heltec V3, XIAO S3) bluetooth ile kendiliğinden bağlanır.';
  @override
  String get wipeChat => '[ hızlı silme: sohbeti yok et (3s) ]';

  @override
  String get blocked => 'engelli';

  @override
  String get blockedNote => 'engelli: özel mesajlar ulaşmaz, sos çağrıları ulaşır.';

  @override
  String get unblock => 'izin ver';

  @override
  String get deleteContact => '[ kişiyi sil (3s) ]';

  @override
  String get blockContact => '[ kişiyi engelle (3s) ]';

  @override
  String get unblockContact => '[ engeli kaldır (3s) ]';
  @override
  String get youHere => 'buradasın';
  @override
  String get pageLink => 'kişi bağlantısı';
  @override
  String get linkLead => 'buluşmadan birbirinizi bulun: bağlantını başka bir uygulamayla gönder ya da kodunu taratın.';
  @override
  String get linkMine => 'bağlantım';
  @override
  String get linkMineInfo => 'bu bağlantıya sahip olan sana yazabilir. yalnızca yazması gerekenlere ver.';
  @override
  String get linkShare => '[ bağlantıyı paylaş ]';
  @override
  String get linkCopy => '[ bağlantıyı kopyala ]';
  @override
  String get copied => 'kopyalandı.';
  @override
  String linkShareText(String url) => 'offgrid kişim: $url';
  @override
  String get linkAdd => 'kişi ekle';
  @override
  String get linkPasteHint => 'bağlantıyı buraya yapıştır';
  @override
  String get linkAddBtn => '[ ekle ]';
  @override
  String get linkScan => '[ qr kodun fotoğrafını çek ]';
  @override
  String get linkPic => '[ resimden qr kod ]';
  @override
  String get linkBad => 'bu tam bir kişi bağlantısı değil. tamamını yeniden kopyala.';
  @override
  String get linkNoQr => 'qr kod bulunamadı. yaklaş ve telefonu sabit tut.';
  @override
  String get linkOwn => 'bu senin kendi bağlantın.';
  @override
  String linkKnown(String who) => '$who zaten kişin.';
  @override
  String linkAddBody(String fp) => 'kod: $fp\n\nbir bağlantı yolda değiştirilebilir. kişi ancak kodlarınızı karşılaştırınca güvenlidir, örneğin telefonda.';
  @override
  String get linkNetOff => 'internet "ben" altında kapalı. kişin seni ancak telsizle bağlanınca duyar.';
  @override
  String get linkWaits => 'yanıt bekliyor';
  @override
  String get linkWaitNote => 'yanıt bekliyor. kişin, telefonuna ulaşılınca seni görür.';
  @override
  String get linkUsed => 'kişi bağlantını kullandı';
  @override
  String get linkUsedNote => 'kişi bağlantını kullandı · doğrulanmadı';
  @override
  String get linkRenew => '[ yeni bağlantı oluştur (3s) ]';
  @override
  String get linkRenewInfo => 'eski bağlantı artık çalışmaz. kişilerin kalır.';
  @override
  String get linkRenewed => 'yeni bağlantı. eskisi artık geçersiz.';
  @override
  String get block => 'engelle';
  @override
  String get msgMenu => 'mesaj';
  @override
  String get reply => 'yanıtla';
  @override
  String get copyText => 'metni kopyala';
  @override
  String get delete => 'sil';
  @override
  String get deleteInfo => 'silmek mesajı yalnızca senin telefonundan kaldırır.';
  @override
  String get deleteStops => 'silmek göndermeyi de durdurur. mesaj yola çıktıysa yine de ulaşabilir.';
  @override
  String replyTo(String who) => '$who için yanıt';
  @override
  String get replyGone => 'mesaj artık yok';
  @override
  String get replyStop => 'yanıtı iptal et';
  @override
  String get searchChats => 'sohbetlerde ara';
  @override
  String get findTag => 'ara';
  @override
  String get searchHint => 'kelime ya da ad';
  @override
  String get findNone => 'hiçbir şey bulunamadı.';
  @override
  String get chatBox => 'bu sohbet';
  @override
  String get muteToggle => 'sessiz: bildirim yok (sos her zaman)';
  @override
  String get muted => 'sessiz';
  @override
  String get ttlTitle => 'mesajlar kendini siler:';
  @override
  String get ttlNever => 'asla';
  @override
  String ttlAfter(String span) => '$span sonra';
  @override
  String ttlSub(String span) => '$span sonra siler';
  @override
  String get ttlInfo => 'bu sohbetteki herkes için, sonraki mesajdan itibaren geçerlidir. süre gönderince, alıcıda okuyunca başlar. herkesin en yeni offgrid sürümü olmalı. birinin fotoğraf çekmesini engellemez.';
  @override
  String get pageBackup => 'yedek ve yeni telefon';
  @override
  String get backupLead => 'telefonu kaybedersen yedek yoksa her şey gider: adın, kişilerin, sohbetlerin. dosyayı başka bir yerde sakla, yalnızca bu telefonda değil.';
  @override
  String get backupMake => 'yedek al';
  @override
  String get passHint => 'parola, en az 8 karakter';
  @override
  String get passAgain => 'parolayı yinele';
  @override
  String get passShort => 'parola en az 8 karakter olmalı.';
  @override
  String get passDiffers => 'iki parola aynı değil.';
  @override
  String get passInfo => 'parolayı bir yere yaz. onsuz dosya bir daha asla açılamaz.';
  @override
  String get backupSave => '[ dosya olarak kaydet ]';
  @override
  String get backupShare => '[ başka uygulamaya ver ]';
  @override
  String get backupWorking => 'bir dakika ...';
  @override
  String get backupSaved => 'yedek kaydedildi.';
  @override
  String get backupFailed => 'olmadı. yeniden dene.';
  @override
  String get backupNotIn => 'dahil değil: kendini silen mesajlar, indirilen haritalar ve hesap makinesi kodu.';
  @override
  String get restoreTitle => 'yedeği geri yükle';
  @override
  String get restoreInfo => 'yeni telefonda: dosyayı seç, parolayı gir, tamam.';
  @override
  String get restorePick => '[ dosya seç ]';
  @override
  String get restorePass => 'yedeğin parolası';
  @override
  String get restoreOpen => '[ aç ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => '$name yedeği, $date\nkişiler: $contacts · sohbetler: $chats';
  @override
  String get restoreWarn => 'bu telefondaki offgrid içeriği değiştirilir ve kaybolur.';
  @override
  String get restoreOnce => 'sonra yalnızca bir telefon kullan. eskisinde offgrid\'i sil, yoksa mesajlar kaybolur.';
  @override
  String get restoreBtn => '[ geri yükle (3s) ]';
  @override
  String get restoreDone => 'yedek geri yüklendi.';
  @override
  List<String> get restoreErrors => const ['bu bir offgrid yedeği değil.', 'yedek daha yeni bir sürümden. önce uygulamayı güncelle.', 'parola yanlış ya da dosya bozuk.'];
  @override
  String get setupRestore => '[ yedeğim var ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('dakika', 'dakika'), ('saat', 'saat'), ('gün', 'gün'), ('hafta', 'hafta')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'mesajlar artık kalıyor' : 'mesajlar artık ${ttlSpan(min)} sonra siliniyor';

  // einstellungen, legende
  @override
  String get settingsTitle => 'ayarlar';
  @override
  String get grpGeneral => 'genel';
  @override
  String get grpSecurity => 'güvenlik';
  @override
  String get grpConnect => 'bağlantı';
  @override
  String get grpMaps => 'haritalar';
  @override
  String get grpMore => 'diğer';
  @override
  String get setLang => 'dil';
  @override
  String get setCalc => 'hesap makinesi modu';
  @override
  String get setShake => '5× sallamak her şeyi siler';
  @override
  String get valOn => 'açık';
  @override
  String get valOff => 'kapalı';
  @override
  String get notConnected => 'bağlı değil';
  @override
  String get pageLegend => 'simgeler ve açıklama';
  @override
  String get legendPlaces => 'önemli yerler';
  @override
  String get legendWays => 'yollar ve alanlar';
  @override
  String get legendMarks => 'senden ve başkalarından';
  @override
  String get legendHow => 'haritaya uzun bas: su, tehlike veya toplanma noktası gibi bir nokta koy. yaklaştıkça daha çok simge ve ad görünür.';
  @override
  String get setPower => 'bildirimler ve pil';
  @override
  String get setShare => 'uygulamayı paylaş';
  @override
  String get wipeShort => 'bu telefondaki her şeyi hemen siler';
  @override
  String get pageMedia => 'fotoğraf ve ses';
  @override
  String get pageName => 'ad ve logo';
  @override
  String get linkQr => 'kişi bağlantısı ve qr kodu';
  @override
  String get meshSettings => 'bağlantıları ayarla';
  @override
  String get mapsExact => 'ayrıntılı yükle (tüm yollar, büyük)';
  @override
  String get mapsOldHint => 'eski harita: güncelleme yol adları, binalar ve daha çok yer getirir.';
  @override
  String mapsCount(int n) => '$n yüklü';
  @override
  String mapNoCountry(String c) => 'ayrıntılı harita eksik: $c';
  @override
  String mapOldCountry(String c) => 'yeni, daha ayrıntılı harita: $c';
  @override
  List<String> get legendPoi => const ['hastane', 'istasyon', 'polis', 'itfaiye', 'eczane', 'içme suyu', 'barınak', 'dağ zirvesi', 'kamp alanı', 'tramvay', 'market, dükkân', 'tuvalet', 'benzin istasyonu', 'okul, üniversite', 'doktor', 'fırın', 'bankamatik, banka', 'otobüs durağı', 'şarj istasyonu'];
  @override
  List<String> get legendLines => const ['otoyol', 'ana yol', 'il yolu', 'sokak', 'patika', 'demiryolu', 'su', 'orman', 'binalar'];

  // karte: suchen
  @override
  String get mapSearch => 'ara';
  @override
  String get mapSearchLabel => 'ara:';
  @override
  String get mapSearchHint => 'yer, sokak, eczane …';
  @override
  String get findNear => 'yakında';
  @override
  String get findPlaces => 'yerleşimler';
  @override
  String get findStreets => 'sokaklar';
  @override
  String get findSpots => 'noktalar';
  @override
  String get findStreet => 'sokak';
  @override
  String get findNote => 'mesafe kuş uçuşudur. kaynak: indirdiğin harita.';
  @override
  String get findFromCenter => 'konumun bilinmiyor: mesafe harita ortasından.';
  @override
  String get findWorking => 'haritalar okunuyor …';
  @override
  String get findNothing => 'hiçbir şey bulunamadı. uzaktaki sokaklar için yeri de yaz, örn. “atatürk caddesi izmir”.';
  @override
  String findExactHave(String c) => 'eczane, tuvalet, dükkân ve ara sokaklar yalnızca ayrıntılı çevre haritasında var. sende olan: $c.';
  @override
  String get findExactNone => 'eczane, tuvalet, dükkân ve ara sokaklar yalnızca ayrıntılı çevre haritasında var. burası için henüz yok.';
  @override
  String get findLoadHere => '[ çevre haritasını indir ]';
  @override
  String findLoadAt(String c) => '[ $c çevresini indir ]';
  @override
  String get findLoadOther => '[ başka bir çevre indir ]';
  @override
  String get findLoadAsk => 'yeri ara ve dokun, sonra çevresini indirebilirsin.';
  @override
  String get beeline => 'kuş uçuşu';
  @override
  String findSent(String n) => '$n kişisine gönderildi';
  @override
  List<String> get findPlaceKinds => const ['şehir', 'ilçe', 'köy', 'mahalle', 'göl'];
  @override
  List<String> get findWords => const ['klinik,acil', 'tren,metro,gar', 'emniyet,jandarma', 'yangın', 'ilaç', 'su,çeşme', 'kulübe,barınak', 'dağ,zirve', 'çadır', 'tramvay', 'bakkal,dükkân,alışveriş', 'wc,lavabo', 'benzin,mazot', 'üniversite', 'hekim,klinik', 'ekmek', 'para,banka', 'otobüs', 'elektrik'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'canlı konum';
  @override
  String get liveOver => 'canlı konum bitti';
  @override
  String get liveSend => 'konum gönder';
  @override
  String get liveOnce => 'yalnızca bir kez';
  @override
  String get liveFor => 'ya da sürekli paylaş:';
  @override
  String liveHours(int h) => '$h sa';
  @override
  String liveAbout(String who, String t) => '$who haritada nerede olduğunu görür. saat $t olunca kendiliğinden biter, istersen önce “bitir” ile. biraz daha fazla pil harcar.';
  @override
  String liveAboutGroup(String who, String t) => '$who içindeki herkes haritada nerede olduğunu görür. saat $t olunca kendiliğinden biter, istersen önce “bitir” ile. biraz daha fazla pil harcar.';
  @override
  String get liveHidden => 'görünmezken sürekli paylaşım yapılamaz.';
  @override
  String get liveShare => 'paylaş';
  @override
  String get liveStop => 'bitir';
  @override
  String liveLeft(String t) => '$t kaldı';
  @override
  String liveUntil(String t) => 'bitiş $t';
  @override
  String liveLast(String ago) => 'son gönderim: $ago';
  @override
  String liveTo(String who) => 'canlı: $who';
  @override
  String liveEnded(String t) => 'bitti: $t';
  @override
  String liveSilent(String who) => 'henüz yanıt yok. $who eski sürüm kullanıyorsa yeni konumlar ulaşmaz.';
}
