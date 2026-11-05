import SwiftUI
import SwiftData

public struct MangaCardView: View {
    public let manga: Manga
    public let onSelect: () -> Void

    @ObservedObject private var db = DatabaseManager.shared

    public init(manga: Manga, onSelect: @escaping () -> Void) {
        self.manga = manga
        self.onSelect = onSelect
    }

    private var localEntity: MangaEntity? {
        db.getManga(mangaDexID: manga.id)
    }

    public var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    MangaCoverAsyncImage(
                        url: manga.coverURL,
                        height: 200,
                        cornerRadius: 8
                    )
                    .frame(maxWidth: .infinity)

                    // Unread badge or Status Pill
                    if let entity = localEntity {
                        HStack(spacing: 4) {
                            Image(systemName: entity.readingStatus.iconName)
                                .font(.caption2)
                            Text(entity.readingStatus.rawValue)
                                .font(.caption2.bold())
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(.ultraThinMaterial)
                        .cornerRadius(6)
                        .padding(6)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(manga.title)
                        .font(.subheadline.bold())
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .foregroundColor(.primary)

                    if let latest = localEntity?.latestKnownChapter ?? manga.status {
                        Text(latest.capitalized)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
                .padding(.horizontal, 2)
            }
            .padding(6)
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.6))
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Menu("Reading Status") {
                ForEach(ReadingStatus.allCases) { status in
                    Button {
                        db.setReadingStatus(manga: manga, status: status)
                    } label: {
                        HStack {
                            Text(status.rawValue)
                            if localEntity?.readingStatus == status {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            }

            Button {
                let isFollowed = localEntity?.isFollowed ?? false
                db.setFollowed(manga: manga, followed: !isFollowed)
            } label: {
                Label(
                    (localEntity?.isFollowed == true) ? "Unfollow" : "Follow",
                    systemImage: (localEntity?.isFollowed == true) ? "bookmark.slash" : "bookmark"
                )
            }

            if let url = URL(string: "https://mangadex.org/title/\(manga.id)") {
                Button {
                    NSWorkspace.shared.open(url)
                } label: {
                    Label("Open on MangaDex", systemImage: "safari")
                }
            }

            Divider()

            if localEntity != nil {
                Button(role: .destructive) {
                    db.deleteManga(mangaDexID: manga.id)
                } label: {
                    Label("Remove from Library", systemImage: "trash")
                }
            }
        }
    }
}
