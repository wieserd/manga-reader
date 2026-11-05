import SwiftUI

public struct DownloadsView: View {
    @ObservedObject private var downloadManager = ChapterDownloadManager.shared
    @ObservedObject private var appConfig = AppConfiguration.shared

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Downloaded Chapters")
                        .font(.title2.bold())
                    Text("Total offline storage: \(ByteCountFormatter.string(fromByteCount: downloadManager.totalDownloadSizeBytes(), countStyle: .file))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if !downloadManager.downloadedChapters.isEmpty {
                    Button(role: .destructive) {
                        downloadManager.deleteAllDownloads()
                    } label: {
                        Label("Delete All", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()

            Divider()

            if downloadManager.downloadedChapters.isEmpty {
                VStack(spacing: 14) {
                    Image(systemName: "arrow.down.circle")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("No downloaded chapters")
                        .font(.headline)
                    Text("Download chapters from any manga details page to read them anytime, even without an internet connection.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(downloadManager.downloadedChapters) { item in
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.mangaTitle)
                                    .font(.headline)
                                Text(item.chapterDisplayTitle)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                HStack(spacing: 10) {
                                    Text("\(item.pageCount) pages")
                                    Text("•")
                                    Text(ByteCountFormatter.string(fromByteCount: item.sizeBytes, countStyle: .file))
                                    Text("•")
                                    Text(item.downloadedAt.formatted(date: .abbreviated, time: .shortened))
                                }
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            }

                            Spacer()

                            // Read offline button
                            Button("Read") {
                                let chapter = Chapter(
                                    id: item.chapterId,
                                    mangaId: item.mangaId,
                                    chapterNumber: nil,
                                    title: item.chapterDisplayTitle
                                )
                                appConfig.openReader(
                                    chapter: chapter,
                                    mangaTitle: item.mangaTitle,
                                    mangaId: item.mangaId
                                )
                            }
                            .buttonStyle(.borderedProminent)

                            // Delete button
                            Button(role: .destructive) {
                                downloadManager.deleteDownload(mangaId: item.mangaId, chapterId: item.chapterId)
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.plain)
                            .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }
}
