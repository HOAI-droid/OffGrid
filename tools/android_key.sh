#!/usr/bin/env bash
# Fester Schluessel fuer die Android-App. Nur damit lassen sich Updates einspielen,
# ohne die alte App (samt Kontakten und Chats) zu loeschen.
#
# Einmal auf dem eigenen Rechner ausfuehren (Mac oder Linux):
#   bash tools/android_key.sh
#
# Legt den Schluessel im Ordner ~/OffGrid-Schluessel an, nie im Repo, und fuehrt
# durch das Hinterlegen bei GitHub. Den Ordner danach sicher aufbewahren: Ohne
# ihn muessen alle wieder deinstallieren, und wer ihn hat, kann Updates faelschen.
set -euo pipefail
repo="${OG_REPO:-HOAI-droid/OffGrid}"
d="${1:-$HOME/OffGrid-Schluessel}"
b64="$d/ANDROID_KEYSTORE_BASE64.txt"
pw="$d/ANDROID_KEYSTORE_PASSWORD.txt"
al="$d/ANDROID_KEY_ALIAS.txt"

if [ -e "$d" ]; then
  echo "Den Ordner $d gibt es schon. Ich nehme den Schluessel darin und lege keinen neuen an."
  [ -s "$b64" ] && [ -s "$pw" ] && [ -s "$al" ] || { echo "Er ist aber unvollstaendig. Bitte pruefen."; exit 1; }
else
  umask 077
  mkdir -p "$d"
  export OG_PASS
  OG_PASS="$(openssl rand -hex 24)"
  openssl req -x509 -newkey rsa:4096 -sha256 -days 18250 -nodes -subj "/CN=OffGrid" \
    -keyout "$d/key.pem" -out "$d/cert.pem" 2>/dev/null
  openssl pkcs12 -export -inkey "$d/key.pem" -in "$d/cert.pem" -name offgrid \
    -passout env:OG_PASS -out "$d/offgrid.p12"
  rm "$d/key.pem" "$d/cert.pem"
  openssl base64 -A -in "$d/offgrid.p12" > "$b64"
  printf '%s' "$OG_PASS" > "$pw"
  printf '%s' offgrid > "$al"
  echo "Schluessel angelegt in $d"
fi

echo
echo "Jetzt bei GitHub hinterlegen, dreimal auf dieser Seite:"
echo "  https://github.com/$repo/settings/secrets/actions/new"
for f in "$b64" "$pw" "$al"; do
  name="$(basename "$f" .txt)"
  echo
  if command -v pbcopy >/dev/null; then
    pbcopy < "$f"
    echo "Name:   $name"
    echo "Secret: liegt in der Zwischenablage, mit Cmd+V einfuegen, dann 'Add secret'."
  else
    echo "Name:   $name"
    echo "Secret: Inhalt der Datei $f"
  fi
  if [ -t 0 ]; then read -r -p "Fertig? Enter druecken ... " _; fi
done
if command -v pbcopy >/dev/null; then printf '' | pbcopy; fi
echo
echo "Fertig. Bewahre $d an einem zweiten Ort auf (z. B. Passwort-Tresor oder USB-Stick)."
