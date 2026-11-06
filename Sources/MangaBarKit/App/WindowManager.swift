import SwiftUI
import AppKit

@MainActor
public final class WindowManager: ObservableObject {
    public static let shared = WindowManager()

    private var mainWindowController: NSWindowController?
    private var settingsWindowController: NSWindowController?
    private var splashWindowController: NSWindowController?

    public init() {}

    public func showSplashHUD() {
        guard splashWindowController == nil else { return }

        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 220),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.center()

        let splashView = SplashHUDView { [weak self] in
            self?.closeSplashHUD()
        }
        let hosting = NSHostingController(rootView: splashView)
        panel.contentViewController = hosting

        let controller = NSWindowController(window: panel)
        self.splashWindowController = controller

        panel.orderFrontRegardless()
    }

    public func closeSplashHUD() {
        splashWindowController?.window?.orderOut(nil)
        splashWindowController?.window?.close()
        splashWindowController = nil
    }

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

    public func toggleMainWindow() {
        if let mainWindow = mainWindowController?.window, mainWindow.isVisible {
            closeMainWindow()
        } else {
            showMainWindow()
        }
    }

    public func toggleMenuBarExtra() {
        // 1. Try finding statusItem button directly from window properties
        for window in NSApp.windows {
            if let statusItem = window.value(forKey: "statusItem") as? NSStatusItem {
                statusItem.button?.performClick(nil)
                return
            }
        }

        // 2. Try finding NSStatusBarButton in any StatusBarWindow
        for window in NSApp.windows {
            let className = NSStringFromClass(type(of: window))
            if className.contains("StatusBarWindow") {
                if let button = findStatusBarButton(in: window.contentView) {
                    button.performClick(nil)
                    return
                }
            }
        }

        // 3. Fallback: Toggle main window
        toggleMainWindow()
    }

    private func findStatusBarButton(in view: NSView?) -> NSButton? {
        guard let view = view else { return nil }
        if let button = view as? NSButton {
            return button
        }
        for sub in view.subviews {
            if let found = findStatusBarButton(in: sub) {
                return found
            }
        }
        return nil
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
