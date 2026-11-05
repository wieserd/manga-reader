import Foundation
import SwiftData
import OSLog

@MainActor
public final class MangaSyncService: ObservableObject {
    public static let shared = MangaSyncService()

    @Published public private(set) var isSyncing: Bool = false
    @Published public private(set) var lastSyncDate: Date?
    @Published public private(set) var recentUpdates: [(manga: MangaEntity, chapter: Chapter)] = []
    @Published public private(set) var unreadCount: Int = 0

    private let apiClient = MangaDexAPIClient.shared
    private let db = DatabaseManager.shared
    private let notifications = NotificationManager.shared
    private let logger = Logger(subsystem: "com.mangabar.app", category: "MangaSyncService")

    private var timer: Timer?

    public init() {
        startTimer()
        updateUnreadCount()
    }

    public func setSyncInterval(_ minutes: Int) {
        timer?.invalidate()
        if minutes > 0 {
            let seconds = TimeInterval(minutes * 60)
            timer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
                Task { @MainActor [weak self] in
                    await self?.syncAllFollowedManga()
                }
            }
        }
    }

    private func startTimer() {
        // Default 30 minutes
        setSyncInterval(30)
    }

    public func updateUnreadCount() {
        let descriptor = FetchDescriptor<ChapterEntity>(
            predicate: #Predicate { $0.isUnread == true }
        )
        let unreadChapters = (try? db.context.fetch(descriptor)) ?? []
        self.unreadCount = unreadChapters.count
    }

    public func syncAllFollowedManga() async {
        guard !isSyncing else { return }
        isSyncing = true
        defer {
            isSyncing = false
            lastSyncDate = Date()
            updateUnreadCount()
        }

        logger.info("Starting synchronization of followed manga...")

        let descriptor = FetchDescriptor<MangaEntity>(
            predicate: #Predicate { $0.isFollowed == true }
        )
        let followedManga = (try? db.context.fetch(descriptor)) ?? []

        var newRecentUpdates: [(manga: MangaEntity, chapter: Chapter)] = []

        for manga in followedManga {
            do {
                let preferredLangs = AppConfiguration.shared.preferredLanguages
                let chapters = try await apiClient.getMangaFeed(
                    mangaId: manga.mangaDexID,
                    limit: 10,
                    languages: preferredLangs,
                    order: ["chapter": "desc"]
                )

                guard let latestChapter = chapters.first else { continue }

                // Check sync state
                let targetMangaId = manga.mangaDexID
                let syncDescriptor = FetchDescriptor<SyncStateEntity>(
                    predicate: #Predicate { $0.mangaDexID == targetMangaId }
                )
                let syncState = try? db.context.fetch(syncDescriptor).first

                if let state = syncState {
                    if let lastId = state.lastKnownChapterID, lastId != latestChapter.id {
                        // New chapter released!
                        state.lastKnownChapterID = latestChapter.id
                        state.lastKnownChapterDate = latestChapter.publishedAt
                        state.lastSuccessfulSync = Date()

                        manga.latestKnownChapter = latestChapter.chapterNumber
                        manga.lastUpdated = latestChapter.publishedAt ?? Date()

                        // Insert new chapter record
                        db.markChapterRead(chapterID: latestChapter.id, mangaDexID: manga.mangaDexID, isRead: false)

                        // Send notification
                        notifications.notifyNewChapter(
                            mangaTitle: manga.title,
                            mangaId: manga.mangaDexID,
                            chapter: latestChapter
                        )

                        newRecentUpdates.append((manga: manga, chapter: latestChapter))
                    } else {
                        state.lastSuccessfulSync = Date()
                    }
                } else {
                    // First time sync for this manga
                    let newState = SyncStateEntity(
                        mangaDexID: manga.mangaDexID,
                        lastSuccessfulSync: Date(),
                        lastKnownChapterID: latestChapter.id,
                        lastKnownChapterDate: latestChapter.publishedAt
                    )
                    db.context.insert(newState)
                    manga.latestKnownChapter = latestChapter.chapterNumber
                    manga.lastUpdated = latestChapter.publishedAt ?? Date()
                    newRecentUpdates.append((manga: manga, chapter: latestChapter))
                }

                try? db.context.save()
            } catch {
                logger.error("Failed to sync manga \(manga.title): \(error.localizedDescription)")
            }
        }

        if !newRecentUpdates.isEmpty {
            self.recentUpdates = newRecentUpdates
        }
    }
}
