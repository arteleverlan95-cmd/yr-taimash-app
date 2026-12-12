//  ЫР ТАЙМАШ — делегат приложения: меню, окно игры, завершение при закрытии окна.

import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var game: GameWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = MainMenu.build()
        let controller = GameWindowController()
        game = controller
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        // Как в Windows-версии: игра сразу открывается на весь экран.
        DispatchQueue.main.async { controller.enterFullScreen() }
    }

    // Закрыли окно игры — приложение завершается (как в Windows).
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}
