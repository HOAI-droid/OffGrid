<p align="center">
  <img src="docs/img/banner.png" alt="OffGrid – messagerie sans réseau" width="100%">
</p>

<p align="center">
  <a href="README.md">Deutsch</a> · <a href="README.en.md">English</a> · <a href="README.es.md">Español</a> · <b>Français</b> · <a href="README.pt.md">Português</a> · <a href="README.tr.md">Türkçe</a>
</p>

<p align="center">
  <b>Écrire quand il n'y a pas de réseau.</b><br>
  De téléphone à téléphone par Bluetooth, wifi et LoRa – chiffré, à travers de nombreux appareils.
</p>

<p align="center">
  <a href="https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk"><b>⬇&nbsp;APK Android</b></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa"><b>⬇&nbsp;IPA iPhone</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/"><b>Essayer dans le navigateur</b></a>
  &nbsp;·&nbsp;
  <a href="https://hoai-droid.github.io/OffGrid/flash/">Installer sur un module LoRa</a>
  &nbsp;·&nbsp;
  <a href="docs/PROTOKOLL.md">Protocole (allemand)</a>
  &nbsp;·&nbsp;
  <a href="#feuille-de-route">Feuille de route</a>
</p>

> **État :** développement précoce. Pour Android, un APK de test est disponible via le lien de
> téléchargement (construit automatiquement à chaque version, pas encore essayé sur de vrais
> appareils). La version navigateur utilise le vrai cœur et se connecte en bluetooth à un téléphone OffGrid ou un module LoRa (Chrome/Edge). Pour l’iPhone, une IPA
> non signée à signer soi-même (voir ci-dessous) ; TestFlight suivra.


## Télécharger et installer

