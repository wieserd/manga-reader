import Foundation

public enum ReadingStatus: String, Codable, CaseIterable, Identifiable, Sendable {
    case reading = "Reading"
    case following = "Following"
    case planToRead = "Plan to Read"
    case completed = "Completed"
    case onHold = "On Hold"
    case dropped = "Dropped"

    public var id: String { rawValue }

    public var iconName: String {
        switch self {
        case .reading: return "book.fill"
        case .following: return "bookmark.fill"
        case .planToRead: return "clock.fill"
        case .completed: return "checkmark.seal.fill"
        case .onHold: return "pause.circle.fill"
        case .dropped: return "xmark.circle.fill"
        }
    }
}

public struct MangaTag: Codable, Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let group: String

    public init(id: String, name: String, group: String) {
        self.id = id
        self.name = name
        self.group = group
    }
}

public struct Manga: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let alternativeTitles: [String]
    public let description: String
    public let coverFileName: String?
    public let coverURL: URL?
    public let authorId: String?
    public let author: String?
    public let artistId: String?
    public let artist: String?
    public let status: String?
    public let contentRating: String?
    public let originalLanguage: String?
    public let publicationDemographic: String?
    public let year: Int?
    public let tags: [MangaTag]
    public let lastUpdated: Date?

    public init(
        id: String,
        title: String,
        alternativeTitles: [String] = [],
        description: String = "",
        coverFileName: String? = nil,
        coverURL: URL? = nil,
        authorId: String? = nil,
        author: String? = nil,
        artistId: String? = nil,
        artist: String? = nil,
        status: String? = nil,
        contentRating: String? = nil,
        originalLanguage: String? = nil,
        publicationDemographic: String? = nil,
        year: Int? = nil,
        tags: [MangaTag] = [],
        lastUpdated: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.alternativeTitles = alternativeTitles
        self.description = description
        self.coverFileName = coverFileName
        self.coverURL = coverURL
        self.authorId = authorId
        self.author = author
        self.artistId = artistId
        self.artist = artist
        self.status = status
        self.contentRating = contentRating
        self.originalLanguage = originalLanguage
        self.publicationDemographic = publicationDemographic
        self.year = year
        self.tags = tags
        self.lastUpdated = lastUpdated
    }
}

public struct Chapter: Identifiable, Hashable, Sendable {
    public let id: String
    public let mangaId: String
    public let chapterNumber: String?
    public let volume: String?
    public let title: String?
    public let language: String?
    public let scanlationGroup: String?
    public let publishedAt: Date?
    public let pagesCount: Int
    public let externalUrl: String?

    public init(
        id: String,
        mangaId: String,
        chapterNumber: String?,
        volume: String? = nil,
        title: String? = nil,
        language: String? = "en",
        scanlationGroup: String? = nil,
        publishedAt: Date? = nil,
        pagesCount: Int = 0,
        externalUrl: String? = nil
    ) {
        self.id = id
        self.mangaId = mangaId
        self.chapterNumber = chapterNumber
        self.volume = volume
        self.title = title
        self.language = language
        self.scanlationGroup = scanlationGroup
        self.publishedAt = publishedAt
        self.pagesCount = pagesCount
        self.externalUrl = externalUrl
    }

    public var displayTitle: String {
        var components: [String] = []
        if let vol = volume, !vol.isEmpty {
            components.append("Vol. \(vol)")
        }
        if let ch = chapterNumber, !ch.isEmpty {
            components.append("Ch. \(ch)")
        } else {
            components.append("Chapter")
        }
        if let t = title, !t.isEmpty {
            components.append("- \(t)")
        }
        return components.joined(separator: " ")
    }
}

public struct ChapterPage: Identifiable, Hashable, Sendable {
    public let id: Int
    public let pageNumber: Int
    public let url: URL
    public let fallbackURL: URL?

    public init(pageNumber: Int, url: URL, fallbackURL: URL? = nil) {
        self.id = pageNumber
        self.pageNumber = pageNumber
        self.url = url
        self.fallbackURL = fallbackURL
    }
}
