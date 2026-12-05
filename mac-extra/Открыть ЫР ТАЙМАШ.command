#!/bin/bash
# Установка «ЫР ТАЙМАШ» на Mac без нотарификации Apple:
# копирует приложение в «Программы», снимает метку карантина и запускает игру.
DIR="$(cd "$(dirname "$0")" && pwd)"
NAME="ЫР ТАЙМАШ.app"
SRC="$DIR/$NAME"
DEST_DIR="/Applications"
[ -w "$DEST_DIR" ] || DEST_DIR="$HOME/Applications"
mkdir -p "$DEST_DIR"
DEST="$DEST_DIR/$NAME"
echo "Устанавливаю «ЫР ТАЙМАШ» в $DEST_DIR …"
if [ -d "$SRC" ]; then
  rm -rf "$DEST"
  cp -R "$SRC" "$DEST_DIR/" || { echo "Не удалось скопировать. Перетащите приложение в «Программы» вручную и запустите этот файл снова."; read -n1; exit 1; }
elif [ ! -d "$DEST" ]; then
  echo "Не нашёл «$NAME» рядом с этим файлом. Распакуйте архив целиком и запустите снова."; read -n1; exit 1
fi
xattr -cr "$DEST" 2>/dev/null
codesign --force --deep --sign - "$DEST" >/dev/null 2>&1
echo "Готово! Запускаю игру."
open "$DEST"
sleep 2
osascript -e 'tell application "Terminal" to close (every window whose name contains "Открыть ЫР ТАЙМАШ")' >/dev/null 2>&1 &
exit 0
