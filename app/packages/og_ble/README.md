# og_ble

Bluetooth-Transport von OffGrid für iOS (Swift, CoreBluetooth) und Android (Kotlin).
Jedes Gerät ist gleichzeitig Central und Peripheral. Das Plugin bewegt nur Bytes;
Zerlegen, HELLO und Mesh macht der Rust-Kern (`core/og-core/src/link.rs`).

Kanäle: `offgrid/ble` (Befehle `start`, `stop`, `connect`, `disconnect`, `send`)
und `offgrid/ble/events` (`state`, `found`, `up`, `down`, `data`, `rssi`, `log`).
Siehe `docs/PROTOKOLL.md`, Abschnitt 6.1.1.
