import AppKit
import SwiftUI

@MainActor
public final class FloatingHUDManager: ObservableObject {
    public static let shared = FloatingHUDManager()

    private var hudPanel: NSPanel?

    @AppStorage("isFloatingHUDEnabled") public var isHUDVisible: Bool = false
    @AppStorage("isHUDCollapsed") public var isHUDCollapsed: Bool = false

    private init() {}

    public func setupOnLaunch() {
        if isHUDVisible {
            showHUD()
        }
    }

    public func toggleHUD() {
        if hudPanel != nil && hudPanel?.isVisible == true {
            hideHUD()
        } else {
            showHUD()
        }
    }

    public func showHUD() {
        isHUDVisible = true
        if let panel = hudPanel {
            panel.orderFrontRegardless()
            return
        }

        let initialSize = isHUDCollapsed ? NSSize(width: 180, height: 38) : NSSize(width: 330, height: 92)

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: initialSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

        // Position panel at bottom right of the main display
        if let screen = NSScreen.main {
            let visible = screen.visibleFrame
            let x = visible.maxX - initialSize.width - 24
            let y = visible.minY + 48
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        }

        let hosting = NSHostingController(rootView: FloatingMiniHUDView())
        panel.contentViewController = hosting
        self.hudPanel = panel
        panel.orderFrontRegardless()
    }

    public func hideHUD() {
        isHUDVisible = false
        hudPanel?.orderOut(nil)
        hudPanel?.close()
        hudPanel = nil
    }

    public func setCollapsed(_ collapsed: Bool) {
        guard isHUDCollapsed != collapsed else { return }
        isHUDCollapsed = collapsed

        guard let panel = hudPanel else { return }
        let newSize = collapsed ? NSSize(width: 180, height: 38) : NSSize(width: 330, height: 92)

        var frame = panel.frame
        let diffY = newSize.height - frame.height
        frame.origin.y -= diffY
        frame.size = newSize
        panel.setFrame(frame, display: true, animate: true)
    }
}
