import Foundation
import SwiftData

@Model
public final class MangaEntity {
    @Attribute(.unique) public var mangaDexID: String
    public var id: UUID
    public var title: String
    public var descriptionText: String?
    public var coverURL: String?
    public var author: String?
    public var artist: String?
    public var status: String?
    public var contentRating: String?
    public var originalLanguage: String?
    public var readingStatusRaw: String
    public var isFollowed: Bool
    public var dateAdded: Date
    public var lastUpdated: Date?
    public var latestKnownChapter: String?

    public init(
        mangaDexID: String,
        title: String,
        descriptionText: String? = nil,
        coverURL: String? = nil,
        author: String? = nil,
        artist: String? = nil,
        status: String? = nil,
        contentRating: String? = nil,
        originalLanguage: String? = nil,
        readingStatus: ReadingStatus = .following,
        isFollowed: Bool = true,
        dateAdded: Date = Date(),
        lastUpdated: Date? = nil,
        latestKnownChapter: String? = nil
    ) {
        self.id = UUID()
        self.mangaDexID = mangaDexID
        self.title = title
        self.descriptionText = descriptionText
        self.coverURL = coverURL
        self.author = author
        self.artist = artist
        self.status = status
        self.contentRating = contentRating
        self.originalLanguage = originalLanguage
        self.readingStatusRaw = readingStatus.rawValue
        self.isFollowed = isFollowed
        self.dateAdded = dateAdded
        self.lastUpdated = lastUpdated
        self.latestKnownChapter = latestKnownChapter
    }

    public var readingStatus: ReadingStatus {
        get { ReadingStatus(rawValue: readingStatusRaw) ?? .following }
        set { readingStatusRaw = newValue.rawValue }
    }

    public func toDomain() -> Manga {
        Manga(
            id: mangaDexID,
            title: title,
            alternativeTitles: [],
            description: descriptionText ?? "",
            coverFileName: nil,
            coverURL: coverURL.flatMap { URL(string: $0) },
            authorId: nil,
            author: author,
            artistId: nil,
            artist: artist,
            status: status,
            contentRating: contentRating,
            originalLanguage: originalLanguage,
            lastUpdated: lastUpdated
        )
    }
}

@Model
public final class ChapterEntity {
    @Attribute(.unique) public var mangaDexChapterID: String
    public var id: UUID
    public var mangaDexID: String
    public var chapterNumber: String?
    public var volume: String?
    public var title: String?
    public var language: String?
    public var scanlationGroupName: String?
    public var publishedAt: Date?
    public var isRead: Bool
    public var isUnread: Bool

    public init(
        mangaDexChapterID: String,
        mangaDexID: String,
        chapterNumber: String? = nil,
        volume: String? = nil,
        title: String? = nil,
        language: String? = "en",
        scanlationGroupName: String? = nil,
        publishedAt: Date? = nil,
        isRead: Bool = false,
        isUnread: Bool = true
    ) {
        self.id = UUID()
        self.mangaDexChapterID = mangaDexChapterID
        self.mangaDexID = mangaDexID
        self.chapterNumber = chapterNumber
        self.volume = volume
        self.title = title
        self.language = language
        self.scanlationGroupName = scanlationGroupName
        self.publishedAt = publishedAt
        self.isRead = isRead
        self.isUnread = isUnread
    }
}

@Model
public final class ReadingProgressEntity {
    @Attribute(.unique) public var mangaDexID: String
    public var id: UUID
    public var chapterID: String
    public var pageIndex: Int
    public var lastReadAt: Date

    public init(
        mangaDexID: String,
        chapterID: String,
        pageIndex: Int,
        lastReadAt: Date = Date()
    ) {
        self.id = UUID()
        self.mangaDexID = mangaDexID
        self.chapterID = chapterID
        self.pageIndex = pageIndex
        self.lastReadAt = lastReadAt
    }
}

@Model
public final class CollectionEntity {
    public var id: UUID
    public var name: String
    public var createdAt: Date
    public var sortOrder: Int

    public init(
        id: UUID = UUID(),
        name: String,
        createdAt: Date = Date(),
        sortOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.sortOrder = sortOrder
    }
}

@Model
public final class CollectionMembershipEntity {
    public var id: UUID
    public var collectionID: UUID
    public var mangaDexID: String
    public var sortOrder: Int

    public init(
        id: UUID = UUID(),
        collectionID: UUID,
        mangaDexID: String,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.collectionID = collectionID
        self.mangaDexID = mangaDexID
        self.sortOrder = sortOrder
    }
}

@Model
public final class SyncStateEntity {
    @Attribute(.unique) public var mangaDexID: String
    public var id: UUID
    public var lastSuccessfulSync: Date?
    public var lastKnownChapterID: String?
    public var lastKnownChapterDate: Date?

    public init(
        mangaDexID: String,
        lastSuccessfulSync: Date? = nil,
        lastKnownChapterID: String? = nil,
        lastKnownChapterDate: Date? = nil
    ) {
        self.id = UUID()
        self.mangaDexID = mangaDexID
        self.lastSuccessfulSync = lastSuccessfulSync
        self.lastKnownChapterID = lastKnownChapterID
        self.lastKnownChapterDate = lastKnownChapterDate
    }
}
