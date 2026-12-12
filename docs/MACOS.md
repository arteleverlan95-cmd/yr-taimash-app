# ЫР ТАЙМАШ для macOS

Одна кодовая база для Windows и macOS: игра в `dist/`, оболочка Tauri 2 в `src-tauri/`.
Для macOS добавлены только платформенные файлы, Windows-сборка не меняется:

| Файл | Зачем |
|---|---|
| `src-tauri/tauri.macos.conf.json` | Настройки только для Mac: сборка `.app`, иконка `icon.icns`, категория, минимальная macOS 11 (подходит Ventura 13 и новее). Tauri подмешивает его автоматически только при сборке на Mac. |
| `src-tauri/src/selftest.rs`, `src-tauri/selftest/selftest.js` | Самотест игры в настоящем окне приложения. Собирается только с `--features selftest` (Mac-сборка CI) и срабатывает только при переменной окружения `RTMASH_SELFTEST`; в обычном запуске ничего не делает. |
| `scripts/mac/make_dmg.sh` | Делает DMG: приложение + ярлык «Applications» + инструкция. |
| `scripts/mac/test_dmg.sh` | Проверяет готовый DMG так, как его поставит человек. |
| `.github/workflows/mac.yml` | Сборка и проверка на Mac-серверах GitHub. |

## Варианты сборки

| Файл | Для каких Mac |
|---|---|
| `YR_TAIMASH_macOS_AppleSilicon.dmg` | M1, M2, M3, M4 и новее |
| `YR_TAIMASH_macOS_Intel.dmg` | Mac с процессором Intel |
| `YR_TAIMASH_macOS_Universal.dmg` | Любой Mac (внутри обе версии). Если не знаете, какой брать, берите этот |

Приложение везде называется «ЫР ТАЙМАШ», идентификатор `kg.rtmash.game`.

## Где хранятся данные

Игра хранит настройки (названия команд, громкость, счёт, раунд, подпись, пароль администратора)
в LocalStorage, а песни и фоновую музыку в IndexedDB встроенного движка WebKit. macOS кладёт
эти данные в папку пользователя, привязанную к идентификатору приложения:

`~/Library/WebKit/kg.rtmash.game/`

Папка находится вне приложения, поэтому обновление, удаление и повторная установка
«ЫР ТАЙМАШ.app» её не трогают (это проверяется автотестом). Чтобы начать «с чистого листа»,
удалите эту папку. Важно: не меняйте `identifier` в `tauri.conf.json`, иначе новая версия
не увидит старые данные.

## Как выпустить обновление

1. Внесите изменения в игру в `dist/index.html` (общий файл для Windows и Mac).
2. Увеличьте `version` в `src-tauri/tauri.conf.json` и `src-tauri/Cargo.toml` (например, 1.0.0 → 1.1.0).
3. Отправьте изменения в ветку `main` на GitHub (или запустите вручную: Actions → «Build macOS app» → Run workflow).
4. Через 15–25 минут готовые DMG и отчёт о тестах появятся:
   - в ветке `mac-build` репозитория (файлы `YR_TAIMASH_macOS_*.dmg`, `test-report.md`, скриншоты);
   - во вкладке Actions → последний запуск → Artifacts.
5. На Mac: откройте новый DMG и перетащите приложение в «Программы» с заменой. Песни и настройки останутся.

Windows собирается как раньше: `cargo build --release --target x86_64-pc-windows-gnu`
в `src-tauri`, затем `makensis installer/rtmash.nsi`.

## Подпись Apple (по желанию)

Сейчас сборки подписаны ad-hoc: они исправны, но при первом запуске macOS просит
подтверждение (см. «Как установить.txt»). Чтобы macOS открывала игру без вопросов,
нужен платный аккаунт Apple Developer. Добавьте в Settings → Secrets and variables → Actions:
`APPLE_CERTIFICATE` (p12 в base64), `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`,
`APPLE_API_KEY`, `APPLE_API_ISSUER`, `APPLE_API_KEY_P8`. Тогда сборка сама подпишет
приложения Developer ID, нотарифицирует их и DMG и выполнит staple.

## Сборка на своём Mac (без GitHub)

```bash
xcode-select --install                     # инструменты Apple
curl https://sh.rustup.rs -sSf | sh        # Rust
rustup target add aarch64-apple-darwin x86_64-apple-darwin
npm i -g @tauri-apps/cli@2
cd src-tauri
tauri build --target universal-apple-darwin --bundles app --features selftest
../scripts/mac/make_dmg.sh "target/universal-apple-darwin/release/bundle/macos/ЫР ТАЙМАШ.app" ../YR_TAIMASH_macOS_Universal.dmg
../scripts/mac/test_dmg.sh ../YR_TAIMASH_macOS_Universal.dmg "Проверка"   # необязательно
```
