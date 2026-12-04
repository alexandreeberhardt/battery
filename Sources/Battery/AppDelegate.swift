import AppKit
import SwiftUI

// MenuBarExtra only handles the left click, so the right click is caught here
// and turned into a small menu under the status item.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var rightClickMonitor: Any?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        DeviceStore.shared.start()
        rightClickMonitor = NSEvent.addLocalMonitorForEvents(matching: .rightMouseDown) { [weak self] event in
            guard let self, let window = event.window, window.className.contains("StatusBarWindow") else {
                return event
            }
            self.showMenu(under: window)
            return nil
        }
        if CommandLine.arguments.contains("--settings") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                self?.openSettings()
            }
        }
    }

    // With no device the item is hidden, so opening the app again is the way to its settings.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return false
    }

    private func showMenu(under window: NSWindow) {
        guard let view = window.contentView else { return }
        let menu = NSMenu()
        let settingsItem = menu.addItem(withTitle: String(localized: "Settings…"), action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(.separator())
        let quitItem = menu.addItem(withTitle: String(localized: "Quit Battery"), action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        let bottom = view.isFlipped ? view.bounds.maxY + 5 : view.bounds.minY - 5
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: bottom), in: view)
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            let controller = NSHostingController(rootView: SettingsView())
            controller.sizingOptions = [.preferredContentSize]
            let window = NSWindow(contentViewController: controller)
            window.title = String(localized: "Battery Settings")
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            settingsWindow = window
        }
        guard let window = settingsWindow else { return }
        if !window.isVisible {
            window.center()
        }
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
