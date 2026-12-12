//  ЫР ТАЙМАШ — точка входа и делегат приложения: меню, окно игры, выход при закрытии окна.

import Cocoa

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var game: GameWindowController?

    /// Запуск без storyboard/xib: создаём приложение и делегат сами.
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.regular)
        app.run()
        _ = delegate // делегат живёт, пока работает приложение
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.build()
        let controller = GameWindowController()
        game = controller
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        // Как в Windows-версии: игра сразу открывается на весь экран.
        Task { @MainActor in controller.enterFullScreen() }
    }

    // Закрыли окно игры — приложение завершается (как в Windows).
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}
