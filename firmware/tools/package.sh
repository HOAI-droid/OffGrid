#!/usr/bin/env bash
# Eine Firmware fuer Platine + Region bauen und als ein Abbild (ab 0x0) samt
# Manifest fuer die Flash-Seite (ESP Web Tools) ablegen.
#   tools/package.sh heltec_v3 EU868 out/
# Braucht: pio (PlatformIO) und firmware/data/ (tools/prepare_data.sh).
set -euo pipefail
env="$1"; region="$2"; out="$(mkdir -p "$3" && cd "$3" && pwd)"
cd "$(dirname "$0")/.."
export OG_REGION="$region"
pio run -e "$env"
pio run -e "$env" -t buildfs
b=".pio/build/$env"
core="${PLATFORMIO_CORE_DIR:-$HOME/.platformio}"
python3 "$core/packages/tool-esptoolpy/esptool.py" --chip esp32s3 merge_bin \
  -o "$out/offgrid-lora-$env-$region.bin" --flash_mode dio --flash_size 8MB \
  0x0 "$b/bootloader.bin" 0x8000 "$b/partitions.bin" \
  0xe000 "$core/packages/framework-arduinoespressif32/tools/partitions/boot_app0.bin" \
  0x10000 "$b/firmware.bin" 0x310000 "$b/littlefs.bin"
cat > "$out/manifest-$env-$region.json" <<JSON
{
  "name": "OffGrid LoRa ($env, $region)",
  "version": "${GITHUB_SHA:-lokal}",
  "new_install_prompt_erase": true,
  "builds": [
    { "chipFamily": "ESP32-S3", "parts": [{ "path": "offgrid-lora-$env-$region.bin", "offset": 0 }] }
  ]
}
JSON
ls -l "$out/offgrid-lora-$env-$region.bin"
