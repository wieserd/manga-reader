import Foundation
import SwiftData
import OSLog

@MainActor
public final class DatabaseManager: ObservableObject {
    public static let shared = DatabaseManager()

    public let container: ModelContainer
    public var context: ModelContext {
        container.mainContext
    }

    private let logger = Logger(subsystem: "com.mangabar.app", category: "DatabaseManager")

    public init(inMemory: Bool = false) {
        let schema = Schema([
            MangaEntity.self,
            ChapterEntity.self,
            ReadingProgressEntity.self,
            CollectionEntity.self,
            CollectionMembershipEntity.self,
            SyncStateEntity.self
        ])

        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )

        do {
            self.container = try ModelContainer(for: schema, configurations: [config])
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error.localizedDescription)")
        }
    }

    // MARK: - Manga Operations

    public func getManga(mangaDexID: String) -> MangaEntity? {
        var descriptor = FetchDescriptor<MangaEntity>(
            predicate: #Predicate { $0.mangaDexID == mangaDexID }
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    public func searchLocalManga(query: String) -> [Manga] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let descriptor = FetchDescriptor<MangaEntity>(
            sortBy: [SortDescriptor(\.lastUpdated, order: .reverse)]
        )
        guard let allEntities = try? context.fetch(descriptor) else { return [] }

        return allEntities
            .filter { entity in
                entity.title.localizedCaseInsensitiveContains(trimmed) ||
                (entity.author?.localizedCaseInsensitiveContains(trimmed) == true) ||
                (entity.artist?.localizedCaseInsensitiveContains(trimmed) == true)
            }
            .map { $0.toDomain() }
    }

    public func saveOrUpdateManga(from domain: Manga, readingStatus: ReadingStatus? = nil, isFollowed: Bool? = nil) -> MangaEntity {
        if let existing = getManga(mangaDexID: domain.id) {
            existing.title = domain.title
            existing.descriptionText = domain.description
            existing.coverURL = domain.coverURL?.absoluteString
            existing.author = domain.author
            existing.artist = domain.artist
            existing.status = domain.status
            existing.contentRating = domain.contentRating
            existing.originalLanguage = domain.originalLanguage
            existing.lastUpdated = domain.lastUpdated ?? Date()

            if let readingStatus = readingStatus {
                existing.readingStatus = readingStatus
            }
            if let isFollowed = isFollowed {
                existing.isFollowed = isFollowed
            }

            try? context.save()
            return existing
        } else {
            let entity = MangaEntity(
                mangaDexID: domain.id,
                title: domain.title,
                descriptionText: domain.description,
                coverURL: domain.coverURL?.absoluteString,
                author: domain.author,
                artist: domain.artist,
                status: domain.status,
                contentRating: domain.contentRating,
                originalLanguage: domain.originalLanguage,
                readingStatus: readingStatus ?? .following,
                isFollowed: isFollowed ?? true,
                dateAdded: Date(),
                lastUpdated: domain.lastUpdated
            )
            context.insert(entity)
            try? context.save()
            return entity
        }
    }

    public func setFollowed(manga: Manga, followed: Bool) {
        let entity = saveOrUpdateManga(from: manga, isFollowed: followed)
        entity.isFollowed = followed
        try? context.save()
    }

    public func setReadingStatus(manga: Manga, status: ReadingStatus) {
        let entity = saveOrUpdateManga(from: manga, readingStatus: status)
        entity.readingStatus = status
        try? context.save()
    }

    public func deleteManga(mangaDexID: String) {
        if let entity = getManga(mangaDexID: mangaDexID) {
            context.delete(entity)
            try? context.save()
        }
    }

    // MARK: - Chapter Operations

    public func getChapter(chapterID: String) -> ChapterEntity? {
        var descriptor = FetchDescriptor<ChapterEntity>(
            predicate: #Predicate { $0.mangaDexChapterID == chapterID }
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    public func getChapters(mangaDexID: String) -> [ChapterEntity] {
        let descriptor = FetchDescriptor<ChapterEntity>(
            predicate: #Predicate { $0.mangaDexID == mangaDexID }
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    public func markChapterRead(chapterID: String, mangaDexID: String, isRead: Bool) {
        if let existing = getChapter(chapterID: chapterID) {
            existing.isRead = isRead
            existing.isUnread = !isRead
        } else {
            let entity = ChapterEntity(
                mangaDexChapterID: chapterID,
                mangaDexID: mangaDexID,
                isRead: isRead,
                isUnread: !isRead
            )
            context.insert(entity)
        }
        try? context.save()
    }

    public func markChaptersRead(chapterIDs: [String], mangaDexID: String, isRead: Bool) {
        for chId in chapterIDs {
            if let existing = getChapter(chapterID: chId) {
                existing.isRead = isRead
                existing.isUnread = !isRead
            } else {
                let entity = ChapterEntity(
                    mangaDexChapterID: chId,
                    mangaDexID: mangaDexID,
                    isRead: isRead,
                    isUnread: !isRead
                )
                context.insert(entity)
            }
        }
        try? context.save()
    }

    // MARK: - Progress Operations

    public struct ResumeReadingInfo: Sendable {
        public let mangaDexID: String
        public let chapterID: String
        public let mangaTitle: String
        public let coverURL: URL?
        public let chapterNumber: String?
        public let chapterTitle: String?
        public let pageIndex: Int
        public let lastReadAt: Date
    }

    public func getLatestReadingSession() -> ResumeReadingInfo? {
        var descriptor = FetchDescriptor<ReadingProgressEntity>(
            sortBy: [SortDescriptor(\.lastReadAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        guard let progress = try? context.fetch(descriptor).first else { return nil }

        let manga = getManga(mangaDexID: progress.mangaDexID)
        let chapter = getChapter(chapterID: progress.chapterID)

        let title = manga?.title ?? "Manga"
        let cover = manga?.coverURL.flatMap { URL(string: $0) }

        return ResumeReadingInfo(
            mangaDexID: progress.mangaDexID,
            chapterID: progress.chapterID,
            mangaTitle: title,
            coverURL: cover,
            chapterNumber: chapter?.chapterNumber,
            chapterTitle: chapter?.title,
            pageIndex: progress.pageIndex,
            lastReadAt: progress.lastReadAt
        )
    }

    public func getProgress(mangaDexID: String) -> ReadingProgressEntity? {
        var descriptor = FetchDescriptor<ReadingProgressEntity>(
            predicate: #Predicate { $0.mangaDexID == mangaDexID }
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    public func saveProgress(mangaDexID: String, chapterID: String, pageIndex: Int) {
        if let existing = getProgress(mangaDexID: mangaDexID) {
            existing.chapterID = chapterID
            existing.pageIndex = pageIndex
            existing.lastReadAt = Date()
        } else {
            let entity = ReadingProgressEntity(
                mangaDexID: mangaDexID,
                chapterID: chapterID,
                pageIndex: pageIndex,
                lastReadAt: Date()
            )
            context.insert(entity)
        }
        // Also mark chapter as read if advanced
        markChapterRead(chapterID: chapterID, mangaDexID: mangaDexID, isRead: true)
        try? context.save()
        syncWidgets()
    }

    public func syncWidgets() {
        let latest = getLatestReadingSession()
        let currentItem: WidgetReadingItem?
        if let latest = latest {
            let coverPath = WidgetDataStore.shared.localCoverPath(for: latest.mangaDexID)
            currentItem = WidgetReadingItem(
                mangaId: latest.mangaDexID,
                mangaTitle: latest.mangaTitle,
                chapterId: latest.chapterID,
                chapterNumber: latest.chapterNumber ?? "1",
                chapterTitle: latest.chapterTitle,
                pageIndex: latest.pageIndex,
                totalPages: 0,
                coverLocalPath: coverPath,
                coverURL: latest.coverURL?.absoluteString,
                lastReadAt: latest.lastReadAt
            )
        } else {
            currentItem = nil
        }

        var progressDesc = FetchDescriptor<ReadingProgressEntity>(
            sortBy: [SortDescriptor(\.lastReadAt, order: .reverse)]
        )
        progressDesc.fetchLimit = 3
        let progressList = (try? context.fetch(progressDesc)) ?? []
        let recentReads: [WidgetReadingItem] = progressList.compactMap { p in
            guard let m = getManga(mangaDexID: p.mangaDexID) else { return nil }
            let ch = getChapter(chapterID: p.chapterID)
            let coverPath = WidgetDataStore.shared.localCoverPath(for: p.mangaDexID)
            return WidgetReadingItem(
                mangaId: p.mangaDexID,
                mangaTitle: m.title,
                chapterId: p.chapterID,
                chapterNumber: ch?.chapterNumber ?? "1",
                chapterTitle: ch?.title,
                pageIndex: p.pageIndex,
                totalPages: 0,
                coverLocalPath: coverPath,
                coverURL: m.coverURL,
                lastReadAt: p.lastReadAt
            )
        }

        let mangaDesc = FetchDescriptor<MangaEntity>(
            predicate: #Predicate { $0.isFollowed == true }
        )
        let followedManga = (try? context.fetch(mangaDesc)) ?? []

        let chDesc = FetchDescriptor<ChapterEntity>(
            predicate: #Predicate { $0.isUnread == true }
        )
        let unreadCount = (try? context.fetchCount(chDesc)) ?? 0

        var unreadDesc = FetchDescriptor<ChapterEntity>(
            predicate: #Predicate { $0.isUnread == true },
            sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
        )
        unreadDesc.fetchLimit = 5
        let recentUnread = (try? context.fetch(unreadDesc)) ?? []
        let recentReleases: [WidgetReleaseItem] = recentUnread.compactMap { ch in
            guard let m = getManga(mangaDexID: ch.mangaDexID) else { return nil }
            let coverPath = WidgetDataStore.shared.localCoverPath(for: ch.mangaDexID)
            return WidgetReleaseItem(
                chapterId: ch.mangaDexChapterID,
                mangaId: ch.mangaDexID,
                mangaTitle: m.title,
                chapterNumber: ch.chapterNumber ?? "1",
                releaseDate: ch.publishedAt ?? Date(),
                scanlationGroup: ch.scanlationGroupName,
                coverLocalPath: coverPath
            )
        }

        let payload = WidgetDataPayload(
            currentlyReading: currentItem,
            recentReads: recentReads,
            recentReleases: recentReleases,
            followedCount: followedManga.count,
            totalUnreadCount: unreadCount,
            lastUpdated: Date()
        )
        WidgetDataStore.shared.save(payload)
    }

    // MARK: - Collections Operations

    public func getCollections() -> [CollectionEntity] {
        let descriptor = FetchDescriptor<CollectionEntity>(
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    public func createCollection(name: String) -> CollectionEntity {
        let collections = getCollections()
        let entity = CollectionEntity(name: name, createdAt: Date(), sortOrder: collections.count)
        context.insert(entity)
        try? context.save()
        return entity
    }

    public func deleteCollection(id: UUID) {
        let descriptor = FetchDescriptor<CollectionEntity>(
            predicate: #Predicate { $0.id == id }
        )
        if let col = try? context.fetch(descriptor).first {
            context.delete(col)
        }

        // Delete memberships
        let memberDescriptor = FetchDescriptor<CollectionMembershipEntity>(
            predicate: #Predicate { $0.collectionID == id }
        )
        if let members = try? context.fetch(memberDescriptor) {
            for m in members {
                context.delete(m)
            }
        }
        try? context.save()
    }

    public func addMangaToCollection(collectionID: UUID, mangaDexID: String) {
        var descriptor = FetchDescriptor<CollectionMembershipEntity>(
            predicate: #Predicate { $0.collectionID == collectionID && $0.mangaDexID == mangaDexID }
        )
        descriptor.fetchLimit = 1
        if (try? context.fetch(descriptor).first) == nil {
            let membership = CollectionMembershipEntity(collectionID: collectionID, mangaDexID: mangaDexID)
            context.insert(membership)
            try? context.save()
        }
    }

    public func removeMangaFromCollection(collectionID: UUID, mangaDexID: String) {
        let descriptor = FetchDescriptor<CollectionMembershipEntity>(
            predicate: #Predicate { $0.collectionID == collectionID && $0.mangaDexID == mangaDexID }
        )
        if let members = try? context.fetch(descriptor) {
            for m in members {
                context.delete(m)
            }
            try? context.save()
        }
    }

    public func getMangaIDsInCollection(collectionID: UUID) -> [String] {
        let descriptor = FetchDescriptor<CollectionMembershipEntity>(
            predicate: #Predicate { $0.collectionID == collectionID },
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        let members = (try? context.fetch(descriptor)) ?? []
        return members.map { $0.mangaDexID }
    }
}
