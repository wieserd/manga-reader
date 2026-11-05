import Foundation
import AppKit
import OSLog

public struct DownloadedChapterInfo: Identifiable, Hashable, Sendable {
    public let chapterId: String
    public let mangaId: String
    public let mangaTitle: String
    public let chapterDisplayTitle: String
    public let pageCount: Int
    public let sizeBytes: Int64
    public let downloadedAt: Date

    public var id: String { chapterId }
}

@MainActor
public final class ChapterDownloadManager: ObservableObject {
    public static let shared = ChapterDownloadManager()

    @Published public private(set) var activeDownloads: [String: Double] = [:] // chapterId: progress 0.0...1.0
    @Published public private(set) var downloadedChapterIds: Set<String> = []
    @Published public private(set) var downloadedChapters: [DownloadedChapterInfo] = []

    private let fileManager = FileManager.default
    private let downloadsDirectory: URL
    private let logger = Logger(subsystem: "com.mangabar.app", category: "ChapterDownloadManager")
    private let metadataKey = "mangabar_downloaded_chapters_metadata"

    public init() {
        let paths = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let baseDir = paths.first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        downloadsDirectory = baseDir.appendingPathComponent("MangaBar/Downloads", isDirectory: true)

        try? fileManager.createDirectory(at: downloadsDirectory, withIntermediateDirectories: true)
        loadSavedMetadata()
    }

    private func chapterFolder(mangaId: String, chapterId: String) -> URL {
        downloadsDirectory.appendingPathComponent(mangaId).appendingPathComponent(chapterId)
    }

    public func isDownloaded(chapterId: String) -> Bool {
        downloadedChapterIds.contains(chapterId)
    }

    public func getLocalPageURLs(mangaId: String, chapterId: String) -> [URL]? {
        let folder = chapterFolder(mangaId: mangaId, chapterId: chapterId)
        guard fileManager.fileExists(atPath: folder.path) else { return nil }

        guard let contents = try? fileManager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else {
            return nil
        }

        let sorted = contents.filter { $0.pathExtension == "jpg" || $0.pathExtension == "png" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }

        return sorted.isEmpty ? nil : sorted
    }

    public func downloadChapter(
        chapter: Chapter,
        mangaTitle: String,
        mangaId: String
    ) async {
        guard activeDownloads[chapter.id] == nil, !isDownloaded(chapterId: chapter.id) else { return }

        activeDownloads[chapter.id] = 0.05

        do {
            let useDataSaver = AppConfiguration.shared.useDataSaver
            let pages = try await MangaDexAPIClient.shared.getChapterPages(chapterId: chapter.id, dataSaver: useDataSaver)

            guard !pages.isEmpty else {
                activeDownloads.removeValue(forKey: chapter.id)
                return
            }

            let folder = chapterFolder(mangaId: mangaId, chapterId: chapter.id)
            try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)

            var downloadedBytes: Int64 = 0
            for (index, page) in pages.enumerated() {
                var pageData = await ImageDownloadManager.shared.loadData(from: page.url)
                if pageData == nil, let fallback = page.fallbackURL {
                    pageData = await ImageDownloadManager.shared.loadData(from: fallback)
                }

                if let data = pageData {
                    downloadedBytes += Int64(data.count)
                    let filename = String(format: "page_%04d.jpg", index + 1)
                    let fileURL = folder.appendingPathComponent(filename)
                    try? data.write(to: fileURL)
                }

                let progress = Double(index + 1) / Double(pages.count)
                activeDownloads[chapter.id] = progress
            }

            // Save download metadata
            let info = DownloadedChapterInfo(
                chapterId: chapter.id,
                mangaId: mangaId,
                mangaTitle: mangaTitle,
                chapterDisplayTitle: chapter.displayTitle,
                pageCount: pages.count,
                sizeBytes: downloadedBytes,
                downloadedAt: Date()
            )

            downloadedChapterIds.insert(chapter.id)
            downloadedChapters.removeAll { $0.chapterId == chapter.id }
            downloadedChapters.insert(info, at: 0)
            activeDownloads.removeValue(forKey: chapter.id)
            saveMetadata()
            logger.info("Successfully downloaded chapter \(chapter.id) (\(pages.count) pages)")
        } catch {
            activeDownloads.removeValue(forKey: chapter.id)
            logger.error("Failed to download chapter \(chapter.id): \(error.localizedDescription)")
        }
    }

    public func deleteDownload(mangaId: String, chapterId: String) {
        let folder = chapterFolder(mangaId: mangaId, chapterId: chapterId)
        try? fileManager.removeItem(at: folder)
        downloadedChapterIds.remove(chapterId)
        downloadedChapters.removeAll { $0.chapterId == chapterId }
        saveMetadata()
    }

    public func deleteAllDownloads() {
        try? fileManager.removeItem(at: downloadsDirectory)
        try? fileManager.createDirectory(at: downloadsDirectory, withIntermediateDirectories: true)
        downloadedChapterIds.removeAll()
        downloadedChapters.removeAll()
        saveMetadata()
    }

    public func totalDownloadSizeBytes() -> Int64 {
        downloadedChapters.reduce(0) { $0 + $1.sizeBytes }
    }

    private func saveMetadata() {
        if let encoded = try? JSONEncoder().encode(downloadedChapters) {
            UserDefaults.standard.set(encoded, forKey: metadataKey)
        }
    }

    private func loadSavedMetadata() {
        if let data = UserDefaults.standard.data(forKey: metadataKey),
           let decoded = try? JSONDecoder().decode([DownloadedChapterInfo].self, from: data) {
            self.downloadedChapters = decoded
            self.downloadedChapterIds = Set(decoded.map { $0.chapterId })
        }
    }
}

extension DownloadedChapterInfo: Codable {}
