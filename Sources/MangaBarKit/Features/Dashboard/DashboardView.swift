import SwiftUI
import SwiftData

public struct DashboardView: View {
    @ObservedObject private var syncService = MangaSyncService.shared
    @ObservedObject private var db = DatabaseManager.shared
    @State private var trendingManga: [Manga] = []
    @State private var isLoadingTrending = false
    @State private var selectedManga: Manga?

    public init() {}

    private var followedMangaEntities: [MangaEntity] {
        let descriptor = FetchDescriptor<MangaEntity>(
            predicate: #Predicate { $0.isFollowed == true },
            sortBy: [SortDescriptor(\.lastUpdated, order: .reverse)]
        )
        return (try? db.context.fetch(descriptor)) ?? []
    }

    private var readingMangaEntities: [MangaEntity] {
        let descriptor = FetchDescriptor<MangaEntity>(
            predicate: #Predicate { $0.readingStatusRaw == "Reading" },
            sortBy: [SortDescriptor(\.lastUpdated, order: .reverse)]
        )
        return (try? db.context.fetch(descriptor)) ?? []
    }

    private var unreadChapters: [ChapterEntity] {
        let descriptor = FetchDescriptor<ChapterEntity>(
            predicate: #Predicate { $0.isUnread == true },
            sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
        )
        return (try? db.context.fetch(descriptor)) ?? []
    }

    public var body: some View {
        Group {
            if let manga = selectedManga {
                MangaDetailView(manga: manga) {
                    selectedManga = nil
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        // Header Banner
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("MangaBar Dashboard")
                                    .font(.system(size: 26, weight: .bold))
                                Text("Track your followed manga, recent chapter releases, and reading progress.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()

                            Button {
                                Task { await syncService.syncAllFollowedManga() }
                            } label: {
                                Label(
                                    syncService.isSyncing ? "Syncing..." : "Sync Updates",
                                    systemImage: "arrow.triangle.2.circlepath"
                                )
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(syncService.isSyncing)
                        }
                        .padding(.horizontal)
                        .padding(.top)

                        // Unread Updates Callout
                        if syncService.unreadCount > 0 {
                            HStack(spacing: 12) {
                                Image(systemName: "bell.badge.fill")
                                    .foregroundColor(.accentColor)
                                    .font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(syncService.unreadCount) unread chapters available")
                                        .font(.headline)
                                    Text("Check recent releases from your followed titles below.")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                            }
                            .padding()
                            .background(Color.accentColor.opacity(0.12))
                            .cornerRadius(10)
                            .padding(.horizontal)
                        }

                        // Continue Reading Section
                        if !readingMangaEntities.isEmpty {
                            mangaSection(title: "Continue Reading", entities: readingMangaEntities)
                        }

                        // Followed Manga Section
                        if !followedMangaEntities.isEmpty {
                            mangaSection(title: "Followed Manga", entities: followedMangaEntities)
                        }

                        // Suggested / Trending from MangaDex
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Popular on MangaDex")
                                .font(.title3.bold())
                                .padding(.horizontal)

                            if isLoadingTrending {
                                HStack {
                                    Spacer()
                                    ProgressView()
                                    Spacer()
                                }
                                .padding()
                            } else {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    LazyHStack(spacing: 16) {
                                        ForEach(trendingManga) { manga in
                                            MangaCardView(manga: manga) {
                                                selectedManga = manga
                                            }
                                            .frame(width: 150)
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                        }
                    }
                    .padding(.bottom, 32)
                }
            }
        }
        .task {
            await loadTrending()
        }
    }

    private func mangaSection(title: String, entities: [MangaEntity]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(.title3.bold())
                .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(entities) { entity in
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
                        .frame(width: 150)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func loadTrending() async {
        guard trendingManga.isEmpty else { return }
        isLoadingTrending = true
        do {
            let results = try await MangaDexAPIClient.shared.searchManga(
                limit: 12,
                contentRatings: ["safe", "suggestive"],
                sortOrder: ["followedCount": "desc"]
            )
            self.trendingManga = results
            self.isLoadingTrending = false
        } catch {
            self.isLoadingTrending = false
        }
    }
}
