import SwiftUI
import SwiftData

public struct MangaDetailView: View {
    public let manga: Manga
    public let onBack: () -> Void

    @ObservedObject private var db = DatabaseManager.shared
    @ObservedObject private var appConfig = AppConfiguration.shared
    @ObservedObject private var downloadManager = ChapterDownloadManager.shared
    @State private var chapters: [Chapter] = []
    @State private var isLoadingChapters = false
    @State private var chaptersError: String?
    @State private var selectedTab: Int = 0 // 0: Chapters, 1: Info & Tags
    @State private var showCollectionSheet = false
    @State private var showPDFExportSheet = false
    @State private var selectedLanguageFilter: String = "preferred"

    public init(manga: Manga, onBack: @escaping () -> Void) {
        self.manga = manga
        self.onBack = onBack
    }

    private var localEntity: MangaEntity? {
        db.getManga(mangaDexID: manga.id)
    }

    private var savedProgress: ReadingProgressEntity? {
        db.getProgress(mangaDexID: manga.id)
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header with back button
                HStack {
                    Button(action: onBack) {
                        Label("Back", systemImage: "chevron.left")
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)

                    Spacer()

                    if let url = URL(string: "https://mangadex.org/title/\(manga.id)") {
                        Button {
                            NSWorkspace.shared.open(url)
                        } label: {
                            Label("Open on MangaDex", systemImage: "safari")
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 12)

                // Hero section
                HStack(alignment: .top, spacing: 24) {
                    MangaCoverAsyncImage(
                        url: manga.coverURL,
                        width: 180,
                        height: 260,
                        cornerRadius: 10
                    )
                    .shadow(radius: 6)

                    VStack(alignment: .leading, spacing: 12) {
                        Text(manga.title)
                            .font(.title.bold())
                            .lineLimit(3)

                        if !manga.alternativeTitles.isEmpty {
                            Text(manga.alternativeTitles.prefix(3).joined(separator: " • "))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }

                        // Author / Artist
                        HStack(spacing: 10) {
                            if let author = manga.author {
                                Button {
                                    appConfig.openAuthorSearch(id: manga.authorId, name: author)
                                    onBack()
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "person.text.rectangle.fill")
                                            .font(.caption2)
                                        Text(author)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.accentColor.opacity(0.12))
                                    .foregroundColor(.accentColor)
                                    .cornerRadius(6)
                                }
                                .buttonStyle(.plain)
                                .help("Search all manga by author '\(author)'")
                            }

                            if let artist = manga.artist, artist != manga.author {
                                Button {
                                    appConfig.openAuthorSearch(id: manga.artistId, name: artist)
                                    onBack()
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "paintpalette.fill")
                                            .font(.caption2)
                                        Text(artist)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.secondary.opacity(0.15))
                                    .foregroundColor(.secondary)
                                    .cornerRadius(6)
                                }
                                .buttonStyle(.plain)
                                .help("Search all manga illustrated by '\(artist)'")
                            }

                            if let status = manga.status {
                                Label(status.capitalized, systemImage: "circle.fill")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                            if let rating = manga.contentRating {
                                Text(rating.uppercased())
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.secondary.opacity(0.2))
                                    .cornerRadius(4)
                            }
                        }

                        // Action Buttons
                        HStack(spacing: 12) {
                            // Primary Read Button
                            Button {
                                startOrContinueReading()
                            } label: {
                                Label(savedProgress != nil ? "Continue Reading" : "Start Reading", systemImage: "book.fill")
                                    .font(.headline)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                            }
                            .buttonStyle(.borderedProminent)

                            // Follow Toggle
                            Button {
                                let isFollowed = localEntity?.isFollowed ?? false
                                db.setFollowed(manga: manga, followed: !isFollowed)
                            } label: {
                                Label(
                                    (localEntity?.isFollowed == true) ? "Following" : "Follow",
                                    systemImage: (localEntity?.isFollowed == true) ? "bookmark.fill" : "bookmark"
                                )
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                            }
                            .buttonStyle(.bordered)
                            .tint(localEntity?.isFollowed == true ? .accentColor : .secondary)

                            // Status Menu
                            Menu {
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
                            } label: {
                                Label(localEntity?.readingStatus.rawValue ?? "Add to Library", systemImage: "folder.badge.plus")
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                            }
                            .buttonStyle(.bordered)

                            // Collections Button
                            Button {
                                showCollectionSheet = true
                            } label: {
                                Image(systemName: "tag")
                                    .padding(8)
                            }
                            .buttonStyle(.bordered)
                        }

                        // Clickable Tags flow
                        if !manga.tags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(manga.tags.prefix(12)) { tag in
                                        Button {
                                            appConfig.openTagSearch(tag)
                                            onBack()
                                        } label: {
                                            HStack(spacing: 4) {
                                                Image(systemName: "tag.fill")
                                                    .font(.system(size: 8))
                                                Text(tag.name)
                                                    .font(.caption2.weight(.medium))
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.accentColor.opacity(0.15))
                                            .foregroundColor(.accentColor)
                                            .cornerRadius(6)
                                        }
                                        .buttonStyle(.plain)
                                        .help("Search all manga tagged with '\(tag.name)'")
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal)

                Divider()
                    .padding(.horizontal)

                // Description
                VStack(alignment: .leading, spacing: 8) {
                    Text("Synopsis")
                        .font(.headline)
                    Text(manga.description.isEmpty ? "No description provided." : manga.description)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .lineSpacing(4)
                }
                .padding(.horizontal)

                Divider()
                    .padding(.horizontal)

                // Chapters Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Chapters (\(chapters.count))")
                            .font(.title3.bold())

                        Spacer()

                        Button {
                            showPDFExportSheet = true
                        } label: {
                            Label("Create PDF", systemImage: "doc.text.fill")
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .disabled(chapters.isEmpty)
                        .help("Compile up to 10 chapters into a downloadable PDF in your Downloads folder")

                        // Multi-language filter menu
                        Menu {
                            Button {
                                selectedLanguageFilter = "preferred"
                                Task { await loadChapters() }
                            } label: {
                                HStack {
                                    Text("Preferred (\(appConfig.preferredLanguages.joined(separator: ", ").uppercased()))")
                                    if selectedLanguageFilter == "preferred" {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }

                            Divider()

                            ForEach(MangaLanguage.supportedLanguages) { lang in
                                Button {
                                    selectedLanguageFilter = lang.code
                                    Task { await loadChapters() }
                                } label: {
                                    HStack {
                                        Text("\(lang.flag) \(lang.name) (\(lang.code.uppercased()))")
                                        if selectedLanguageFilter == lang.code {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }

                            Divider()

                            Button {
                                selectedLanguageFilter = "all"
                                Task { await loadChapters() }
                            } label: {
                                HStack {
                                    Text("🌐 All Languages")
                                    if selectedLanguageFilter == "all" {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "globe")
                                Text(languageFilterLabel)
                                    .font(.caption)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                        }
                        .menuStyle(.borderedButton)

                        if isLoadingChapters {
                            ProgressView()
                                .scaleEffect(0.7)
                        } else {
                            Button("Refresh") {
                                Task { await loadChapters() }
                            }
                            .buttonStyle(.link)

                            Menu {
                                Button {
                                    markAllChapters(isRead: true)
                                } label: {
                                    Label("Mark All Chapters as Read", systemImage: "checkmark.circle.fill")
                                }

                                Button {
                                    markAllChapters(isRead: false)
                                } label: {
                                    Label("Mark All Chapters as Unread", systemImage: "circle")
                                }
                            } label: {
                                Image(systemName: "ellipsis.circle")
                            }
                            .menuStyle(.borderlessButton)
                            .fixedSize()
                            .help("Batch chapter actions")
                        }
                    }

                    if let err = chaptersError {
                        Text(err)
                            .foregroundColor(.red)
                    } else if chapters.isEmpty && !isLoadingChapters {
                        Text("No chapters found matching your language filters.")
                            .foregroundColor(.secondary)
                    } else {
                        LazyVStack(spacing: 8) {
                            ForEach(chapters) { chapter in
                                chapterRow(chapter)
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
        }
        .task(id: manga.id) {
            await loadChapters()
        }
        .sheet(isPresented: $showCollectionSheet) {
            AddToCollectionSheet(mangaDexID: manga.id)
        }
        .sheet(isPresented: $showPDFExportSheet) {
            CreatePDFSheet(manga: manga, chapters: chapters)
        }
    }

    private var languageFilterLabel: String {
        if selectedLanguageFilter == "preferred" {
            return "Preferred (\(appConfig.preferredLanguages.joined(separator: ", ").uppercased()))"
        } else if selectedLanguageFilter == "all" {
            return "All Languages"
        } else if let lang = MangaLanguage.language(for: selectedLanguageFilter) {
            return "\(lang.flag) \(lang.name)"
        }
        return selectedLanguageFilter.uppercased()
    }

    private func chapterRow(_ chapter: Chapter) -> some View {
        let isRead = db.getChapter(chapterID: chapter.id)?.isRead ?? false

        return HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(chapter.displayTitle)
                        .font(.body.weight(.medium))
                        .foregroundColor(isRead ? .secondary : .primary)

                    if let langCode = chapter.language {
                        let lang = MangaLanguage.language(for: langCode)
                        Text("\(lang?.flag ?? "") \(langCode.uppercased())")
                            .font(.caption2.bold())
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.12))
                            .cornerRadius(4)
                    }

                    if let group = chapter.scanlationGroup {
                        Text(group)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(4)
                    }
                }

                if let date = chapter.publishedAt {
                    Text(date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Read / Unread toggle
            Button {
                db.markChapterRead(chapterID: chapter.id, mangaDexID: manga.id, isRead: !isRead)
            } label: {
                Image(systemName: isRead ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isRead ? .green : .secondary)
            }
            .buttonStyle(.plain)
            .help(isRead ? "Mark as unread" : "Mark as read")

            // Download Button
            if downloadManager.isDownloaded(chapterId: chapter.id) {
                Button {
                    downloadManager.deleteDownload(mangaId: manga.id, chapterId: chapter.id)
                } label: {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundColor(.green)
                }
                .buttonStyle(.plain)
                .help("Downloaded offline. Click to delete download.")
            } else if let progress = downloadManager.activeDownloads[chapter.id] {
                ProgressView()
                    .scaleEffect(0.6)
                    .help("Downloading chapter: \(Int(progress * 100))%")
            } else {
                Button {
                    Task {
                        await downloadManager.downloadChapter(chapter: chapter, mangaTitle: manga.title, mangaId: manga.id)
                    }
                } label: {
                    Image(systemName: "arrow.down.circle")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Download chapter for offline reading")
            }

            // Read Now button
            Button {
                openReader(chapter: chapter)
            } label: {
                Text("Read")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(10)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.4))
        .cornerRadius(8)
        .contextMenu {
            Button {
                db.markChapterRead(chapterID: chapter.id, mangaDexID: manga.id, isRead: !isRead)
            } label: {
                Label(isRead ? "Mark as Unread" : "Mark as Read", systemImage: isRead ? "circle" : "checkmark.circle")
            }

            Divider()

            Button {
                markPreviousChaptersRead(upTo: chapter)
            } label: {
                Label("Mark Previous Chapters as Read", systemImage: "arrow.down.to.line")
            }

            Button {
                markSubsequentChaptersUnread(startingFrom: chapter)
            } label: {
                Label("Mark Chapters Above as Unread", systemImage: "arrow.up.to.line")
            }

            Divider()

            Button {
                openReader(chapter: chapter)
            } label: {
                Label("Read Chapter", systemImage: "book.fill")
            }
        }
    }

    private func markPreviousChaptersRead(upTo targetChapter: Chapter) {
        var idsToMark: [String] = []

        if let targetNum = targetChapter.chapterNumber.flatMap({ Double($0) }) {
            idsToMark = chapters.filter { ch in
                if let num = ch.chapterNumber.flatMap({ Double($0) }) {
                    return num <= targetNum
                }
                return false
            }.map { $0.id }
        } else if let targetIndex = chapters.firstIndex(where: { $0.id == targetChapter.id }) {
            idsToMark = chapters[targetIndex..<chapters.count].map { $0.id }
        } else {
            idsToMark = [targetChapter.id]
        }

        db.markChaptersRead(chapterIDs: idsToMark, mangaDexID: manga.id, isRead: true)
    }

    private func markSubsequentChaptersUnread(startingFrom targetChapter: Chapter) {
        var idsToMark: [String] = []

        if let targetNum = targetChapter.chapterNumber.flatMap({ Double($0) }) {
            idsToMark = chapters.filter { ch in
                if let num = ch.chapterNumber.flatMap({ Double($0) }) {
                    return num >= targetNum
                }
                return false
            }.map { $0.id }
        } else if let targetIndex = chapters.firstIndex(where: { $0.id == targetChapter.id }) {
            idsToMark = chapters[0...targetIndex].map { $0.id }
        } else {
            idsToMark = [targetChapter.id]
        }

        db.markChaptersRead(chapterIDs: idsToMark, mangaDexID: manga.id, isRead: false)
    }

    private func markAllChapters(isRead: Bool) {
        let allIds = chapters.map { $0.id }
        db.markChaptersRead(chapterIDs: allIds, mangaDexID: manga.id, isRead: isRead)
    }

    private func loadChapters() async {
        isLoadingChapters = true
        chaptersError = nil
        do {
            let languagesToFetch: [String]
            if selectedLanguageFilter == "preferred" {
                languagesToFetch = appConfig.preferredLanguages
            } else if selectedLanguageFilter == "all" {
                languagesToFetch = []
            } else {
                languagesToFetch = [selectedLanguageFilter]
            }

            let feed = try await MangaDexAPIClient.shared.getMangaFeed(
                mangaId: manga.id,
                limit: 100,
                languages: languagesToFetch,
                order: ["chapter": "desc"]
            )
            self.chapters = feed
            self.isLoadingChapters = false
        } catch {
            self.isLoadingChapters = false
            self.chaptersError = error.localizedDescription
        }
    }

    private func startOrContinueReading() {
        // Automatically set reading status to Reading
        db.setReadingStatus(manga: manga, status: .reading)

        if let progress = savedProgress,
           let chapter = chapters.first(where: { $0.id == progress.chapterID }) {
            openReader(chapter: chapter)
        } else if let firstChapter = chapters.last {
            // First chapter chronologically
            openReader(chapter: firstChapter)
        } else if let topChapter = chapters.first {
            openReader(chapter: topChapter)
        }
    }

    private func openReader(chapter: Chapter) {
        appConfig.openReader(chapter: chapter, mangaTitle: manga.title, mangaId: manga.id, chapters: chapters)
    }
}

public struct AddToCollectionSheet: View {
    public let mangaDexID: String
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var db = DatabaseManager.shared
    @State private var newCollectionName = ""

    public var body: some View {
        VStack(spacing: 16) {
            Text("Add to Collection")
                .font(.headline)

            let collections = db.getCollections()
            List {
                ForEach(collections) { col in
                    let isMember = db.getMangaIDsInCollection(collectionID: col.id).contains(mangaDexID)
                    HStack {
                        Text(col.name)
                        Spacer()
                        Button(isMember ? "Remove" : "Add") {
                            if isMember {
                                db.removeMangaFromCollection(collectionID: col.id, mangaDexID: mangaDexID)
                            } else {
                                db.addMangaToCollection(collectionID: col.id, mangaDexID: mangaDexID)
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(isMember ? .red : .accentColor)
                    }
                }
            }
            .frame(height: 200)

            HStack {
                TextField("New collection name...", text: $newCollectionName)
                    .textFieldStyle(.roundedBorder)
                Button("Create") {
                    guard !newCollectionName.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                    let col = db.createCollection(name: newCollectionName)
                    db.addMangaToCollection(collectionID: col.id, mangaDexID: mangaDexID)
                    newCollectionName = ""
                }
                .disabled(newCollectionName.isEmpty)
            }

            Button("Done") {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .frame(width: 350)
    }
}
