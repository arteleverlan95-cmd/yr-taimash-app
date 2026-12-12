//! Самотест для CI: после загрузки страницы выполняет selftest/selftest.js в настоящем
//! окне игры (WKWebView на macOS), пишет отчёт в файл и закрывает приложение.
//! Включается переменными окружения RTMASH_SELFTEST=<фаза> и RTMASH_SELFTEST_OUT=<файл>.
use tauri::{webview::PageLoadEvent, AppHandle, Manager, Runtime};

const SCRIPT: &str = include_str!("../selftest/selftest.js");

#[tauri::command]
fn selftest_report<R: Runtime>(app: AppHandle<R>, report: String, done: bool) {
    if let Ok(out) = std::env::var("RTMASH_SELFTEST_OUT") {
        use std::io::Write;
        if let Ok(mut f) = std::fs::OpenOptions::new().create(true).append(true).open(out) {
            let _ = writeln!(f, "{report}");
        }
    }
    if done {
        app.exit(0);
    }
}

#[tauri::command]
fn selftest_paths<R: Runtime>(app: AppHandle<R>) -> Vec<String> {
    let p = app.path();
    vec![
        p.app_data_dir().map(|d| d.display().to_string()).unwrap_or_default(),
        p.app_local_data_dir().map(|d| d.display().to_string()).unwrap_or_default(),
    ]
}

pub fn attach<R: Runtime>(b: tauri::Builder<R>) -> tauri::Builder<R> {
    let phase = std::env::var("RTMASH_SELFTEST").unwrap_or_default();
    b.invoke_handler(tauri::generate_handler![selftest_report, selftest_paths])
        .on_page_load(move |wv, payload| {
            if phase.is_empty() || payload.event() != PageLoadEvent::Finished {
                return;
            }
            let js = format!("window.__SELFTEST_PHASE__={};\n{}", serde_json_str(&phase), SCRIPT);
            let _ = wv.eval(&js);
        })
}

fn serde_json_str(s: &str) -> String {
    let mut o = String::from("\"");
    for c in s.chars().filter(|c| c.is_ascii_alphanumeric()) {
        o.push(c);
    }
    o.push('"');
    o
}
