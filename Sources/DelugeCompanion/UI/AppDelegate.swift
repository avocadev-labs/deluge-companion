import AppKit
import SwiftUI

/// Owns the main window and the Deluge connection for the app's lifetime.
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?
    private let connection = ConnectionModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 280),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Deluge Companion"
        window.contentView = NSHostingView(rootView: ContentView(connection: connection))
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window
        NSApp.activate(ignoringOtherApps: true)
        connection.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
