import Foundation
import SwiftUI
import AppKit

@MainActor
public final class ReaderViewModel: ObservableObject {
    @Published public private(set) var chapter: Chapter
    public let mangaTitle: String
    public let mangaId: String

    @Published public private(set) var pages: [ChapterPage] = []
    @Published public var currentPageIndex: Int = 0
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var errorMessage: String?
    @Published public var controlsVisible: Bool = true
    @Published public var readingMode: String = "single" // "single", "double", "vertical"
    @Published public var readingDirection: String = "rtl" // "rtl", "ltr"
    @Published public var isZoomed: Bool = false
    @Published public var isAtEndOfChapter: Bool = false
    @Published public private(set) var chronologicalChapters: [Chapter] = []

    public var hasNextChapter: Bool { nextChapter != nil }
    public var hasPreviousChapter: Bool { previousChapter != nil }

    public var nextChapter: Chapter? {
        guard !chronologicalChapters.isEmpty else { return nil }

        if let idx = chronologicalChapters.firstIndex(where: { $0.id == chapter.id }) {
            if let currentNum = chapter.chapterNumber.flatMap({ Double($0) }) {
                for candidate in chronologicalChapters[(idx + 1)...] {
                    if let candNum = candidate.chapterNumber.flatMap({ Double($0) }) {
                        if candNum > currentNum {
                            return candidate
                        }
                    } else {
                        return candidate
                    }
                }
            } else if idx + 1 < chronologicalChapters.count {
                return chronologicalChapters[idx + 1]
            }
        } else if let currentNum = chapter.chapterNumber.flatMap({ Double($0) }) {
            return chronologicalChapters.first { ch in
                guard let num = ch.chapterNumber.flatMap({ Double($0) }) else { return false }
                return num > currentNum
            }
        }

        return nil
    }

    public var previousChapter: Chapter? {
        guard !chronologicalChapters.isEmpty else { return nil }

        if let idx = chronologicalChapters.firstIndex(where: { $0.id == chapter.id }) {
            if let currentNum = chapter.chapterNumber.flatMap({ Double($0) }) {
                for candidate in chronologicalChapters[..<idx].reversed() {
                    if let candNum = candidate.chapterNumber.flatMap({ Double($0) }) {
                        if candNum < currentNum {
                            return candidate
                        }
                    } else {
                        return candidate
                    }
                }
            } else if idx > 0 {
                return chronologicalChapters[idx - 1]
            }
        } else if let currentNum = chapter.chapterNumber.flatMap({ Double($0) }) {
            return chronologicalChapters.last { ch in
                guard let num = ch.chapterNumber.flatMap({ Double($0) }) else { return false }
                return num < currentNum
            }
        }

        return nil
    }

    private let apiClient: MangaDexAPIClient
    private let db: DatabaseManager
    private var hideControlsTimer: Timer?

    public init(
        chapter: Chapter,
        mangaTitle: String,
        mangaId: String,
        chapters: [Chapter] = [],
        db: DatabaseManager = .shared,
        apiClient: MangaDexAPIClient = .shared
    ) {
        self.chapter = chapter
        self.mangaTitle = mangaTitle
        self.mangaId = mangaId
        self.db = db
        self.apiClient = apiClient

        self.readingMode = AppConfiguration.shared.readingMode
        self.readingDirection = AppConfiguration.shared.readingDirection

        if !chapters.isEmpty {
            setChapters(chapters)
        }

        // Restore saved progress if available
        if let progress = db.getProgress(mangaDexID: mangaId), progress.chapterID == chapter.id {
            self.currentPageIndex = progress.pageIndex
        }
    }

    public func setChapters(_ newChapters: [Chapter]) {
        let filtered: [Chapter]
        if let currentLang = chapter.language, !currentLang.isEmpty {
            let sameLang = newChapters.filter { $0.language == currentLang }
            filtered = sameLang.isEmpty ? newChapters : sameLang
        } else {
            filtered = newChapters
        }

        self.chronologicalChapters = Self.sortChronologically(filtered)
    }

    public static func sortChronologically(_ chapters: [Chapter]) -> [Chapter] {
        return chapters.sorted { a, b in
            let numA = a.chapterNumber.flatMap { Double($0) }
            let numB = b.chapterNumber.flatMap { Double($0) }
            if let numA = numA, let numB = numB {
                if numA != numB {
                    return numA < numB
                }
            } else if numA != nil {
                return true
            } else if numB != nil {
                return false
            }
            if let dateA = a.publishedAt, let dateB = b.publishedAt {
                return dateA < dateB
            }
            return a.id < b.id
        }
    }

    public func loadChaptersIfNeeded() async {
        guard chronologicalChapters.isEmpty else { return }
        do {
            let languages = AppConfiguration.shared.preferredLanguages.isEmpty ? ["en"] : AppConfiguration.shared.preferredLanguages
            let feed = try await apiClient.getMangaFeed(
                mangaId: mangaId,
                limit: 100,
                offset: 0,
                languages: languages,
                order: ["chapter": "asc"]
            )
            self.setChapters(feed)
        } catch {
            // Non-critical background loading failure
        }
    }

