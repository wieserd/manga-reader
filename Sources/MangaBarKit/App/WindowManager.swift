import SwiftUI
import AppKit

@MainActor
public final class WindowManager: ObservableObject {
    public static let shared = WindowManager()

    private var mainWindowController: NSWindowController?
    private var settingsWindowController: NSWindowController?

    public init() {}

    public func showMainWindow() {
        if let controller = mainWindowController, let window = controller.window {
            window.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }

        let contentView = MainWindowView()
        let hostingController = NSHostingController(rootView: contentView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "MangaBar"
        window.setContentSize(NSSize(width: 1050, height: 720))
        window.minSize = NSSize(width: 800, height: 550)
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = false
        window.isReleasedWhenClosed = false
        window.center()

        let windowController = NSWindowController(window: window)
        self.mainWindowController = windowController

        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    public func closeMainWindow() {
        mainWindowController?.window?.close()
    }

    public func showSettingsWindow() {
        if let controller = settingsWindowController, let window = controller.window {
            window.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
            return
        }

        let contentView = SettingsView()
        let hostingController = NSHostingController(rootView: contentView)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "MangaBar Settings"
        window.setContentSize(NSSize(width: 540, height: 420))
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()

        let windowController = NSWindowController(window: window)
        self.settingsWindowController = windowController

        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
}
