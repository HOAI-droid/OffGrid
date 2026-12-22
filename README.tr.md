<p align="center">
  <img src="docs/img/banner.png" alt="OffGrid – şebekesiz mesajlaşma" width="100%">
</p>

<p align="center">
  <a href="README.md">Deutsch</a> · <a href="README.en.md">English</a> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.pt.md">Português</a> · <b>Türkçe</b>
</p>

<p align="center">
  <b>Şebeke yokken yazışmak.</b><br>
  Telefondan telefona Bluetooth, wifi ve LoRa ile – şifreli, birçok cihaz üzerinden.
</p>

<p align="center">
  <a href="https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk"><b>⬇&nbsp;Android APK</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa"><b>⬇&nbsp;iPhone IPA</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/"><b>Tarayıcıda dene</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/flash/">LoRa modülüne yükle</a>
  &nbsp;·&nbsp;
  <a href="docs/PROTOKOLL.md">Protokol (Almanca)</a>
  &nbsp;·&nbsp;
  <a href="#yol-haritası">Yol haritası</a>
</p>

> **Durum:** erken geliştirme. Android için indirme bağlantısında bir test APK'sı var (her sürümde
> otomatik derlenir, henüz gerçek cihazlarda denenmedi). Tarayıcı sürümü gerçek çekirdekle
> çalışır ve bluetooth ile bir OffGrid telefonuna ya da LoRa modülüne bağlanır (Chrome/Edge). iPhone için kendiniz imzalayacağınız imzasız bir IPA var (aşağıya bakın); TestFlight daha sonra gelecek.


## İndir ve kur

| Cihaz | Dosya |
|---|---|
| Android (Android 7 ve üzeri) | [**OffGrid.apk**](https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk) |
| iPhone (iOS 15 ve üzeri) | [**OffGrid-iOS.ipa**](https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa) (imzasız) |

GitHub her değişiklikte iki dosyayı da yeniden derler. Bunlar test sürümleridir, gerçek acil durum için değil.

**Android**
1. Telefonda `OffGrid.apk` bağlantısını açın ve dosyayı indirin.
2. Dosyaya dokunun. Android "bilinmeyen uygulamaları yükle" diye sorarsa tarayıcı (veya Dosyalar
   uygulaması) için izin verin, geri dönün, "Yükle"ye dokunun.
3. Google Play Protect uyarırsa ("bilinmeyen uygulama"): "Yine de yükle".
4. Uygulamayı açın, bir ad girin; Bluetooth, konum (Bluetooth araması için gerekli) ve bildirimlere izin verin.
5. Güncelleme: yeni APK'yı aynı şekilde yükleyin. Android "Uygulama yüklenmedi" derse (farklı anahtar)
   önce eski uygulamayı kaldırın; kişiler ve sohbetler silinir.
   **Aralık 2026:** yeni telsiz biçimi. Lütfen tüm telefonları güncelleyin ve LoRa modüllerini yeniden yükleyin. Eski ve yeni
   sürümler yalnızca acil çağrılarda ve "Güvendeyim" bildirimlerinde anlaşır, normal mesajlarda değil.

**iPhone** (App Store olmadan; Apple buna yalnızca kendi imzanızla izin verir)
1. Bir PC veya Mac'e [Sideloadly](https://sideloadly.io) kurun (Windows: ayrıca apple.com'dan iTunes ve
   iCloud, Microsoft Store'dan değil).
2. `OffGrid-iOS.ipa` dosyasını indirin, iPhone'u kabloyla bağlayın, iPhone'da "Güven"e dokunun.
3. IPA'yı Sideloadly'ye sürükleyin, bir Apple Kimliği girin (ücretsiz olan yeterli; tercihen yalnızca bunun
   için ayrı bir tane), "Start". Uygulama bu Apple Kimliği ile imzalanıp iPhone'a yüklenir.
4. iPhone'da: *Ayarlar → Genel → VPN ve Aygıt Yönetimi* → Apple Kimliği → "Güven".
   iOS 16'dan itibaren ayrıca *Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu*'nu açın (yeniden başlar).
5. Uygulamayı açın, Bluetooth ve bildirimlere izin verin. Açık bırakın: arka planda iPhone'lar birbirini zor bulur.
6. Ücretsiz Apple Kimliği ile uygulama **7 gün** çalışır; sonra 3. adımı tekrarlayın (veriler kalır).
   Mac ve Xcode ile kendiniz de derleyebilirsiniz ("Geliştiriciler için" bölümüne bakın).

