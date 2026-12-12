#!/bin/bash
# Полная проверка готового DMG на Mac: установка из образа, обычный запуск, самотест игры,
# закрытие, удаление и переустановка, повторный запуск с проверкой сохранённых данных.
# Использование: test_dmg.sh <.dmg> <название проверки> [rosetta]
set -uo pipefail
DMG="$1"; LABEL="$2"; MODE="${3:-native}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
ID="kg.rtmash.game"; APPNAME="ЫР ТАЙМАШ.app"; APP="/Applications/$APPNAME"
REPORT="${REPORT_MD:-$PWD/test-report.md}"; SHOTS="${SHOTS_DIR:-$PWD/shots}"; mkdir -p "$SHOTS"
SLUG="$(echo "$LABEL" | tr -c 'A-Za-z0-9' '_')"
FAIL=0
RUN=(); [ "$MODE" = "rosetta" ] && RUN=(arch -x86_64)
note(){ echo "$1"; echo "$1" >> "$REPORT"; }
wipe(){ rm -rf ~/Library/WebKit/$ID ~/Library/Caches/$ID ~/Library/HTTPStorages/$ID ~/Library/HTTPStorages/$ID.binarycookies \
  "$HOME/Library/Application Support/$ID" "$HOME/Library/Saved Application State/$ID.savedState"; }
install(){ local m; m="$(mktemp -d)"; hdiutil attach -quiet -nobrowse -readonly -mountpoint "$m" "$DMG" || return 1
  rm -rf "$APP"; ditto "$m/$APPNAME" "$APP"; local rc=$?; hdiutil detach -quiet "$m" || hdiutil detach -force "$m"; return $rc; }
with_timeout(){ perl -e 'my $t=shift; my $p=fork; if(!$p){exec @ARGV} $SIG{ALRM}=sub{kill 9,$p; exit 124}; alarm $t; waitpid $p,0; exit($?>>8)' "$@"; }
phase(){ local p=$1 title=$2 out; out="$(mktemp)"
  ( sleep 16; screencapture -x "$SHOTS/${SLUG}_phase$p.png" ) &
  RTMASH_SELFTEST=$p RTMASH_SELFTEST_OUT="$out" with_timeout 240 "${RUN[@]}" "$APP/Contents/MacOS/rtmash" >/dev/null 2>&1
  local rc=$?; wait
  python3 "$ROOT/scripts/selftest_check.py" "$out" "$LABEL — $title" "$REPORT" || FAIL=1
  [ $rc -eq 0 ] || { note "- ❌ приложение завершилось с кодом $rc"; FAIL=1; }
  pgrep -x rtmash >/dev/null && { note "- ❌ приложение не закрылось"; FAIL=1; pkill -9 -x rtmash; } || note "- ✅ приложение закрылось само после проверки"
  echo >> "$REPORT"; }

echo "## $LABEL" >> "$REPORT"
note "- Mac: $(sw_vers -productName) $(sw_vers -productVersion), процессор $(uname -m)$([ "$MODE" = rosetta ] && echo ', запуск через Rosetta 2 (как на Intel)')"
pkill -9 -x rtmash 2>/dev/null; wipe
install && note "- ✅ установка: образ открыт, приложение скопировано в «Программы» (Applications)" || { note "- ❌ не удалось установить из DMG"; exit 1; }
note "- Архитектура: \`$(lipo -archs "$APP/Contents/MacOS/rtmash")\`, минимальная macOS: \`$(/usr/libexec/PlistBuddy -c 'Print :LSMinimumSystemVersion' "$APP/Contents/Info.plist")\`, имя: \`$(/usr/libexec/PlistBuddy -c 'Print :CFBundleName' "$APP/Contents/Info.plist")\`"
codesign --verify --deep --strict "$APP" 2>/dev/null && note "- ✅ подпись приложения цела (codesign --verify)" || { note "- ❌ подпись не проходит проверку"; FAIL=1; }

if [ "$MODE" = native ]; then
  open -n "$APP"; sleep 12
  if pgrep -x rtmash >/dev/null; then note "- ✅ обычный запуск через Finder/Launchpad (open)"; screencapture -x "$SHOTS/${SLUG}_launch.png"
  else note "- ❌ обычный запуск через open: приложение не запустилось"; FAIL=1; fi
  osascript -e "tell application id \"$ID\" to quit" >/dev/null 2>&1; sleep 4
  pgrep -x rtmash >/dev/null && { note "- ❌ не закрылось командой «Завершить» (⌘Q)"; pkill -9 -x rtmash; FAIL=1; } || note "- ✅ закрытие командой «Завершить» (⌘Q)"
fi

phase 1 "игра: песни, команды, таймеры, клавиши, полный экран"
rm -rf "$APP"; [ -d "$APP" ] || note "- ✅ приложение удалено из «Программ»"
install && note "- ✅ установлено заново из того же DMG" || FAIL=1
phase 2 "повторный запуск после переустановки: сохранение"
note "- Данные игры лежат в: \`~/Library/WebKit/$ID\` ($(du -sh ~/Library/WebKit/$ID 2>/dev/null | cut -f1 || echo нет))"
wipe; rm -rf "$APP"
echo >> "$REPORT"
exit $FAIL
