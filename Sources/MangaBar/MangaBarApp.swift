import SwiftUI
import SwiftData
import MangaBarKit

@main
struct MangaBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var syncService = MangaSyncService.shared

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
                if syncService.unreadCount > 0 {
                    Text("\(syncService.unreadCount)")
                        .font(.system(size: 11, weight: .bold))
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
