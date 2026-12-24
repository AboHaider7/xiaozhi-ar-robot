#!/usr/bin/env bash
# Build this firmware on a machine that already has ESP-IDF installed.
#   IDF_PATH must be set; run from the repo root.
#   WORK=/tmp/xz-work by default, override with WORK=...
#
# Re-running is safe: the upstream checkout and the overlay are only recreated when the
# pinned commit changes, so a second run continues an interrupted build instead of
# starting over.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${WORK:-/tmp/xz-work}"

read_lock() {
  python3 -c "import json;print(json.load(open('$ROOT/upstream.lock.json'))['$1'])"
}

BOARD="$(read_lock board)"
COMMIT="$(read_lock upstream_commit)"
LANG_CODE="$(read_lock language)"
WAKE="$(read_lock wake_word)"
UPSTREAM="$(read_lock upstream_repo)"

mkdir -p "$WORK"

if [ -f "$WORK/.overlay-applied" ] && [ "$(cat "$WORK/.overlay-applied")" = "$COMMIT" ]; then
  echo "== $WORK already carries the overlay for $COMMIT, reusing it"
else
  echo "== upstream $COMMIT into $WORK"
  if [ ! -d "$WORK/.git" ]; then
    git clone --depth 1 "$UPSTREAM" "$WORK"
  fi
  git -C "$WORK" fetch -q --depth 1 origin "$COMMIT"
  git -C "$WORK" checkout -q FETCH_HEAD
  git -C "$WORK" reset -q --hard FETCH_HEAD
  git -C "$WORK" clean -qfd -e build -e sdkconfig

  echo "== applying overlay"
  for p in "$ROOT"/overlay/patches/*.patch; do
    echo "   $(basename "$p")"
    git -C "$WORK" apply --whitespace=nowarn "$p"
  done
  echo "$COMMIT" > "$WORK/.overlay-applied"
fi

echo "== building"
cd "$WORK"
python3 scripts/build.py "$BOARD" --language "$LANG_CODE" --wake-word "$WAKE"

echo "== packaging"
mkdir -p "$ROOT/dist"
cp build/xiaozhi.bin "$ROOT/dist/xiaozhi-app.bin"
python3 -m esptool --chip esp32s3 merge-bin -o "$ROOT/dist/xiaozhi-full.bin" \
  --flash-mode dio --flash-freq 80m --flash-size 16MB \
  0x0 build/bootloader/bootloader.bin \
  0x8000 build/partition_table/partition-table.bin \
  0xd000 build/ota_data_initial.bin \
  0x20000 build/xiaozhi.bin \
  0x800000 build/configured_assets.bin
( cd "$ROOT/dist" && sha256sum xiaozhi-app.bin xiaozhi-full.bin > SHA256SUMS.txt && cat SHA256SUMS.txt )
echo "== done: $ROOT/dist"
