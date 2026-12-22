<p align="center">
  <img src="docs/img/banner.png" alt="OffGrid – messenger without a network" width="100%">
</p>

<p align="center">
  <a href="README.md">Deutsch</a> · <b>English</b> · <a href="README.es.md">Español</a> · <a href="README.fr.md">Français</a> · <a href="README.pt.md">Português</a> · <a href="README.tr.md">Türkçe</a>
</p>

<p align="center">
  <b>Write when there is no network.</b><br>
  Phone to phone over Bluetooth, Wi-Fi and LoRa – encrypted, across many devices.
</p>

<p align="center">
  <a href="https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk"><b>⬇&nbsp;Android APK</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa"><b>⬇&nbsp;iPhone IPA</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/"><b>Try it in the browser</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/flash/">Flash a LoRa module</a>
  &nbsp;·&nbsp;
  <a href="docs/PROTOKOLL.md">Protocol (German)</a>
  &nbsp;·&nbsp;
  <a href="#roadmap">Roadmap</a>
</p>

> **Status:** early development. There is a test APK for Android under the download link
> (built automatically for every version, not yet tried on real devices). The browser
> version runs the real core and connects via bluetooth to an OffGrid phone or LoRa module (Chrome/Edge). For the iPhone there is an
> unsigned IPA to sign yourself (see below); TestFlight will follow later.


## Download and install

| Device | File |
|---|---|
| Android (Android 7 or later) | [**OffGrid.apk**](https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk) |
| iPhone (iOS 15 or later) | [**OffGrid-iOS.ipa**](https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa) (unsigned) |

GitHub rebuilds both files automatically on every change. They are test versions, not for real emergencies.

**Android**
1. Open the link to `OffGrid.apk` on the phone and download the file.
2. Tap the file. If Android asks about "install unknown apps", allow it for the browser (or Files app),
   go back, tap "Install".
3. If Google Play Protect warns ("unknown app"): "Install anyway".
4. Open the app, enter a name, allow Bluetooth, location (needed for the Bluetooth scan) and notifications.
5. Updates: install the new APK the same way. If Android says "App not installed" (different key),
   uninstall the old app first – contacts and chats are lost.
   **December 2026:** new radio format. Please update all phones and reflash LoRa modules. Old and new versions
   only understand each other for emergency calls and "I'm safe", not for normal messages.

**iPhone** (without the App Store; Apple only allows this with your own signature)
1. Install [Sideloadly](https://sideloadly.io) on a PC or Mac (Windows: also iTunes and iCloud from
   apple.com, not from the Microsoft Store).
2. Download `OffGrid-iOS.ipa`, connect the iPhone by cable, tap "Trust" on the iPhone.
3. Drag the IPA into Sideloadly, enter an Apple ID (a free one is enough; ideally a separate one just for
   this), "Start". The app is signed with this Apple ID and installed on the iPhone.
4. On the iPhone: *Settings → General → VPN & Device Management* → your Apple ID → "Trust".
   From iOS 16 also turn on *Settings → Privacy & Security → Developer Mode* (restart).
5. Open the app, allow Bluetooth and notifications. Keep the app open: in the background iPhones barely
   find each other.
6. With a free Apple ID the app runs for **7 days**; then repeat step 3 (your data stays).
   With a Mac and Xcode you can build it yourself instead (see "For developers").

---

## What is it about?

**OffGrid** is a messenger for places and moments without mobile coverage: festivals, hiking,
camping, power cuts, disasters.

- **No network needed:** phones talk directly to each other over Bluetooth and Wi-Fi.
  LoRa via small radio modules will follow, with a range of kilometres.
- **Mesh:** if the recipient is too far away, other OffGrid phones pass the message on.
  They cannot read it.
- **Patient:** if the recipient is not reachable right now, the message stays in the network
  for up to 24 h and arrives as soon as a path opens up.
- **End-to-end encrypted:** X25519 + ChaCha20-Poly1305, signatures with Ed25519.
  Contacts are confirmed in person by fingerprint.
- **Tiny messages:** a custom text codec saves about 60 % of the bytes. Stickers and
  profile logos are built into every app and cost 1 or 2 bytes.
- **Built for emergencies:** SOS with position, a trapped mode that sends signs of life for
  days, a search mode for rescuers, "I am safe" and people search, a shared situation map
  (water, danger, meeting point …) and ready-made emergency phrases that everyone reads
  in their own language.
