//  ЫР ТАЙМАШ — окно игры: WebKit с игрой, полный экран, загрузка песен, внешние экраны.

import Cocoa
import UniformTypeIdentifiers
import WebKit

/// Окно не «пищит» на клавиши, которые игра обрабатывает сама (1, 2, Z, M, Q, P …).
final class GameWindow: NSWindow {
    override func noResponder(for eventSelector: Selector) {
        if eventSelector == #selector(NSResponder.keyDown(_:)) { return }
        super.noResponder(for: eventSelector)
    }
}

final class GameWindowController: NSWindowController, NSWindowDelegate, WKUIDelegate,
                                  WKNavigationDelegate, WKScriptMessageHandlerWithReply {
    private var webView: WKWebView!
    private var pendingScreen: NSScreen?

    /// Мост для кнопки и клавиш F / F11 игры. Игра (не изменённая) переключает полный экран
    /// через window.__TAURI__.window.getCurrentWindow() — здесь это же делает окно macOS.
    private static let bridgeJS = """
    (function () {
      if (window.__TAURI__) return;
      const call = (cmd) => window.webkit.messageHandlers.yrWindow.postMessage(cmd);
      const w = {
        isFullscreen: () => call('isFullscreen'),
        setFullscreen: (on) => call(on ? 'enterFullscreen' : 'exitFullscreen')
      };
      window.__TAURI__ = { window: { getCurrentWindow: () => w } };
    })();
    """

    init() {
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1600, height: 900)
        // Стартовый размер 16:9, как у сцены игры (1920×1080)
        let width = min(1920, visible.width * 0.9, visible.height * 0.9 * 16 / 9)
        let window = GameWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: width * 9 / 16),
                                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                backing: .buffered, defer: false)
        window.title = MainMenu.appName
        window.backgroundColor = NSColor(srgbRed: 5 / 255, green: 10 / 255, blue: 44 / 255, alpha: 1) // #050a2c
        window.minSize = NSSize(width: 960, height: 540)
        window.collectionBehavior = [.fullScreenPrimary, .managed]
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
        window.delegate = self

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()                 // данные сохраняются между запусками
        config.mediaTypesRequiringUserActionForPlayback = [] // музыка включается сразу
        config.setURLSchemeHandler(GameSchemeHandler(), forURLScheme: GameSchemeHandler.scheme)
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "yrWindow")
        config.userContentController.addUserScript(
            WKUserScript(source: Self.bridgeJS, injectionTime: .atDocumentStart, forMainFrameOnly: true))

        webView = WKWebView(frame: window.contentView?.bounds ?? .zero, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.uiDelegate = self
        webView.navigationDelegate = self
        webView.underPageBackgroundColor = window.backgroundColor
        #if DEBUG
        if #available(macOS 13.3, *) { webView.isInspectable = true } // Safari → Разработка → ЫР ТАЙМАШ
        #endif
        window.contentView = webView
        window.makeFirstResponder(webView) // клавиши игры работают сразу, без щелчка мышью
        webView.load(URLRequest(url: GameSchemeHandler.startURL))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) не используется") }

    // MARK: Полный экран

    private var isFullScreen: Bool { window?.styleMask.contains(.fullScreen) ?? false }

    func enterFullScreen() { if !isFullScreen { window?.toggleFullScreen(nil) } }
    func exitFullScreen() { if isFullScreen { window?.toggleFullScreen(nil) } }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        switch message.body as? String {
        case "isFullscreen": replyHandler(isFullScreen, nil)
        case "enterFullscreen": enterFullScreen(); replyHandler(nil, nil)
        case "exitFullscreen": exitFullScreen(); replyHandler(nil, nil)
        default: replyHandler(nil, "неизвестная команда")
        }
    }

    // MARK: Внешний монитор / LED-экран

    /// Вид → «Перенести на другой экран» (⌃⌘→): окно переходит на следующий монитор
    /// и снова разворачивается там на весь экран.
    @objc func moveToNextScreen(_ sender: Any?) {
        let screens = NSScreen.screens
        guard screens.count > 1, let window, let current = window.screen,
              let index = screens.firstIndex(of: current) else { NSSound.beep(); return }
        let next = screens[(index + 1) % screens.count]
        if isFullScreen {
            pendingScreen = next
            window.toggleFullScreen(nil)
        } else {
            place(window, on: next)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.enterFullScreen() }
        }
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        guard let screen = pendingScreen, let window else { return }
        pendingScreen = nil
        place(window, on: screen)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.enterFullScreen() }
    }

    private func place(_ window: NSWindow, on screen: NSScreen) {
        let f = screen.visibleFrame
        let w = min(window.frame.width, f.width), h = min(window.frame.height, f.height)
        window.setFrame(NSRect(x: f.midX - w / 2, y: f.midY - h / 2, width: w, height: h), display: true)
    }

    // MARK: Загрузка песен (кнопки «Загрузить» в настройках)

    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.message = parameters.allowsMultipleSelection ? "Выберите песни" : "Выберите песню"
        panel.prompt = "Загрузить"
        let extra = ["mp3", "wav", "ogg", "m4a", "aac", "flac"].compactMap { UTType(filenameExtension: $0) }
        panel.allowedContentTypes = [.audio] + extra
        if let window {
            panel.beginSheetModal(for: window) { completionHandler($0 == .OK ? panel.urls : nil) }
        } else {
            completionHandler(panel.runModal() == .OK ? panel.urls : nil)
        }
    }

    // MARK: Надёжность

    /// Игра всегда остаётся внутри приложения; внешние ссылки (если появятся) — в браузер.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = navigationAction.request.url, ["http", "https", "mailto"].contains(url.scheme ?? "") {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        } else {
            decisionHandler(.allow)
        }
    }

    /// Если движок страницы упал — перезагружаем игру (данные сохранены).
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        webView.load(URLRequest(url: GameSchemeHandler.startURL))
    }
}
