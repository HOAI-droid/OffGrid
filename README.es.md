<p align="center">
  <img src="docs/img/banner.png" alt="OffGrid – mensajería sin red" width="100%">
</p>

<p align="center">
  <a href="README.md">Deutsch</a> · <a href="README.en.md">English</a> · <b>Español</b> · <a href="README.fr.md">Français</a> · <a href="README.pt.md">Português</a> · <a href="README.tr.md">Türkçe</a>
</p>

<p align="center">
  <b>Escribir cuando no hay red.</b><br>
  De móvil a móvil por Bluetooth, wifi y LoRa – cifrado, a través de muchos dispositivos.
</p>

<p align="center">
  <a href="https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk"><b>⬇&nbsp;APK Android</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa"><b>⬇&nbsp;IPA iPhone</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/"><b>Probar en el navegador</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/flash/">Instalar en un módulo LoRa</a>
  &nbsp;·&nbsp;
  <a href="docs/PROTOKOLL.md">Protocolo (alemán)</a>
  &nbsp;·&nbsp;
  <a href="#hoja-de-ruta">Hoja de ruta</a>
</p>

> **Estado:** desarrollo temprano. Para Android hay un APK de prueba en el enlace de descarga
> (se genera automáticamente en cada versión, aún sin probar en dispositivos reales). La versión
> de navegador usa el núcleo real y se conecta por bluetooth a un móvil OffGrid o un módulo LoRa (Chrome/Edge). Para iPhone hay una IPA sin
> firmar para firmarla uno mismo (ver abajo); TestFlight llegará más adelante.


## Descargar e instalar

| Dispositivo | Archivo |
|---|---|
| Android (Android 7 o superior) | [**OffGrid.apk**](https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk) |
| iPhone (iOS 15 o superior) | [**OffGrid-iOS.ipa**](https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa) (sin firmar) |

GitHub vuelve a compilar ambos archivos en cada cambio. Son versiones de prueba, no para emergencias reales.

**Android**
1. Abre en el móvil el enlace a `OffGrid.apk` y descarga el archivo.
2. Toca el archivo. Si Android pregunta por "instalar apps desconocidas", permítelo para el navegador
   (o la app Archivos), vuelve y toca "Instalar".
3. Si Google Play Protect avisa ("app desconocida"): "Instalar de todos modos".
4. Abre la app, escribe un nombre, permite Bluetooth, ubicación (necesaria para buscar por Bluetooth) y notificaciones.
5. Actualizar: instala la nueva APK igual. Si Android dice "App no instalada" (otra clave), desinstala
   antes la app antigua: se pierden contactos y chats.
   **Diciembre de 2026:** nuevo formato de radio. Actualiza todos los teléfonos y vuelve a flashear los módulos LoRa.
   Las versiones antiguas y nuevas solo se entienden en llamadas de emergencia y "Estoy a salvo", no en mensajes normales.

**iPhone** (sin App Store; Apple solo lo permite con firma propia)
1. Instala [Sideloadly](https://sideloadly.io) en un PC o Mac (Windows: además iTunes e iCloud de
   apple.com, no de la Microsoft Store).
2. Descarga `OffGrid-iOS.ipa`, conecta el iPhone por cable y toca "Confiar" en el iPhone.
3. Arrastra la IPA a Sideloadly, introduce un Apple ID (basta uno gratuito; mejor uno aparte solo para
   esto) y pulsa "Start". La app se firma con ese Apple ID y se instala en el iPhone.
4. En el iPhone: *Ajustes → General → VPN y gestión de dispositivos* → tu Apple ID → "Confiar".
   Desde iOS 16, activa también *Ajustes → Privacidad y seguridad → Modo de desarrollador* (reinicio).
5. Abre la app, permite Bluetooth y notificaciones. Déjala abierta: en segundo plano los iPhone apenas se encuentran.
6. Con un Apple ID gratuito la app funciona **7 días**; después repite el paso 3 (los datos se conservan).
   Con un Mac y Xcode también puedes compilarla tú (ver "Para desarrolladores").

---

## ¿De qué se trata?

**OffGrid** es una app de mensajería para lugares y momentos sin cobertura móvil: festivales,
senderismo, acampada, apagones, catástrofes.

- **Sin red:** los móviles hablan directamente entre sí, por Bluetooth y wifi.
  Más adelante llegará LoRa con pequeños módulos de radio, con alcance de kilómetros.
