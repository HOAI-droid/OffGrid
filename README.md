# OffGrid

Messenger ohne Mobilfunknetz: Handy zu Handy über Bluetooth und WLAN, später LoRa
über gekoppelte Funkmodule (Heltec V3, XIAO ESP32-S3 + SX1262). Multihop-Mesh,
Ende-zu-Ende-verschlüsselt, Nachrichten bleiben bis zu 24 h im Netz, bis sie
zugestellt sind. Oberfläche komplett im ASCII-Stil.

| Ordner | Inhalt |
|---|---|
| `docs/PROTOKOLL.md` | Protokoll-Entwurf OGP v0.1 (Formate, Krypto, Funk, Karten) |
| `core/` | Rust-Kern: Identität, Krypto, Mesh, Nachrichtenformate, Text-Codec, Simulator |
| `app/` | Flutter-App (iOS zuerst, Android): ASCII-Oberfläche, Rust-Kern über `flutter_rust_bridge` |
| `app/rust/` | Brücke App ↔ Kern (Demo-Mesh mit simulierten Kontakten) |

## Kern bauen und testen

```bash
cd core
cargo test
cargo run --release --example demo
```

## App starten

Voraussetzungen: Flutter ≥ 3.50, Rust (stable). Für iOS: Mac mit Xcode.
Die Rust-Bibliothek wird beim Bauen automatisch mitkompiliert (cargokit).

```bash
cd app
flutter pub get
flutter run            # iPhone/Simulator oder Android-Gerät
flutter test           # Widget-Tests + Screenshots (test/goldens)
```

Nach Änderungen an `app/rust/src/api/` die Dart-Bindungen neu erzeugen:

```bash
cargo install flutter_rust_bridge_codegen --version 2.13.0
cd app && flutter_rust_bridge_codegen generate
```

Im Moment läuft der Funk simuliert: Das Demo-Mesh (`ich – ben – anna`,
`ich – cara – camp`) nutzt echte Verschlüsselung, Kompression, Weiterleitung
und Quittungen aus `og-core`; die Kontakte antworten automatisch.

## Fahrplan

1. ✅ Rust-Kern mit Tests und Mesh-Simulator
2. ✅ Flutter-App-Gerüst mit ASCII-Engine, Screens aus dem Prototyp, Simulationsmodus
3. Bluetooth Handy zu Handy (zuerst iOS)
4. Multihop + Speichern und Weiterleiten über Bluetooth
5. WLAN: Fotos, Sprache, Kartenpakete von Handy zu Handy
6. Alle Inhaltstypen (Foto→ASCII, Codec2, Sticker, Umfrage, Sensoren, SOS)
7. Beta (TestFlight / Play)
8. Firmware für LoRa-Begleiter
