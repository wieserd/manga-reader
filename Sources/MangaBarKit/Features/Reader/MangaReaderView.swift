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
        chapters: [Chapter] = [],
        onClose: @escaping () -> Void,
        onNextChapter: (() -> Void)? = nil,
        onPreviousChapter: (() -> Void)? = nil
    ) {
        _viewModel = StateObject(
            wrappedValue: ReaderViewModel(
                chapter: chapter,
                mangaTitle: mangaTitle,
                mangaId: mangaId,
                chapters: chapters
            )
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
                        onNextChapter: { triggerNextChapter() },
                        onPreviousChapter: { triggerPreviousChapter() }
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
                advanceForward()
            } else {
                advanceBackward()
            }
            return .handled
        }
        .onKeyPress(.rightArrow) {
            if viewModel.readingDirection == "rtl" {
                advanceBackward()
            } else {
                advanceForward()
            }
            return .handled
        }
        .onKeyPress(.space) {
            advanceForward()
            return .handled
        }
        .onKeyPress(.escape) {
            onClose()
            return .handled
        }
        .task {
            await viewModel.loadPages()
            await viewModel.loadChaptersIfNeeded()
        }
    }

    private func advanceForward() {
        if viewModel.isAtEndOfChapter {
            triggerNextChapter()
        } else {
            viewModel.nextPage()
        }
    }

    private func advanceBackward() {
        viewModel.previousPage()
    }

    private func triggerNextChapter() {
        if let onNextChapter = onNextChapter {
            onNextChapter()
        } else if viewModel.hasNextChapter {
            viewModel.goToNextChapter()
        }
    }

    private func triggerPreviousChapter() {
        if let onPreviousChapter = onPreviousChapter {
            onPreviousChapter()
        } else if viewModel.hasPreviousChapter {
            viewModel.goToPreviousChapter()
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

                    // Seamless Next Chapter Transition Card at end of scroll
                    VStack(spacing: 16) {
                        Divider()
                            .background(Color.white.opacity(0.2))
                            .padding(.vertical, 24)

                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.green)

                        Text("End of \(viewModel.chapter.displayTitle)")
                            .font(.headline)
                            .foregroundColor(.white)

                        if viewModel.hasNextChapter || onNextChapter != nil {
                            Button {
                                triggerNextChapter()
                            } label: {
                                let nextTitle = viewModel.nextChapter.map { "Read Next: \($0.displayTitle)" } ?? "Next Chapter"
                                Label(nextTitle, systemImage: "arrow.down.circle.fill")
                                    .font(.headline)
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 10)
                            }
                            .buttonStyle(.borderedProminent)
                        } else {
                            Text("You've reached the latest chapter!")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                    .padding(.bottom, 60)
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
                advanceForward()
            }

        default: // Single
            if viewModel.currentPageIndex < viewModel.pages.count {
                PageView(page: viewModel.pages[viewModel.currentPageIndex], isZoomed: viewModel.isZoomed)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        advanceForward()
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
                if viewModel.hasNextChapter || onNextChapter != nil {
                    Button {
                        triggerNextChapter()
                    } label: {
                        let nextTitle = viewModel.nextChapter.map { "Next: \($0.displayTitle)" } ?? "Next Chapter"
                        Label(nextTitle, systemImage: "arrow.right.circle.fill")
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