- **Protection for people at risk:** transmit quietly or invisibly, wipe everything in one move,
  disguise the app as a calculator.
- **Share without internet:** one phone hands out the app over its own Wi-Fi; anyone who
  cannot install it joins in the browser.
- **All in ASCII:** the whole interface is made of animated text, like a terminal, but colourful.

## Screenshots

Real screens of the app (generated automatically by the tests; the app was in German):

| Chats | Chat | Poll, meeting point | Photo as ASCII |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/chats.png" width="190"> | <img src="app/test/goldens/chat.png" width="190"> | <img src="app/test/goldens/attach_poll.png" width="190"> | <img src="app/test/goldens/attach.png" width="190"> |

| SOS | I am safe | People search | Emergency phrases |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/sos.png" width="190"> | <img src="app/test/goldens/safe.png" width="190"> | <img src="app/test/goldens/people.png" width="190"> | <img src="app/test/goldens/phrases.png" width="190"> |

| Map | Map (city) | Situation map | Me | Settings |
|:---:|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/map_europe.png" width="190"> | <img src="app/test/goldens/map_city.png" width="190"> | <img src="app/test/goldens/map_points.png" width="190"> | <img src="app/test/goldens/me.png" width="190"> | <img src="app/test/goldens/settings.png" width="190"> |

| Trapped | Rescuer search | Protection | Calculator mode |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/buried.png" width="190"> | <img src="app/test/goldens/search.png" width="190"> | <img src="app/test/goldens/protect.png" width="190"> | <img src="app/test/goldens/calc.png" width="190"> |

## What is already in

**Core (Rust, `core/og-core`)**
- ✅ Identity: key pair, handle `name#7f3a`, fingerprint, profile logo in 2 bytes
- ✅ Encryption with a daily changing key; the sender stays hidden from relays
- ✅ Mesh: controlled flooding, learned routes, retries on loss
- ✅ Load-proof: reach grows with every retry (7 → 11 → 15 hops), and beyond that on learned routes;
  SOS messages jump the queue; a per-neighbour send brake against phones that flood the network
- ✅ Protection in the core: relaying, acknowledging and answering searches can each be switched off
- ✅ "Found" reports, situation map with points and votes that stay in the network longer than 24 h
- ✅ Receipts: *delivered* and *read*
- ✅ Store and forward for up to 24 h, sync when phones meet (Bloom filter)
- ✅ Large content (photos, voice) split into fragments; only missing pieces are resent
- ✅ SOS signed to everyone, traceroute
- ✅ "I am safe" signed to everyone, people search by name with throttled answers
- ✅ Content: text, status, sticker, position, meeting point, contact, poll, sensor, image, voice, profile
- ✅ Text codec `og-pack` (context mixing, about 3.1 bits per character)
- ✅ Photo → ASCII with its own image codec (64 characters wide in colour: usually under 1 kB)
- ✅ Bluetooth link layer: splitting into BLE packets, HELLO with profile;
  emergency marker in the advertising name (every phone nearby calls trapped people)
- ✅ `og-web`: lean core for browser guests (WebAssembly, no threads, ~190 kB compressed)
- ✅ Simulator for networks with many nodes, load test `cargo run --release --example load`

**App (Flutter, iOS and Android)**
- ✅ ASCII engine: animated text layers, decryption effect, scanlines, accent colours
- ✅ Setup: language, name and (skippable) an offline map of your area
- ✅ Chats with receipts `~ > >> >>>`, byte counter while typing, read receipts can be turned off
- ✅ 36 animated stickers, 12 animated profile logos
- ✅ **Bluetooth phone to phone:** find devices nearby, add contacts by fingerprint,
  let other phones relay your messages
- ✅ **Chat attachments:** position, meeting point with time, polls with voting,
  sensors (battery, air pressure, altitude), photo as dot image or ASCII (48–96 characters, colour,
  contrast and brightness adjustable), voice messages with Codec2 (150 bytes per second)
- ✅ **Emergency phrases:** ready-made sentences like "we are 4 people", "need water", "road blocked"
  (under `+` → `! emergency`). Each costs 1 byte, and the recipient reads it in **their** language
- ✅ **SOS:** long press, choose the kind, sent signed with GPS position to everyone; recipients
  see a red bar with distance and direction
