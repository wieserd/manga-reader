import AppKit
import MangaBarKit

public final class AppDelegate: NSObject, NSApplicationDelegate {
    public func applicationDidFinishLaunching(_ notification: Notification) {
        // Run as background accessory menu bar app (no Dock icon)
        NSApplication.shared.setActivationPolicy(.accessory)

        // Show launch splash HUD with glowing violet design
        WindowManager.shared.showSplashHUD()

        // Setup global hotkey (⌥⇧M)
        GlobalHotkeyManager.shared.setup()

        // Request notifications permission on start
        Task {
            _ = await NotificationManager.shared.requestAuthorization()
        }

        // Setup notification listener to open reader if clicked from system banner
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleOpenChapterNotification(_:)),
            name: .openChapterRequested,
            object: nil
        )

        // Initial sync of widget data for macOS Desktop / Notification Center widgets
        DatabaseManager.shared.syncWidgets()

        // Setup Desktop Floating Mini HUD if enabled
        FloatingHUDManager.shared.setupOnLaunch()
    }

    public func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            URLSchemeHandler.shared.handle(url: url)
        }
    }

    @objc @MainActor private func handleOpenChapterNotification(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let mangaId = userInfo["mangaId"] as? String,
              let chapterId = userInfo["chapterId"] as? String,
              let mangaTitle = userInfo["mangaTitle"] as? String else { return }

        let chapter = Chapter(id: chapterId, mangaId: mangaId, chapterNumber: userInfo["chapterNumber"] as? String)
        AppConfiguration.shared.openReader(chapter: chapter, mangaTitle: mangaTitle, mangaId: mangaId)
    }
}
