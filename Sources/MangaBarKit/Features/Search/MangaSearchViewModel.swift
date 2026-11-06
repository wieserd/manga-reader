import Foundation
import Combine

@MainActor
public final class MangaSearchViewModel: ObservableObject {
    @Published public var searchQuery: String = ""
    @Published public private(set) var searchResults: [Manga] = []
    @Published public private(set) var localResults: [Manga] = []
    @Published public private(set) var isLoading: Bool = false
    @Published public private(set) var errorMessage: String?
    @Published public var searchHistory: [String] = []

    public var filteredRemoteResults: [Manga] {
        searchResults.filter { remote in
            !localResults.contains(where: { $0.id == remote.id })
        }
    }

    // Filter properties
    @Published public var selectedSortOrder: String = "latestUploadedChapter"
    @Published public var selectedContentRating: Set<String> = ["safe", "suggestive"]
    @Published public var selectedTag: MangaTag?
    @Published public var selectedAuthor: AppConfiguration.AuthorFilter?

    private var currentSearchTask: Task<Void, Never>?
    private var cancellables = Set<AnyCancellable>()
    private let apiClient: MangaDexAPIClient
    private let db: DatabaseManager
    private let historyKey = "mangabar_search_history"

    public init(db: DatabaseManager = .shared, apiClient: MangaDexAPIClient = .shared) {
        self.db = db
        self.apiClient = apiClient
        self.searchHistory = UserDefaults.standard.stringArray(forKey: historyKey) ?? []

        // Instant 0ms local library search
        $searchQuery
            .sink { [weak self] query in
                self?.performLocalSearch(query: query)
            }
            .store(in: &cancellables)

        // Debounce remote search query input by 400ms
        $searchQuery
            .debounce(for: .milliseconds(400), scheduler: DispatchQueue.main)
            .removeDuplicates()
            .sink { [weak self] query in
                self?.performSearch(query: query)
            }
            .store(in: &cancellables)
    }

    private func performLocalSearch(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            localResults = []
        } else {
            localResults = db.searchLocalManga(query: trimmed)
        }
    }

    public func searchByTag(_ tag: MangaTag) {
        self.selectedTag = tag
        self.selectedAuthor = nil
        performSearch(query: searchQuery)
    }

    public func searchByAuthor(_ author: AppConfiguration.AuthorFilter) {
        self.selectedAuthor = author
        self.selectedTag = nil
        searchQuery = ""
        performSearch(query: "")
    }

    public func clearTag() {
        self.selectedTag = nil
        if searchQuery.isEmpty && selectedAuthor == nil {
            loadPopularDiscover()
        } else {
            performSearch(query: searchQuery)
        }
    }

    public func clearAuthor() {
        self.selectedAuthor = nil
        if searchQuery.isEmpty && selectedTag == nil {
            loadPopularDiscover()
        } else {
            performSearch(query: searchQuery)
        }
    }

    public func performSearch(query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        currentSearchTask?.cancel()

        guard !trimmed.isEmpty || selectedTag != nil || selectedAuthor != nil else {
            searchResults = []
            isLoading = false
            errorMessage = nil
            return
        }

        if !trimmed.isEmpty {
            saveToHistory(query: trimmed)
        }

        isLoading = true
        errorMessage = nil

        currentSearchTask = Task {
            do {
                let preferredLangs = AppConfiguration.shared.preferredLanguages
                let includedTags = selectedTag.map { [$0.id] } ?? []
                var authorIds: [String] = []
                var searchParam: String? = trimmed.isEmpty ? nil : trimmed

                if let author = selectedAuthor {
                    if let aid = author.id {
                        authorIds = [aid]
                    } else if searchParam == nil {
                        searchParam = author.name
                    }
                }

                let results = try await apiClient.searchManga(
                    query: searchParam,
                    limit: 30,
                    offset: 0,
                    includedTags: includedTags,
                    authors: authorIds,
                    contentRatings: Array(selectedContentRating),
                    languages: preferredLangs,
                    sortOrder: [selectedSortOrder: "desc"]
                )
                guard !Task.isCancelled else { return }
                self.searchResults = results
                self.isLoading = false
            } catch {
                guard !Task.isCancelled else { return }
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    public func loadPopularDiscover() {
        guard searchResults.isEmpty && searchQuery.isEmpty else { return }
        isLoading = true
        errorMessage = nil

        Task {
            do {
                let results = try await apiClient.searchManga(
                    query: nil,
                    limit: 30,
                    offset: 0,
                    contentRatings: ["safe", "suggestive"],
                    sortOrder: ["followedCount": "desc"]
                )
                self.searchResults = results
                self.isLoading = false
            } catch {
                self.isLoading = false
                self.errorMessage = error.localizedDescription
            }
        }
    }

    private func saveToHistory(query: String) {
        var history = searchHistory.filter { $0.caseInsensitiveCompare(query) != .orderedSame }
        history.insert(query, at: 0)
        if history.count > 10 {
            history = Array(history.prefix(10))
        }
        searchHistory = history
        UserDefaults.standard.set(history, forKey: historyKey)
    }

    public func clearHistory() {
        searchHistory = []
        UserDefaults.standard.removeObject(forKey: historyKey)
    }
}
