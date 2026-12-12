#!/bin/bash
# Собирает установочный образ DMG: «ЫР ТАЙМАШ.app» + ярлык «Applications» для перетаскивания.
# Использование: make_dmg.sh <путь к .app> <выходной .dmg>
set -euo pipefail
APP="$1"; OUT="$2"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
NAME="ЫР ТАЙМАШ"
WORK="$(mktemp -d)"; ST="$WORK/dmg"; mkdir -p "$ST"
ditto "$APP" "$ST/$NAME.app"
ln -s /Applications "$ST/Applications"
cp "$ROOT/mac-extra/Открыть ЫР ТАЙМАШ.command" "$ST/" && chmod +x "$ST/Открыть ЫР ТАЙМАШ.command"
cp "$ROOT/docs/mac/Как установить.txt" "$ST/"
cp "$ROOT/src-tauri/icons/icon.icns" "$ST/.VolumeIcon.icns"
hdiutil create -quiet -volname "$NAME" -srcfolder "$ST" -fs HFS+ -format UDRW -ov "$WORK/rw.dmg"
MNT="$WORK/mnt"; mkdir -p "$MNT"
hdiutil attach -quiet -nobrowse -noautoopen -mountpoint "$MNT" "$WORK/rw.dmg"
if command -v SetFile >/dev/null; then SetFile -a C "$MNT" || true; SetFile -a V "$MNT/.VolumeIcon.icns" || true; fi
sync; hdiutil detach -quiet "$MNT" || hdiutil detach -force "$MNT"
rm -f "$OUT"
hdiutil convert -quiet "$WORK/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$OUT"
hdiutil verify -quiet "$OUT"
rm -rf "$WORK"
echo "DMG: $OUT ($(du -h "$OUT" | cut -f1))"
