//  ЫР ТАЙМАШ — отдаёт файлы игры из папки Game внутри приложения.
//
//  Игра открывается по адресу tauri://localhost/index.html — тот же адрес, что и в
//  Tauri-версии. Поэтому настройки и песни (LocalStorage и IndexedDB) хранятся там же,
//  где их хранила прежняя Mac-сборка, и переходят между версиями. Интернет не нужен:
//  все файлы (HTML, шрифты) лежат внутри ЫР ТАЙМАШ.app/Contents/Resources/Game.

import Foundation
import WebKit

@MainActor
final class GameSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "tauri"
    static let startURL = URL(string: "tauri://localhost/index.html")!

    private let root: URL = Bundle.main.resourceURL!
        .appendingPathComponent("Game", isDirectory: true)
        .standardizedFileURL

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else {
            task.didFailWithError(URLError(.badURL))
            return
        }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let file = root.appendingPathComponent(String(path.dropFirst())).standardizedFileURL

        // Только файлы внутри папки Game
        guard file.path.hasPrefix(root.path + "/"), let data = try? Data(contentsOf: file) else {
            let notFound = HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1",
                                           headerFields: ["Content-Type": "text/plain"])!
            task.didReceive(notFound)
            task.didReceive(Data())
            task.didFinish()
            return
        }
        let headers = [
            "Content-Type": Self.mime(for: file.pathExtension),
            "Content-Length": String(data.count),
            "Cache-Control": "no-cache",
            "Access-Control-Allow-Origin": "*",
        ]
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private static func mime(for ext: String) -> String {
        switch ext.lowercased() {
        case "html", "htm": return "text/html; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "json": return "application/json"
        case "woff2": return "font/woff2"
        case "woff": return "font/woff"
        case "ttf": return "font/ttf"
        case "png": return "image/png"
        case "jpg", "jpeg": return "image/jpeg"
        case "svg": return "image/svg+xml"
        case "mp3": return "audio/mpeg"
        case "wav": return "audio/wav"
        case "m4a": return "audio/mp4"
        default: return "application/octet-stream"
        }
    }
}
