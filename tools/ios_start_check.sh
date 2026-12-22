#!/usr/bin/env bash
# Startet die App im iPhone-Simulator und prueft, dass sie nach 25 Sekunden noch
# laeuft und etwas zeichnet (nicht nur weiss). Braucht einen Mac mit Xcode.
#   tools/ios_start_check.sh app/build/ios/iphonesimulator/Runner.app ausgabe/
set -euo pipefail
app="$1"; out="$2"
id=app.offgrid.offgrid
mkdir -p "$out"
dev=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d for r, l in sorted(json.load(sys.stdin)["devices"].items()) if "iOS" in r for d in l if d["name"].startswith("iPhone")]
print(found[-1]["udid"] if found else "")')
[ -n "$dev" ] || { echo "::error::kein iPhone-Simulator vorhanden"; exit 1; }
xcrun simctl boot "$dev" 2>/dev/null || true
trap 'xcrun simctl shutdown "$dev" >/dev/null 2>&1 || true' EXIT
xcrun simctl bootstatus "$dev" -b
xcrun simctl install "$dev" "$app"
since=$(date '+%Y-%m-%d %H:%M:%S')
touch "$out/.start"
pid=$(xcrun simctl launch "$dev" "$id" | sed 's/.*: *//')
echo "gestartet, prozess $pid"
alive=true
for _ in $(seq 25); do
  sleep 1
  kill -0 "$pid" 2>/dev/null || { alive=false; break; }
done
xcrun simctl io "$dev" screenshot "$out/start.png" || true
xcrun simctl spawn "$dev" log show --start "$since" --style compact \
  --predicate 'process == "Runner"' > "$out/log.txt" 2>/dev/null || true
find ~/Library/Logs/DiagnosticReports -name 'Runner*' -newer "$out/.start" -exec cp {} "$out/" \; 2>/dev/null || true
rm -f "$out/.start"
grep -iE "unhandled exception|exception caught" -A6 "$out/log.txt" | head -40 || true
if ! $alive; then
  echo "::error::Die App ist nach dem Start abgestuerzt (Bericht im Artefakt OffGrid-ios-start)"
  tail -40 "$out/log.txt"
  exit 1
fi
# mittlere Helligkeit: ein weisses Bild heisst, dass Flutter nie gezeichnet hat
sips -s format bmp -z 32 16 "$out/start.png" --out "$out/klein.bmp" >/dev/null
light=$(python3 -c '
import sys
b = open(sys.argv[1], "rb").read()
p = b[int.from_bytes(b[10:14], "little"):]
print(sum(p) // len(p))' "$out/klein.bmp")
rm -f "$out/klein.bmp"
echo "laeuft, mittlere helligkeit $light von 255"
[ "$light" -lt 170 ] || { echo "::error::Die App zeigt nach 25 Sekunden nur ein helles Bild"; exit 1; }
