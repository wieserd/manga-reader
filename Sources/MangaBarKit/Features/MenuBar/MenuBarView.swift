import SwiftUI
import SwiftData

public struct MenuBarView: View {
    @ObservedObject private var syncService = MangaSyncService.shared
    @ObservedObject private var appConfig = AppConfiguration.shared
    @ObservedObject private var db = DatabaseManager.shared
    @AppStorage("menuBarPopoverWidth") private var popoverWidth: Double = 420
    @AppStorage("menuBarPopoverHeight") private var popoverHeight: Double = 520
    @State private var quickSearchText = ""
    @State private var quickSearchResults: [Manga] = []
    @State private var quickSearchLocalResults: [Manga] = []
    @State private var isSearching = false
    @State private var dragStartSize: CGSize = .zero

    public let onOpenMainWindow: () -> Void
    public let onOpenSettings: () -> Void

    public init(
        onOpenMainWindow: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void
    ) {
        self.onOpenMainWindow = onOpenMainWindow
        self.onOpenSettings = onOpenSettings
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 10) {
                Image(systemName: "book.pages")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.accentColor)

                Text("MangaBar")
                    .font(.headline)

                if syncService.unreadCount > 0 {
                    Text("\(syncService.unreadCount)")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .clipShape(Capsule())
                }

                Spacer()

                Button {
                    Task { await syncService.syncAllFollowedManga() }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .rotationEffect(.degrees(syncService.isSyncing ? 360 : 0))
                        .animation(syncService.isSyncing ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: syncService.isSyncing)
                }
                .buttonStyle(.plain)
                .help("Refresh updates")

                Button {
                    onOpenMainWindow()
                } label: {
                    Image(systemName: "macwindow")
                }
                .buttonStyle(.plain)
                .help("Open Main Window")

                Button {
                    FloatingHUDManager.shared.toggleHUD()
                } label: {
                    Image(systemName: FloatingHUDManager.shared.isHUDVisible ? "pip.fill" : "pip")
                        .foregroundColor(FloatingHUDManager.shared.isHUDVisible ? .purple : .primary)
                }
                .buttonStyle(.plain)
                .help(FloatingHUDManager.shared.isHUDVisible ? "Hide Desktop Mini HUD" : "Show Desktop Mini HUD")

