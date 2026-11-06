import Foundation
import AppKit
import PDFKit
import OSLog

@MainActor
public final class PDFExportManager {
    public static let shared = PDFExportManager()

    private let logger = Logger(subsystem: "com.mangabar.app", category: "PDFExportManager")
    private let apiClient = MangaDexAPIClient.shared
    private let downloadManager = ImageDownloadManager.shared
    private let chapterDownloadManager = ChapterDownloadManager.shared

    public init() {}

    public func exportChaptersToPDF(
        manga: Manga,
        chapters: [Chapter],
        onProgress: @escaping @MainActor (Double, String) -> Void
    ) async throws -> URL {
        guard !chapters.isEmpty else {
            throw NSError(domain: "PDFExport", code: 400, userInfo: [NSLocalizedDescriptionKey: "No chapters selected for PDF export."])
        }

        // Limit to 10 chapters
        let limitedChapters = Array(chapters.prefix(10))

        // Sort chapters chronologically ascending (Chapter 1, 2, 3...)
        let sortedChapters = ReaderViewModel.sortChronologically(limitedChapters)

        let pdfDocument = PDFDocument()
        let totalChapters = Double(sortedChapters.count)

        for (chapterIndex, chapter) in sortedChapters.enumerated() {
            let chapterBaseProgress = Double(chapterIndex) / totalChapters
            let chapterProgressSpan = 1.0 / totalChapters
            let chLabel = chapter.chapterNumber.map { "Ch. \($0)" } ?? "Chapter"

            onProgress(chapterBaseProgress, "Preparing \(chLabel)...")

            // 1. Get page URLs (from local download cache if available, or fetch from API)
            let pageURLs: [URL]
            if let localPages = chapterDownloadManager.getLocalPageURLs(mangaId: manga.id, chapterId: chapter.id), !localPages.isEmpty {
                pageURLs = localPages
            } else {
                onProgress(chapterBaseProgress, "Fetching pages for \(chLabel)...")
                let pages = try await apiClient.getChapterPages(chapterId: chapter.id, dataSaver: false)
                pageURLs = pages.map { $0.url }
            }

            guard !pageURLs.isEmpty else { continue }
            let totalPages = Double(pageURLs.count)

            // 2. Fetch or load image for each page
            for (pageIndex, url) in pageURLs.enumerated() {
                let pageProgress = chapterBaseProgress + (Double(pageIndex) / totalPages) * chapterProgressSpan
                onProgress(pageProgress, "\(chLabel) • Page \(pageIndex + 1) of \(pageURLs.count)...")

                let nsImage: NSImage?
                if url.isFileURL {
                    nsImage = NSImage(contentsOf: url)
                } else {
                    if let data = await downloadManager.loadData(from: url) {
                        nsImage = NSImage(data: data)
                    } else {
                        nsImage = nil
                    }
                }

                if let image = nsImage, let pdfPage = PDFPage(image: image) {
                    pdfDocument.insert(pdfPage, at: pdfDocument.pageCount)
                }
            }
        }

        guard pdfDocument.pageCount > 0 else {
            throw NSError(domain: "PDFExport", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to compile any pages into PDF."])
        }

        onProgress(0.98, "Writing PDF file to Downloads...")

        // Generate output file URL in ~/Downloads
        let fileURL = generateOutputURL(mangaTitle: manga.title, sortedChapters: sortedChapters)

        guard pdfDocument.write(to: fileURL) else {
            throw NSError(domain: "PDFExport", code: 500, userInfo: [NSLocalizedDescriptionKey: "Failed to write PDF to \(fileURL.path)."])
        }

        onProgress(1.0, "PDF export complete!")
        return fileURL
    }

    public func generateOutputURL(mangaTitle: String, sortedChapters: [Chapter]) -> URL {
        let cleanTitle = sanitizeFilename(mangaTitle)
        let chFirst = sortedChapters.first?.chapterNumber?.replacingOccurrences(of: ".", with: "_") ?? "start"
        let chLast = sortedChapters.last?.chapterNumber?.replacingOccurrences(of: ".", with: "_") ?? "end"

        let chapterRangeStr = (sortedChapters.count > 1) ? "Ch_\(chFirst)-\(chLast)" : "Ch_\(chFirst)"
        let filename = "\(cleanTitle)_\(chapterRangeStr).pdf"

        let downloadsDir = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())

        var targetURL = downloadsDir.appendingPathComponent(filename)
        var counter = 1
        while FileManager.default.fileExists(atPath: targetURL.path) {
            let uniqueName = "\(cleanTitle)_\(chapterRangeStr)_(\(counter)).pdf"
            targetURL = downloadsDir.appendingPathComponent(uniqueName)
            counter += 1
        }

        return targetURL
    }

    private func sanitizeFilename(_ name: String) -> String {
        let invalidCharacters = CharacterSet(charactersIn: "\\/:*?\"<>| ")
        return name.components(separatedBy: invalidCharacters).filter { !$0.isEmpty }.joined(separator: "_")
    }
}
