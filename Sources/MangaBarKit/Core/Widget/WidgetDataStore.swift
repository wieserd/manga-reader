import Foundation
import AppKit
#if canImport(WidgetKit)
import WidgetKit
#endif

public struct WidgetReadingItem: Codable, Identifiable, Sendable {
    public var id: String { mangaId }
    public let mangaId: String
    public let mangaTitle: String
    public let chapterId: String
    public let chapterNumber: String
    public let chapterTitle: String?
    public let pageIndex: Int
    public let totalPages: Int
    public let coverLocalPath: String?
    public let coverURL: String?
    public let lastReadAt: Date
    public let progressPercent: Double

    public init(
        mangaId: String,
        mangaTitle: String,
        chapterId: String,
        chapterNumber: String,
        chapterTitle: String? = nil,
        pageIndex: Int = 0,
        totalPages: Int = 0,
        coverLocalPath: String? = nil,
        coverURL: String? = nil,
        lastReadAt: Date = Date()
    ) {
        self.mangaId = mangaId
        self.mangaTitle = mangaTitle
        self.chapterId = chapterId
        self.chapterNumber = chapterNumber
        self.chapterTitle = chapterTitle
        self.pageIndex = pageIndex
        self.totalPages = totalPages
        self.coverLocalPath = coverLocalPath
        self.coverURL = coverURL
        self.lastReadAt = lastReadAt
        if totalPages > 0 {
            self.progressPercent = min(1.0, max(0.0, Double(pageIndex + 1) / Double(totalPages)))
        } else {
            self.progressPercent = 0.0
        }
    }
}

public struct WidgetReleaseItem: Codable, Identifiable, Sendable {
    public var id: String { chapterId }
    public let chapterId: String
    public let mangaId: String
    public let mangaTitle: String
    public let chapterNumber: String
    public let releaseDate: Date
    public let scanlationGroup: String?
    public let coverLocalPath: String?

    public init(
        chapterId: String,
        mangaId: String,
        mangaTitle: String,
        chapterNumber: String,
        releaseDate: Date = Date(),
        scanlationGroup: String? = nil,
        coverLocalPath: String? = nil
    ) {
        self.chapterId = chapterId
        self.mangaId = mangaId
        self.mangaTitle = mangaTitle
        self.chapterNumber = chapterNumber
        self.releaseDate = releaseDate
        self.scanlationGroup = scanlationGroup
        self.coverLocalPath = coverLocalPath
    }
}

public struct WidgetDataPayload: Codable, Sendable {
    public let currentlyReading: WidgetReadingItem?
    public let recentReads: [WidgetReadingItem]
    public let recentReleases: [WidgetReleaseItem]
    public let followedCount: Int
    public let totalUnreadCount: Int
    public let lastUpdated: Date

    public init(
        currentlyReading: WidgetReadingItem? = nil,
        recentReads: [WidgetReadingItem] = [],
        recentReleases: [WidgetReleaseItem] = [],
        followedCount: Int = 0,
        totalUnreadCount: Int = 0,
        lastUpdated: Date = Date()
    ) {
        self.currentlyReading = currentlyReading
        self.recentReads = recentReads
        self.recentReleases = recentReleases
        self.followedCount = followedCount
        self.totalUnreadCount = totalUnreadCount
        self.lastUpdated = lastUpdated
    }

    public static var placeholder: WidgetDataPayload {
        WidgetDataPayload(
            currentlyReading: WidgetReadingItem(
                mangaId: "mock-1",
                mangaTitle: "Frieren: Beyond Journey's End",
                chapterId: "ch-120",
                chapterNumber: "120",
                chapterTitle: "The Hero's Return",
                pageIndex: 14,
                totalPages: 24,
                coverLocalPath: nil,
                coverURL: nil,
                lastReadAt: Date()
            ),
            recentReads: [
                WidgetReadingItem(mangaId: "mock-1", mangaTitle: "Frieren", chapterId: "ch-120", chapterNumber: "120", pageIndex: 14, totalPages: 24),
                WidgetReadingItem(mangaId: "mock-2", mangaTitle: "Solo Leveling", chapterId: "ch-179", chapterNumber: "179", pageIndex: 20, totalPages: 20),
                WidgetReadingItem(mangaId: "mock-3", mangaTitle: "Dungeon Meshi", chapterId: "ch-97", chapterNumber: "97", pageIndex: 5, totalPages: 30)
            ],
            recentReleases: [
                WidgetReleaseItem(chapterId: "ch-rel-1", mangaId: "mock-1", mangaTitle: "Frieren", chapterNumber: "121", releaseDate: Date().addingTimeInterval(-3600), scanlationGroup: "Kirei Cake"),
                WidgetReleaseItem(chapterId: "ch-rel-2", mangaId: "mock-4", mangaTitle: "One Piece", chapterNumber: "1110", releaseDate: Date().addingTimeInterval(-7200), scanlationGroup: "TCB Scans")
            ],
            followedCount: 16,
            totalUnreadCount: 3,
            lastUpdated: Date()
        )
    }
}

public final class WidgetDataStore: @unchecked Sendable {
    public static let shared = WidgetDataStore()

    private let fileManager = FileManager.default

    public var containerDirectory: URL {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("MangaBar/WidgetData", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public var dataFileURL: URL {
        containerDirectory.appendingPathComponent("widget_data.json")
    }

    public var coversDirectory: URL {
        let dir = containerDirectory.appendingPathComponent("covers", isDirectory: true)
        if !fileManager.fileExists(atPath: dir.path) {
            try? fileManager.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    public init() {}

    public func save(_ payload: WidgetDataPayload) {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(payload)
            try data.write(to: dataFileURL, options: .atomic)

            #if canImport(WidgetKit)
            WidgetCenter.shared.reloadAllTimelines()
            #endif
        } catch {
            print("[WidgetDataStore] Failed to write widget_data.json: \(error)")
        }
    }

    public func load() -> WidgetDataPayload? {
        guard let data = try? Data(contentsOf: dataFileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(WidgetDataPayload.self, from: data)
    }

    public func cacheCoverImage(data: Data, mangaId: String) -> String? {
        let dest = coversDirectory.appendingPathComponent("\(mangaId).jpg")
        do {
            try data.write(to: dest, options: .atomic)
            return dest.path
        } catch {
            return nil
        }
    }

    public func localCoverPath(for mangaId: String) -> String? {
        let path = coversDirectory.appendingPathComponent("\(mangaId).jpg").path
        return fileManager.fileExists(atPath: path) ? path : nil
    }
}
