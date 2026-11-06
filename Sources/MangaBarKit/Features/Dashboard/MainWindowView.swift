import SwiftUI

public struct MainWindowView: View {
    @ObservedObject private var appConfig = AppConfiguration.shared

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(selection: $appConfig.activeSection) {
                Section("Discover") {
                    Label(NavigationSection.dashboard.rawValue, systemImage: NavigationSection.dashboard.iconName)
                        .tag(NavigationSection.dashboard)
                    Label(NavigationSection.discover.rawValue, systemImage: NavigationSection.discover.iconName)
                        .tag(NavigationSection.discover)
                    Label(NavigationSection.search.rawValue, systemImage: NavigationSection.search.iconName)
                        .tag(NavigationSection.search)
                }

                Section("Library") {
                    Label(NavigationSection.following.rawValue, systemImage: NavigationSection.following.iconName)
                        .tag(NavigationSection.following)
                    Label(NavigationSection.reading.rawValue, systemImage: NavigationSection.reading.iconName)
                        .tag(NavigationSection.reading)
                    Label(NavigationSection.planToRead.rawValue, systemImage: NavigationSection.planToRead.iconName)
                        .tag(NavigationSection.planToRead)
                    Label(NavigationSection.completed.rawValue, systemImage: NavigationSection.completed.iconName)
                        .tag(NavigationSection.completed)
                    Label(NavigationSection.onHold.rawValue, systemImage: NavigationSection.onHold.iconName)
                        .tag(NavigationSection.onHold)
                    Label(NavigationSection.dropped.rawValue, systemImage: NavigationSection.dropped.iconName)
                        .tag(NavigationSection.dropped)
                    Label(NavigationSection.collections.rawValue, systemImage: NavigationSection.collections.iconName)
                        .tag(NavigationSection.collections)
                    Label(NavigationSection.downloads.rawValue, systemImage: NavigationSection.downloads.iconName)
                        .tag(NavigationSection.downloads)
                }

                Section("Preferences") {
                    Label(NavigationSection.settings.rawValue, systemImage: NavigationSection.settings.iconName)
                        .tag(NavigationSection.settings)
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 280)
        } detail: {
            Group {
                if let selectedManga = appConfig.selectedManga {
                    MangaDetailView(manga: selectedManga) {
                        appConfig.selectedManga = nil
                    }
                } else {
                    switch appConfig.activeSection {
                    case .dashboard:
                        DashboardView()
                    case .discover, .search:
                        MangaSearchView(initialQuery: appConfig.searchQueryFromMenuBar)
                    case .following:
                        MangaLibraryView(showFollowingOnly: true)
                    case .reading:
                        MangaLibraryView(filterStatus: .reading)
                    case .planToRead:
                        MangaLibraryView(filterStatus: .planToRead)
                    case .completed:
                        MangaLibraryView(filterStatus: .completed)
                    case .onHold:
                        MangaLibraryView(filterStatus: .onHold)
                    case .dropped:
                        MangaLibraryView(filterStatus: .dropped)
                    case .collections:
                        CollectionView()
                    case .downloads:
                        DownloadsView()
                    case .history:
                        MangaLibraryView(showFollowingOnly: false)
                    case .settings:
                        SettingsView()
                    }
                }
            }
            .frame(minWidth: 700, minHeight: 500)
        }
        .sheet(item: $appConfig.activeReader) { readerPresentation in
            MangaReaderView(
                chapter: readerPresentation.chapter,
                mangaTitle: readerPresentation.mangaTitle,
                mangaId: readerPresentation.mangaId,
                chapters: readerPresentation.chapters,
                onClose: {
                    appConfig.activeReader = nil
                }
            )
            .frame(minWidth: 800, minHeight: 650)
        }
    }
}