---

## Bu nedir?

**OffGrid**, mobil şebekenin olmadığı yerler ve anlar için bir mesajlaşma uygulamasıdır: festivaller,
doğa yürüyüşü, kamp, elektrik kesintisi, afet.

- **Şebekesiz:** telefonlar Bluetooth ve wifi üzerinden doğrudan konuşur.
  Daha sonra küçük telsiz modülleriyle LoRa gelecek; birkaç kilometre menzil için.
- **Ağ (mesh):** alıcı çok uzaktaysa, diğer OffGrid telefonları mesajı iletir. Mesajı okuyamazlar.
- **Sabırlı:** alıcıya ulaşılamıyorsa, mesaj 24 saate kadar ağda kalır ve bir yol açılır açılmaz ulaşır.
- **Uçtan uca şifreli:** X25519 + ChaCha20-Poly1305, Ed25519 imzaları.
  Kişiler yüz yüze parmak izi ile doğrulanır.
- **Minicik mesajlar:** kendi metin kodeği baytların yaklaşık %60'ını kazandırır. Çıkartmalar ve profil
  logoları her uygulamada hazırdır ve 1 ya da 2 bayt tutar.
- **Acil durum için yapıldı:** konumlu SOS, günlerce yaşam belirtisi gönderen enkaz modu, kurtarıcılar için
  arama, "güvendeyim" ve kişi arama, ortak bir durum haritası (su, tehlike, toplanma noktası …) ve herkesin
  kendi dilinde okuduğu hazır acil durum cümleleri.
- **Tehlikedeki insanlar için koruma:** sessiz ya da görünmez yayın, tek hareketle her şeyi silme,
  uygulamayı hesap makinesi gibi gizleme.
- **İnternetsiz paylaşma:** bir telefon uygulamayı kendi wifi'si üzerinden dağıtır; kuramayanlar
  tarayıcıdan katılır.
- **Her şey ASCII:** arayüz, bir terminal gibi ama renkli, hareketli metinden oluşur.

## Ekran görüntüleri

Uygulamanın gerçek ekranları (testlerden otomatik üretildi; uygulama Almancaydı):

| Sohbetler | Sohbet | Anket, buluşma | ASCII fotoğraf |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/chats.png" width="190"> | <img src="app/test/goldens/chat.png" width="190"> | <img src="app/test/goldens/attach_poll.png" width="190"> | <img src="app/test/goldens/attach.png" width="190"> |

| SOS | Güvendeyim | Kişi arama | Acil durum cümleleri |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/sos.png" width="190"> | <img src="app/test/goldens/safe.png" width="190"> | <img src="app/test/goldens/people.png" width="190"> | <img src="app/test/goldens/phrases.png" width="190"> |

| Harita | Harita (şehir) | Durum haritası | Ben | Ayarlar |
|:---:|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/map_europe.png" width="190"> | <img src="app/test/goldens/map_city.png" width="190"> | <img src="app/test/goldens/map_points.png" width="190"> | <img src="app/test/goldens/me.png" width="190"> | <img src="app/test/goldens/settings.png" width="190"> |

| Enkaz altında | Kurtarma araması | Koruma | Hesap makinesi modu |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/buried.png" width="190"> | <img src="app/test/goldens/search.png" width="190"> | <img src="app/test/goldens/protect.png" width="190"> | <img src="app/test/goldens/calc.png" width="190"> |

## Neler hazır

**Çekirdek (Rust, `core/og-core`)**
- ✅ Kimlik: anahtar çifti, takma ad `isim#7f3a`, parmak izi, 2 baytlık profil logosu
- ✅ Her gün değişen anahtarla şifreleme; gönderen, iletenlerden gizli kalır
- ✅ Ağ: kontrollü taşma (flooding), öğrenilmiş rotalar, kayıpta yeniden deneme
- ✅ Yüke dayanıklı: menzil her yeniden denemede büyür (7 → 11 → 15 atlama), öğrenilmiş rotalarda daha da
  ötesine; SOS kuyrukta öne geçer; ağı dolduran telefonlara karşı komşu başına gönderim freni