- ✅ **Trapped mode:** the screen goes black and shows only the essentials. The phone advertises sparingly
  over Bluetooth with an emergency marker that every OffGrid phone nearby recognises and calls at once. The SOS
  repeats, first every 10, later every 30 minutes. The app estimates how long the battery lasts (first estimated,
  then measured) and gives short tips like "knock instead of shouting"
- ✅ **Rescuer search** (emergency → *locate*): trapped phones nearby by signal strength, smoothed,
  with history and "warmer / colder" like an avalanche transceiver, optionally with a beep. Several trapped
  people shown separately, with name and SOS. Other rescuers see "found"
- ✅ **Situation map:** long-press the map to set a point: water, food, shelter, doctor, power, network,
  meeting point, danger, blocked, fire, flood, collapse (16 bytes). Others confirm with "true" or
  "no longer true"; the map shows "confirmed by 7 · last 40 min ago", old and disputed points fade,
  hazards get a dotted area
- ✅ **Protection mode** (under *me*): normal, quiet (does not advertise, still relays) or hidden (receive only).
  Optionally "briefly visible every 60 s" under a random name, so two quiet phones can find each other.
  Quick wipe with a long press or by shaking 5×
- ✅ **Calculator mode:** the app looks like an ordinary calculator (which really calculates) and keeps
  relaying underneath. Back only with your own code and `=`; the calculator stays even after a restart
- ✅ **Keep relaying in the background (Android):** a foreground service with a permanent, silent notification
  ("relaying in the background · 3 nearby") keeps the mesh and trapped mode alive, even when the app is closed
- ✅ **I am safe / people search:** status (safe, lightly injured, shelter …), number of people and,
  if you want, an approximate position (~1 km) openly to everyone. Others find you by your name, even
  days later: phones that know your report answer the search. If someone is looking for you, a yellow
  bar appears; one tap and the answer is out
- ✅ **Offline map:** built-in base map (coasts, borders, states, rivers, ~7,300 places), zoomable; shows you, shared
  positions, meeting points and SOS calls. Tapping a position or meeting-point bubble jumps straight to the map
- ✅ **Downloadable offline maps:** the app detects where you are (e.g. Darmstadt → Hesse → Germany → Europe)
  and offers levels: the area with buildings, street names, shops and stops (~11 MB), the state, your own country with
  every road (Germany ~97 MB on the phone, ~245 MB to load), other countries coarse or in detail. With a legend.
  Source OpenStreetMap via OpenFreeMap, Wi-Fi only (mobile data via a switch), resumable.
  Loaded maps can be passed on to nearby phones over Wi-Fi or hotspot (not over Bluetooth: too big)
- ✅ **Map search without a network:** places, streets and points such as “pharmacy” in the downloaded maps, also “High Street
  Oxford”; “nearby” lists hospital, pharmacy, drinking water, toilet and more with distance. Send a result to a contact with one tap
- ✅ **Share your location for a while:** 15 min to 8 h with a contact or a group, even with the phone in your pocket.
  Others only see your latest position on the map, never a track. Ends by itself or with one tap
- ✅ **Wi-Fi phone to phone:** on the same Wi-Fi or hotspot the phones find each other automatically
  (Bonjour), otherwise enter the address. Photos and voice take fractions of a second there;
  Bluetooth and Wi-Fi run at the same time
- ✅ **Wi-Fi without a shared network:** no router or hotspot needed, phones connect directly over Wi-Fi:
  Android with Wi-Fi Aware (otherwise Wi-Fi Direct), iPhones with Multipeer. *3 mesh* then shows *wi-fi direct*
