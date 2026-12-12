//  ЫР ТАЙМАШ — нативное приложение macOS.
//  Точка входа: запускаем NSApplication с нашим делегатом (без storyboard и xib).

import Cocoa

let app = NSApplication.shared
let appDelegate = AppDelegate()
app.delegate = appDelegate
app.setActivationPolicy(.regular)
app.run()
