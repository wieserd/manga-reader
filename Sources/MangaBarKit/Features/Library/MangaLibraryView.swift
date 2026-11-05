import SwiftUI
import SwiftData

public struct MangaLibraryView: View {
    public let filterStatus: ReadingStatus?
    public let showFollowingOnly: Bool

    @ObservedObject private var db = DatabaseManager.shared
    @State private var selectedManga: Manga?
    @AppStorage("gridColumnsCount") private var columnsCount: Int = 5

    public init(filterStatus: ReadingStatus? = nil, showFollowingOnly: Bool = false) {
        self.filterStatus = filterStatus
        self.showFollowingOnly = showFollowingOnly
    }

    private var localMangaEntities: [MangaEntity] {
        let descriptor = FetchDescriptor<MangaEntity>(
            sortBy: [SortDescriptor(\.lastUpdated, order: .reverse)]
        )
        let all = (try? db.context.fetch(descriptor)) ?? []

        if showFollowingOnly {
            return all.filter { $0.isFollowed }
        } else if let status = filterStatus {
            return all.filter { $0.readingStatus == status }
        } else {
            return all
        }
    }

    public var body: some View {
        Group {
            if let manga = selectedManga {
                MangaDetailView(manga: manga) {
                    selectedManga = nil
                }
            } else {
                VStack(spacing: 0) {
                    // Header / Toolbar
                    HStack {
                        Text(viewTitle)
                            .font(.title2.bold())

                        Spacer()

                        // Grid density controls
                        HStack(spacing: 8) {
                            Text("Columns:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Picker("", selection: $columnsCount) {
                                Text("3").tag(3)
                                Text("4").tag(4)
                                Text("5").tag(5)
                                Text("6").tag(6)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 140)
                        }
                    }
                    .padding()

                    Divider()

                    if localMangaEntities.isEmpty {
                        emptyStateView
                    } else {
                        ScrollView {
                            let gridLayout = Array(repeating: GridItem(.flexible(), spacing: 16), count: max(2, columnsCount))
                            LazyVGrid(columns: gridLayout, spacing: 16) {
                                ForEach(localMangaEntities) { entity in
                                    let manga = Manga(
                                        id: entity.mangaDexID,
                                        title: entity.title,
                                        description: entity.descriptionText ?? "",
                                        coverURL: entity.coverURL.flatMap { URL(string: $0) },
                                        author: entity.author,
                                        artist: entity.artist,
                                        status: entity.status,
                                        contentRating: entity.contentRating,
                                        originalLanguage: entity.originalLanguage,
                                        lastUpdated: entity.lastUpdated
                                    )

                                    MangaCardView(manga: manga) {
                                        selectedManga = manga
                                    }
                                }
                            }
                            .padding()
                        }
                    }
                }
            }
        }
    }

    private var viewTitle: String {
        if showFollowingOnly {
            return "Followed Manga"
        } else if let status = filterStatus {
            return status.rawValue
        } else {
            return "Library"
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: filterStatus?.iconName ?? "books.vertical")
                .font(.system(size: 48))
                .foregroundColor(.secondary)
            Text("No manga here yet")
                .font(.headline)
            Text("Discover and add manga to your library to track updates and reading progress.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