- **Malla (mesh):** si el destinatario está demasiado lejos, otros móviles con OffGrid reenvían
  el mensaje. No pueden leerlo.
- **Paciente:** si el destinatario no está disponible, el mensaje se queda en la red hasta 24 h
  y llega en cuanto se abre un camino.
- **Cifrado de extremo a extremo:** X25519 + ChaCha20-Poly1305, firmas con Ed25519.
  Los contactos se confirman en persona con la huella.
- **Mensajes diminutos:** un códec de texto propio ahorra cerca del 60 % de los bytes. Stickers y
  logos de perfil vienen en cada app y cuestan 1 o 2 bytes.
- **Hecha para emergencias:** SOS con posición, modo atrapado con señales de vida durante días,
  modo de búsqueda para rescatistas, "estoy a salvo" y búsqueda de personas, un mapa de situación
  común (agua, peligro, punto de encuentro …) y frases de emergencia listas que cada uno lee en
  su idioma.
- **Protección para personas en peligro:** transmitir de forma discreta o invisible, borrar todo
  de un golpe, disfrazar la app de calculadora.
- **Compartir sin internet:** un móvil reparte la app por su propio wifi; quien no puede
  instalarla participa desde el navegador.
- **Todo en ASCII:** la interfaz es texto animado, como una terminal, pero en color.

## Capturas

Pantallas reales de la app (generadas automáticamente por los tests; la app estaba en alemán):

| Chats | Chat | Encuesta, encuentro | Foto en ASCII |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/chats.png" width="190"> | <img src="app/test/goldens/chat.png" width="190"> | <img src="app/test/goldens/attach_poll.png" width="190"> | <img src="app/test/goldens/attach.png" width="190"> |

| SOS | Estoy a salvo | Búsqueda de personas | Frases de emergencia |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/sos.png" width="190"> | <img src="app/test/goldens/safe.png" width="190"> | <img src="app/test/goldens/people.png" width="190"> | <img src="app/test/goldens/phrases.png" width="190"> |

| Mapa | Mapa (ciudad) | Mapa de situación | Yo | Ajustes |
|:---:|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/map_europe.png" width="190"> | <img src="app/test/goldens/map_city.png" width="190"> | <img src="app/test/goldens/map_points.png" width="190"> | <img src="app/test/goldens/me.png" width="190"> | <img src="app/test/goldens/settings.png" width="190"> |

| Atrapado | Búsqueda de rescate | Protección | Modo calculadora |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/buried.png" width="190"> | <img src="app/test/goldens/search.png" width="190"> | <img src="app/test/goldens/protect.png" width="190"> | <img src="app/test/goldens/calc.png" width="190"> |

## Qué incluye ya

**Núcleo (Rust, `core/og-core`)**
- ✅ Identidad: par de claves, alias `nombre#7f3a`, huella, logo de perfil en 2 bytes
- ✅ Cifrado con clave que cambia cada día; el remitente queda oculto para quien reenvía
- ✅ Malla: inundación controlada, rutas aprendidas, reintentos ante pérdidas
- ✅ Resistente a la carga: el alcance crece con cada reintento (7 → 11 → 15 saltos), y más allá por rutas
  aprendidas; los SOS tienen prioridad en la cola; freno de envío por vecino contra móviles que inundan la red
- ✅ Protección en el núcleo: reenviar, confirmar y responder búsquedas se pueden desactivar por separado
- ✅ Avisos de "encontrado", mapa de situación con puntos y votos que duran en la red más de 24 h
- ✅ Confirmaciones: *entregado* y *leído*
- ✅ Guardar y reenviar hasta 24 h, sincronización al encontrarse (filtro de Bloom)
- ✅ Contenido grande (fotos, voz) dividido en fragmentos; solo se reenvían las piezas que faltan
- ✅ SOS firmado para todos, traceroute
- ✅ "Estoy a salvo" firmado para todos, búsqueda de personas por nombre con respuestas frenadas
- ✅ Contenidos: texto, estado, sticker, posición, punto de encuentro, contacto, encuesta, sensor, imagen, voz, perfil
- ✅ Códec de texto `og-pack` (mezcla de contextos, unos 3,1 bits por carácter)
- ✅ Foto → ASCII con códec de imagen propio (64 caracteres de ancho en color: casi siempre menos de 1 kB)
- ✅ Capa de enlace Bluetooth: troceo en paquetes BLE, HELLO con perfil;
  marca de emergencia en el nombre anunciado (cualquier móvil cercano contacta a los atrapados)