| Appareil | Fichier |
|---|---|
| Android (Android 7 ou plus) | [**OffGrid.apk**](https://github.com/HOAI-droid/OffGrid/releases/latest/download/OffGrid.apk) |
| iPhone (iOS 15 ou plus) | [**OffGrid-iOS.ipa**](https://github.com/HOAI-droid/OffGrid/releases/download/ios/OffGrid-iOS.ipa) (non signé) |

GitHub recompile les deux fichiers à chaque changement. Ce sont des versions de test, pas pour une vraie urgence.

**Android**
1. Ouvrir sur le téléphone le lien vers `OffGrid.apk` et télécharger le fichier.
2. Toucher le fichier. Si Android demande « installer des applis inconnues », l’autoriser pour le
   navigateur (ou l’appli Fichiers), revenir, « Installer ».
3. Si Google Play Protect avertit (« appli inconnue ») : « Installer quand même ».
4. Ouvrir l’appli, saisir un nom, autoriser Bluetooth, la localisation (nécessaire pour la recherche Bluetooth) et les notifications.
5. Mise à jour : installer le nouvel APK de la même façon. Si Android indique « Application non
   installée » (autre clé), désinstaller d’abord l’ancienne : contacts et discussions sont perdus.
   **Décembre 2026 :** nouveau format radio. Mettez à jour tous les téléphones et reflashez les modules LoRa. Anciennes et
   nouvelles versions ne se comprennent que pour les appels d’urgence et « Je suis en sécurité », pas pour les messages normaux.

**iPhone** (sans App Store ; Apple ne l’autorise qu’avec sa propre signature)
1. Installer [Sideloadly](https://sideloadly.io) sur un PC ou un Mac (Windows : aussi iTunes et iCloud
   depuis apple.com, pas depuis le Microsoft Store).
2. Télécharger `OffGrid-iOS.ipa`, brancher l’iPhone par câble, toucher « Faire confiance » sur l’iPhone.
3. Glisser l’IPA dans Sideloadly, saisir un identifiant Apple (un gratuit suffit ; idéalement un compte
   à part), « Start ». L’appli est signée avec cet identifiant et installée sur l’iPhone.
4. Sur l’iPhone : *Réglages → Général → VPN et gestion de l’appareil* → identifiant → « Faire confiance ».
   À partir d’iOS 16, activer aussi *Réglages → Confidentialité et sécurité → Mode développeur* (redémarrage).
5. Ouvrir l’appli, autoriser Bluetooth et notifications. La laisser ouverte : en arrière-plan, les iPhone se trouvent à peine.
6. Avec un identifiant gratuit, l’appli fonctionne **7 jours** ; ensuite refaire l’étape 3 (les données restent).
   Avec un Mac et Xcode, on peut aussi la compiler soi-même (voir « Pour les développeurs »).

---

## De quoi s'agit-il ?

**OffGrid** est une messagerie pour les lieux et les moments sans réseau mobile : festivals,
randonnée, camping, panne de courant, catastrophe.

- **Sans réseau :** les téléphones se parlent directement, par Bluetooth et wifi.
  LoRa suivra avec de petits modules radio, pour une portée de plusieurs kilomètres.
- **Maillage (mesh) :** si le destinataire est trop loin, d'autres téléphones OffGrid relaient le
  message. Ils ne peuvent pas le lire.
- **Patient :** si le destinataire n'est pas joignable, le message reste jusqu'à 24 h dans le réseau
  et arrive dès qu'un chemin s'ouvre.
- **Chiffré de bout en bout :** X25519 + ChaCha20-Poly1305, signatures Ed25519.
  Les contacts sont confirmés en personne par empreinte.
- **Messages minuscules :** un codec de texte maison économise environ 60 % des octets. Stickers et
  logos de profil sont intégrés à chaque app et coûtent 1 ou 2 octets.
- **Conçu pour l'urgence :** SOS avec position, mode coincé qui envoie des signes de vie pendant des
  jours, mode recherche pour les secours, « je suis en sécurité » et recherche de personnes, une carte
  de situation partagée (eau, danger, point de rassemblement …) et des phrases d'urgence toutes prêtes,
  que chacun lit dans sa langue.
- **Protection des personnes en danger :** émettre discrètement ou de façon invisible, tout effacer
  d'un geste, déguiser l'app en calculatrice.
- **Partager sans internet :** un téléphone distribue l'app par son propre wifi ; qui ne peut pas
  l'installer participe depuis le navigateur.
- **Tout en ASCII :** l'interface est faite de texte animé, comme un terminal, mais en couleurs.

## Captures d'écran

Vrais écrans de l'app (générés automatiquement par les tests ; l'app était en allemand) :

| Discussions | Discussion | Sondage, rendez-vous | Photo en ASCII |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/chats.png" width="190"> | <img src="app/test/goldens/chat.png" width="190"> | <img src="app/test/goldens/attach_poll.png" width="190"> | <img src="app/test/goldens/attach.png" width="190"> |

| SOS | Je suis en sécurité | Recherche de personnes | Phrases d'urgence |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/sos.png" width="190"> | <img src="app/test/goldens/safe.png" width="190"> | <img src="app/test/goldens/people.png" width="190"> | <img src="app/test/goldens/phrases.png" width="190"> |

| Carte | Carte (ville) | Carte de situation | Moi | Réglages |
|:---:|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/map_europe.png" width="190"> | <img src="app/test/goldens/map_city.png" width="190"> | <img src="app/test/goldens/map_points.png" width="190"> | <img src="app/test/goldens/me.png" width="190"> | <img src="app/test/goldens/settings.png" width="190"> |

| Coincé | Recherche de secours | Protection | Mode calculatrice |
|:---:|:---:|:---:|:---:|
| <img src="app/test/goldens/buried.png" width="190"> | <img src="app/test/goldens/search.png" width="190"> | <img src="app/test/goldens/protect.png" width="190"> | <img src="app/test/goldens/calc.png" width="190"> |

## Ce qui est déjà là

**Cœur (Rust, `core/og-core`)**
- ✅ Identité : paire de clés, pseudo `nom#7f3a`, empreinte, logo de profil en 2 octets
- ✅ Chiffrement avec une clé qui change chaque jour ; l'expéditeur reste caché aux relais
- ✅ Maillage : inondation contrôlée, routes apprises, nouvel essai en cas de perte
- ✅ Résistant à la charge : la portée augmente à chaque nouvel essai (7 → 11 → 15 sauts), et au-delà sur
  les routes apprises ; les SOS passent en priorité dans la file ; frein d'envoi par voisin contre les
  téléphones qui inondent le réseau
- ✅ Protection dans le cœur : relayer, accuser réception et répondre aux recherches se désactivent séparément
- ✅ Signalements « trouvé », carte de situation avec points et votes qui restent plus de 24 h dans le réseau
- ✅ Accusés : *distribué* et *lu*
- ✅ Stockage et relais jusqu'à 24 h, synchronisation lors des rencontres (filtre de Bloom)
- ✅ Gros contenus (photos, voix) découpés en fragments ; seuls les morceaux manquants sont renvoyés
- ✅ SOS signé pour tous, traceroute
- ✅ « Je suis en sécurité » signé pour tous, recherche de personnes par nom avec réponses freinées
- ✅ Contenus : texte, statut, sticker, position, rendez-vous, contact, sondage, capteur, image, voix, profil
- ✅ Codec de texte `og-pack` (mélange de contextes, environ 3,1 bits par caractère)
- ✅ Photo → ASCII avec un codec d'image maison (64 caractères de large en couleur : souvent moins de 1 ko)
- ✅ Couche de liaison Bluetooth : découpage en paquets BLE, HELLO avec profil ;
  marqueur d'urgence dans le nom annoncé (tout téléphone proche contacte les personnes coincées)
- ✅ `og-web` : cœur allégé pour les invités du navigateur (WebAssembly, sans threads, ~190 ko compressé)
- ✅ Simulateur pour réseaux à nombreux nœuds, test de charge `cargo run --release --example load`

**App (Flutter, iOS et Android)**
- ✅ Moteur ASCII : couches de texte animées, effet de déchiffrement, scanlines, couleurs d'accent
- ✅ Configuration : langue, nom et (facultatif) une carte hors ligne de ta région
- ✅ Discussions avec accusés `~ > >> >>>`, compteur d'octets pendant la saisie, accusés de lecture désactivables
- ✅ 36 stickers animés, 12 logos de profil animés
- ✅ **Bluetooth de téléphone à téléphone :** trouver les appareils proches, ajouter un contact par
  empreinte, faire relayer ses messages par d'autres téléphones
- ✅ **Pièces jointes :** position, rendez-vous avec heure, sondages avec vote, capteurs (batterie,
  pression, altitude), photo en points ou en ASCII (48–96 caractères, couleur, contraste et luminosité
  réglables), messages vocaux avec Codec2 (150 octets par seconde)
- ✅ **Phrases d'urgence :** phrases prêtes comme « nous sommes 4 », « besoin d'eau », « route coupée »
  (sous `+` → `! urgence`). Chacune coûte 1 octet et le destinataire la lit dans **sa** langue
- ✅ **SOS :** appui long, choix du type, envoyé signé avec position GPS à tous ; les destinataires voient
  une barre rouge avec distance et direction
- ✅ **Mode coincé :** l'écran devient noir et n'affiche que l'essentiel. Le téléphone s'annonce en Bluetooth
  avec parcimonie, avec un marqueur d'urgence que tout téléphone OffGrid proche reconnaît et contacte
  aussitôt. Le SOS se répète, d'abord toutes les 10, puis toutes les 30 minutes. L'app estime l'autonomie de
  la batterie (d'abord estimée, puis mesurée) et donne de courts conseils comme « frapper plutôt que crier »
- ✅ **Recherche de secours** (urgence → *localiser*) : téléphones coincés à proximité selon la force du
  signal, lissée, avec historique et « plus chaud / plus froid » comme un détecteur de victimes d'avalanche,
  bip en option. Plusieurs personnes coincées affichées séparément, avec nom et SOS. Les autres secouristes
  voient « trouvé »
- ✅ **Carte de situation :** appui long sur la carte pour poser un point : eau, nourriture, abri, médecin,
  électricité, réseau, point de rassemblement, danger, bloqué, feu, inondation, effondrement (16 octets).
  D'autres confirment par « c'est vrai » ou « plus vrai » ; la carte affiche « confirmé par 7 · dernier il y a
  40 min », les points anciens ou contestés pâlissent, les dangers ont une zone en pointillés
- ✅ **Mode protégé** (sous *moi*) : normal, discret (ne s'annonce pas, relaie toujours) ou invisible
  (réception seule). En option « visible brièvement toutes les 60 s » sous un nom aléatoire, pour que deux
  téléphones discrets se trouvent. Effacement rapide par appui long ou en secouant 5 fois
- ✅ **Mode calculatrice :** l'app ressemble à une calculatrice ordinaire (qui calcule vraiment) et continue
  d'émettre en dessous. Retour uniquement avec ton propre code et `=` ; la calculatrice reste même après un
  redémarrage
- ✅ **Continuer à relayer en arrière-plan (Android) :** un service au premier plan avec une notification
  permanente et silencieuse (« relais en arrière-plan · 3 à proximité ») garde le maillage et le mode coincé
  actifs, même app fermée
- ✅ **Je suis en sécurité / recherche de personnes :** état (en sécurité, légèrement blessé, abri …), nombre
  de personnes et, si tu veux, une position approximative (~1 km), ouvertement pour tous. Les autres te
  trouvent par ton nom, même des jours plus tard : les téléphones qui connaissent ton message répondent à la
  recherche. Si quelqu'un te cherche, une barre jaune apparaît ; un appui et la réponse part
- ✅ **Carte hors ligne :** carte de base intégrée (côtes, frontières, régions, fleuves, ~7 300 lieux), zoomable ;
  montre ta position, les positions partagées, les rendez-vous et les SOS. Un appui sur une bulle de position ou de
  rendez-vous mène directement à la carte
- ✅ **Cartes hors ligne à télécharger :** l'app détecte où tu es (p. ex. Darmstadt → Hesse → Allemagne → Europe)
  et propose des niveaux : les environs avec bâtiments, noms de rues, magasins et arrêts (~11 Mo), la région, ton
  propre pays avec toutes les rues (Allemagne ~97 Mo sur le téléphone, ~245 Mo à charger), les autres pays en grossier
  ou en détail. Avec légende. Source OpenStreetMap via OpenFreeMap, seulement en wifi (données mobiles par un
  interrupteur), reprise possible.
  Les cartes chargées passent aux téléphones proches par wifi ou point d'accès (pas par Bluetooth : trop grandes)
- ✅ **Recherche sur la carte sans réseau :** lieux, rues et points comme « pharmacie » dans les cartes téléchargées ; « à proximité »
  liste hôpital, pharmacie, eau potable, toilettes et plus avec la distance. Un résultat s'envoie à un contact d'un geste
- ✅ **Partager sa position un moment :** de 15 min à 8 h avec un contact ou un groupe, même téléphone en poche.
  Les autres ne voient que la dernière position sur la carte, jamais un trajet. S'arrête tout seul ou d'un geste
- ✅ **Wifi de téléphone à téléphone :** sur le même wifi ou point d'accès, les téléphones se trouvent tout
  seuls (Bonjour), sinon on saisit l'adresse. Photos et voix y passent en une fraction de seconde ;
  Bluetooth et wifi fonctionnent en même temps
- ✅ **Wifi sans réseau commun :** sans routeur ni point d'accès, les téléphones se connectent directement en wifi :
  Android avec Wi-Fi Aware (sinon Wi-Fi Direct), iPhone avec Multipeer. *3 maillage* affiche alors *wifi direct*
- ✅ **Modules radio LoRa** (Heltec V3, XIAO ESP32S3 + Wio-SX1262) : firmware propre, installé depuis le navigateur en choisissant le pays
  ([page d'installation](https://hoai-droid.github.io/OffGrid/flash/)). Les téléphones s'y connectent en Bluetooth, les messages parcourent des kilomètres en LoRa.
  Seul, le module sert de relais. Et un **wifi d'urgence** ouvert : qui s'y connecte reçoit la page d'urgence, sans app
- ✅ **Utiliser aussi les radios Meshtastic :** une radio Meshtastic existante s'associe dans *réglages → LoRa & Meshtastic*. SOS,
  « je suis en sécurité », recherche de personnes et messages courts passent alors aussi par le réseau Meshtastic,
  dans un canal à part nommé « OffGrid », freinés et sans photos pour ménager l'autre réseau. MeshCore suivra
- ✅ **Partager l'app sans internet :** le téléphone lance son propre wifi et affiche deux QR codes (wifi et
  adresse). Les Android y téléchargent l'app complète. Les iPhone et tous les autres participent tout de suite
  dans le navigateur : une page d'urgence légère (~250 ko) avec messages, phrases d'urgence, SOS,
  « je suis en sécurité » et recherche de personnes. Le navigateur est un nœud à part entière du maillage
- ✅ **Version navigateur** (vrai cœur Rust en WebAssembly). Avec **Web Bluetooth** (Chrome/Edge sur Android, Windows,
  macOS, Linux), le navigateur se connecte à un téléphone OffGrid ou un module LoRa proche et devient un nœud
  complet du maillage. Safari/iPhone et Firefox n'ont pas Web Bluetooth ; le wifi d'un téléphone OffGrid aide alors. Essayer :
  [hoai-droid.github.io/OffGrid](https://hoai-droid.github.io/OffGrid/)
- ✅ **Six langues :** Deutsch, English, Español, Français, Português, Türkçe. L'app prend la langue du
  téléphone (sinon l'anglais) ; on la change à la configuration ou dans les *réglages*. SOS et accusés circulent sous
  forme de codes, chacun les lit dans sa langue
- ✅ Pas de mode démo : jamais de contacts ni d'appels SOS inventés. Si la radio ne peut pas envoyer
  (bluetooth désactivé, pas d'autorisation, navigateur), une barre rouge en haut de chaque page dit pourquoi,
  avec un bouton pour y remédier. Un SOS sans connexion indique « en attente de connexion » et part dès
  qu'un appareil est à portée
- ✅ Clés dans le trousseau (Keychain/Keystore), contacts et discussions enregistrés chiffrés ; on peut supprimer et bloquer des contacts
- ✅ **Contact par lien ou code QR :** pas besoin de se rencontrer. Envoie ton lien par une autre app ou fais scanner le code,
  puis écrivez-vous. Un nouveau lien annule les anciens
- ✅ **Dans le chat :** répondre avec citation, copier, supprimer, chercher dans tous les chats, couper le son,
  messages qui s'effacent tout seuls (1 heure, 1 jour, 1 semaine)
- ✅ **Changer de téléphone :** fichier de sauvegarde chiffré par mot de passe (nom, contacts, groupes, chats)

## Feuille de route

1. ✅ Cœur Rust avec tests et simulateur de maillage
2. ✅ Squelette de l'app Flutter avec moteur ASCII, écrans, mode simulation
3. ✅ Bluetooth de téléphone à téléphone (iOS et Android) – *test sur de vrais appareils à faire*
4. ⏳ Maillage Bluetooth au quotidien : fonctionnement en arrière-plan ✅ (service au premier plan Android), batterie, nombreux appareils
5. ✅ Wifi de téléphone à téléphone (même réseau ou point d'accès) – wifi sans réseau commun ✅ (Wi-Fi Aware/Direct, Multipeer) – paquets de cartes ✅
6. ✅ Tous les types de contenu dans l'app : photo → ASCII, messages vocaux, sondages, capteurs, SOS, carte avec GPS
   et plans de rues à télécharger ✅
7. ⏳ Première version de test : APK Android ✅ → [Télécharger](https://github.com/HOAI-droid/OffGrid/releases/latest),
   IPA iPhone ✅ à signer soi-même (Sideloadly), TestFlight à suivre
8. ✅ **Compagnon LoRa** (Heltec V3, XIAO ESP32S3 + Wio-SX1262) : firmware avec choix du pays à l'installation, relais, wifi d'urgence ouvert avec
   la page d'urgence (comme le wifi d'un hôtel) – *pas encore testé sur du vrai matériel ; stockage sur le module et profils radio à suivre*
9. ✅ **Mode coincé :** après un SOS, le téléphone envoie des signes de vie pendant des jours, avec parcimonie
   (*mesures de batterie sur de vrais appareils à suivre*)
10. ✅ **Recherche de secours :** force du signal des téléphones en SOS à proximité, « plus chaud – plus froid » comme un détecteur d'avalanche
    (*calibrer la distance sur de vrais appareils*)
11. ✅ **Mode protégé** (normal / discret / invisible, visible brièvement, effacement rapide, mode calculatrice)
12. ✅ **Carte de situation :** points avec votes, expirent selon le type
13. ✅ **Résistance à la charge :** dans le simulateur, 99,8–100 % des messages arrivent avec 100 téléphones (avant ~60 %) ;
    les SOS traversent un embouteillage 7 fois plus vite

Plus tard : radios (UV-K5) et récepteurs (ATS-20+) comme voie d'urgence, groupes.

## Comment ça marche

```
  App (Flutter, ASCII)          ┐
  ─────────────────────────────  │  sur chaque téléphone
  og-core (Rust)                 │
    contenus · og-pack · crypto  │
    maillage : relayer, retenir  │
  ─────────────────────────────  ┘
  Transports :  Bluetooth · wifi · LoRa · radio
```

Un message coûte **34 octets de gestion** sur les ondes, plus le contenu. Une phrase typique fait 15–40 octets
une fois compactée. Les détails sont dans [`docs/PROTOKOLL.md`](docs/PROTOKOLL.md) (en allemand).

## Pour les développeurs

| Dossier | Contenu |
|---|---|
| `docs/PROTOKOLL.md` | Ébauche du protocole OGP v0.1 (formats, crypto, radio, cartes), en allemand |
| `core/` | Cœur Rust : identité, crypto, maillage, contenus, codec de texte, couche de liaison BLE, simulateur |
| `firmware/` | Compagnon LoRa (C++, PlatformIO) : Bluetooth ↔ LoRa, relais, wifi d'urgence, page d'installation avec choix du pays |
| `app/` | App Flutter (iOS d'abord, Android) |
| `app/rust/` | Pont app ↔ cœur (`flutter_rust_bridge`) : vrai nœud radio |
| `app/packages/og_ble/` | Bluetooth pour iOS (Swift, CoreBluetooth) et Android (Kotlin), service au premier plan Android, wifi direct (Wi-Fi Aware/Direct, Multipeer) |
| `app/lib/net/` | Wifi de téléphone à téléphone (TCP + Bonjour), combiné avec Bluetooth |
| `.github/workflows/` | APK Android en release, version navigateur sur GitHub Pages |

La carte de base intégrée provient de [Natural Earth](https://www.naturalearthdata.com) (domaine public) ;
on la reconstruit avec `tools/build_basemap.py`.
Paquets de cartes : données © contributeurs [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL), tuiles d’[OpenFreeMap](https://openfreemap.org).
Les messages vocaux utilisent la bibliothèque Rust [`codec2`](https://crates.io/crates/codec2) (LGPL-2.1).

Tester le cœur :

```bash
cd core
cargo test
cargo run --release --example demo
```

Construire l'app (Flutter ≥ 3.50, Rust via rustup ; pour iOS un Mac avec Xcode). La bibliothèque Rust est
compilée automatiquement.

```bash
cd app
flutter pub get
flutter run
```

**iPhone sans App Store :** un Mac avec Xcode, l’iPhone branché par câble, un compte Apple gratuit suffit.
Dans `app/`, lancer `flutter build ios` (ou `open ios/Runner.xcworkspace`), choisir son équipe dans Xcode
sous *Signing & Capabilities* et rendre le bundle ID unique (p. ex. `app.offgrid.tonnom`), puis ▶ vers
l’iPhone. Sur l’iPhone, faire confiance une fois au développeur dans *Réglages → Général → VPN et gestion de
l’appareil*. Avec un compte gratuit, l’app fonctionne 7 jours, puis il faut la réinstaller. La CI compile
l’app iOS sans signature à chaque changement (workflow `ios`) pour vérifier. Laisser l’app ouverte sur
l’iPhone : en arrière-plan, les iPhone se trouvent à peine et la connexion internet tombe.

Page d'urgence pour les invités du navigateur (le cœur en WebAssembly va dans `app/assets/guest/` ;
sans lui, l'app ne propose que l'APK) :

```bash
rustup target add wasm32-unknown-unknown
cargo install wasm-bindgen-cli --version 0.2.92
tools/build_guest.sh
```

Tests de l'app (les tests radio ont besoin de la bibliothèque Rust pour l'ordinateur) :

```bash
cd app/rust && cargo build && cd ..
flutter test
```

Après des changements dans `app/rust/src/api/`, régénérer les liaisons Dart :

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

**Essayer le Bluetooth :** lance l'app sur deux téléphones et choisis le mode *radio* sous *3 maillage*. Les
téléphones apparaissent l'un chez l'autre sous *à proximité*. Appuie sur *+ contact* sur les deux et compare
l'empreinte, puis vous pouvez écrire. Avec un troisième téléphone entre les deux, le message passe par celui
du milieu.

**Essayer les fonctions d'urgence** (aussi sans second téléphone ; l'envoi se fait dès qu'un appareil est à portée) :
*!sos* → appui long pour un SOS, *[ mode coincé ]* pour le mode coincé ; onglets *sécurité*, *personnes* et
*localiser* (recherche de secours, nécessite un second téléphone en mode coincé). Appui long sur la carte pour
poser un point ; appuie sur un point pour voter. Le mode protégé et l'effacement rapide sont sous
*4 moi* ; le mode calculatrice et (Android) *continuer à relayer en arrière-plan* sous *4 moi → réglages*.

**Essayer le wifi :** mets les deux téléphones sur le même wifi (ou l'un ouvre un point d'accès et l'autre s'y
connecte), mode *radio*. Les téléphones apparaissent sous *à proximité* avec la mention *wifi*. S'ils ne se
trouvent pas, *réglages → wifi* affiche ta propre adresse ; saisis-la sur l'autre téléphone et appuie sur *connecter*.

**Constructions automatiques (GitHub Actions) :**

- *Version navigateur :* construite à chaque push sur `main` et publiée sur GitHub Pages.
  Une seule fois : *Settings → Pages → Source: GitHub Actions*.
- *APK Android :* construit à chaque push sur `main`, il remplace l'unique release *android*.
  Pour mettre à jour sans désinstaller, il faut une clé fixe : lance une fois `bash tools/android_key.sh`
  (il te guide pour les trois secrets GitHub), puis garde ce dossier en lieu sûr.
- *iPhone :* construit à chaque push sur `main` et démarré dans le simulateur.
- *Versions :* Rust est fixé dans `rust-toolchain.toml` (rustup la télécharge tout seul, aussi depuis Xcode), Flutter dans
  `.github/actions/setup/action.yml`. `tools/check_vulns.py` cherche chaque semaine les failles connues des paquets externes.

## Licence

OffGrid est un logiciel libre sous **GNU General Public License, version 3 ou ultérieure** ([LICENSE](LICENSE)) : chacun peut
l'utiliser, l'étudier, le modifier et le partager. Qui diffuse une version modifiée doit aussi publier son code source
sous la même licence. Il n'y a aucune garantie.

La police JetBrains Mono (SIL Open Font License), les données cartographiques (voir plus haut) et les bibliothèques incluses ont leurs propres licences.
