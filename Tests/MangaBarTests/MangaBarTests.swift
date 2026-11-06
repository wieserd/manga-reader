import XCTest
@testable import MangaBarKit

final class MangaBarTests: XCTestCase {

    func testMangaDTOConversion() throws {
        let json = """
        {
            "id": "f98660a0-81e2-4995-9e56-1e3e63b6f043",
            "type": "manga",
            "attributes": {
                "title": { "en": "Berserk" },
                "altTitles": [
                    { "ja": "ベルセルク" }
                ],
                "description": { "en": "Dark fantasy epic story." },
                "status": "ongoing",
                "contentRating": "safe",
                "year": 1989,
                "tags": [
                    {
                        "id": "tag-1",
                        "type": "tag",
                        "attributes": {
                            "name": { "en": "Dark Fantasy" },
                            "group": "genre"
                        }
                    }
                ]
            },
            "relationships": [
                {
                    "id": "author-1",
                    "type": "author",
                    "attributes": { "name": "Kentarou Miura" }
                },
                {
                    "id": "cover-1",
                    "type": "cover_art",
                    "attributes": { "fileName": "berserk_cover.jpg" }
                }
            ]
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        let data = try decoder.decode(MangaDexData<MangaAttributesDTO>.self, from: json)
        let domain = data.toDomain()

        XCTAssertEqual(domain.id, "f98660a0-81e2-4995-9e56-1e3e63b6f043")
        XCTAssertEqual(domain.title, "Berserk")
        XCTAssertEqual(domain.author, "Kentarou Miura")
        XCTAssertEqual(domain.coverFileName, "berserk_cover.jpg")
        XCTAssertEqual(domain.tags.first?.name, "Dark Fantasy")
        XCTAssertEqual(domain.coverURL?.absoluteString, "https://uploads.mangadex.org/covers/f98660a0-81e2-4995-9e56-1e3e63b6f043/berserk_cover.jpg.512.jpg")
    }

    func testChapterDTOConversion() throws {
        let json = """
        {
            "id": "ch-100",
            "type": "chapter",
            "attributes": {
                "volume": "41",
                "chapter": "364",
                "title": "Tear of Morning Dew",
                "translatedLanguage": "en",
                "publishAt": "2021-09-10T00:00:00+00:00",
                "pages": 24
            },
            "relationships": [
                {
                    "id": "group-1",
                    "type": "scanlation_group",
                    "attributes": { "name": "Evil Genius" }
                }
            ]
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        let data = try decoder.decode(MangaDexData<ChapterAttributesDTO>.self, from: json)
        let chapter = data.toDomain(mangaId: "manga-1")

        XCTAssertEqual(chapter.id, "ch-100")
        XCTAssertEqual(chapter.mangaId, "manga-1")
        XCTAssertEqual(chapter.volume, "41")
        XCTAssertEqual(chapter.chapterNumber, "364")
        XCTAssertEqual(chapter.title, "Tear of Morning Dew")
        XCTAssertEqual(chapter.scanlationGroup, "Evil Genius")
        XCTAssertEqual(chapter.pagesCount, 24)
        XCTAssertEqual(chapter.displayTitle, "Vol. 41 Ch. 364 - Tear of Morning Dew")
    }

    func testAPIEndpointURLBuilding() {
        let searchEndpoint = APIEndpoint.searchManga(
            title: "Frieren",
            limit: 10,
            offset: 0,
            contentRatings: ["safe"],
            languages: ["en", "de"]
        )
        guard let url = searchEndpoint.makeURL() else {
            XCTFail("Failed to build search URL")
            return
        }

        XCTAssertTrue(url.absoluteString.contains("title=Frieren"))
        XCTAssertTrue(url.absoluteString.contains("limit=10"))
        XCTAssertTrue(url.absoluteString.contains("availableTranslatedLanguage%5B%5D=de") || url.absoluteString.contains("availableTranslatedLanguage[]=de"))
    }

    func testSupportedLanguages() {
        XCTAssertFalse(MangaLanguage.supportedLanguages.isEmpty)
        let german = MangaLanguage.language(for: "de")
        XCTAssertEqual(german?.name, "German")
        XCTAssertEqual(german?.flag, "🇩🇪")

        let english = MangaLanguage.language(for: "en")
        XCTAssertEqual(english?.name, "English")
    }

    func testRateLimiterWait() async {
        let limiter = RateLimiter(minimumInterval: 0.05)
        let start = Date()
        await limiter.waitIfNeeded()
        await limiter.waitIfNeeded()
        let duration = Date().timeIntervalSince(start)
        XCTAssertGreaterThanOrEqual(duration, 0.04)
    }

    @MainActor
    func testDatabaseOperations() {
        let db = DatabaseManager(inMemory: true)
        let sampleManga = Manga(
            id: "test-manga-1",
            title: "Test Manga",
            description: "Test synopsis",
            author: "Test Author"
        )

        // Save manga
        let entity = db.saveOrUpdateManga(from: sampleManga, readingStatus: .reading, isFollowed: true)
        XCTAssertEqual(entity.title, "Test Manga")
        XCTAssertEqual(entity.readingStatus, .reading)
        XCTAssertTrue(entity.isFollowed)

        // Retrieve manga
        let fetched = db.getManga(mangaDexID: "test-manga-1")
        XCTAssertNotNil(fetched)
        XCTAssertEqual(fetched?.author, "Test Author")

        // Progress
        db.saveProgress(mangaDexID: "test-manga-1", chapterID: "ch-1", pageIndex: 5)
        let progress = db.getProgress(mangaDexID: "test-manga-1")
        XCTAssertNotNil(progress)
        XCTAssertEqual(progress?.pageIndex, 5)

        // Collection
        let col = db.createCollection(name: "Favorites")
        XCTAssertEqual(col.name, "Favorites")
        db.addMangaToCollection(collectionID: col.id, mangaDexID: "test-manga-1")
        let mangaIds = db.getMangaIDsInCollection(collectionID: col.id)
        XCTAssertTrue(mangaIds.contains("test-manga-1"))

        // Batch mark chapters read
        db.markChaptersRead(chapterIDs: ["ch-1", "ch-2", "ch-3"], mangaDexID: "test-manga-1", isRead: true)
        XCTAssertTrue(db.getChapter(chapterID: "ch-1")?.isRead == true)
        XCTAssertTrue(db.getChapter(chapterID: "ch-2")?.isRead == true)
        XCTAssertTrue(db.getChapter(chapterID: "ch-3")?.isRead == true)

        // Reading status updates
        db.setReadingStatus(manga: sampleManga, status: .planToRead)
        XCTAssertEqual(db.getManga(mangaDexID: "test-manga-1")?.readingStatus, .planToRead)
        db.setReadingStatus(manga: sampleManga, status: .reading)
        XCTAssertEqual(db.getManga(mangaDexID: "test-manga-1")?.readingStatus, .reading)
    }

    @MainActor
    func testChapterDownloadManagerBasics() {
        let manager = ChapterDownloadManager.shared
        XCTAssertFalse(manager.isDownloaded(chapterId: "non_existent_chapter"))
        XCTAssertNil(manager.getLocalPageURLs(mangaId: "m1", chapterId: "c1"))
    }

    @MainActor
    func testAniListTrackerState() {
        let tracker = AniListTracker.shared
        XCTAssertTrue(tracker.autoScrobbleEnabled)
        tracker.logout()
        XCTAssertFalse(tracker.isAuthenticated)
        XCTAssertNil(tracker.currentUser)
    }

    @MainActor
    func testReaderChapterTransitions() {
        let ch1 = Chapter(id: "c1", mangaId: "m1", chapterNumber: "1", title: "Chapter 1", language: "en")
        let ch2 = Chapter(id: "c2", mangaId: "m1", chapterNumber: "2", title: "Chapter 2", language: "en")
        let ch2_5 = Chapter(id: "c2_5", mangaId: "m1", chapterNumber: "2.5", title: "Special", language: "en")
        let ch3 = Chapter(id: "c3", mangaId: "m1", chapterNumber: "3", title: "Chapter 3", language: "en")

        let db = DatabaseManager(inMemory: true)
        let vm = ReaderViewModel(
            chapter: ch2,
            mangaTitle: "Test Manga",
            mangaId: "m1",
            chapters: [ch3, ch2_5, ch1, ch2],
            db: db
        )

        XCTAssertTrue(vm.hasNextChapter)
        XCTAssertTrue(vm.hasPreviousChapter)
        XCTAssertEqual(vm.nextChapter?.id, "c2_5")
        XCTAssertEqual(vm.previousChapter?.id, "c1")

        // Advance to next chapter
        vm.goToNextChapter()
        XCTAssertEqual(vm.chapter.id, "c2_5")
        XCTAssertEqual(vm.nextChapter?.id, "c3")
        XCTAssertEqual(vm.previousChapter?.id, "c2")

        // Advance to end
        vm.goToNextChapter()
        XCTAssertEqual(vm.chapter.id, "c3")
        XCTAssertFalse(vm.hasNextChapter)
        XCTAssertEqual(vm.previousChapter?.id, "c2_5")
    }

    @MainActor
    func testGlobalHotkeyManager() {
        let manager = GlobalHotkeyManager.shared
        XCTAssertTrue(manager.isEnabled)

        manager.setEnabled(false)
        XCTAssertFalse(manager.isEnabled)

        manager.setEnabled(true)
        XCTAssertTrue(manager.isEnabled)
    }

    @MainActor
    func testInstantLocalSearch() {
        let db = DatabaseManager(inMemory: true)
        let manga1 = Manga(id: "m-berserk", title: "Berserk", author: "Kentarou Miura")
        let manga2 = Manga(id: "m-frieren", title: "Sousou no Frieren", author: "Kanehito Yamada")
        let manga3 = Manga(id: "m-chainsaw", title: "Chainsaw Man", author: "Tatsuki Fujimoto")

        _ = db.saveOrUpdateManga(from: manga1, readingStatus: .reading)
        _ = db.saveOrUpdateManga(from: manga2, readingStatus: .following)
        _ = db.saveOrUpdateManga(from: manga3, readingStatus: .planToRead)

        let results1 = db.searchLocalManga(query: "Berserk")
        XCTAssertEqual(results1.count, 1)
        XCTAssertEqual(results1.first?.id, "m-berserk")

        let results2 = db.searchLocalManga(query: "frier")
        XCTAssertEqual(results2.count, 1)
        XCTAssertEqual(results2.first?.id, "m-frieren")

        let results3 = db.searchLocalManga(query: "Fujimoto")
        XCTAssertEqual(results3.count, 1)
        XCTAssertEqual(results3.first?.id, "m-chainsaw")

        let resultsEmpty = db.searchLocalManga(query: "   ")
        XCTAssertTrue(resultsEmpty.isEmpty)

        let resultsNone = db.searchLocalManga(query: "Naruto")
        XCTAssertTrue(resultsNone.isEmpty)
    }

    @MainActor
    func testPDFExportManagerURLGeneration() {
        let manager = PDFExportManager.shared
        let ch1 = Chapter(id: "c1", mangaId: "m1", chapterNumber: "1", title: "Chapter 1")
        let ch5 = Chapter(id: "c5", mangaId: "m1", chapterNumber: "5.5", title: "Special")
        let url = manager.generateOutputURL(mangaTitle: "Frieren: Beyond Journey's End / Test!", sortedChapters: [ch1, ch5])

        XCTAssertEqual(url.pathExtension, "pdf")
        XCTAssertTrue(url.lastPathComponent.contains("Frieren"))
        XCTAssertTrue(url.lastPathComponent.contains("Ch_1-5_5"))
    }

    @MainActor
    func testWidgetDataStorePayload() {
        let store = WidgetDataStore.shared
        let payload = WidgetDataPayload.placeholder
        store.save(payload)

        let loaded = store.load()
        XCTAssertNotNil(loaded)
        XCTAssertEqual(loaded?.currentlyReading?.mangaTitle, "Frieren: Beyond Journey's End")
        XCTAssertEqual(loaded?.currentlyReading?.chapterNumber, "120")
        XCTAssertEqual(loaded?.recentReads.count, 3)
        XCTAssertEqual(loaded?.followedCount, 16)
        XCTAssertEqual(loaded?.totalUnreadCount, 3)
    }

    @MainActor
    func testURLSchemeHandlerDeepLinks() {
        let readURL = URL(string: "mangabar://read?mangaId=test-m1&chapterId=test-c1")!
        XCTAssertEqual(readURL.scheme, "mangabar")
        XCTAssertEqual(readURL.host, "read")
        
        URLSchemeHandler.shared.handle(url: readURL)
        XCTAssertEqual(AppConfiguration.shared.activeReader?.mangaId, "test-m1")
        XCTAssertEqual(AppConfiguration.shared.activeReader?.chapter.id, "test-c1")

        let searchURL = URL(string: "mangabar://search?q=Chainsaw")!
        URLSchemeHandler.shared.handle(url: searchURL)
        XCTAssertEqual(AppConfiguration.shared.activeSection, .search)
        XCTAssertEqual(AppConfiguration.shared.searchQueryFromMenuBar, "Chainsaw")
    }

    @MainActor
    func testFloatingHUDManagerToggleAndCollapse() {
        let hud = FloatingHUDManager.shared
        hud.isHUDVisible = false
        hud.isHUDCollapsed = false

        hud.setCollapsed(true)
        XCTAssertTrue(hud.isHUDCollapsed)

        hud.setCollapsed(false)
        XCTAssertFalse(hud.isHUDCollapsed)
    }
}
