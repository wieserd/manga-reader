import SwiftUI

public struct MangaReaderView: View {
    @StateObject public var viewModel: ReaderViewModel
    public let onClose: () -> Void
    public let onNextChapter: (() -> Void)?
    public let onPreviousChapter: (() -> Void)?

    public init(
        chapter: Chapter,
        mangaTitle: String,
        mangaId: String,
        onClose: @escaping () -> Void,
        onNextChapter: (() -> Void)? = nil,
        onPreviousChapter: (() -> Void)? = nil
    ) {
        _viewModel = StateObject(
            wrappedValue: ReaderViewModel(chapter: chapter, mangaTitle: mangaTitle, mangaId: mangaId)
        )
        self.onClose = onClose
        self.onNextChapter = onNextChapter
        self.onPreviousChapter = onPreviousChapter
    }

    public var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if viewModel.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(1.2)
                        .tint(.white)
                    Text("Loading chapter pages from MangaDex...")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 40))
                        .foregroundColor(.orange)
                    Text("Unable to open chapter")
                        .font(.headline)
                        .foregroundColor(.white)
                    Text(error)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 400)
                    HStack(spacing: 16) {
                        Button("Retry") {
                            Task { await viewModel.loadPages() }
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Close") {
                            onClose()
                        }
                        .buttonStyle(.bordered)
                    }
                }
            } else if viewModel.pages.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 40))
                        .foregroundColor(.secondary)
                    Text("No pages available for this chapter.")
                        .foregroundColor(.white)
                    Button("Close") {
                        onClose()
                    }
                    .buttonStyle(.bordered)
                }
            } else {
                // Main Reader Body
                readerContent
                    .onContinuousHover { phase in
                        switch phase {
                        case .active:
                            viewModel.userInteracted()
                        case .ended:
                            break
                        }
                    }

                // Controls Overlay
                if viewModel.controlsVisible {
                    ReaderControlsView(
                        viewModel: viewModel,
                        onClose: onClose,
                        onNextChapter: onNextChapter,
                        onPreviousChapter: onPreviousChapter
                    )
                    .transition(.opacity)
                }

                // End of Chapter Overlay
                if viewModel.isAtEndOfChapter {
                    endOfChapterOverlay
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .focusable()
        .onKeyPress(.leftArrow) {
            if viewModel.readingDirection == "rtl" {
                viewModel.nextPage()
            } else {
                viewModel.previousPage()
            }
            return .handled
        }
        .onKeyPress(.rightArrow) {
            if viewModel.readingDirection == "rtl" {
                viewModel.previousPage()
            } else {
                viewModel.nextPage()
            }
            return .handled
        }
        .onKeyPress(.space) {
            viewModel.nextPage()
            return .handled
        }
        .onKeyPress(.escape) {
            onClose()
            return .handled
        }
        .task {
            await viewModel.loadPages()
        }
    }

    @ViewBuilder
    private var readerContent: some View {
        switch viewModel.readingMode {
        case "vertical":
            ScrollView(.vertical, showsIndicators: true) {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.pages) { page in
                        PageView(page: page, isZoomed: viewModel.isZoomed)
                            .frame(maxWidth: .infinity)
                    }
                }
            }

        case "double":
            HStack(spacing: 4) {
                let firstIdx = viewModel.currentPageIndex
                let secondIdx = firstIdx + 1

                if viewModel.readingDirection == "rtl" {
                    if secondIdx < viewModel.pages.count {
                        PageView(page: viewModel.pages[secondIdx], isZoomed: viewModel.isZoomed)
                    }
                    if firstIdx < viewModel.pages.count {
                        PageView(page: viewModel.pages[firstIdx], isZoomed: viewModel.isZoomed)
                    }
                } else {
                    if firstIdx < viewModel.pages.count {
                        PageView(page: viewModel.pages[firstIdx], isZoomed: viewModel.isZoomed)
                    }
                    if secondIdx < viewModel.pages.count {
                        PageView(page: viewModel.pages[secondIdx], isZoomed: viewModel.isZoomed)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                viewModel.nextPage()
            }

        default: // Single
            if viewModel.currentPageIndex < viewModel.pages.count {
                PageView(page: viewModel.pages[viewModel.currentPageIndex], isZoomed: viewModel.isZoomed)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        viewModel.nextPage()
                    }
            }
        }
    }

    private var endOfChapterOverlay: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 48))
                .foregroundColor(.green)

            Text("You finished \(viewModel.chapter.displayTitle)!")
                .font(.title2.bold())
                .foregroundColor(.white)

            HStack(spacing: 16) {
                if let onNextChapter = onNextChapter {
                    Button {
                        onNextChapter()
                    } label: {
                        Label("Next Chapter", systemImage: "arrow.right.circle.fill")
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.borderedProminent)
                }

                Button {
                    onClose()
                } label: {
                    Text("Return to Manga")
                        .font(.headline)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(.white)
            }
        }
        .padding(32)
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .shadow(radius: 20)
    }
}
