#!/usr/bin/env bash
# Baut den Kern fuer Browser-Gaeste (core/og-web) als WebAssembly in
# app/assets/guest/. Die App liefert die Seite von dort an andere aus
# (app/lib/net/share_server.dart). Braucht: rustup target wasm32-unknown-unknown,
# wasm-bindgen-cli 0.2.92 (passend zu core/og-web/Cargo.toml).
set -euo pipefail
cd "$(dirname "$0")/.."
cargo build --manifest-path core/Cargo.toml -p og-web --release --target wasm32-unknown-unknown
wasm-bindgen --target web --no-typescript --out-dir app/assets/guest \
  core/target/wasm32-unknown-unknown/release/og_web.wasm
ls -l app/assets/guest