- ✅ Çekirdekte koruma: iletme, onaylama ve aramalara yanıt verme ayrı ayrı kapatılabilir
- ✅ "Bulundu" bildirimleri, ağda 24 saatten uzun kalan noktalar ve oylarla durum haritası
- ✅ Onaylar: *teslim edildi* ve *okundu*
- ✅ 24 saate kadar saklayıp iletme, karşılaşmalarda eşitleme (Bloom filtresi)
- ✅ Büyük içerikler (fotoğraf, ses) parçalara bölünür; yalnızca eksik parçalar yeniden gönderilir
- ✅ Herkese imzalı SOS, traceroute
- ✅ Herkese imzalı "güvendeyim", frenlenmiş yanıtlarla isimle kişi arama
- ✅ İçerikler: metin, durum, çıkartma, konum, buluşma, kişi, anket, sensör, resim, ses, profil
- ✅ Metin kodeği `og-pack` (bağlam karışımı, karakter başına yaklaşık 3,1 bit)
- ✅ Kendi resim kodeğiyle fotoğraf → ASCII (renkli 64 karakter genişlik: çoğu zaman 1 KB'tan az)
- ✅ Bluetooth bağlantı katmanı: BLE paketlerine bölme, profilli HELLO;
  yayın adında acil durum işareti (yakındaki her telefon enkaz altındakilerle bağlantı kurar)
- ✅ `og-web`: tarayıcı misafirleri için hafif çekirdek (WebAssembly, iş parçacığı yok, sıkıştırılmış ~190 KB)
- ✅ Çok düğümlü ağlar için simülatör, yük testi `cargo run --release --example load`

**Uygulama (Flutter, iOS ve Android)**
- ✅ ASCII motoru: hareketli metin katmanları, şifre çözme efekti, tarama çizgileri, vurgu renkleri
- ✅ Kurulum: dil, ad ve (atlanabilir) bölgen için çevrimdışı harita
- ✅ `~ > >> >>>` onaylı sohbetler, yazarken bayt sayacı, kapatılabilir okundu bilgisi
- ✅ 36 hareketli çıkartma, 12 hareketli profil logosu
- ✅ **Telefondan telefona Bluetooth:** yakındaki cihazları bulma, parmak iziyle kişi ekleme,
  mesajları diğer telefonlar üzerinden iletme
- ✅ **Ekler:** konum, saatli buluşma, oylamalı anketler, sensörler (pil, basınç, yükseklik), nokta ya da
  ASCII fotoğraf (48–96 karakter, renk, kontrast ve parlaklık ayarlanabilir), Codec2 ile sesli mesajlar
  (saniyede 150 bayt)
- ✅ **Acil durum cümleleri:** "4 kişiyiz", "su lazım", "yol kapalı" gibi hazır cümleler
  (`+` → `!  acil` altında). Her biri 1 bayt tutar ve alıcı onu **kendi** dilinde okur
- ✅ **SOS:** uzun bas, türü seç, GPS konumuyla imzalı olarak herkese gönderilir; alıcılar mesafe ve yön
  içeren kırmızı bir çubuk görür
- ✅ **Enkaz modu:** ekran kararır ve yalnızca en önemlisini gösterir. Telefon Bluetooth ile tutumlu bir
  şekilde kendini duyurur; yakındaki her OffGrid telefonunun tanıyıp hemen bağlandığı bir acil durum
  işaretiyle. SOS önce 10, sonra 30 dakikada bir tekrarlanır. Uygulama pil süresini tahmin eder (önce
  tahmini, sonra ölçülmüş) ve "bağırmak yerine vur" gibi kısa ipuçları verir
- ✅ **Kurtarma araması** (acil → *bul*): yakındaki enkaz altındaki telefonlar sinyal gücüne göre,
  yumuşatılmış, geçmişle ve bir çığ arama cihazı gibi "sıcak / soğuk", isteğe bağlı bip sesiyle. Birden
  fazla kişi ayrı ayrı, ad ve SOS ile gösterilir. Diğer kurtarıcılar "bulundu" görür
- ✅ **Durum haritası:** nokta koymak için haritaya uzun bas: su, yiyecek, barınak, doktor, elektrik,
  şebeke, toplanma noktası, tehlike, kapalı, yangın, sel, çökme (16 bayt). Diğerleri "doğru" ya da
  "artık değil" ile onaylar; harita "7 kişi onayladı · sonuncusu 40 dk önce" gösterir, eski ya da tartışmalı
  noktalar solar, tehlikelerin kesik çizgili bir alanı vardır
- ✅ **Koruma modu** (*ben* altında): normal, sessiz (kendini duyurmaz, yine de iletir) ya da görünmez
  (yalnızca alır). İsteğe bağlı "her 60 sn'de kısa görünür", rastgele bir adla; böylece iki sessiz telefon
  birbirini bulur. Uzun basarak ya da 5 kez sallayarak hızlı silme
- ✅ **Hesap makinesi modu:** uygulama sıradan bir hesap makinesi gibi görünür (gerçekten hesaplar) ve
  altında yayına devam eder. Geri dönüş yalnızca kendi kodun ve `=` ile; hesap makinesi yeniden başlatmadan
  sonra da kalır
- ✅ **Arka planda iletmeye devam et (Android):** sessiz, kalıcı bir bildirimle ("arka planda iletiyor ·
  yakında 3") çalışan bir ön plan hizmeti, uygulama kapalıyken bile ağı ve enkaz modunu çalışır tutar
- ✅ **Güvendeyim / kişi arama:** durum (güvende, hafif yaralı, barınak …), kişi sayısı ve istersen kaba
  konum (~1 km), herkese açık. Diğerleri seni adınla bulur, günler sonra bile: mesajını bilen telefonlar
  aramaya yanıt verir. Biri seni ararsa sarı bir çubuk çıkar; bir dokunuşla yanıt gider
- ✅ **Çevrimdışı harita:** yerleşik temel harita (kıyılar, sınırlar, bölgeler, nehirler, ~7.300 yer),
  yakınlaştırılabilir; konumunu, paylaşılan konumları, buluşmaları ve SOS'ları
  gösterir. Bir konum ya da buluşma balonuna dokunmak doğrudan haritaya götürür
- ✅ **İndirilebilir çevrimdışı haritalar:** uygulama nerede olduğunu bulur (ör. Darmstadt → Hessen → Almanya → Avrupa)
  ve kademeler sunar: binalar, yol adları, dükkânlar ve duraklarla çevre (~11 MB), bölge, tüm yollarıyla kendi ülken
  (Almanya telefonda ~97 MB, indirme ~245 MB), diğer ülkeler kaba ya da ayrıntılı. Açıklama sayfasıyla.
  Kaynak OpenFreeMap üzerinden OpenStreetMap, sadece wifi'de (mobil veri bir anahtarla), kaldığı yerden devam eder.
  Yüklenen haritalar wifi ya da erişim noktasıyla yakındaki telefonlara aktarılır (Bluetooth ile değil: çok büyük)
- ✅ **Ağsız harita araması:** indirilen haritalarda yerler, sokaklar ve “eczane” gibi noktalar; “yakında” hastane, eczane, içme suyu,
  tuvalet ve daha fazlasını mesafesiyle gösterir. Sonuç tek dokunuşla bir kişiye gönderilir
- ✅ **Konumu bir süre paylaşma:** bir kişi ya da grupla 15 dk ile 8 sa arası, telefon cepteyken de. Diğerleri haritada
  yalnızca son konumu görür, asla bir güzergâh değil. Kendiliğinden ya da tek dokunuşla biter
- ✅ **Telefondan telefona wifi:** aynı wifi ya da erişim noktasında telefonlar birbirini kendiliğinden bulur
  (Bonjour), yoksa adres girilir. Fotoğraf ve ses saniyenin bir kesrinde geçer; Bluetooth ve wifi aynı
  anda çalışır
- ✅ **Ortak ağ olmadan wifi:** yönlendirici ya da erişim noktası olmadan telefonlar doğrudan wifi ile bağlanır:
  Android'de Wi-Fi Aware (yoksa Wi-Fi Direct), iPhone'larda Multipeer. *3 ağ* altında *doğrudan wifi* görünür
- ✅ **LoRa telsiz modülleri** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): kendi yazılımı, tarayıcıdan ülke seçerek yüklenir
  ([yükleme sayfası](https://hoai-droid.github.io/OffGrid/flash/)). Telefonlar Bluetooth ile bağlanır, mesajlar LoRa ile kilometrelerce gider.
  Tek başına modül bir aktarıcı olarak çalışır. Ayrıca açık bir **acil durum wifi'si**: bağlanan herkes acil durum sayfasını alır, uygulama olmadan
- ✅ **Meshtastic telsizlerini de kullan:** mevcut bir Meshtastic telsizi *ayarlar → LoRa & Meshtastic* altında eşleştirilir. SOS, "güvendeyim",
  kişi arama ve kısa mesajlar o zaman Meshtastic ağı üzerinden de gider, "OffGrid" adlı kendi kanalında,
  frenli ve fotoğrafsız, öbür ağ zarar görmesin diye. MeshCore sonra gelecek
- ✅ **Uygulamayı internetsiz paylaşma:** telefon kendi wifi'sini açar ve iki QR kod gösterir (wifi ve adres).
  Android'ler oradan tam uygulamayı indirir. iPhone'lar ve diğer herkes hemen tarayıcıdan katılır: mesajlar,
  acil durum cümleleri, SOS, "güvendeyim" ve kişi aramayla hafif bir acil durum sayfası (~250 KB). Tarayıcı,
  ağın tam bir düğümüdür
- ✅ Denemek için **tarayıcı sürümü** (WebAssembly'de gerçek Rust çekirdeği). **Web Bluetooth** ile (Android, Windows, macOS,
  Linux'ta Chrome/Edge) tarayıcı yakındaki bir OffGrid telefonuna ya da LoRa modülüne bağlanır ve ağın tam bir
  düğümü olur. Safari/iPhone ve Firefox'ta Web Bluetooth yok; orada bir OffGrid telefonunun wifi ağı yardımcı olur. Dene:
  [hoai-droid.github.io/OffGrid](https://hoai-droid.github.io/OffGrid/)
- ✅ **Altı dil:** Deutsch, English, Español, Français, Português, Türkçe. Uygulama telefonun dilini kullanır
  (yoksa İngilizce); kurulumda ya da *ayarlar* altında değiştirilebilir. SOS ve onaylar kod olarak gider, herkes
  kendi dilinde okur
- ✅ Demo modu yok: asla uydurma kişiler ya da SOS çağrıları yok. Telsiz gönderemezse (bluetooth kapalı,
  izin yok, tarayıcı), her sayfanın üstündeki kırmızı şerit nedenini söyler ve çözüm için bir düğme sunar.
  Bağlantı yokken bir SOS "bağlantı bekleniyor" der ve menzilde biri olur olmaz gider
- ✅ Anahtarlar anahtar zincirinde (Keychain/Keystore), kişiler ve sohbetler şifreli kaydedilir; kişiler silinebilir ve engellenebilir
- ✅ **Bağlantı veya QR koduyla kişi ekleme:** buluşmanız gerekmez. Bağlantını başka bir uygulamayla gönder ya da kodu okut,
  sonra yazışın. Yeni bağlantı eskileri geçersiz kılar
- ✅ **Sohbette:** alıntıyla yanıtlama, kopyalama, silme, tüm sohbetlerde arama, sessize alma,
  kendini silen mesajlar (1 saat, 1 gün, 1 hafta)
- ✅ **Yeni telefona taşınma:** parolalı şifreli yedek dosyası (ad, kişiler, gruplar, sohbetler)

## Yol haritası

1. ✅ Testler ve ağ simülatörüyle Rust çekirdeği
2. ✅ ASCII motoru, ekranlar ve simülasyon moduyla Flutter uygulama iskeleti
3. ✅ Telefondan telefona Bluetooth (iOS ve Android) – *gerçek cihazlarda test bekliyor*
4. ⏳ Günlük kullanımda Bluetooth ağı: arka plan çalışması ✅ (Android ön plan hizmeti), pil, çok sayıda cihaz
5. ✅ Telefondan telefona wifi (aynı ağ ya da erişim noktası) – ortak ağ olmadan wifi ✅ (Wi-Fi Aware/Direct, Multipeer) – harita paketleri ✅
6. ✅ Uygulamada tüm içerik türleri: fotoğraf → ASCII, sesli mesajlar, anketler, sensörler, SOS, GPS'li harita
   ve indirilebilir sokak haritaları ✅
7. ⏳ İlk test sürümü: Android APK ✅ → [İndir](https://github.com/HOAI-droid/OffGrid/releases/latest),
   iPhone IPA ✅ kendiniz imzalayın (Sideloadly), TestFlight daha sonra
8. ✅ **LoRa yoldaşı** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): yüklerken ülke seçimli yazılım, aktarıcı, acil durum sayfalı açık
   acil durum wifi'si (otel wifi'si gibi) – *henüz gerçek donanımda denenmedi; modülde saklama ve telsiz profilleri daha sonra*
9. ✅ **Enkaz modu:** SOS'tan sonra telefon günlerce, tutumlu şekilde yaşam belirtisi gönderir
   (*gerçek cihazlarda pil ölçümleri bekliyor*)
10. ✅ **Kurtarma araması:** yakındaki SOS telefonlarının sinyal gücü, çığ arama cihazı gibi "sıcak – soğuk"
    (*mesafeyi gerçek cihazlarda ayarlamak gerekiyor*)
11. ✅ **Koruma modu** (normal / sessiz / görünmez, kısa görünür, hızlı silme, hesap makinesi modu)
12. ✅ **Durum haritası:** oylu noktalar, türe göre süresi dolar
13. ✅ **Yüke dayanıklılık:** simülatörde 100 telefonla mesajların %99,8–100'ü ulaşır (önce ~%60);
    SOS bir tıkanıklıktan 7 kat daha hızlı geçer

Daha sonra: acil durum yolu olarak telsizler (UV-K5) ve alıcılar (ATS-20+), gruplar.

## Nasıl çalışır

```
  Uygulama (Flutter, ASCII)     ┐
  ─────────────────────────────  │  her telefonda
  og-core (Rust)                 │
    içerik · og-pack · kripto    │
    ağ: iletme, saklama          │
  ─────────────────────────────  ┘
  Taşıyıcılar:  Bluetooth · wifi · LoRa · telsiz
```

Bir mesaj havada içeriğe ek olarak **34 bayt yönetim** tutar. Tipik bir cümle sıkıştırıldıktan sonra
15–40 bayttır. Ayrıntılar [`docs/PROTOKOLL.md`](docs/PROTOKOLL.md) içinde (Almanca).

## Geliştiriciler için

| Klasör | İçerik |
|---|---|
| `docs/PROTOKOLL.md` | OGP v0.1 protokol taslağı (biçimler, kripto, telsiz, haritalar), Almanca |
| `core/` | Rust çekirdeği: kimlik, kripto, ağ, içerikler, metin kodeği, BLE bağlantı katmanı, simülatör |
| `firmware/` | LoRa yoldaşı (C++, PlatformIO): Bluetooth ↔ LoRa, aktarıcı, acil durum wifi'si, ülke seçimli yükleme sayfası |
| `app/` | Flutter uygulaması (önce iOS, Android) |
| `app/rust/` | Uygulama ↔ çekirdek köprüsü (`flutter_rust_bridge`): gerçek telsiz düğümü |
| `app/packages/og_ble/` | iOS (Swift, CoreBluetooth) ve Android (Kotlin) için Bluetooth, Android ön plan hizmeti, doğrudan wifi (Wi-Fi Aware/Direct, Multipeer) |
| `app/lib/net/` | Telefondan telefona wifi (TCP + Bonjour), Bluetooth ile birlikte |
| `.github/workflows/` | Sürüm olarak Android APK, GitHub Pages'ta tarayıcı sürümü |

Yerleşik temel harita [Natural Earth](https://www.naturalearthdata.com) kaynaklıdır (kamu malı);
`tools/build_basemap.py` ile yeniden oluşturulur.
Harita paketleri: veriler © [OpenStreetMap](https://www.openstreetmap.org/copyright) katkıda bulunanları (ODbL), karolar [OpenFreeMap](https://openfreemap.org) kaynaklı.
Sesli mesajlar Rust kütüphanesi [`codec2`](https://crates.io/crates/codec2) (LGPL-2.1) kullanır.

Çekirdeği test etmek:

```bash
cd core
cargo test
cargo run --release --example demo
```

Uygulamayı derlemek (Flutter ≥ 3.50, rustup ile Rust; iOS için Xcode'lu bir Mac). Rust kütüphanesi otomatik
derlenir.

```bash
cd app
flutter pub get
flutter run
```

**App Store olmadan iPhone:** Xcode'lu bir Mac, kabloyla bağlı iPhone ve ücretsiz bir Apple hesabı yeterli.
`app/` içinde `flutter build ios` (ya da `open ios/Runner.xcworkspace`) çalıştırın, Xcode'da
*Signing & Capabilities* altında kendi ekibinizi seçin ve bundle ID'yi benzersiz yapın (ör.
`app.offgrid.adiniz`), sonra ▶ ile iPhone'a yükleyin. iPhone'da bir kez *Ayarlar → Genel → VPN ve Aygıt
Yönetimi* altında geliştiriciye güvenin. Ücretsiz hesapla uygulama 7 gün çalışır, sonra yeniden yükleyin.
CI her değişiklikte iOS uygulamasını imzasız derler (`ios` iş akışı). iPhone'da uygulamayı açık bırakın:
arka planda iPhone'lar birbirini zor bulur ve internet bağlantısı kopar.

Tarayıcı misafirleri için acil durum sayfası (WebAssembly çekirdeği `app/assets/guest/` içine gider;
o olmadan uygulama yalnızca APK sunar):

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.92
tools/build_guest.sh
```

Uygulama testleri (telsiz testleri bilgisayar için Rust kütüphanesine ihtiyaç duyar):

```bash
cd app/rust && cargo build && cd ..
flutter test
```

`app/rust/src/api/` içindeki değişikliklerden sonra Dart bağlamalarını yeniden üret:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

**Bluetooth'u denemek:** uygulamayı iki telefonda aç ve *3 ağ* altında *telsiz* modunu seç. Telefonlar
birbirinde *yakında* altında görünür. İkisinde de *+ kişi*'ye dokun ve parmak izini karşılaştır; sonra
yazışabilirsiniz. Arada üçüncü bir telefon varsa, mesaj ortadaki üzerinden gider.

**Acil durum işlevlerini denemek** (ikinci telefon olmadan da; menzilde biri olur olmaz gönderilir):
*!acil* → SOS için uzun bas, enkaz modu için *[ enkaz modu ]*; *güvende*, *kişiler* ve *bul* sekmeleri
(kurtarma araması, enkaz modunda ikinci bir telefon gerekir). Nokta koymak için haritaya uzun bas; oy vermek
için bir noktaya dokun. Koruma modu ve hızlı silme *4 ben* altında; hesap makinesi modu ve (Android)
*arka planda iletmeye devam et* *4 ben → ayarlar* altında.

**Wifi'yi denemek:** iki telefonu aynı wifi'ye bağla (ya da biri erişim noktası açsın, diğeri bağlansın),
*telsiz* modu. Telefonlar *yakında* altında *wifi* işaretiyle görünür. Birbirlerini bulamazlarsa *ayarlar → wifi*
kendi adresini gösterir; onu diğer telefona gir ve *bağlan*'a dokun.

**Otomatik derlemeler (GitHub Actions):**

- *Tarayıcı sürümü:* `main`'e her push'ta derlenir ve GitHub Pages'ta yayınlanır.
  Bir kez: *Settings → Pages → Source: GitHub Actions*.
- *Android APK:* `main`'e her push'ta derlenir ve tek *android* sürümünün yerine geçer.
  Kaldırmadan güncellemek için sabit bir anahtar gerekir: `bash tools/android_key.sh` komutunu bir kez çalıştır
  (GitHub'daki üç secret için yol gösterir), sonra o klasörü güvenle sakla.
- *iPhone:* `main`'e her push'ta derlenir ve simülatörde başlatılır.
- *Sürümler:* Rust `rust-toolchain.toml` içinde sabittir (rustup kendisi indirir, Xcode'dan da), Flutter ise
  `.github/actions/setup/action.yml` içinde. `tools/check_vulns.py` dış paketleri her hafta bilinen açıklara karşı denetler.

## Lisans

OffGrid, **GNU Genel Kamu Lisansı, sürüm 3 veya sonrası** ([LICENSE](LICENSE)) altında özgür yazılımdır: herkes kullanabilir,
inceleyebilir, değiştirebilir ve paylaşabilir. Değiştirilmiş bir sürümü dağıtan, onun kaynak kodunu da aynı lisansla
yayımlamak zorundadır. Hiçbir garanti verilmez.

JetBrains Mono yazı tipinin (SIL Open Font License), harita verilerinin (yukarıya bak) ve kullanılan kütüphanelerin kendi lisansları vardır.
