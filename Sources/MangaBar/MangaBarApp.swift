import SwiftUI
import SwiftData
import MangaBarKit

@main
struct MangaBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var syncService = MangaSyncService.shared
    @StateObject private var appConfig = AppConfiguration.shared
    @AppStorage("menuBarDisplayMode") private var displayMode: String = "smart"

    private var readingProgressText: String? {
        if let active = appConfig.activeReader {
            if let chNum = active.chapter.chapterNumber {
                return "Ch. \(chNum)"
            }
            return "Reading"
        }
        if let latest = DatabaseManager.shared.getLatestReadingSession(), let chNum = latest.chapterNumber {
            return "Ch. \(chNum)"
        }
        return nil
    }

    private var menuBarLabelText: String? {
        switch displayMode {
        case "minimal":
            return nil
        case "unread":
            return syncService.unreadCount > 0 ? "\(syncService.unreadCount)" : nil
        case "reading":
            return readingProgressText
        case "smart":
            if syncService.unreadCount > 0 {
                return "\(syncService.unreadCount)"
            } else {
                return readingProgressText
            }
        default:
            return syncService.unreadCount > 0 ? "\(syncService.unreadCount)" : nil
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(
                onOpenMainWindow: {
                    WindowManager.shared.showMainWindow()
                },
                onOpenSettings: {
                    WindowManager.shared.showSettingsWindow()
                }
            )
            .onOpenURL { url in
                URLSchemeHandler.shared.handle(url: url)
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "book.pages")
                if let text = menuBarLabelText {
                    Text(text)
                        .font(.system(size: 11, weight: .bold))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