    public func goToNextChapter() {
        guard let next = nextChapter else { return }
        switchChapter(to: next)
    }

    public func goToPreviousChapter() {
        guard let prev = previousChapter else { return }
        switchChapter(to: prev)
    }

    public func switchChapter(to newChapter: Chapter) {
        saveCurrentProgress()
        self.chapter = newChapter
        self.currentPageIndex = 0
        self.isAtEndOfChapter = false
        self.pages = []

        if let progress = db.getProgress(mangaDexID: mangaId), progress.chapterID == newChapter.id {
            self.currentPageIndex = progress.pageIndex
        }

        Task {
            await loadPages()
        }
    }

    public func loadPages() async {
        isLoading = true
        errorMessage = nil

        // Check if chapter is downloaded locally for offline reading
        if let localURLs = ChapterDownloadManager.shared.getLocalPageURLs(mangaId: mangaId, chapterId: chapter.id), !localURLs.isEmpty {
            self.pages = localURLs.enumerated().map { index, url in
                ChapterPage(pageNumber: index + 1, url: url)
            }
            self.isLoading = false
            if currentPageIndex >= self.pages.count {
                currentPageIndex = 0
            }
            saveCurrentProgress()
            scheduleControlsAutoHide()
            return
        }

        do {
            let useDataSaver = AppConfiguration.shared.useDataSaver
            let loadedPages = try await apiClient.getChapterPages(chapterId: chapter.id, dataSaver: useDataSaver)
            self.pages = loadedPages
            self.isLoading = false

            if currentPageIndex >= loadedPages.count {
                currentPageIndex = 0
            }

            prefetchNearbyPages()
            saveCurrentProgress()
            scheduleControlsAutoHide()
        } catch {
            self.isLoading = false
            self.errorMessage = error.localizedDescription
        }
    }

    public func nextPage() {
        if readingMode == "double" {
            if currentPageIndex + 2 < pages.count {
                currentPageIndex += 2
                saveCurrentProgress()
                prefetchNearbyPages()
            } else {
                onChapterCompleted()
            }
        } else {
            if currentPageIndex + 1 < pages.count {
                currentPageIndex += 1
                saveCurrentProgress()
                prefetchNearbyPages()
            } else {
                onChapterCompleted()
            }
        }
        userInteracted()
    }

    private func onChapterCompleted() {
        isAtEndOfChapter = true
        db.markChapterRead(chapterID: chapter.id, mangaDexID: mangaId, isRead: true)
        Task {
            await AniListTracker.shared.scrobble(mangaTitle: mangaTitle, chapterNumberString: chapter.chapterNumber)
        }
    }

    public func previousPage() {
        isAtEndOfChapter = false
        if readingMode == "double" {
            if currentPageIndex - 2 >= 0 {
                currentPageIndex -= 2
            } else {
                currentPageIndex = 0
            }
        } else {
            if currentPageIndex > 0 {
                currentPageIndex -= 1
            }
        }
        saveCurrentProgress()
        userInteracted()
    }

    public func jumpToPage(_ index: Int) {
        guard index >= 0 && index < pages.count else { return }
        currentPageIndex = index
        isAtEndOfChapter = (index == pages.count - 1)
        saveCurrentProgress()
        prefetchNearbyPages()
        userInteracted()
    }

    public func userInteracted() {
        controlsVisible = true
        scheduleControlsAutoHide()
    }

    private func scheduleControlsAutoHide() {
        hideControlsTimer?.invalidate()
        hideControlsTimer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                withAnimation(.easeInOut(duration: 0.3)) {
                    self?.controlsVisible = false
                }
            }
        }
    }

    private func prefetchNearbyPages() {
        guard !pages.isEmpty else { return }
        let nextIndices = [currentPageIndex + 1, currentPageIndex + 2, currentPageIndex + 3]
        let urlsToPrefetch = nextIndices.compactMap { idx -> URL? in
            guard idx < pages.count else { return nil }
            return pages[idx].url
        }
        Task {
            await ImageDownloadManager.shared.prefetch(urls: urlsToPrefetch)
        }
    }

    public func saveCurrentProgress() {
        db.saveProgress(mangaDexID: mangaId, chapterID: chapter.id, pageIndex: currentPageIndex)
    }

    public func saveCurrentPageImage(window: NSWindow?) {
        guard currentPageIndex < pages.count else { return }
        let page = pages[currentPageIndex]
        guard let image = ImageCache.shared.image(for: page.url) else { return }

        ImageExportManager.shared.exportPage(
            image: image,
            mangaTitle: mangaTitle,
            chapterNumber: chapter.chapterNumber,
            pageNumber: page.pageNumber,
            window: window
        )
    }
}
