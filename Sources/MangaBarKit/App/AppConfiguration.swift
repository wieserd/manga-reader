import SwiftUI

public enum NavigationSection: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case discover = "Discover"
    case search = "Search"
    case following = "Following"
    case reading = "Reading"
    case planToRead = "Plan to Read"
    case completed = "Completed"
    case onHold = "On Hold"
    case dropped = "Dropped"
    case collections = "Collections"
    case downloads = "Downloads"
    case history = "Reading History"
    case settings = "Settings"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .dashboard: return "square.grid.2x2"
        case .discover: return "sparkles"
        case .search: return "magnifyingglass"
        case .following: return "bookmark"
        case .reading: return "book.circle"
        case .planToRead: return "clock"
        case .completed: return "checkmark.seal"
        case .onHold: return "pause.circle"
        case .dropped: return "xmark.circle"
        case .collections: return "folder"
        case .downloads: return "arrow.down.circle"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gear"
        }
    }
}

public struct ReaderPresentation: Identifiable, Hashable, Sendable {
    public let id: String
    public let chapter: Chapter
    public let mangaTitle: String
    public let mangaId: String
    public let chapters: [Chapter]

    public init(chapter: Chapter, mangaTitle: String, mangaId: String, chapters: [Chapter] = []) {
        self.id = chapter.id
        self.chapter = chapter
        self.mangaTitle = mangaTitle
        self.mangaId = mangaId
        self.chapters = chapters
    }
}

@MainActor
public final class AppConfiguration: ObservableObject {
    public static let shared = AppConfiguration()

    @Published public var activeSection: NavigationSection = .dashboard
    @Published public var selectedManga: Manga?
    @Published public var activeReader: ReaderPresentation?
    @Published public var isMainWindowOpen: Bool = false
    @Published public var searchQueryFromMenuBar: String = ""
    @Published public var searchFilterTag: MangaTag?
    @Published public var searchFilterAuthor: AuthorFilter?

    public struct AuthorFilter: Hashable, Sendable {
        public let id: String?
        public let name: String

        public init(id: String?, name: String) {
            self.id = id
            self.name = name
        }
    }

    // Settings
    @AppStorage("readingMode") public var readingMode: String = "single" // "single", "double", "vertical"
    @AppStorage("readingDirection") public var readingDirection: String = "rtl" // "rtl", "ltr"
    @AppStorage("dataSaver") public var useDataSaver: Bool = false
    @AppStorage("syncIntervalMinutes") public var syncIntervalMinutes: Int = 30
    @AppStorage("gridColumnsCount") public var gridColumnsCount: Int = 5
    @AppStorage("notificationsEnabled") public var notificationsEnabled: Bool = true
    @AppStorage("preferredLanguagesRaw") private var preferredLanguagesRaw: String = "en"

    public var preferredLanguages: [String] {
        get {
            let split = preferredLanguagesRaw.components(separatedBy: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            return split.isEmpty ? ["en"] : split
        }
        set {
            preferredLanguagesRaw = newValue.joined(separator: ",")
            objectWillChange.send()
        }
    }

    public func toggleLanguage(_ code: String) {
        var current = preferredLanguages
        if current.contains(code) {
            if current.count > 1 {
                current.removeAll { $0 == code }
            }
        } else {
            current.append(code)
        }
        preferredLanguages = current
    }

    public init() {}

    public func openMangaDetails(_ manga: Manga) {
        self.selectedManga = manga
        self.activeSection = .discover
        WindowManager.shared.showMainWindow()
    }

    public func openTagSearch(_ tag: MangaTag) {
        self.selectedManga = nil
        self.searchFilterAuthor = nil
        self.searchFilterTag = tag
        self.activeSection = .search
        WindowManager.shared.showMainWindow()
    }

    public func openAuthorSearch(id: String?, name: String) {
        self.selectedManga = nil
        self.searchFilterTag = nil
        self.searchFilterAuthor = AuthorFilter(id: id, name: name)
        self.activeSection = .search
        WindowManager.shared.showMainWindow()
    }

    public func openReader(chapter: Chapter, mangaTitle: String, mangaId: String, chapters: [Chapter] = []) {
        self.activeReader = ReaderPresentation(chapter: chapter, mangaTitle: mangaTitle, mangaId: mangaId, chapters: chapters)
        WindowManager.shared.showMainWindow()
    }
}
