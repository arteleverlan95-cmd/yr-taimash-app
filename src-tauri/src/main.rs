// Скрыть консольное окно в релизной сборке Windows
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

// Самотест собирается только с `--features selftest` (CI). В релизные сборки не попадает.
#[cfg(feature = "selftest")]
mod selftest;

fn main() {
    let builder = tauri::Builder::default();
    #[cfg(feature = "selftest")]
    let builder = selftest::attach(builder);
    builder
        .run(tauri::generate_context!())
        .expect("не удалось запустить RTMash");
}