- ✅ `og-web`: núcleo ligero para invitados en el navegador (WebAssembly, sin hilos, ~190 kB comprimido)
- ✅ Simulador para redes con muchos nodos, prueba de carga `cargo run --release --example load`

**App (Flutter, iOS y Android)**
- ✅ Motor ASCII: capas de texto animadas, efecto de descifrado, scanlines, colores de acento
- ✅ Configuración: idioma, nombre y (opcional) un mapa sin conexión de tu zona
- ✅ Chats con confirmaciones `~ > >> >>>`, contador de bytes al escribir, confirmaciones de lectura desactivables
- ✅ 36 stickers animados, 12 logos de perfil animados
- ✅ **Bluetooth de móvil a móvil:** encontrar dispositivos cercanos, añadir contactos por huella,
  dejar que otros móviles reenvíen tus mensajes
- ✅ **Adjuntos en el chat:** posición, punto de encuentro con hora, encuestas con votación,
  sensores (batería, presión, altitud), foto como puntos o ASCII (48–96 caracteres, color, contraste
  y brillo ajustables), mensajes de voz con Codec2 (150 bytes por segundo)
- ✅ **Frases de emergencia:** frases listas como "somos 4 personas", "necesitamos agua", "calle cortada"
  (en `+` → `! emergencia`). Cada una cuesta 1 byte y quien la recibe la lee en **su** idioma
- ✅ **SOS:** mantener pulsado, elegir el tipo, se envía firmado con posición GPS a todos; quienes lo
  reciben ven una barra roja con distancia y dirección
- ✅ **Modo atrapado:** la pantalla se vuelve negra y solo muestra lo esencial. El móvil se anuncia por
  Bluetooth con poco consumo y con una marca de emergencia que cualquier móvil OffGrid cercano reconoce
  y contacta al instante. El SOS se repite, primero cada 10 y luego cada 30 minutos. La app calcula cuánto
  dura la batería (primero estimado, luego medido) y da consejos breves como "golpear en vez de gritar"
- ✅ **Búsqueda de rescate** (emergencia → *localizar*): móviles atrapados cercanos según la intensidad de
  la señal, suavizada, con historial y "más cerca / más lejos" como un detector de víctimas de avalancha,
  con pitido opcional. Varias personas atrapadas por separado, con nombre y SOS. Los demás rescatistas ven
  "encontrado"
- ✅ **Mapa de situación:** mantener pulsado el mapa para poner un punto: agua, comida, refugio, médico,
  electricidad, red, punto de encuentro, peligro, cortado, fuego, inundación, derrumbe (16 bytes). Otros
  confirman con "es cierto" o "ya no"; el mapa muestra "confirmado por 7 · último hace 40 min", los puntos
  viejos o discutidos se desvanecen y los peligros tienen un área punteada
- ✅ **Modo protegido** (en *yo*): normal, discreto (no se anuncia, sigue reenviando) o invisible (solo
  recibir). Opcional "visible un momento cada 60 s" con un nombre aleatorio, para que dos móviles discretos
  se encuentren. Borrado rápido con pulsación larga o agitando 5 veces
- ✅ **Modo calculadora:** la app parece una calculadora normal (que calcula de verdad) y sigue transmitiendo
  por debajo. Solo se vuelve con tu propio código y `=`; la calculadora sigue incluso tras reiniciar
- ✅ **Seguir transmitiendo en segundo plano (Android):** un servicio en primer plano con una notificación
  fija y silenciosa ("transmitiendo en segundo plano · 3 cerca") mantiene viva la malla y el modo atrapado,
  aunque la app esté cerrada
- ✅ **Estoy a salvo / búsqueda de personas:** estado (a salvo, herido leve, refugio …), número de personas y,
  si quieres, una posición aproximada (~1 km) abierta para todos. Otros te encuentran por tu nombre, incluso
  días después: los móviles que conocen tu aviso responden a la búsqueda. Si alguien te busca, aparece una
  barra amarilla; un toque y la respuesta sale
- ✅ **Mapa sin conexión:** mapa base integrado (costas, fronteras, regiones, ríos, ~7.300 lugares), con zoom;
  muestra tu posición, posiciones compartidas, puntos de encuentro y SOS. Tocar una burbuja de posición o de
  encuentro lleva directo al mapa
