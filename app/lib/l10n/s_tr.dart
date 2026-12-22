import 'strings.dart';

// Hinweis: Tuerkisch hat i/İ und ı/I. Alle Texte sind schon klein geschrieben;
// nie toLowerCase() auf tuerkische Texte anwenden (aus "I" wuerde "i" statt "ı").
class STr implements S {
  const STr();
  @override
  Lang get lang => Lang.tr;

  // ------------------------------------------------------------ allgemein
  @override
  String get back => 'Geri';
  @override
  String get backBtn => '[ Geri ]';
  @override
  String get send => 'Gönder';
  @override
  String get ok => 'Tamam';
  @override
  String get close => 'Kapat';
  @override
  String get you => 'Sen';
  @override
  String get none => 'Yok';
  @override
  String get chat => 'Sohbet';
  @override
  String get searchingGps => 'GPS aranıyor ...';
  @override
  String get noGps => 'GPS yok';
  @override
  String get noGpsLong => 'GPS yok: konuma izin ver ve dışarıda dene';
  @override
  String hops(int n) => '$n atlama';
  @override
  String get now => 'Şimdi';
  @override
  String inMin(int m) => '$m dk sonra';
  @override
  String inHours(int h) => '$h sa sonra';
  @override
  String agoMin(int m) => '$m dk önce';
  @override
  String agoHours(int h) => '$h sa önce';
  @override
  List<String> get compass => const ['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
  @override
  String get nearYou => 'Yanında';
  @override
  String fromYou(String dist, String dir) => 'Senden $dist $dir';

  // ------------------------------------------------------------ start
  @override
  String get tagline => 'Şebekesiz mesajlaşma';
  @override
  String get bootKeys => 'Anahtarlar Ed25519/X25519';
  @override
  String get bootPack => 'OG-Pack 1 (bağlam karışımı)';
  @override
  String get bootReady => 'Hazır';
  @override
  String get bootOn => 'Açık';
  @override
  String get bootSlogan => 'Şebeke yok mu? Sorun değil.';
  @override
  String get startApp => 'Uygulamayı başlat';

  // ------------------------------------------------------------ navigation
  @override
  List<String> get tabs => const ['1 Sohbet', '2 Harita', '3 Ağ', '4 Ben'];
  @override
  String get sosSemantic => 'Acil çağrı';
  @override
  String get sosReceived => 'Acil çağrı alındı';
  @override
  String get tap => 'Dokun';

  // ------------------------------------------------------------ chats
  @override
  String contacts(int n) => '$n kişi';
  @override
  String get noContacts => 'Henüz kişi yok.';
  @override
  String get noContactsHint => 'Buluşun, ikiniz de OffGrid\'i açın ve\n3 ağ altında birbirinizi ekleyin.';
  @override
  String get whoNearby => '[ Yakında kim var? ]';
  @override
  String get typing => 'Yazıyor ...';
  @override
  String get noMessage => 'Henüz mesaj yok';
  @override
  String chatWith(String name, int unread) => '$name ile sohbet${unread > 0 ? ', $unread okunmamış' : ''}';
  @override
  String get receiptLegend => '~ Bekliyor  > yolda  >> ulaştı  >>> okundu  x ulaşmadı';
  @override
  List<String> get receipts => const ['Bekliyor', 'Yolda', 'Ulaştı', 'Okundu', 'Ulaşmadı'];

  // ------------------------------------------------------------ chat
  @override
  String get noSensors => 'Sensör yok';
  @override
  String get sendFailed => 'Gönderilemedi';
  @override
  String get stickerSem => 'Çıkartma';
  @override
  String get attachSem => 'Ek';
  @override
  String get messageHint => 'Mesaj yaz...';
  @override
  String draftInfo(int chars, int packed, int air) => '$chars karakter -> OG-Pack $packed b -> telsiz $air b';
  @override
  List<String> get stickerNames => const [
        'El sallama', 'Başparmak', 'Teşekkürler', 'Gülme', 'Üzgün', 'Kalp', 'Sarılma', 'Boş ver', 'Yorgun', 'Şaşkın', 'Havalı', 'Hı?', //
        'Yolda', 'Çadır', 'Ateş', 'Yemek', 'Su', 'Kahve', 'Bekleme', 'Ev', 'Araba', 'Bisiklet', 'Bu taraf', 'Dağ', //
        'Güneş', 'Yağmur', 'Fırtına', 'Kar', 'Gece', 'Ağaç', 'Telsiz', 'Pil bitti', 'Şebeke', 'SOS', 'İlk yardım', 'Görüşürüz',
      ];

  // ------------------------------------------------------------ inhalte
  @override
  String get photoSem => 'ASCII fotoğraf';
  @override
  String get position => '[*] konum';
  @override
  String get onMap => '> Haritada';
  @override
  String get onMapSem => 'Haritada göster';
  @override
  String get meetTitle => '>> Buluşma noktası';
  @override
  String get noName => '(İsimsiz)';
  @override
  String get sensors => '[~] sensörler';
  @override
  String get battery => 'Pil';
  @override
  String get pressure => 'Basınç';
  @override
  String get altitude => 'Yükseklik';
  @override
  String get temperature => 'Sıcaklık';
  @override
  String get humidity => 'Nem';
  @override
  String photoInfo(int w, int h, int levels, bool color) => 'Fotoğraf ${w}x$h · $levels ton${color ? ' · Renkli' : ''}';
  @override
  String get unknownContent => '[Bu sürümün tanımadığı içerik]';
  @override
  String get poll => '? Anket';
  @override
  String answerSem(String o) => 'Cevap $o';
  @override
  String get tapToVote => 'Oy vermek için dokun';
  @override
  String votes(int n) => '$n oy';
  @override
  String get stop => '[ Dur ]';
  @override
  String get playSem => 'Sesli mesajı oynat';
  @override
  String voiceInfo(String secs) => 'Ses $secs sn · Codec2';
  @override
  List<String> get attachMenu => const ['!  Acil', '[*] konum', '>> Buluşma', '?  Anket', '#  Fotoğraf', ')) ses', '~  Sensörler'];

  // ------------------------------------------------------------ erstellen
  @override
  String get pollTitle => 'Anket';
  @override
  String get question => 'Soru';
  @override
  String answer(String letter) => 'Cevap $letter';
  @override
  String get addAnswer => '+ Cevap';
  @override
  String get meetHere => 'Buluşma noktası burası';
  @override
  String get meetHint => 'İsim, örn. kuzey kapısı';
  @override
  String at(String time) => 'Saat $time';
  @override
  String get photoAscii => 'ASCII fotoğraf';
  @override
  String get colorOn => 'Renk açık';
  @override
  String get colorOff => 'Renk kapalı';
  @override
  String photoSize(int w, int h, int bytes) => '${w}x$h karakter · Telsizde $bytes b';
  @override
  String get photoBig => 'Büyük: Bluetooth/WiFi ile daha iyi';
  @override
  String get voiceTitle => 'Sesli mesaj';
  @override
  String get voiceIntro => 'En fazla 30 sn · Codec2 1200 bit/s (saniyede 150 b)';
  @override
  String recording(int secs) => '● Kayıt  $secs sn';
  @override
  String voiceSize(String secs, int bytes) => '$secs sn · Telsizde $bytes b';
  @override
  String get noMic => 'Mikrofon izni yok';
  @override
  String get recStart => '[ Kaydı başlat ]';
  @override
  String get listen => '[ > Dinle ]';
  @override
  String get photo => 'Fotoğraf';
  @override
  String get camera => '[ Kamera ]';
  @override
  String get gallery => '[ Galeri ]';

  // ------------------------------------------------------------ kurzform
  @override
  String get sumPosition => '[Konum]';
  @override
  String get sumMeet => '[Buluşma noktası]';
  @override
  String get sumPoll => '[Anket]';
  @override
  String get sumVote => '[Oy]';
  @override
  String get sumSensors => '[Sensörler]';
  @override
  String get sumPhoto => 'Fotoğraf';
  @override
  String sumVoice(int secs) => '[Ses $secs sn]';
  @override
  String get sumContent => '[İçerik]';

  // ------------------------------------------------------------ karte
  @override
  String get mapTitle => '> Harita';
  @override
  String get loadingMap => 'Harita yükleniyor ...';
  @override
  String get zoomIn => 'Yakınlaştır';
  @override
  String get zoomOut => 'Uzaklaştır';
  @override
  String get toMe => 'Bana git';
  @override
  String get meetDefault => 'Buluşma noktası';

  // ------------------------------------------------------------ sos
  @override
  String get sosTitle => '!! Acil durum';
  @override
  String get sosSendSem => 'Acil çağrı gönder, uzun bas';
  @override
  String get sosIdle => 'S O S';
  @override
  String get sosSent => 'Gönderildi\n\nTekrar:\nuzun bas';
  @override
  String get sentNoPos => 'Herkese gönderildi – konumsuz (GPS yok)';
  @override
  String sentPos(String acc) => 'Herkese gönderildi · Konum ±$acc';
  @override
  String sosInNet(int n) => 'Ağdaki acil çağrılar: $n';
  @override
  List<String> get sosCodes => const ['Yardım', 'Yaralı', 'Tıbbi', 'Kayıp', 'Yangın', 'Su/yemek', 'Enkazda'];
  @override
  String get unknown => 'Bilinmiyor';
  @override
  String get positionUnknown => 'Konum bilinmiyor';

  // ------------------------------------------------------------ ich
  @override
  String get meTitle => '> Ben';
  @override
  String get name => 'İsim';
  @override
  String get renameSem => 'İsmi değiştir';
  @override
  String logoInfo(String style, String v) => 'Logo: $style · V$v · 2 b, bir kez gönderilir';
  @override
  String get logoStyle => 'Logo stili';
  @override
  List<String> get logoNames => const [
        'Küre', 'Nabız', 'Kristal', 'Çiçek', 'Sarmal', 'Hare', //
        'Gezegen', 'Göz', 'Alev', 'Yıldız', 'Dalga', 'Petek',
      ];
  @override
  String get newVariant => '[ # Yeni varyant ]';
  @override
  String get appearance => 'Görünüm';
  @override
  String accentSem(String n) => 'Vurgu rengi $n';
  @override
  List<String> get accentNames => const ['Fosfor', 'Kehribar', 'Camgöbeği', 'Eflatun', 'Buz'];
  @override
  String get animation => 'Animasyon';
  @override
  String get scanlines => 'Tarama çizgileri';
  @override
  String get language => 'Dil';
  @override
  String get languageAuto => 'Telefondaki gibi';

  // ------------------------------------------------------------ mesh
  @override
  String get radioTitle => 'Telsiz';
  @override
  String radioStats(int frames, String sent, String stored) =>
      'Gönderilen: $frames paket ($sent) · başkaları için saklanan: $stored';
  @override
  String get logTitle => 'Kayıt';
  @override
  String get searching => 'Aranıyor';
  @override
  String get nearbyHint => 'OffGrid açık olan telefonlar\nburada görünür (Bluetooth açık ya da aynı\nWiFi / hotspot, uygulama açık).';
  @override
  String get contactHint => 'Eklerken iki telefondaki kodu karşılaştırın. Aynıysa gerçekten bağlısınız.\n'
      'İkiniz de birbirinizi eklemelisiniz. Sonra başka telefonlar üzerinden de çalışır (ağ).';
  @override
  String get addContact => '+ Kişi';
  @override
  String addTitle(String handle) => '> $handle eklensin mi?';
  @override
  String addBody(String fp, String name, String mine) => 'Kodu karşılaştırın.\n'
      'Diğer telefonda şu görünmeli:\n\n'
      '  $fp   ($name)\n'
      '  $mine   (sen)\n\n'
      'Uyuşmuyorsa başka biridir.';
  @override
  String get cancel => 'İptal';
  @override
  String get matches => 'Uyuşuyor';
  @override
  String get wifi => 'WiFi';
  @override
  String lastRate(String r) => 'Son $r';
  @override
  String get enduranceToggle => 'Dayanıklılık modu';
  @override
  String get enduranceInfo => 'Telsiz daha tasarruflu (daha seyrek arar ve duyurur), animasyon yok, uygulama daha seyrek uyanır. Mesajlar biraz daha geç gelir. Elektriksiz uzun saatler için.';
  @override
  String get enduranceOn => 'Dayanıklılık';
  @override
  String get enduranceHint => 'Pil azaldı – dayanıklılık modu açılsın mı?';
  @override
  String get switchOn => 'Aç';
  @override
  String wakesPerMin(int n) => 'Uyanma: dakikada $n kez';
  @override
  String loraState(int airtime, int queued, int held) => 'Telsiz modülü bağlı · yayın süresinin %$airtime kadarı kullanıldı · $queued mesaj bekliyor · $held mesaj senin için saklandı';
  @override
  String get notOverLora => 'LoRa üzerinden gitmez – Bluetooth veya WiFi bekleniyor';
  @override
  String get bigText => 'Büyük yazı (%125)';
  @override
  String get normalCaseToggle => 'Büyük ve küçük harf';
  @override
  String get noWifi => 'WiFi yok. Bir modem ya da telefon hotspot\'u aç,\niki telefon aynı ağda olsun.';
  @override
  String myAddress(String a) => 'Adresim  $a\n'
      'Aynı WiFi\'deki telefonlar birbirini bulur.\n'
      'Bulamazsa: diğer telefonun adresini gir.';
  @override
  String get connect => 'Bağlan';
  @override
  String get connected => 'Bağlandı';
  @override
  String get unreachable => 'Ulaşılamıyor. Aynı WiFi mi? Adres doğru mu?';

  // ------------------------------------------------------------ funk-zustand
  @override
  List<String> get bleStates => const ['...', 'Açık', 'Kapalı', 'İzin yok', 'Yok'];
  @override
  String status(String ble, String wifi, int near) => 'Bluetooth $ble$wifi · Yakında $near';
  @override
  String get wifiNoNet => 'WiFi: ağ yok';
  @override
  String get wifiDirect => 'Doğrudan WiFi';
  @override
  String get mtInfo => 'Bir Meshtastic telsizi eşleştir: SOS, "Güvendeyim", arama ve kısa mesajlar o zaman Meshtastic ağı üzerinden de gider, "OffGrid" adlı kendi kanalında. Uygulama bunun için telsizde boş bir kanal yeri ayarlar. Diğer Meshtastic telsizleri okumadan iletir.';
  @override
  String get mtScan => '[ Telsiz ara ]';
  @override
  String get mtStop => '[ Aramayı durdur ]';
  @override
  String get mtNone => 'Henüz telsiz bulunamadı. Telsizde Bluetooth açık mı?';
  @override
  String mtStatus(int state, String n, int s) => ['Bağlı değil', '$n cihazına bağlanıyor ... (PIN ekranda, yoksa 123456)', '$n ayarları okunuyor ...', 'Bağlı: $n · Kanal OffGrid (yer $s)', '$n: 8 kanal yerinin hepsi dolu. Meshtastic uygulamasında birini boşalt.'][state];
  @override
  String mtStats(int a, int b, int c) => 'Gönderilen $a · Alınan $b · Frenlenen $c';
  @override
  String get mtForget => 'Bağlantıyı kes';
  @override
  String logStarted(String h, String adv) => '$h olarak başladı ($adv)';
  @override
  String logContact(String h) => 'Kişi: $h';
  @override
  String logHello(String h) => '$h selam verdi';
  @override
  String logSos(String h) => '!SOS: $h';
  @override
  String logConnecting(String n) => '$n ile bağlanıyor';
  @override
  String logWifiConnecting(String a) => 'WiFi ile $a bağlanıyor';
  @override
  String logWifiUnreachable(String a) => 'WiFi: $a ulaşılamıyor';
  @override
  String logLink(int link, bool me, int chunk) => 'Bağlantı $link (${me ? 'ben' : 'karşı taraf'}, $chunk b)';
  @override
  String logLinkDown(int link) => 'Bağlantı $link kesildi';

  // ------------------------------------------------------------ einrichtung
  @override
  String get setupTitle => '> Kurulum';
  @override
  String get yourName => 'İsmin';
  @override
  String get nameHint => 'Örn. Ayşe';
  @override
  String get done => '[ Bitti ]';
  @override
  String get viewDots => 'Noktalar';
  @override
  String get viewAscii => 'ASCII';
  @override
  String get contrast => 'Kontrast';
  @override
  String get brightness => 'Parlaklık';

  // ------------------------------------------------------------ notfallbausteine
  @override
  String get phrasesTitle => 'Acil durum cümleleri';
  @override
  String get phraseHint => 'Okuyana kendi dilinde ulaşır';
  @override
  List<String> get phraseCats => const ['Durum', 'İhtiyaç', 'Sağlık', 'Tehlike', 'Cevap'];
  @override
  String get phraseUnknown => 'Cümle';
  @override
  String phrasePicked(int n, int b) => '$n/8 seçildi · $b b';
  @override
  Map<int, String> get phrases => const {
        1: 'İyiyim',
        2: '# Kişiyiz',
        3: '# Yaralı',
        4: 'Yanımızda # çocuk var',
        5: 'Yardım lazım',
        6: 'Burada kalıyorum',
        7: 'Yola devam ediyoruz',
        8: 'Sana doğru geliyorum',
        9: 'Buluşma noktasında bekliyorum',
        10: 'Pil: %#',
        11: 'Mahsur kaldım, çıkamıyorum',
        12: 'Grubumu kaybettim',
        20: 'Su lazım',
        21: 'Yiyecek lazım',
        22: 'İlaç lazım',
        23: 'Doktor lazım',
        24: 'Barınak lazım',
        25: 'Battaniye, sıcak giysi lazım',
        26: 'Şarj için elektrik lazım',
        27: 'Ulaşım lazım',
        28: 'Bebek maması, bez lazım',
        40: 'Ağır kanama',
        41: 'Kemik kırığı',
        42: 'Nefes darlığı',
        43: 'Biri bilinçsiz',
        44: 'Yanımızda hamile biri var',
        45: 'Düzenli ilaç gerekiyor (ör. İnsülin)',
        46: 'Yanıklar',
        60: 'Yangın',
        61: 'Su yükseliyor',
        62: 'Çökme tehlikesi',
        63: 'Yol kapalı',
        64: 'Gaz kokusu',
        65: 'Yakında silah sesleri veya çatışma',
        66: 'Buraya gelmeyin',
        67: 'Su içilemez',
        80: 'Evet',
        81: 'Hayır',
        82: 'Anlaşıldı',
        83: 'Yardım geliyor',
        84: '# Dakikaya oradayım',
        85: 'Neredesin?',
        86: 'Olduğun yerde kal',
      };

  // ------------------------------------------------------------ sicher / personensuche
  @override
  String get safeTag => 'Güvende';
  @override
  String get seekTag => 'Arama';
  @override
  List<String> get notfallTabs => const ['Acil', 'Güvende', 'Kişiler', 'Bul'];
  @override
  String get safeTitle => 'Güvendeyim';
  @override
  String get safeInfo => 'Herkese açık gider, sahtesi yapılamaz. Adını arayan herkes bulur, sonra da. Konum sadece yaklaşık ve sadece istersen.';
  @override
  List<String> get safeStatus => const ['Güvende', 'Hafif yaralı', 'Bir barınakta', 'Bölgeden ayrılıyorum', 'Yardım lazım, acil değil'];
  @override
  String get safePeople => 'Kişi';
  @override
  String safePeopleN(int n) => n == 0 ? 'Yalnız' : n == 1 ? '1 Kişi' : '$n kişi';
  @override
  String get safeName => 'Seni aradıkları isim';
  @override
  String get safeWithPos => 'Konumu da gönder (~1 km)';
  @override
  String get safeSend => '[ durumu güncelle / gönder ]';
  @override
  String safeSent(String t) => 'Gönderildi · $t. Tekrar göndermek öncekinin yerine geçer.';
  @override
  String get seekHint => 'İsim ara';
  @override
  String get seekSend => '[ Ağda ara ]';
  @override
  String seekSent(String q) => '"$q" araması gönderildi. Yanıtlar burada görünür.';
  @override
  String get seekTooShort => 'En az 2 karakter';
  @override
  String safeInNet(int n) => 'Ağdaki bildirimler ($n)';
  @override
  String seekingYou(String q) => 'Biri seni arıyor ("$q")';
  @override
  String get seekingYouAct => 'Dokun: "Güvendeyim" gönder';

  // ------------------------------------------------------------ app weitergeben / browser-gast
  @override
  String get webIntro => 'Şebekesiz mesajlaşma. Bu telefon uygulamayı internetsiz paylaşıyor.';
  @override
  String get webGetApk => '[ Android uygulamasını indir ]';
  @override
  String get webApkHint => 'Sonra aç ve "Bilinmeyen uygulamaları yükle"ye izin ver.';
  @override
  String get webOpenBrowser => '[ Hemen tarayıcıda katıl ]';
  @override
  String get webBrowserHint => 'iPhone ve diğer herkes için: mesajlar, SOS, "Güvendeyim", arama. Kurulum yok, yaklaşık 250 KB.';
  @override
  String get webNothing => 'Şu an burada indirilecek bir şey yok.';
  @override
  String get guestTitle => 'Acil erişim';
  @override
  String get guestIntro => 'Yakındaki bir telefon üzerinden OffGrid ağına bağlısın, internetsiz. Bu sayfayı açık tut.';
  @override
  String get guestYourName => 'Adın (başkaları seni böyle bulur)';
  @override
  String get guestStart => '[ Başla ]';
  @override
  String get guestConnecting => 'Bağlanıyor …';
  @override
  String guestConnected(String a) => '$a üzerinden bağlı';
  @override
  String get guestLost => 'Bağlantı koptu, tekrar deneniyor …';
  @override
  String get guestWaiting => 'Telefon bekleniyor …';
  @override
  String guestChatWith(String a) => '$a ile mesajlar';
  @override
  String get guestWrite => 'Mesaj';
  @override
  String get guestTabChat => 'Sohbet';
  @override
  String get guestNoGps => 'Burada tarayıcıda GPS yok. Sohbette nerede olduğunu yaz.';
  @override
  String get guestSosIdle => 'S O S\n\nDokun';
  @override
  String get guestSosArmed => 'Tekrar dokun:\nherkese SOS';
  @override
  String get shareInfo => 'İnternetsiz: diğer telefonlar uygulamayı bu telefondan yükler. Android tam uygulamayı, iPhone ve diğerleri tarayıcıda hafif bir acil durum sayfasını alır.';
  @override
  String get shareHotspot => '[ Kendi WiFi\'ını başlat ]';
  @override
  String get shareNoNet => 'WiFi yok. Kendi WiFi\'ını başlat veya ayarlardan hotspot\'u aç.';
  @override
  String shareStats(int a, int b, int c) => 'Yüklendi: uygulama $a× · Tarayıcı $b× · Bağlı misafirler: $c';
  @override
  String shareHotspotFailed(String a) => 'Kendi WiFi çalışmıyor ($a). Ayarlardan hotspot\'u aç.';
  @override
  String get shareOwnWifi => 'Ya da herkes aynı WiFi / hotspot\'ta:';
  @override
  String get buriedBtn => '[ Enkaz modu ]';
  @override
  String get buriedHint => 'Mahsur mu kaldın? Günlerce yaşam sinyali gönderir, pil tasarrufu yapar.';
  @override
  String get buriedTitle => 'ENKAZ ALTINDA';
  @override
  String get buriedBeacon => 'Günlerce BLE ile yaşam işareti gönderir';
  @override
  String buriedBattery(int pct, String left) => 'Pil: %$pct · Yaklaşık $left';
  @override
  String get buriedNoBattery => 'Pil: bilinmiyor';
  @override
  String duration(int d, int h) => d > 1 ? '$d gün $h sa' : d == 1 ? '1 gün $h sa' : '$h sa';
  @override
  List<String> get buriedTips => const ['Bağırmak yerine vur: güç kazandırır', 'Ağız ve burnunu tozdan koru', 'Telefonu vücudunda sıcak tut', 'Kurtarıcıları duyarsan: vur, sonra seslen'];
  @override
  String get buriedSendNow => '[ Şimdi SOS gönder ]';
  @override
  String get buriedStop => '[ bitir: basılı tut (3s) ]';
  @override
  String sosRepeats(int n) => '$n× çağırdı';
  @override
  String logBuriedOn(String adv) => 'Enkaz modu açık ($adv)';
  @override
  String get logBuriedOff => 'Enkaz modu kapalı';
  @override
  String logBuriedSeen(String n, int rssi) => '!! Yakında enkaz altında biri: $n ($rssi dBm)';
  @override
  String get searchTitle => 'Kurtarma arama modu';
  @override
  String get searchInfo => 'Yakındaki enkaz altındaki telefonları gösterir. Yavaş yürü, telefonu sabit tut: sinyal ne kadar güçlüyse o kadar yakın. Bluetooth şimdi hızlı arar ve daha çok pil harcar.';
  @override
  String get searchSoundOn => '[ Ses: açık ]';
  @override
  String get searchSoundOff => '[ Ses: kapalı ]';
  @override
  String get searchNone => 'Henüz menzilde enkaz altında telefon yok (Bluetooth yaklaşık 10–30 m ulaşır, enkazda daha az).';
  @override
  String get searchWarmer => 'Yaklaşıyor ++';
  @override
  String get searchColder => 'Uzaklaşıyor --';
  @override
  String get searchSteady => 'Aynı';
  @override
  String searchDist(String d) => '~$d';
  @override
  String searchSeen(int s) => '$s sn önce';
  @override
  String get searchFoundBtn => '[ bulundu olarak işaretle ]';
  @override
  String searchFoundBy(String who, String at) => '$who buldu · $at';
  @override
  String logFound(String a, String b) => 'Bulundu: $a ($b)';
  @override
  String get protectTitle => 'Radyo koruması';
  @override
  List<String> get protectModes => const ['Normal', 'Sessiz', 'Görünmez'];
  @override
  String get protectWarn => 'Dürüst olalım: her telsiz yayını bulunabilir. "Görünmez" de sen yazınca ya da bağlanınca yayın yapar.';
  @override
  String get wipeBtn => '[ hepsini sil: basılı tut (3s) ]';
  @override
  String get wipeInfo => 'Anahtarı, kişileri, sohbetleri ve ayarları hemen siler. Geri alınamaz.';
  @override
  String logProtect(String m) => 'Koruma modu: $m';
  @override
  List<String> get markKinds => const ['Su', 'Yemek', 'Barınak', 'Doktor', 'Elektrik/şarj', 'Şebeke', 'Toplanma yeri', 'Tehlike', 'Kapalı', 'Yangın', 'Sel', 'Çökme'];
  @override
  String get markHint => 'Basılı tut: nokta koy\n(+ su, ! tehlike, toplanma yeri)';
  @override
  String get markAddTitle => 'Buraya nokta ekle – herkes görür:';
  @override
  String markSent(String k) => '"$k" gönderildi';
  @override
  String markInfo(int yes, int no, String ago, int known) => '$yes kişi doğruladı${known > 0 ? ' · $known tanıdık' : ''}${no > 0 ? ' · $no: artık doğru değil' : ''} · Son $ago';
  @override
  String markLeft(String d) => '$d daha geçerli';
  @override
  String get markYes => '[ Doğru ]';
  @override
  String get markNo => '[ Artık değil ]';
  @override
  String get bgInfo => 'Aksi halde Android uygulamayı arka planda bir süre sonra kapatır. Böylece OffGrid kalıcı bir bildirim gösterir ve uygulama kapalıyken de mesajları iletmeye devam eder. Biraz pil harcar.';
  @override
  String bgText(int n) => 'Arka planda iletiyor · Yakında $n';
  @override
  String get bgBuried => 'Enkaz modu: yaşam sinyali gönderiliyor';
  @override
  String get protectBlink => 'Her 60 sn kısa süre görünür';
  @override
  String get calcTitle => 'Hesap makinesi';
  @override
  String get calcBtn => '[ kılık: hesap makinesi ]';
  @override
  String get calcInfo => 'Uygulama o zaman hesap makinesi gibi görünür (gerçekten hesaplar) ve iletmeye devam eder. Geri dönmek için: kodu yaz ve = bas. Yeniden başlatınca da kod girilene kadar hesap makinesi kalır. Bu sırada yeni mesaj ve acil çağrı bildirimleri gelmez.';
  @override
  String get calcCodeHint => 'Kod (4–8 rakam)';
  @override
  String get calcStart => '[ Başlat ]';
  @override
  String get calcBadCode => 'Kod 4–8 rakam olmalı';

  @override
  List<String> get radioIssues => const ['Bluetooth kapalı – mesaj gönderilemiyor', 'OffGrid Bluetooth kullanamıyor – mesaj gönderilemiyor', 'Bu cihazda Bluetooth yok – mesajlar yalnızca WiFi üzerinden gider', 'Bu tarayıcıda Bluetooth yok – Chrome ya da edge kullan, ya da bir OffGrid telefonunun WiFi ağını', 'Tarayıcıyı Bluetooth ile yakındaki bir OffGrid telefonuna ya da LoRa modülüne bağla'];

  @override
  List<String> get radioFixes => const ['Aç', 'İzin ver', '', '', 'Bağlan'];

  @override
  String get sosWaiting => 'S O S\n\nBağlantı\nbekleniyor';

  @override
  String sosQueued(String? acc) => "Henüz gönderilmedi: menzilde cihaz yok. Sos'un yakında bir cihaz olur olmaz otomatik gider${acc == null ? ' (konumsuz)' : ' · Konum ±$acc'}";

  @override
  String get startFailed => 'OffGrid başlatılamadı. Uygulamayı kapatıp yeniden aç; işe yaramazsa yeniden yükle.';

  @override
  String sosHeard(int n) => n == 0 ? 'Henüz başka hiçbir cihazda gösterilmedi' : '$n cihazda gösterildi';

  @override
  String sosOnTheWay(int n) => '$n kişi yolda';

  @override
  String sosEta(int m) => 'Yakl. $m dk';

  @override
  String get sosEtaNone => 'Süresiz';

  @override
  String sosBattery(int b) => 'Pil %$b';

  @override
  String get sosRepeatInfo => 'Sen bitirene kadar her 5 dakikada konum ve pille tekrarlanır';

  @override
  String get sosEnd => 'SOS\'u bitir';

  @override
  String get sosEndHint => 'Herkese tehlike geçti mesajı gönderir („Güvendeyim“)';

  @override
  String sosEnded(String time) => 'Tehlike geçti $time · Güvende';

  @override
  String get sosComeBtn => 'Geliyorum';

  @override
  String get sosComeChange => 'Süreyi değiştir';

  @override
  String get sosReplyBtn => 'Yanıtla';

  @override
  String get sosMapBtn => 'Harita';

  @override
  String get sosComeTitle => 'Ne zaman orada olursun? Herkes geldiğini görür.';

  @override
  String get sosComeWithPos => 'Konumumu da gönder';

  @override
  String sosYouComing(String eta) => 'Yoldasın · $eta';

  @override
  String get sosContactNote => 'Bir SOS\'tan · Doğrulanmadı · Tehlike geçtikten 72 saat sonra kaybolur';

  @override
  String get sosContactKeep => 'Sakla';

  // ------------------------------------------------------------ hilfe, technik, peilen
  @override
  String get radioOverhead => 'Paket başına: başlık 10 b · ipucu 2 b · sağlama 16 b';
  @override
  String logoShort(String style) => 'Logo: $style';
  @override
  String get encrypted => 'şifreli';
  @override
  String get techToggle => 'Teknik bilgiler';
  @override
  String get techTitle => 'Teknik';
  @override
  String get helpTitle => 'Yardım';
  @override
  Map<String, String> get help => const {
        'Hop': 'Telefondan telefona bir atlama. "2 hop": mesaj iki başka telefon üzerinden geldi.',
        'Ağ (mesh)': 'Yakındaki tüm telefonların ağı. Her biri mesajları iletir, yabancılar için de: böylece internet ve mobil şebeke olmadan çalışır.',
        'Şifreli': 'Mesajı yalnızca ikiniz okuyabilirsiniz, aradaki telefonlar bile okuyamaz.',
        'Sahtesi yapılamaz': 'Her mesaj dijital bir imza taşır. Kimse senin adına bir şey gönderemez veya değiştiremez.',
        'LoRa': 'Küçük ek bir cihazla kilometrelerce telsiz. Çok yavaş: yalnızca metin, fotoğraf ve ses yok.',
        'Yayın süresi': 'Telsizler zamanın yalnızca bir kısmında yayın yapabilir. Sayı, LoRa cihazının bunun ne kadarını kullandığını gösterir.',
        'OG-Pack': 'Uygulama metni göndermeden önce küçültür, böylece telsizden daha hızlı geçer.',
        'Bayt (b)': 'Boyut ölçüsü. Bayt ne kadar azsa mesaj o kadar hızlı ulaşır.',
        'Teslimat': '~ Bekliyor: hâlâ telefonunda. > Yolda: başka bir cihaz taşıyor. >> Ulaştı: alıcının telefonunda. >>> Okundu: açıldı (paylaşıyorsa). x Ulaşmadı: 24 saat sonra bırakıldı. Geçmişi görmek için mesaja dokun.',
        'İnternet': 'Telefonda wifi ya da mobil veri varsa mesajlar ayrıca herkese açık aktarıcılar (internetteki aracılar) üzerinden gider. Alıcı çevrimdışıysa orada 24 saate kadar kalır. Acil çağrılar bölgedeki herkese de ulaşır.',
        'Grup': 'Ortak bir anahtarla en fazla 16 kişi. Her üye davet edebilir; yöneticiler çıkarabilir. Telefonun son 7 günde kaçırılan mesajları diğerlerinden alır.',
        'Haritalar': 'Şebeke yokken yollar, patikalar ve yerler, kademeli: çevre (binalar, dükkânlar ve duraklar da), bölge (adlarıyla tüm yollar ve patikalar), ülke (tüm yollar), kaba. OpenFreeMap (OpenStreetMap) üzerinden yüklenir, varsayılan olarak sadece Wi-Fi\'de. Yüklenen haritaları yakındaki telefonlara aktarabilirsin.',
        'Kişi bağlantısı': 'Buluşmadan birinin seni eklemesini sağlar: başka bir uygulamayla bağlantı ya da QR kod olarak. Adını ve açık anahtarını içerir. Yeni bağlantı eskisini geçersiz kılar.',
        'Kendini silme': 'Mesajlar seçilen süreden sonra sohbetteki tüm telefonlarda kaybolur. Gönderende süre gönderince, alıcıda okuyunca başlar.',
        'Yedek': 'Kimliğini, kişilerini ve sohbetlerini içeren şifreli bir dosya. Yeni telefona bununla geçersin.',
      };
  @override
  List<String> get strengthWords => const ['zayıf', 'orta', 'güçlü'];
  @override
  String signal(String word) => 'Sinyal $word';
  @override
  String peilTarget(String who) => 'Sinyal: $who';
  @override
  String get peilStart => 'Telefonu göğsünün önünde tut ve yavaşça bir tam tur dön (yaklaşık 20 sn). Vücudun sinyali arkadan keser: uygulama yönü böyle bulur.';
  @override
  String get peilStartBtn => '[ Yönü bul ]';
  @override
  String peilTurning(int deg) => 'Yavaşça dönmeye devam et … $deg° / 360°';
  @override
  String get peilUnclear => 'Net bir yön yok: sinyal her yönde aynı. Birkaç metre ilerle ve yeniden dön.';
  @override
  String get peilGo => 'Okun gösterdiği yöne yavaşça yürü. Sinyal belirgin şekilde zayıflarsa uygulama haber verir.';
  @override
  String get peilRecheck => 'Sinyal zayıflıyor. Dur ve yönü yeniden kontrol et.';
  @override
  String get peilAgainBtn => '[ Yeniden dön ]';
  @override
  String get peilNear => 'Çok yakın: yavaşça ara, seslen, vur, dinle.';
  @override
  String get peilNoCompass => 'Bu cihazda pusula yok: sinyali takip et, daha güçlü daha yakın demek.';
  @override
  String get peilPick => '[ Takip et ]';
  @override
  String get peilSem => 'Yön oku';
  @override
  String get waitNoOne => 'Henüz menzilde telefon yok. Başkalarına yaklaş veya daha yükseğe çık – mesaj kendiliğinden gider.';
  @override
  String longWay(String name) => 'Henüz ulaşmadı. Ağ, $name ulaşılabilir olana kadar 24 saate kadar taşımaya devam eder.';
  @override
  String failedInfo(String name) => '$name 24 saat içinde ulaşılamadı.';
  @override
  String get resendBtn => '[ Tekrar gönder ]';
  @override
  String get receiptTitle => 'Teslimat';
  @override
  String get receiptSentAt => 'Gönderildi';
  @override
  String get lageTitle => 'Durum';
  @override
  String lageLink(int n) => n == 0 ? 'Menzilde kimse yok – mesajlar bekliyor' : n == 1 ? '1 telefon yakında' : '$n telefon yakında';
  @override
  String lageSos(int n) => n == 0 ? 'Yakında acil çağrı yok' : n == 1 ? '1 acil çağrı yakında · dokun' : '$n acil çağrı yakında · dokun';
  @override
  String lageOk(int n) => '$n güvende';
  @override
  String lageHelp(int n) => n == 1 ? '1 kişi yardım istiyor' : '$n kişi yardım istiyor';
  @override
  String lageNone(int n) => '$n kişiden haber yok';
  @override
  String get lagePeople => 'Yakınlarım';
  @override
  String get lageNoNews => 'Haber yok';
  @override
  String lageLastHeard(String time) => 'son sinyal $time';
  @override
  String lageSafeDone(String time) => 'Güvende bildirildi $time · değiştir';
  @override
  String get lageConnected => 'Bağlı';
  @override
  String get netTitle => 'İnternet';
  @override
  String get netToggle => 'İnterneti kullan';
  @override
  String get netMobileToggle => 'Fotoğraf ve ses mobil veriyle de';
  @override
  String get netInfo => 'Telefonda internet varsa mesajlar ayrıca herkese açık aktarıcılar üzerinden gider – şifreli, uzaktaki kişilere bile. Aktarıcı ne yazdığını görmez. Ama IP adresini ve yaklaşık bölgeyi görür, hangi cihazların yazıştığını anlayabilir. İnternet yoksa her şey telsizle devam eder.';
  @override
  String get netProtectOff => 'Sessiz ve görünmez koruma modunda internet kapalı kalır.';
  @override
  String netLine(int up, int total) => up == 0 ? 'İnternet: ulaşılabilir aktarıcı yok' : 'İnternet: $total aktarıcıdan $up bağlı';
  @override
  String get netLineOff => 'İnternet kapalı';
  @override
  List<String> get relayStates => const ['kapalı', 'bağlanıyor', 'bağlı', 'arızalı'];
  @override
  String get logNetOn => 'İnternet açık';
  @override
  String get logNetOff => 'İnternet kapalı';
  @override
  String logNet(int up, int total) => 'İnternet: $up/$total aktarıcı';
  @override
  String get groupTag => 'grup';
  @override
  String get groupInvite => 'Gruba davet';
  @override
  String members(int n) => '$n üye';
  @override
  String get groupOpen => 'Aç';
  @override
  String get groupJoin => 'Katıl';
  @override
  String logGroupRemoved(String who) => '$who seni bir gruptan çıkardı';
  @override
  String get newGroup => 'Yeni grup';
  @override
  String get groupName => 'Grup adı';
  @override
  String get groupInviteWho => 'Kimi davet edelim?';
  @override
  String get groupCreate => 'Kur';
  @override
  String get groupAdmin => 'Yönetici';
  @override
  String get groupInviteBtn => 'Davet et';
  @override
  String get groupLeave => 'Ayrıl';
  @override
  String groupLeaveAsk(String name) => '„$name“ grubundan ayrılsın mı? Geçmiş bu telefonda silinir.';
  @override
  String get makeAdmin => 'Yönetici yap';
  @override
  String get removeMember => 'Çıkar';
  @override
  String removeAsk(String who) => '$who gruptan çıkarılsın mı? Diğer herkes yeni bir anahtar alır.';
  @override
  String get groupRemovedNote => 'Artık bu grupta değilsin.';
  @override
  String get deleteChat => 'Sohbeti sil';
  @override
  String groupDelivered(int d, int n) => '$n kişiden $d kişiye ulaştı';
  @override
  String groupRead(int r, int n) => '$n kişiden $r kişi okudu';
  @override
  String get receiptNotYet => 'henüz değil';
  @override
  String get groupFull => 'Grup dolu (16).';
  @override
  String get groupNearbyHint => 'Henüz kişi değil mi? Yakındakileri buradan ekleyebilirsin – önce kodu karşılaştır.';
  @override
  String groupInvited(String who) => 'Davet $who kişisine gönderildi';
  @override
  String get groupNoContacts => 'Tüm kişiler zaten grupta.';
  @override
  String get groupCatchUp => 'Telefonun son 7 günde kaçırılan mesajları diğer üyelerden alır.';
  @override
  String get groupInfoSem => 'Grup üyeleri ve ayarları';
  @override
  String get iosHint => "iPhone: en güvenilir hali uygulama açıkken. Arka planda diğer iPhone'ları zor bulur, Android telefonları bulur.";
  @override
  String get mapsInfo => 'Şebeke yokken yollar, patikalar ve yerler. Harita verileri © OpenStreetMap katkıda bulunanları, OpenFreeMap üzerinden yüklenir.';
  @override
  String get mapsNoWeb => 'Harita yükleme sadece uygulamada çalışır, tarayıcıda çalışmaz.';
  @override
  String mapsSize(int dl, int kept) => '~$dl MB indirme · telefonda ~$kept MB';
  @override
  String get mapsWhere => '[ GPS: Neredeyim? ]';
  @override
  String stageArea(String town) => '$town çevresi (~20 km)';
  @override
  Map<String, String> get stageInfo => const {'area': 'her şey: binalar, yol adları, dükkânlar, duraklar', 'state': 'adlarıyla tüm yollar ve patikalar', 'country': 'tüm yollar, birçok patika, yerler', 'coarse': 'kaba: otoyollar ve şehirler'};
  @override
  Map<String, String> get stageNames => const {'area': 'çevre', 'state': 'bölge', 'country': 'ülke', 'coarse': 'kaba'};
  @override
  String get mapsNoGps => 'GPS yok. Ülke seç:';
  @override
  Map<String, String> get continents => const {'africa': 'Afrika', 'antarctica': 'Antarktika', 'asia': 'Asya', 'europe': 'Avrupa', 'northamerica': 'Kuzey Amerika', 'oceania': 'Okyanusya', 'seas': 'Denizler', 'southamerica': 'Güney Amerika'};
  @override
  String stageCoarse(String continent) => '$continent içinden ülke seç …';
  @override
  String get mapsAll => 'hepsi';
  @override
  String mapsLoadBtn(int mb) => '[ Yükle · ~$mb MB ]';
  @override
  String get mapsWaitWifi => 'Wi-Fi yok: Wi-Fi olunca yüklenir (veya aşağıda mobil veriye izin ver).';
  @override
  String get mapsPrivacy => 'Yükleme sırasında OpenFreeMap hangi bölgeyi yüklediğini görür, her çevrimiçi haritada olduğu gibi. Başka hiçbir şey telefondan çıkmaz.';
  @override
  String get mapsNone => 'Henüz harita yüklenmedi. Temel harita (ülkeler, kıyılar, bölgeler) her zaman var.';
  @override
  String get mapsNewHead => 'Harita yükle';
  @override
  Map<String, String> get jobStates => const {'running': 'yükleniyor', 'waitwifi': 'Wi-Fi bekleniyor', 'waitnet': 'internet bekleniyor', 'paused': 'durduruldu', 'failed': 'yükleme hatası – sonra tekrar dene'};
  @override
  String get mapsPause => '[ Durdur ]';
  @override
  String get mapsResume => '[ Devam ]';
  @override
  String get mapsCancel => '[ İptal ]';
  @override
  String mapsStand(String date) => 'Veri tarihi $date';
  @override
  String get mapsSend => '[ Aktar ]';
  @override
  String get mapsRefresh => '[ Güncelle ]';
  @override
  String get mapsDelete => '[ Sil ]';
  @override
  String get mapsNearbyInfo => 'Yakındaki bir telefon bir haritada „Aktar“a dokunur. Aynı Wi-Fi\'de ya da onun hotspot\'unda olmalısınız (Ayarlar > Uygulamayı paylaş).';
  @override
  String get mapsSearch => '[ Ara ]';
  @override
  String get mapsSearching => '[ Aranıyor … ]';
  @override
  String get mapsNoneNearby => 'Harita bulunamadı. Aynı Wi-Fi\'de misiniz?';
  @override
  String get mapsGet => '[ Yükle ]';
  @override
  String get mapsGot => 'yüklendi';
  @override
  String get mapsSendTitle => 'Haritayı aktar';
  @override
  String get mapsSendInfo => 'Harita artık paylaşılıyor. Diğer telefon aynı Wi-Fi\'de ya da senin hotspot\'unda olmalı (Ayarlar > Uygulamayı paylaş). Orada: Ayarlar > Çevrimdışı haritalar > Yakındaki telefonlardan > Ara.';
  @override
  String get mapsStop => '[ Tamam ]';
  @override
  String statusPeers(int n) => '$n peer';
  @override
  String statusBattery(int p) => 'Pil %$p';
  @override
  String get notfallTitle => 'Acil durum & SOS';

  // ------------------------------------------------------------ seiten nach den bildvorlagen
  @override
  String get statusSetup => 'İlk kurulum';
  @override
  String get sosHold => 'Basılı tut (3s)';
  @override
  String get sosHoldSub => 'Herkese GPS ile SOS gönderir';
  @override
  String get quickTitle => 'Hızlı mesaj (1 bayt / çok dilli)';
  @override
  String get rescueBtn => 'Kurtarma modu';
  @override
  String modeActive(String m) => '$m modu etkin:';
  @override
  String get identityTitle => 'Identity & Keys';
  @override
  String get pagePower => 'Arka plan ve pil';
  @override
  String get pageLora => 'LoRa & Meshtastic';
  @override
  String get pageShare => 'Ağsız paylaş';
  @override
  String get pageContact => 'Kişi ve anahtarlar';
  @override
  String get pageMaps => 'Çevrimdışı haritalar';
  @override
  String get pageMesh => 'Mesh ve düğümler';
  @override
  String get pageSafe => 'Güvende ve arama';
  @override
  String get pageSearch => 'Yer bul (kurtarma)';
  @override
  String get transports => 'Transports';
  @override
  String meshLine(int n, int h) => 'Yakındaki: $n · etkin atlama: 1-$h';
  @override
  String get peersTitle => 'Menzildekiler';
  @override
  String get relayTitle => 'Mesh Relay Status';
  @override
  String get relayOn => 'Active';
  @override
  String get relayOff => 'Off';
  @override
  String relayInfo(int n, int k) => 'Gönderilen: $n pkt · bekleyen: $k';
  @override
  String get meshLegend => '=== doğrudan · ··· başkaları üzerinden';
  @override
  String get safeSection => 'Durum mesajı gönder';
  @override
  String get seekSection => 'Ağda kişi arama';
  @override
  String get seekLabel => 'Ara:';
  @override
  String get nameLabel => 'İsim:';
  @override
  String get inputLabel => 'Giriş:';
  @override
  String get statusLabel => 'Durum:';
  @override
  String get statusNone => 'Henüz bildirim yok';
  @override
  String get peopleCount => 'Kişi sayısı:';
  @override
  String get buriedActive => 'Enkaz modu etkin';
  @override
  String get buriedCall => 'SOS:';
  @override
  String buriedCallInfo(int n, String at) => '$n× gönderildi · sonraki $at';
  @override
  String get buriedEnergy => 'Pil ve enerji';
  @override
  String get buriedEco => '[ ekran karanlık · radyo kısık ]';
  @override
  String get tipsTitle => 'Ne yapmalı:';
  @override
  String get searchShort => 'Ara: yakındaki enkaz altı telefonlar';
  @override
  String get signalLabel => 'Sinyal';
  @override
  String get distLabel => 'Mesafe';
  @override
  String get trendLabel => 'Eğilim';
  @override
  String get detectedTitle => 'Algılanan çağrılar';
  @override
  String get setupWelcome => 'OffGrid’e hoş geldin - mesh messenger';
  @override
  String get langHead => 'Dil / Language';
  @override
  String get nameHead => 'Adın ve takma adın';
  @override
  String get keyLine => 'Anahtar üretiliyor...';
  @override
  String get logoLine => 'Logo stili:';
  @override
  String get mapHead => 'Çevrimdışı harita indirilsin mi?';
  @override
  String get finish => 'Bitir ve başla';
  @override
  String get mapsSource => 'Kaynak: OpenStreetMap, OpenFreeMap ile';
  @override
  String get sizeLabel => 'Boyut:';
  @override
  String get installed => 'Yüklü [ok]';
  @override
  String get ready => 'Hazır';
  @override
  String get mapTransfer => 'Harita aktarımı (mesh)';
  @override
  String get wifiOnly => 'Yalnızca Wi-Fi ile indir';
  @override
  String get shareLead => 'İnternet yok mu? Uygulamayı doğrudan ver:';
  @override
  String get shareStart => '[ paylaşımı başlat ]';
  @override
  String get shareStep1 => '1. Wi-Fi’ye bağlan';
  @override
  String get shareStep2 => '2. Tarayıcıda aç';
  @override
  String shareNet(String s) => 'Ağ: $s';
  @override
  String sharePass(String s) => 'Parola: $s';
  @override
  String get guestHead => 'Tarayıcı konuk erişimi (og-web)';
  @override
  String get fpLabel => 'Parmak izi (Ed25519):';
  @override
  String get fpCheck => '[ parmak izini kontrol et ]';
  @override
  String fpCompare(String mine) => 'İki telefondaki kodları karşılaştırın. Diğer telefonda bu kod görünmeli. Senin kodun: $mine';
  @override
  String get verified => '[x] DOĞRULANDI';
  @override
  String get unverified => '[!] DOĞRULANMADI';
  @override
  String get verifyBtn => '[✓ onayla: yüz yüze görüştük]';
  @override
  String get cryptoTitle => 'Kripto verileri:';
  @override
  String get cryptoInfo => 'X25519 anahtar değişimi: etkin\nChaCha20-Poly1305: uçtan uca';
  @override
  String get radioModule => 'External Radio Module';
  @override
  String get noModule => 'LoRa modülü bağlı değil';
  @override
  String get outdated => 'Eski sürüm, lütfen güncelle';
  @override
  String loraRows(int air, int queued, int held) => 'Yayın süresi: % $air\nKuyruk: $queued pkt\nSaklanan: $held pkt';
  @override
  String get bridgeTitle => 'Meshtastic Bridge';
  @override
  String get trafficTitle => 'Radio Traffic & Telemetry';
  @override
  String trafficInfo(int n, String b) => 'Gönderilen: $n pkt · $b';
  @override
  String get bgService => 'Background Service';
  @override
  String get batteryTitle => 'Battery & Endurance';
  @override
  String get batteryLevel => 'Pil düzeyi';
  @override
  String get queueTitle => 'Packet Queue Summary';
  @override
  String queueInfo(int k) => 'Tampon: $k pkt (24s geçerli)';
  @override
  String get queuePrio => 'Öncelik:';
  @override
  String get queueOrder => ' > metin > diğer';
  @override
  String get langSelector => 'Language Selector';
  @override
  String get voiceBox => 'Voice Codec2 & Audio';
  @override
  String get voiceBoxInfo => 'Kodek: Codec2 (150 bayt/s)\nBit hızı: 1200 bps\nEn fazla: 30 s';
  @override
  String get logoPicker => 'Sticker & Logo Picker';
  @override
  String get activeLogo => 'Etkin logo:';
  @override
  List<List<String>> get protectPoints => const [['Yakındakiler seni görür.', 'Mesh mesajlarını iletir.', 'Alındı ve okundu bildirir.'], ['Pasif, kendini duyurmaz.', 'Mesh mesajlarını iletir.', 'Okundu bilgisi göndermez.'], ['Yalnızca alır, duyurmaz.', 'Hiçbir şey iletmez.', 'Adın gizli kalır.']];
  @override
  List<String> get guestPoints => const ['Android .apk’yı doğrudan indirir', 'iOS/tarayıcı web’de çalışır', 'WebAssembly ile tam mesh düğümü'];
  @override
  String get quickSend => '[ Kişiye gönder ]';
  @override
  String get quickTo => 'Kime?';
  @override
  String quickSent(String who) => 'Hızlı mesaj gönderildi: $who';
  @override
  String get sosKind => 'Acil durum türü';
  @override
  String get activeTag => '(etkin)';
  @override
  String get foundLabel => 'Bulundu:';
  @override
  String get bgPause => '[ Arka planı durdur ]';
  @override
  String get bgResume => '[ Arka planı başlat ]';
  @override
  String queueWaiting(int n) => 'Gönderilmeyi bekleyen: $n';
  @override
  String get audioTest => 'Ses testi:';
  @override
  String get playTest => 'Test sesi';
  @override
  String get photoQuality => 'Photo & ASCII Quality';
  @override
  String get resolution => 'Sütun:';
  @override
  String get rendering => 'Görünüm:';
  @override
  String get moduleHint => 'OffGrid yazılımlı bir modül (Heltec V3, XIAO S3) Bluetooth ile kendiliğinden bağlanır.';
  @override
  String get wipeChat => '[ Hızlı silme: sohbeti yok et (3s) ]';

  @override
  String get blocked => 'engelli';

  @override
  String get blockedNote => 'Engelli: özel mesajlar ulaşmaz, SOS çağrıları ulaşır.';

  @override
  String get unblock => 'İzin ver';

  @override
  String get deleteContact => '[ Kişiyi sil (3s) ]';

  @override
  String get blockContact => '[ Kişiyi engelle (3s) ]';

  @override
  String get unblockContact => '[ Engeli kaldır (3s) ]';
  @override
  String get youHere => 'Buradasın';
  @override
  String get pageLink => 'Kişi bağlantısı';
  @override
  String get linkLead => 'Buluşmadan birbirinizi bulun: bağlantını başka bir uygulamayla gönder ya da kodunu taratın.';
  @override
  String get linkMine => 'Bağlantım';
  @override
  String get linkMineInfo => 'Bu bağlantıya sahip olan sana yazabilir. Yalnızca yazması gerekenlere ver.';
  @override
  String get linkShare => '[ Bağlantıyı paylaş ]';
  @override
  String get linkCopy => '[ Bağlantıyı kopyala ]';
  @override
  String get copied => 'Kopyalandı.';
  @override
  String linkShareText(String url) => 'OffGrid kişim: $url';
  @override
  String get linkAdd => 'Kişi ekle';
  @override
  String get linkPasteHint => 'Bağlantıyı buraya yapıştır';
  @override
  String get linkAddBtn => '[ Ekle ]';
  @override
  String get linkScan => '[ QR kodun fotoğrafını çek ]';
  @override
  String get linkPic => '[ Resimden QR kod ]';
  @override
  String get linkBad => 'Bu tam bir kişi bağlantısı değil. Tamamını yeniden kopyala.';
  @override
  String get linkNoQr => 'QR kod bulunamadı. Yaklaş ve telefonu sabit tut.';
  @override
  String get linkOwn => 'Bu senin kendi bağlantın.';
  @override
  String linkKnown(String who) => '$who zaten kişin.';
  @override
  String linkAddBody(String fp) => 'Kod: $fp\n\nBir bağlantı yolda değiştirilebilir. Kişi ancak kodlarınızı karşılaştırınca güvenlidir, örneğin telefonda.';
  @override
  String get linkNetOff => 'İnternet "Ben" altında kapalı. Kişin seni ancak telsizle bağlanınca duyar.';
  @override
  String get linkWaits => 'Yanıt bekliyor';
  @override
  String get linkWaitNote => 'Yanıt bekliyor. Kişin, telefonuna ulaşılınca seni görür.';
  @override
  String get linkUsed => 'Kişi bağlantını kullandı';
  @override
  String get linkUsedNote => 'Kişi bağlantını kullandı · Doğrulanmadı';
  @override
  String get linkRenew => '[ Yeni bağlantı oluştur (3s) ]';
  @override
  String get linkRenewInfo => 'Eski bağlantı artık çalışmaz. Kişilerin kalır.';
  @override
  String get linkRenewed => 'Yeni bağlantı. Eskisi artık geçersiz.';
  @override
  String get block => 'Engelle';
  @override
  String get msgMenu => 'Mesaj';
  @override
  String get reply => 'Yanıtla';
  @override
  String get copyText => 'Metni kopyala';
  @override
  String get delete => 'Sil';
  @override
  String get deleteInfo => 'Silmek mesajı yalnızca senin telefonundan kaldırır.';
  @override
  String get deleteStops => 'Silmek göndermeyi de durdurur. Mesaj yola çıktıysa yine de ulaşabilir.';
  @override
  String replyTo(String who) => '$who için yanıt';
  @override
  String get replyGone => 'Mesaj artık yok';
  @override
  String get replyStop => 'Yanıtı iptal et';
  @override
  String get searchChats => 'Sohbetlerde ara';
  @override
  String get findTag => 'Ara';
  @override
  String get searchHint => 'Kelime ya da ad';
  @override
  String get findNone => 'Hiçbir şey bulunamadı.';
  @override
  String get chatBox => 'Bu sohbet';
  @override
  String get muteToggle => 'Sessiz: bildirim yok (SOS her zaman)';
  @override
  String get muted => 'sessiz';
  @override
  String get ttlTitle => 'Mesajlar kendini siler:';
  @override
  String get ttlNever => 'Asla';
  @override
  String ttlAfter(String span) => '$span sonra';
  @override
  String ttlSub(String span) => '$span sonra siler';
  @override
  String get ttlInfo => 'Bu sohbetteki herkes için, sonraki mesajdan itibaren geçerlidir. Süre gönderince, alıcıda okuyunca başlar. Herkesin en yeni OffGrid sürümü olmalı. Birinin fotoğraf çekmesini engellemez.';
  @override
  String get pageBackup => 'Yedek ve yeni telefon';
  @override
  String get backupLead => 'Telefonu kaybedersen yedek yoksa her şey gider: adın, kişilerin, sohbetlerin. Dosyayı başka bir yerde sakla, yalnızca bu telefonda değil.';
  @override
  String get backupMake => 'Yedek al';
  @override
  String get passHint => 'Parola, en az 8 karakter';
  @override
  String get passAgain => 'Parolayı yinele';
  @override
  String get passShort => 'Parola en az 8 karakter olmalı.';
  @override
  String get passDiffers => 'İki parola aynı değil.';
  @override
  String get passInfo => 'Parolayı bir yere yaz. Onsuz dosya bir daha asla açılamaz.';
  @override
  String get backupSave => '[ Dosya olarak kaydet ]';
  @override
  String get backupShare => '[ Başka uygulamaya ver ]';
  @override
  String get backupWorking => 'Bir dakika ...';
  @override
  String get backupSaved => 'Yedek kaydedildi.';
  @override
  String get backupFailed => 'Olmadı. Yeniden dene.';
  @override
  String get backupNotIn => 'Dahil değil: kendini silen mesajlar, indirilen haritalar ve hesap makinesi kodu.';
  @override
  String get restoreTitle => 'Yedeği geri yükle';
  @override
  String get restoreInfo => 'Yeni telefonda: dosyayı seç, parolayı gir, tamam.';
  @override
  String get restorePick => '[ Dosya seç ]';
  @override
  String get restorePass => 'Yedeğin parolası';
  @override
  String get restoreOpen => '[ Aç ]';
  @override
  String restoreFound(String name, String date, int contacts, int chats) => '$name yedeği, $date\nKişiler: $contacts · Sohbetler: $chats';
  @override
  String get restoreWarn => 'Bu telefondaki OffGrid içeriği değiştirilir ve kaybolur.';
  @override
  String get restoreOnce => 'Sonra yalnızca bir telefon kullan. Eskisinde OffGrid\'i sil, yoksa mesajlar kaybolur.';
  @override
  String get restoreBtn => '[ Geri yükle (3s) ]';
  @override
  String get restoreDone => 'Yedek geri yüklendi.';
  @override
  List<String> get restoreErrors => const ['Bu bir OffGrid yedeği değil.', 'Yedek daha yeni bir sürümden. Önce uygulamayı güncelle.', 'Parola yanlış ya da dosya bozuk.'];
  @override
  String get setupRestore => '[ Yedeğim var ]';
  @override
  String ttlSpan(int min) {
    final (n, u) = spanOf(min);
    final (one, more) = const [('dakika', 'dakika'), ('saat', 'saat'), ('gün', 'gün'), ('hafta', 'hafta')][u];
    return '$n ${n == 1 ? one : more}';
  }
  @override
  String timerSet(int min) => min == 0 ? 'Mesajlar artık kalıyor' : 'Mesajlar artık ${ttlSpan(min)} sonra siliniyor';

  // einstellungen, legende
  @override
  String get settingsTitle => 'Ayarlar';
  @override
  String get grpGeneral => 'Genel';
  @override
  String get grpSecurity => 'Güvenlik';
  @override
  String get grpConnect => 'Bağlantı';
  @override
  String get grpMaps => 'Haritalar';
  @override
  String get grpMore => 'Diğer';
  @override
  String get setLang => 'Dil';
  @override
  String get setCalc => 'Hesap makinesi modu';
  @override
  String get setShake => '5× sallamak her şeyi siler';
  @override
  String get valOn => 'açık';
  @override
  String get valOff => 'kapalı';
  @override
  String get notConnected => 'bağlı değil';
  @override
  String get pageLegend => 'Simgeler ve açıklama';
  @override
  String get legendPlaces => 'Önemli yerler';
  @override
  String get legendWays => 'Yollar ve alanlar';
  @override
  String get legendMarks => 'Senden ve başkalarından';
  @override
  String get legendHow => 'Haritaya uzun bas: su, tehlike veya toplanma noktası gibi bir nokta koy. Yaklaştıkça daha çok simge ve ad görünür.';
  @override
  String get setPower => 'Bildirimler ve pil';
  @override
  String get setShare => 'Uygulamayı paylaş';
  @override
  String get wipeShort => 'Bu telefondaki her şeyi hemen siler';
  @override
  String get pageMedia => 'Fotoğraf ve ses';
  @override
  String get pageName => 'Ad ve logo';
  @override
  String get linkQr => 'Kişi bağlantısı ve QR kodu';
  @override
  String get meshSettings => 'Bağlantıları ayarla';
  @override
  String get mapsExact => 'Ayrıntılı yükle (tüm yollar, büyük)';
  @override
  String get mapsOldHint => 'Eski harita: güncelleme yol adları, binalar ve daha çok yer getirir.';
  @override
  String mapsCount(int n) => '$n yüklü';
  @override
  String mapNoCountry(String c) => 'Ayrıntılı harita eksik: $c';
  @override
  String mapOldCountry(String c) => 'Yeni, daha ayrıntılı harita: $c';
  @override
  List<String> get legendPoi => const ['Hastane', 'İstasyon', 'Polis', 'İtfaiye', 'Eczane', 'İçme suyu', 'Barınak', 'Dağ zirvesi', 'Kamp alanı', 'Tramvay', 'Market, dükkân', 'Tuvalet', 'Benzin istasyonu', 'Okul, üniversite', 'Doktor', 'Fırın', 'Bankamatik, banka', 'Otobüs durağı', 'Şarj istasyonu'];
  @override
  List<String> get legendLines => const ['Otoyol', 'Ana yol', 'İl yolu', 'Sokak', 'Patika', 'Demiryolu', 'Su', 'Orman', 'Binalar'];

  // karte: suchen
  @override
  String get mapSearch => 'Ara';
  @override
  String get mapSearchLabel => 'Ara:';
  @override
  String get mapSearchHint => 'Yer, sokak, eczane …';
  @override
  String get findNear => 'Yakında';
  @override
  String get findPlaces => 'Yerleşimler';
  @override
  String get findStreets => 'Sokaklar';
  @override
  String get findSpots => 'Noktalar';
  @override
  String get findStreet => 'Sokak';
  @override
  String get findNote => 'Mesafe kuş uçuşudur. Kaynak: indirdiğin harita.';
  @override
  String get findFromCenter => 'Konumun bilinmiyor: mesafe harita ortasından.';
  @override
  String get findWorking => 'Haritalar okunuyor …';
  @override
  String get findNothing => 'Hiçbir şey bulunamadı. Uzaktaki sokaklar için yeri de yaz, örn. “Atatürk Caddesi İzmir”.';
  @override
  String findExactHave(String c) => 'Eczane, tuvalet, dükkân ve ara sokaklar yalnızca ayrıntılı çevre haritasında var. Sende olan: $c.';
  @override
  String get findExactNone => 'Eczane, tuvalet, dükkân ve ara sokaklar yalnızca ayrıntılı çevre haritasında var. Burası için henüz yok.';
  @override
  String get findLoadHere => '[ Çevre haritasını indir ]';
  @override
  String findLoadAt(String c) => '[ $c çevresini indir ]';
  @override
  String get findLoadOther => '[ Başka bir çevre indir ]';
  @override
  String get findLoadAsk => 'Yeri ara ve dokun, sonra çevresini indirebilirsin.';
  @override
  String get beeline => 'kuş uçuşu';
  @override
  String findSent(String n) => '$n kişisine gönderildi';
  @override
  List<String> get findPlaceKinds => const ['Şehir', 'İlçe', 'Köy', 'Mahalle', 'Göl'];
  @override
  List<String> get findWords => const ['Klinik,Acil', 'Tren,Metro,Gar', 'Emniyet,Jandarma', 'Yangın', 'İlaç', 'Su,Çeşme', 'Kulübe,Barınak', 'Dağ,Zirve', 'Çadır', 'Tramvay', 'Bakkal,Dükkân,Alışveriş', 'WC,Lavabo', 'Benzin,Mazot', 'Üniversite', 'Hekim,Klinik', 'Ekmek', 'Para,Banka', 'Otobüs', 'Elektrik'];

  // standort fuer eine weile teilen
  @override
  String get liveTitle => 'Canlı konum';
  @override
  String get liveOver => 'Canlı konum bitti';
  @override
  String get liveSend => 'Konum gönder';
  @override
  String get liveOnce => 'Yalnızca bir kez';
  @override
  String get liveFor => 'Ya da sürekli paylaş:';
  @override
  String liveHours(int h) => '$h sa';
  @override
  String liveAbout(String who, String t) => '$who haritada nerede olduğunu görür. Saat $t olunca kendiliğinden biter, istersen önce “bitir” ile. Biraz daha fazla pil harcar.';
  @override
  String liveAboutGroup(String who, String t) => '$who içindeki herkes haritada nerede olduğunu görür. Saat $t olunca kendiliğinden biter, istersen önce “bitir” ile. Biraz daha fazla pil harcar.';
  @override
  String get liveHidden => 'Görünmezken sürekli paylaşım yapılamaz.';
  @override
  String get liveShare => 'Paylaş';
  @override
  String get liveStop => 'bitir';
  @override
  String liveLeft(String t) => '$t kaldı';
  @override
  String liveUntil(String t) => 'bitiş $t';
  @override
  String liveLast(String ago) => 'Son gönderim: $ago';
  @override
  String liveTo(String who) => 'Canlı: $who';
  @override
  String liveEnded(String t) => 'Bitti: $t';
  @override
  String liveSilent(String who) => 'Henüz yanıt yok. $who eski sürüm kullanıyorsa yeni konumlar ulaşmaz.';
}
