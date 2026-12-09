#!/usr/bin/env bash
# Notfall-Seite fuer das Notfall-WLAN des Moduls nach firmware/data/ legen
# (wird als LittleFS-Abbild aufgespielt: pio run -t uploadfs).
# Braucht: tools/build_guest.sh (Kern als WebAssembly) und die Texte aller
# Sprachen (app/test/guest_strings_test.dart mit OG_GUEST_STRINGS).
set -euo pipefail
cd "$(dirname "$0")/../.."
g=app/assets/guest
d=firmware/data
mkdir -p "$d"
if [ ! -f "$g/og_web_bg.wasm" ]; then
  tools/build_guest.sh
fi
if [ ! -f "$d/strings.js" ]; then
  (cd app && OG_GUEST_STRINGS="$PWD/../$d/strings.js" flutter test test/guest_strings_test.dart)
fi
cp "$g/og_web.js" "$g/og_web_bg.wasm" "$d/"
sed 's|<!--OG_STRINGS-->|<script src="strings.js"></script>|' "$g/index.html" > "$d/index.html"
ls -l "$d"