- ✅ **Mapas sin conexión para descargar:** la app detecta dónde estás (p. ej. Darmstadt → Hesse → Alemania → Europa)
  y ofrece niveles: los alrededores con edificios, nombres de calles, tiendas y paradas (~11 MB), la región, tu propio
  país con todas las calles (Alemania ~97 MB en el móvil, ~245 MB de descarga), otros países aproximados o en detalle.
  Con leyenda. Fuente OpenStreetMap vía OpenFreeMap, solo con wifi (datos móviles con un interruptor), reanudable.
  Los mapas cargados se pasan a móviles cercanos por wifi o hotspot (no por Bluetooth: demasiado grandes)
- ✅ **Búsqueda en el mapa sin red:** lugares, calles y sitios como «farmacia» en los mapas descargados; «cerca» muestra hospital,
  farmacia, agua potable, baño y más con su distancia. Un resultado se envía a un contacto con un toque
- ✅ **Compartir la ubicación un rato:** de 15 min a 8 h con un contacto o un grupo, también con el móvil en el bolsillo.
  Los demás solo ven la última posición en el mapa, nunca un recorrido. Termina sola o con un toque
- ✅ **Wifi de móvil a móvil:** en el mismo wifi o hotspot los móviles se encuentran solos (Bonjour);
  si no, se introduce la dirección. Fotos y voz tardan fracciones de segundo; Bluetooth y wifi funcionan a la vez
- ✅ **Wifi sin red común:** sin router ni hotspot, los móviles se conectan directamente por wifi:
  Android con Wi-Fi Aware (si no, Wi-Fi Direct), iPhones con Multipeer. En *3 malla* aparece *wifi directo*
