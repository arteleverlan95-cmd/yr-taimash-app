#!/bin/bash
# Собирает готовое приложение «ЫР ТАЙМАШ.app» (Release, для Apple Silicon и Intel сразу)
# и кладёт его на Рабочий стол вместе с установочным образом DMG.
# Нужен установленный Xcode. Запуск: двойной щелчок по этому файлу.
set -euo pipefail
cd "$(dirname "$0")"
NAME="ЫР ТАЙМАШ"
BUILD="$(pwd)/build"
echo "Собираю «$NAME»… (1–3 минуты)"
xcodebuild -project YrTaimash.xcodeproj -scheme YrTaimash -configuration Release \
  -derivedDataPath "$BUILD" ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO build | grep -E "error|warning: .*YrTaimash|BUILD" || true
APP="$BUILD/Build/Products/Release/$NAME.app"
[ -d "$APP" ] || { echo "Сборка не удалась. Откройте проект в Xcode и нажмите Run, чтобы увидеть ошибку."; read -n1; exit 1; }
echo "Архитектуры: $(lipo -archs "$APP/Contents/MacOS/$NAME")"
rm -rf "$HOME/Desktop/$NAME.app"
ditto "$APP" "$HOME/Desktop/$NAME.app"
# DMG: приложение + ярлык «Программы» для перетаскивания
TMP="$(mktemp -d)"; ditto "$APP" "$TMP/$NAME.app"; ln -s /Applications "$TMP/Applications"
rm -f "$HOME/Desktop/YR_TAIMASH_macOS_Universal.dmg"
hdiutil create -quiet -volname "$NAME" -srcfolder "$TMP" -fs HFS+ -format UDZO -ov "$HOME/Desktop/YR_TAIMASH_macOS_Universal.dmg"
rm -rf "$TMP"
echo "Готово! На Рабочем столе: «$NAME.app» и YR_TAIMASH_macOS_Universal.dmg"
open -R "$HOME/Desktop/$NAME.app"
