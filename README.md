# ЫР ТАЙМАШ — приложение (Tauri)

- `dist/` — игра (HTML/CSS/JS, шрифты внутри, работает без интернета)
- `src-tauri/` — оболочка Tauri 2 (окно, полноэкранный режим, иконка)
- `installer/rtmash.nsi` — установщик Windows (NSIS)
- `mac-extra/` — «Открыть ЫР ТАЙМАШ.command»: установка на Mac без нотарификации
- `.github/workflows/mac.yml` — сборка и автотест macOS: `YR_TAIMASH_macOS_AppleSilicon.dmg`, `_Intel.dmg`, `_Universal.dmg`
- `docs/MACOS.md` — всё про Mac-версию: варианты, где хранятся данные, как выпустить обновление

## Подпись и нотарификация Apple
Добавьте секреты репозитория: `APPLE_CERTIFICATE` (p12 в base64), `APPLE_CERTIFICATE_PASSWORD`,
`APPLE_SIGNING_IDENTITY`, `APPLE_API_KEY`, `APPLE_API_ISSUER`, `APPLE_API_KEY_P8`.
Тогда сборка подпишет Developer ID, включит Hardened Runtime, нотарифицирует и выполнит staple.
Без них сборка получает только ad-hoc подпись (не для широкого распространения).

## Windows
`cargo build --release --target x86_64-pc-windows-gnu` в `src-tauri`, затем `makensis installer/rtmash.nsi`.
