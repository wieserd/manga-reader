import SwiftUI

public struct MangaSearchView: View {
    @StateObject private var viewModel = MangaSearchViewModel()
    @State private var selectedManga: Manga?
    @AppStorage("gridColumnsCount") private var columnsCount: Int = 5

    public init(initialQuery: String = "") {
        _viewModel = StateObject(wrappedValue: MangaSearchViewModel())
    }

    public var body: some View {
        Group {
            if let manga = selectedManga {
                MangaDetailView(manga: manga) {
                    selectedManga = nil
                }
            } else {
                VStack(spacing: 0) {
                    // Search bar & filters
                    VStack(spacing: 12) {
                        HStack {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.secondary)
                            TextField("Search manga by title, author...", text: $viewModel.searchQuery)
                                .textFieldStyle(.plain)
                                .font(.body)

                            if !viewModel.searchQuery.isEmpty {
                                Button {
                                    viewModel.searchQuery = ""
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                            }

                            if viewModel.isLoading {
                                ProgressView()
                                    .scaleEffect(0.7)
                            }
                        }
                        .padding(10)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(8)

                        // History pills (if query is empty)
                        if viewModel.searchQuery.isEmpty && !viewModel.searchHistory.isEmpty {
                            HStack {
                                Text("Recent:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(viewModel.searchHistory, id: \.self) { item in
                                            Button(item) {
                                                viewModel.searchQuery = item
                                            }
                                            .buttonStyle(.bordered)
                                            .controlSize(.small)
                                        }

                                        Button("Clear") {
                                            viewModel.clearHistory()
                                        }
                                        .buttonStyle(.plain)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    }
                                }
                            }
                        }

                        // Active Tag Filter Pill
                        if let activeTag = viewModel.selectedTag {
                            HStack(spacing: 8) {
                                Label("Filtered by Tag: \(activeTag.name)", systemImage: "tag.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.accentColor)

                                Button {
                                    viewModel.clearTag()
                                    AppConfiguration.shared.searchFilterTag = nil
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help("Clear tag filter")

                                Spacer()
                            }
                            .padding(.horizontal, 4)
                        }

                        // Active Author Filter Pill
                        if let activeAuthor = viewModel.selectedAuthor {
                            HStack(spacing: 8) {
                                Label("Creator: \(activeAuthor.name)", systemImage: "person.text.rectangle.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(.accentColor)

                                Button {
                                    viewModel.clearAuthor()
                                    AppConfiguration.shared.searchFilterAuthor = nil
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundColor(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help("Clear creator filter")

                                Spacer()
                            }
                            .padding(.horizontal, 4)
                        }

                        // Filter bar
                        HStack {
                            Picker("Sort", selection: $viewModel.selectedSortOrder) {
                                Text("Latest Upload").tag("latestUploadedChapter")
                                Text("Most Followed").tag("followedCount")
                                Text("Title").tag("title")
                                Text("Year").tag("year")
                            }
                            .frame(width: 200)
                            .onChange(of: viewModel.selectedSortOrder) {
                                if !viewModel.searchQuery.isEmpty {
                                    viewModel.performSearch(query: viewModel.searchQuery)
                                } else {
                                    viewModel.loadPopularDiscover()
                                }
                            }

                            Spacer()

                            Text("\(viewModel.searchResults.count) results")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding()

                    Divider()

                    // Results
                    if let error = viewModel.errorMessage, viewModel.localResults.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.largeTitle)
                                .foregroundColor(.orange)
                            Text(error)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if viewModel.searchResults.isEmpty && viewModel.localResults.isEmpty && !viewModel.isLoading {
                        if viewModel.searchQuery.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                Text("Discover Popular Manga")
                                    .font(.headline)
                                Button("Load Trending") {
                                    viewModel.loadPopularDiscover()
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 40))
                                    .foregroundColor(.secondary)
                                Text("No manga found matching \"\(viewModel.searchQuery)\"")
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    } else {
                        ScrollView {
                            let gridLayout = Array(repeating: GridItem(.flexible(), spacing: 16), count: max(2, columnsCount))
                            VStack(alignment: .leading, spacing: 20) {
                                // 1. Instant Local Library Matches (0ms)
                                if !viewModel.localResults.isEmpty {
                                    VStack(alignment: .leading, spacing: 12) {
                                        HStack(spacing: 6) {
                                            Image(systemName: "books.vertical.fill")
                                                .foregroundColor(.accentColor)
                                            Text("In Your Library (\(viewModel.localResults.count))")
                                                .font(.headline)
                                            Spacer()
                                            Text("Instant Local Match")
                                                .font(.caption2.bold())
                                                .foregroundColor(.accentColor)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.accentColor.opacity(0.12))
                                                .cornerRadius(6)
                                        }

                                        LazyVGrid(columns: gridLayout, spacing: 16) {
                                            ForEach(viewModel.localResults) { manga in
                                                MangaCardView(manga: manga) {
                                                    selectedManga = manga
                                                }
                                            }
                                        }
                                    }

                                    if !viewModel.filteredRemoteResults.isEmpty {
                                        Divider()
                                            .padding(.vertical, 4)
                                    }
                                }

                                // 2. MangaDex Remote Discovery Results
                                if !viewModel.filteredRemoteResults.isEmpty {
                                    VStack(alignment: .leading, spacing: 12) {
                                        if !viewModel.localResults.isEmpty {
                                            HStack(spacing: 6) {
                                                Image(systemName: "globe")
                                                    .foregroundColor(.secondary)
                                                Text("Discover on MangaDex (\(viewModel.filteredRemoteResults.count))")
                                                    .font(.headline)
                                            }
                                        }

                                        LazyVGrid(columns: gridLayout, spacing: 16) {
                                            ForEach(viewModel.filteredRemoteResults) { manga in
                                                MangaCardView(manga: manga) {
                                                    selectedManga = manga
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            .padding()
                        }
                    }
                }
            }
        }
        .onAppear {
            if let author = AppConfiguration.shared.searchFilterAuthor {
                viewModel.searchByAuthor(author)
            } else if let tag = AppConfiguration.shared.searchFilterTag {
                viewModel.searchByTag(tag)
            } else if viewModel.searchQuery.isEmpty && viewModel.selectedTag == nil && viewModel.selectedAuthor == nil {
                viewModel.loadPopularDiscover()
            }
        }
        .onChange(of: AppConfiguration.shared.searchFilterTag) {
            if let tag = AppConfiguration.shared.searchFilterTag {
                viewModel.searchByTag(tag)
            }
        }
        .onChange(of: AppConfiguration.shared.searchFilterAuthor) {
            if let author = AppConfiguration.shared.searchFilterAuthor {
                viewModel.searchByAuthor(author)
            }
        }
    }
}