- ✅ **Módulos de radio LoRa** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): firmware propio, se instala desde el navegador eligiendo el país
  ([página de instalación](https://hoai-droid.github.io/OffGrid/flash/)). Los móviles se conectan por Bluetooth y los mensajes viajan kilómetros por LoRa.
  Solo, el módulo funciona como repetidor. Además, un **wifi de emergencia** abierto: quien se conecta recibe la página de emergencia, sin app
- ✅ **Usar también radios Meshtastic:** una radio Meshtastic existente se vincula en *ajustes → LoRa & Meshtastic*. SOS, "estoy a salvo",
  búsqueda de personas y mensajes cortos viajan entonces también por la red Meshtastic, en un canal propio llamado
  "OffGrid", con freno y sin fotos para no cargar la otra red. MeshCore vendrá después
- ✅ **Compartir la app sin internet:** el móvil crea su propio wifi y muestra dos códigos QR (wifi y
  dirección). Los Android descargan ahí la app completa. iPhones y todo lo demás participan al instante en
  el navegador: una página de emergencia ligera (~250 kB) con mensajes, frases de emergencia, SOS,
  "estoy a salvo" y búsqueda de personas. El navegador es un nodo más de la malla
- ✅ **Versión de navegador** (núcleo Rust real en WebAssembly). Con **Web Bluetooth** (Chrome/Edge en Android, Windows,
  macOS, Linux) el navegador se conecta a un móvil OffGrid o un módulo LoRa cercano y es un nodo completo de
  la malla. Safari/iPhone y Firefox no tienen Web Bluetooth; ahí ayuda el wifi de un móvil OffGrid. Probar:
  [hoai-droid.github.io/OffGrid](https://hoai-droid.github.io/OffGrid/)
- ✅ **Seis idiomas:** Deutsch, English, Español, Français, Português, Türkçe. La app usa el idioma del móvil
  (si no, inglés); se cambia en la configuración inicial o en *ajustes*. SOS y confirmaciones viajan como códigos por
  radio, cada uno los lee en su idioma
- ✅ Sin modo demo: nunca contactos ni SOS inventados. Si la radio no puede enviar (bluetooth apagado,
  sin permiso, navegador), una barra roja arriba en cada página dice por qué, con un botón para arreglarlo.
  Un SOS sin conexión dice "esperando conexión" y sale en cuanto haya alguien al alcance
- ✅ Claves en el llavero (Keychain/Keystore), contactos y chats guardados cifrados; los contactos se pueden eliminar y bloquear
- ✅ **Contacto por enlace o código QR:** no hace falta verse. Envía tu enlace por otra app o deja que escaneen el código
  y escribid. Un enlace nuevo anula los anteriores
- ✅ **En el chat:** responder con cita, copiar, borrar, buscar en todos los chats, silenciar,
  mensajes que se borran solos (1 hora, 1 día, 1 semana)
- ✅ **Cambio de teléfono:** archivo de copia cifrado con contraseña (nombre, contactos, grupos, chats)

## Hoja de ruta

1. ✅ Núcleo Rust con tests y simulador de malla
2. ✅ Esqueleto de la app Flutter con motor ASCII, pantallas, modo simulación
3. ✅ Bluetooth de móvil a móvil (iOS y Android) – *falta probar en dispositivos reales*
4. ⏳ Malla Bluetooth en el día a día: funcionamiento en segundo plano ✅ (servicio en primer plano de Android), batería, muchos dispositivos
5. ✅ Wifi de móvil a móvil (misma red o hotspot) – wifi sin red común ✅ (Wi-Fi Aware/Direct, Multipeer) – paquetes de mapas ✅
6. ✅ Todos los tipos de contenido en la app: foto → ASCII, mensajes de voz, encuestas, sensores, SOS, mapa con GPS
   y mapas de calles para descargar ✅
7. ⏳ Primera versión de prueba: APK de Android ✅ → [Descargar](https://github.com/HOAI-droid/OffGrid/releases/latest),
   IPA para iPhone ✅ para firmar uno mismo (Sideloadly), TestFlight más adelante
8. ✅ **Acompañante LoRa** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): firmware con elección de país al instalar, repetidor, wifi de emergencia abierto con
   la página de emergencia (como el wifi de un hotel) – *aún sin probar en hardware real; almacenamiento en el módulo y perfiles de radio más adelante*
9. ✅ **Modo atrapado:** tras un SOS el móvil envía señales de vida durante días con poco consumo
   (*mediciones de batería en dispositivos reales pendientes*)
10. ✅ **Búsqueda de rescate:** intensidad de señal de móviles con SOS cercanos, "más cerca – más lejos" como un detector de avalanchas
    (*calibrar la distancia en dispositivos reales*)
11. ✅ **Modo protegido** (normal / discreto / invisible, visible un momento, borrado rápido, modo calculadora)
12. ✅ **Mapa de situación:** puntos con votos, caducan según el tipo
13. ✅ **Resistencia a la carga:** en el simulador llega el 99,8–100 % con 100 móviles (antes ~60 %); los SOS
    atraviesan un atasco 7 veces más rápido

Más adelante: radios (UV-K5) y receptores (ATS-20+) como vía de emergencia, grupos.

## Cómo funciona

```
  App (Flutter, ASCII)          ┐
  ─────────────────────────────  │  en cada móvil
  og-core (Rust)                 │
    contenido · og-pack · cripto │
    malla: reenviar, recordar    │
  ─────────────────────────────  ┘
  Transportes:  Bluetooth · wifi · LoRa · radio
```

Un mensaje cuesta en el aire **34 bytes de gestión** más el contenido. Una frase típica ocupa 15–40 bytes
una vez empaquetada. Los detalles están en [`docs/PROTOKOLL.md`](docs/PROTOKOLL.md) (en alemán).

## Para desarrolladores

| Carpeta | Contenido |
|---|---|
| `docs/PROTOKOLL.md` | Borrador del protocolo OGP v0.1 (formatos, cripto, radio, mapas), en alemán |
| `core/` | Núcleo Rust: identidad, cripto, malla, contenidos, códec de texto, capa de enlace BLE, simulador |
| `firmware/` | Acompañante LoRa (C++, PlatformIO): Bluetooth ↔ LoRa, repetidor, wifi de emergencia, página de instalación con elección de país |
| `app/` | App Flutter (primero iOS, Android) |
| `app/rust/` | Puente app ↔ núcleo (`flutter_rust_bridge`): nodo de radio real |
| `app/packages/og_ble/` | Bluetooth para iOS (Swift, CoreBluetooth) y Android (Kotlin), servicio en primer plano de Android, wifi directo (Wi-Fi Aware/Direct, Multipeer) |
| `app/lib/net/` | Wifi de móvil a móvil (TCP + Bonjour), combinado con Bluetooth |
| `.github/workflows/` | APK de Android como release, versión de navegador en GitHub Pages |

El mapa base integrado viene de [Natural Earth](https://www.naturalearthdata.com) (dominio público);
se regenera con `tools/build_basemap.py`.
Paquetes de mapas: datos © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL), teselas de [OpenFreeMap](https://openfreemap.org).
Los mensajes de voz usan la biblioteca Rust [`codec2`](https://crates.io/crates/codec2) (LGPL-2.1).

Probar el núcleo:

```bash
cd core
cargo test
cargo run --release --example demo
```

Compilar la app (Flutter ≥ 3.50, Rust con rustup; para iOS un Mac con Xcode). La biblioteca Rust se compila
automáticamente.

```bash
cd app
flutter pub get
flutter run
```

**iPhone sin App Store:** un Mac con Xcode, el iPhone por cable y una cuenta de Apple gratuita bastan.
En `app/` ejecuta `flutter build ios` (o `open ios/Runner.xcworkspace`), elige tu equipo en Xcode en
*Signing & Capabilities* y haz único el bundle ID (p. ej. `app.offgrid.tunombre`), luego ▶ al iPhone. En el
iPhone, confía una vez en el desarrollador en *Ajustes → General → VPN y gestión de dispositivos*. Con una
cuenta gratuita la app funciona 7 días; después hay que instalarla de nuevo. La CI compila la app de iOS sin
firma en cada cambio (workflow `ios`) como comprobación. Deja la app abierta en el iPhone: en segundo plano
los iPhone apenas se encuentran y la conexión a internet se corta.

Página de emergencia para invitados en el navegador (el núcleo en WebAssembly va a `app/assets/guest/`;
sin él la app solo ofrece el APK):

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.92
tools/build_guest.sh
```

Tests de la app (los de radio necesitan la biblioteca Rust para el ordenador):

```bash
cd app/rust && cargo build && cd ..
flutter test
```

Tras cambios en `app/rust/src/api/`, regenerar los enlaces de Dart:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

**Probar Bluetooth:** abre la app en dos móviles y elige el modo *radio* en *3 malla*. Los móviles aparecen
mutuamente en *cerca*. Pulsa *+ contacto* en ambos y compara la huella; luego ya se puede escribir. Con un
tercer móvil en medio, el mensaje pasa por el dispositivo del centro.

**Probar las funciones de emergencia** (también sin un segundo móvil; se envía en cuanto haya alguien al alcance):
*!sos* → mantener pulsado para un SOS, *[ modo atrapado ]* para el modo atrapado; pestañas *a salvo*,
*personas* y *localizar* (búsqueda de rescate, necesita un segundo móvil en modo atrapado). Mantén pulsado
el mapa para poner un punto; toca un punto para votar. El modo protegido y el borrado rápido están
en *4 yo*; el modo calculadora y (Android) *seguir transmitiendo en segundo plano*, en *4 yo → ajustes*.

**Probar wifi:** pon ambos móviles en el mismo wifi (o uno crea un hotspot y el otro se conecta), modo
*radio*. Los móviles aparecen en *cerca* con la etiqueta *wifi*. Si no se encuentran, en *ajustes → wifi*
aparece tu dirección; introdúcela en el otro móvil y pulsa *conectar*.

**Compilaciones automáticas (GitHub Actions):**

- *Versión de navegador:* se compila en cada push a `main` y se publica en GitHub Pages.
  Una sola vez: *Settings → Pages → Source: GitHub Actions*.
- *APK de Android:* se compila en cada push a `main` y sustituye la única release *android*.
  Para actualizar sin desinstalar hace falta una clave fija: ejecuta una vez `bash tools/android_key.sh`
  (te guía por los tres secrets de GitHub) y guarda bien esa carpeta.
- *iPhone:* se compila en cada push a `main` y se inicia en el simulador.
- *Versiones:* Rust está fijado en `rust-toolchain.toml` (rustup la descarga solo, también desde Xcode), Flutter en
  `.github/actions/setup/action.yml`. `tools/check_vulns.py` busca cada semana vulnerabilidades conocidas en los paquetes externos.

## Licencia

OffGrid es software libre bajo la **GNU General Public License, versión 3 o posterior** ([LICENSE](LICENSE)): cualquiera puede
usarlo, estudiarlo, modificarlo y compartirlo. Quien distribuya una versión modificada debe publicar también su código
fuente con la misma licencia. No hay garantía.

La fuente JetBrains Mono (SIL Open Font License), los datos de mapas (ver arriba) y las bibliotecas incluidas tienen sus propias licencias.
