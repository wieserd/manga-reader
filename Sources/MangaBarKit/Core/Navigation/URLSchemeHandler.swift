import Foundation
import AppKit

@MainActor
public final class URLSchemeHandler {
    public static let shared = URLSchemeHandler()

    private init() {}

    public func handle(url: URL) {
        guard url.scheme?.lowercased() == "mangabar" else { return }

        let host = url.host?.lowercased() ?? ""
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let queryItems = components?.queryItems ?? []

        func param(_ name: String) -> String? {
            queryItems.first(where: { $0.name.lowercased() == name.lowercased() })?.value
        }

        switch host {
        case "read":
            if let chapterId = param("chapterid"), let mangaId = param("mangaid") {
                let manga = DatabaseManager.shared.getManga(mangaDexID: mangaId)
                let chapter = DatabaseManager.shared.getChapter(chapterID: chapterId)
                let title = manga?.title ?? "Manga"
                let domainChapter = Chapter(
                    id: chapterId,
                    mangaId: mangaId,
                    chapterNumber: chapter?.chapterNumber,
                    title: chapter?.title
                )
                AppConfiguration.shared.openReader(
                    chapter: domainChapter,
                    mangaTitle: title,
                    mangaId: mangaId
                )
                WindowManager.shared.showMainWindow()
            } else {
                WindowManager.shared.showMainWindow()
            }

        case "search":
            let query = param("q") ?? ""
            AppConfiguration.shared.searchQueryFromMenuBar = query
            AppConfiguration.shared.activeSection = .search
            WindowManager.shared.showMainWindow()

        case "manga":
            if let mangaId = param("id") {
                if let entity = DatabaseManager.shared.getManga(mangaDexID: mangaId) {
                    AppConfiguration.shared.openMangaDetails(entity.toDomain())
                }
            }
            WindowManager.shared.showMainWindow()

        case "dashboard":
            AppConfiguration.shared.activeSection = .dashboard
            WindowManager.shared.showMainWindow()

        case "library":
            AppConfiguration.shared.activeSection = .reading
            WindowManager.shared.showMainWindow()

        default:
            WindowManager.shared.showMainWindow()
        }
    }
}