- ✅ **LoRa radio modules** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): own firmware, installed from the browser with a country choice
  ([flash page](https://hoai-droid.github.io/OffGrid/flash/)). Phones connect via Bluetooth, messages travel kilometres over LoRa.
  On its own the module works as a relay. Plus an open **emergency Wi-Fi**: whoever joins gets the emergency page, no app needed
- ✅ **Use Meshtastic radios too:** an existing Meshtastic radio can be paired under *settings → LoRa & Meshtastic*. SOS, "I am safe",
  person search and short messages then also travel over the Meshtastic network, in a channel of their own named
  "OffGrid", rate-limited and without photos so the other network does not suffer. MeshCore follows
- ✅ **Share the app without internet:** the phone starts its own Wi-Fi and shows two QR codes
  (Wi-Fi and address). Android phones download the full app there. iPhones and everything else join
  right away in the browser: a lean emergency page (~250 kB) with messages, emergency phrases, SOS,
  "I am safe" and people search. The browser is a node of its own in the mesh
- ✅ **Browser version** (real Rust core as WebAssembly). Via **Web Bluetooth** (Chrome/Edge on Android, Windows,
  macOS, Linux) the browser connects to an OffGrid phone or LoRa module nearby and becomes a full mesh node.
  Safari/iPhone and Firefox have no Web Bluetooth; there the wifi of an OffGrid phone helps. Try it:
  [hoai-droid.github.io/OffGrid](https://hoai-droid.github.io/OffGrid/)
- ✅ **Six languages:** Deutsch, English, Español, Français, Português, Türkçe. The app uses the phone's
  language (otherwise English); change it during setup or under *settings*. SOS calls and receipts travel
  as codes over the air, everyone reads them in their own language
- ✅ No demo mode: never made-up contacts or SOS calls. If the radio cannot send (bluetooth off,
  no permission, browser), a red bar at the top of every page says why, with a button to fix it.
  An SOS without a connection says "waiting for connection" and goes out as soon as someone is in range
- ✅ Keys in the keychain (Keychain/Keystore), contacts and chats stored encrypted; contacts can be deleted and blocked
- ✅ **Contact by link or QR code:** no need to meet. Send your link through another app or let someone scan the code,
  then write. A new link makes the old ones invalid
- ✅ **In the chat:** reply with a quote, copy, delete, search all chats, mute,
  self-deleting messages (1 hour, 1 day, 1 week)
- ✅ **Moving to a new phone:** encrypted backup file with a password (name, contacts, groups, chats)

## Roadmap

1. ✅ Rust core with tests and mesh simulator
2. ✅ Flutter app skeleton with ASCII engine, screens, simulation mode
3. ✅ Bluetooth phone to phone (iOS and Android) – *testing on real devices pending*
4. ⏳ Bluetooth mesh in everyday use: background operation ✅ (Android foreground service), battery, many devices
5. ✅ Wi-Fi phone to phone (same network or hotspot) – Wi-Fi without a shared network ✅ (Wi-Fi Aware/Direct, Multipeer) – map packages ✅
6. ✅ All content types in the app: photo → ASCII, voice messages, polls, sensors, SOS, map with GPS
   and downloadable street maps ✅
7. ⏳ First test version: Android APK ✅ → [Download](https://github.com/HOAI-droid/OffGrid/releases/latest),
   iPhone IPA ✅ to sign yourself (Sideloadly), TestFlight to follow
8. ✅ **LoRa companion** (Heltec V3, XIAO ESP32S3 + Wio-SX1262): firmware with a country choice when flashing, relay, open emergency Wi-Fi with
   the emergency page (like hotel Wi-Fi) – *not yet tested on real hardware; storing on the module and radio profiles to follow*
9. ✅ **Trapped mode:** after an SOS the phone sends a sparing sign of life for days
   (*battery measurements on real devices to follow*)
10. ✅ **Rescuer search:** signal strength of SOS phones nearby, "warmer – colder" like an avalanche transceiver
    (*calibrate distance on real devices*)
11. ✅ **Protection mode** (normal / quiet / hidden, briefly visible, quick wipe, calculator mode)
12. ✅ **Situation map:** points with votes, expire by kind
13. ✅ **Load resilience:** in the simulator 99.8–100 % of messages arrive with 100 phones (before: ~60 %);
    SOS calls get through a jam 7× faster

Later: radios (UV-K5) and receivers (ATS-20+) as an emergency path, groups.

## How it works

```
  App (Flutter, ASCII)          ┐
  ─────────────────────────────  │  on every phone
  og-core (Rust)                 │
    content · og-pack · crypto   │
    mesh: relay, remember        │
  ─────────────────────────────  ┘
  Transports:  Bluetooth · Wi-Fi · LoRa · radio
```

A message costs **34 bytes of overhead** on air plus content. A typical sentence is 15–40 bytes
after packing. Details are in [`docs/PROTOKOLL.md`](docs/PROTOKOLL.md) (German).

## For developers

| Folder | Content |
|---|---|
| `docs/PROTOKOLL.md` | Protocol draft OGP v0.1 (formats, crypto, radio, maps), German |
| `core/` | Rust core: identity, crypto, mesh, content, text codec, BLE link layer, simulator |
| `firmware/` | LoRa companion (C++, PlatformIO): Bluetooth ↔ LoRa, relay, emergency Wi-Fi, flash page with country choice |
| `app/` | Flutter app (iOS first, Android) |
| `app/rust/` | Bridge app ↔ core (`flutter_rust_bridge`): real radio node |
| `app/packages/og_ble/` | Bluetooth for iOS (Swift, CoreBluetooth) and Android (Kotlin), Android foreground service, Wi-Fi direct (Wi-Fi Aware/Direct, Multipeer) |
| `app/lib/net/` | Wi-Fi phone to phone (TCP + Bonjour), bundled with Bluetooth |
| `.github/workflows/` | Android APK as a release, browser version on GitHub Pages |

The built-in base map comes from [Natural Earth](https://www.naturalearthdata.com) (public domain),
rebuild it with `tools/build_basemap.py`.
Map packages: data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL), tiles from [OpenFreeMap](https://openfreemap.org).
Voice messages use the Rust library [`codec2`](https://crates.io/crates/codec2) (LGPL-2.1).

Test the core:

```bash
cd core
cargo test
cargo run --release --example demo
```

Build the app (Flutter ≥ 3.50, Rust via rustup; for iOS a Mac with Xcode). The Rust library is compiled
automatically during the build.

```bash
cd app
flutter pub get
flutter run
```

**iPhone without the App Store:** a Mac with Xcode, the iPhone on a cable, a free Apple account is enough.
In `app/` run `flutter build ios` (or `open ios/Runner.xcworkspace`), pick your own team in Xcode under
*Signing & Capabilities* and make the bundle ID unique (e.g. `app.offgrid.yourname`), then ▶ onto the iPhone.
On the iPhone, trust the developer once under *Settings → General → VPN & Device Management*. With a free
account the app runs for 7 days, then install it again. CI builds the iOS app unsigned on every change
(workflow `ios`) as a check. Keep the app open on the iPhone: in the background iPhones barely find each
other and the internet connection drops.

Emergency page for browser guests (the core as WebAssembly goes to `app/assets/guest/`;
without it the app only offers the APK):

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.92
tools/build_guest.sh
```

App tests (the radio tests need the Rust library for the host):

```bash
cd app/rust && cargo build && cd ..
flutter test
```

After changes in `app/rust/src/api/`, regenerate the Dart bindings:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

**Try Bluetooth:** start the app on two phones and choose the mode *radio* under *3 mesh*. The phones
appear to each other under *nearby*. Press *+ contact* on both and compare the fingerprint, then you can
write. With a third phone in between, the message travels through the middle device.

**Try the emergency features** (also without a second phone; it is sent as soon as someone is in range):
*!sos* → long press for an SOS, *[ trapped mode ]* for trapped mode; tabs *safe*, *people* and *locate*
(rescuer search, needs a second phone in trapped mode). Long-press the map to set a point; tap a point
to vote. Protection mode and quick wipe are under *4 me*, calculator mode and (Android) *keep relaying in the
background* under *4 me → settings*.

**Try Wi-Fi:** put both phones on the same Wi-Fi (or one opens a hotspot and the other joins), mode *radio*.
The phones appear under *nearby* with the tag *wifi*. If they don't find each other, *settings → wifi* shows
your own address; enter it on the other phone and press *connect*.

**Automatic builds (GitHub Actions):**

- *Browser version:* built on every push to `main` and published on GitHub Pages.
  Needed once: *Settings → Pages → Source: GitHub Actions*.
- *Android APK:* built on every push to `main`, replacing the one release *android*.
  Updates without uninstalling need a fixed key: run `bash tools/android_key.sh` once (it walks you through
  the three GitHub secrets), then keep that folder safe.
- *iPhone:* built on every push to `main` and started in the simulator.
- *Versions:* Rust is pinned in `rust-toolchain.toml` (rustup fetches it by itself, from Xcode too), Flutter in
  `.github/actions/setup/action.yml`. `tools/check_vulns.py` checks third-party packages for known vulnerabilities every week.

## Licence

OffGrid is free software under the **GNU General Public License, version 3 or later** ([LICENSE](LICENSE)): anyone may use,
study, change and share it. Whoever passes on a modified version must publish its source code under the same
licence. There is no warranty.

The JetBrains Mono font (SIL Open Font License), the map data (see above) and the bundled libraries have their own licences.