                Menu {
                    Button {
                        FloatingHUDManager.shared.toggleHUD()
                    } label: {
                        Label(
                            FloatingHUDManager.shared.isHUDVisible ? "Hide Desktop Mini HUD" : "Show Desktop Mini HUD",
                            systemImage: "pip"
                        )
                    }

                    Button {
                        onOpenSettings()
                    } label: {
                        Label("Preferences...", systemImage: "gearshape")
                    }

                    Menu("Window Size") {
                        Button("Compact (360 × 440)") {
                            popoverWidth = 360
                            popoverHeight = 440
                        }
                        Button("Standard (420 × 520)") {
                            popoverWidth = 420
                            popoverHeight = 520
                        }
                        Button("Large (500 × 640)") {
                            popoverWidth = 500
                            popoverHeight = 640
                        }
                        Button("Expanded (580 × 740)") {
                            popoverWidth = 580
                            popoverHeight = 740
                        }
                        Divider()
                        Button("Reset Size (Default)") {
                            popoverWidth = 420
                            popoverHeight = 520
                        }
                    }

                    Button {
                        onOpenMainWindow()
                    } label: {
                        Label("Open Main Window", systemImage: "macwindow")
                    }

                    Divider()

                    Button(role: .destructive) {
                        NSApplication.shared.terminate(nil)
                    } label: {
                        Label("Quit MangaBar", systemImage: "power")
                    }
                    .keyboardShortcut("q", modifiers: .command)
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("More Options")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            // Quick Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.caption)
                TextField("Quick search...", text: $quickSearchText)
                    .textFieldStyle(.plain)
                    .font(.caption)
                    .onChange(of: quickSearchText) {
                        let trimmed = quickSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.isEmpty {
                            quickSearchLocalResults = []
                            quickSearchResults = []
                        } else {
                            // Instant local match (0ms)
                            quickSearchLocalResults = db.searchLocalManga(query: trimmed)
                        }
                    }
                    .onSubmit {
                        performQuickSearch()
                    }

                if !quickSearchText.isEmpty {
                    Button {
                        quickSearchText = ""
                        quickSearchResults = []
                        quickSearchLocalResults = []
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                }

                if isSearching {
                    ProgressView()
                        .scaleEffect(0.5)
                }
            }
            .padding(8)
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(6)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            // Jump Back In (Latest Reading Session)
            if quickSearchText.isEmpty, let session = db.getLatestReadingSession() {
                jumpBackInCard(session)
                Divider()
            }

            // Content List (Updates or Search Results)
            ScrollView {
                VStack(spacing: 8) {
                    // 1. In Your Library (Instant Local Matches)
                    if !quickSearchLocalResults.isEmpty {
                        HStack {
                            Text("In Your Library")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("Instant Match")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.accentColor)
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 4)

                        ForEach(quickSearchLocalResults.prefix(3)) { manga in
                            mangaSearchRow(manga)
                        }
                    }

                    // 2. MangaDex Discovery
                    if !quickSearchResults.isEmpty {
                        Text(quickSearchLocalResults.isEmpty ? "Search Results" : "MangaDex Discovery")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.top, 4)

                        ForEach(quickSearchResults.prefix(5)) { manga in
                            mangaSearchRow(manga)
                        }
                    } else if quickSearchText.isEmpty && !syncService.recentUpdates.isEmpty {
                        Text("Recent Updates")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.top, 4)

                        ForEach(syncService.recentUpdates, id: \.chapter.id) { item in
                            recentUpdateRow(manga: item.manga, chapter: item.chapter)
                        }
                    } else {
                        emptyState
                    }
                }
                .padding(.vertical, 6)
            }
            .frame(maxHeight: .infinity)

            Divider()

            // Footer
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    if let lastSync = syncService.lastSyncDate {
                        Text("Synced: \(lastSync.formatted(date: .omitted, time: .shortened))")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    } else {
                        Text("Not synced yet")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                Button("Open Window") {
                    onOpenMainWindow()
                }
                .buttonStyle(.link)
                .font(.caption.bold())

                Divider()
                    .frame(height: 12)

                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Text("Quit")
                        .font(.caption)
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
                .help("Quit MangaBar (Cmd+Q)")

                // Drag resize handle at bottom-right corner
                Image(systemName: "arrow.down.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.secondary.opacity(0.5))
                    .frame(width: 12, height: 12)
                    .contentShape(Rectangle())
                    .help("Drag to resize window")
                    .gesture(
                        DragGesture(minimumDistance: 1)
                            .onChanged { value in
                                if dragStartSize == .zero {
                                    dragStartSize = CGSize(width: popoverWidth, height: popoverHeight)
                                }
                                let newW = max(340, min(650, dragStartSize.width + value.translation.width))
                                let newH = max(420, min(800, dragStartSize.height + value.translation.height))
                                popoverWidth = newW
                                popoverHeight = newH
                            }
                            .onEnded { _ in
                                dragStartSize = .zero
                            }
                    )
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: popoverWidth, height: popoverHeight)
    }

    private func jumpBackInCard(_ session: DatabaseManager.ResumeReadingInfo) -> some View {
        HStack(spacing: 10) {
            MangaCoverAsyncImage(url: session.coverURL, width: 34, height: 48, cornerRadius: 4)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Image(systemName: "book.fill")
                        .font(.system(size: 8))
                        .foregroundColor(.accentColor)
                    Text("JUMP BACK IN")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.accentColor)
                }

                Text(session.mangaTitle)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)

                let chLabel = session.chapterNumber.map { "Ch. \($0)" } ?? "Chapter"
                Text("\(chLabel) • Page \(session.pageIndex + 1)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button("Resume") {
                let chapter = Chapter(
                    id: session.chapterID,
                    mangaId: session.mangaDexID,
                    chapterNumber: session.chapterNumber,
                    title: session.chapterTitle
                )
                appConfig.openReader(
                    chapter: chapter,
                    mangaTitle: session.mangaTitle,
                    mangaId: session.mangaDexID
                )
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(8)
        .background(Color.accentColor.opacity(0.08))
        .cornerRadius(8)
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }

    private func mangaSearchRow(_ manga: Manga) -> some View {
        HStack(spacing: 10) {
            MangaCoverAsyncImage(url: manga.coverURL, width: 36, height: 50, cornerRadius: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(manga.title)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                if let author = manga.author {
                    Text(author)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            Button("Details") {
                appConfig.openMangaDetails(manga)
                onOpenMainWindow()
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }

    private func recentUpdateRow(manga: MangaEntity, chapter: Chapter) -> some View {
        HStack(spacing: 10) {
            MangaCoverAsyncImage(url: manga.coverURL.flatMap { URL(string: $0) }, width: 36, height: 50, cornerRadius: 4)

            VStack(alignment: .leading, spacing: 2) {
                Text(manga.title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                Text(chapter.displayTitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                if let group = chapter.scanlationGroup {
                    Text(group)
                        .font(.caption2)
                        .foregroundColor(.secondary.opacity(0.8))
                }
            }

            Spacer()

            Button("Read") {
                appConfig.openReader(chapter: chapter, mangaTitle: manga.title, mangaId: manga.mangaDexID)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark.circle")
                .font(.title2)
                .foregroundColor(.secondary)
            Text("No new updates right now")
                .font(.caption)
                .foregroundColor(.secondary)
            Button("Check Now") {
                Task { await syncService.syncAllFollowedManga() }
            }
            .buttonStyle(.link)
            .font(.caption)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
    }

    private func performQuickSearch() {
        let trimmed = quickSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            quickSearchResults = []
            quickSearchLocalResults = []
            return
        }

        quickSearchLocalResults = db.searchLocalManga(query: trimmed)
        isSearching = true
        Task {
            do {
                let results = try await MangaDexAPIClient.shared.searchManga(
                    query: trimmed,
                    limit: 5
                )
                self.quickSearchResults = results.filter { remote in
                    !self.quickSearchLocalResults.contains(where: { $0.id == remote.id })
                }
                self.isSearching = false
            } catch {
                self.isSearching = false
            }
        }
    }
}
