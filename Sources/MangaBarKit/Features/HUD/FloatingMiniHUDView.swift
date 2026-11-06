import SwiftUI
import AppKit

public struct FloatingMiniHUDView: View {
    @ObservedObject private var hudManager = FloatingHUDManager.shared
    @ObservedObject private var appConfig = AppConfiguration.shared
    @ObservedObject private var db = DatabaseManager.shared

    @State private var hoverOverControls = false

    public init() {}

    private var activeSession: DatabaseManager.ResumeReadingInfo? {
        db.getLatestReadingSession()
    }

    private var currentMangaId: String? {
        appConfig.activeReader?.mangaId ?? activeSession?.mangaDexID
    }

    private var currentChapterId: String? {
        appConfig.activeReader?.chapter.id ?? activeSession?.chapterID
    }

    private var currentTitle: String {
        appConfig.activeReader?.mangaTitle ?? activeSession?.mangaTitle ?? "MangaBar"
    }

    private var currentChapterNumber: String {
        appConfig.activeReader?.chapter.chapterNumber ?? activeSession?.chapterNumber ?? "1"
    }

    private var currentCoverURL: URL? {
        if let mangaId = currentMangaId, let manga = db.getManga(mangaDexID: mangaId), let urlStr = manga.coverURL {
            return URL(string: urlStr)
        }
        return activeSession?.coverURL
    }

    private var currentProgressText: String {
        if let session = activeSession {
            return "Page \(session.pageIndex + 1)"
        }
        return "Resume"
    }

    public var body: some View {
        Group {
            if hudManager.isHUDCollapsed {
                collapsedPillView
            } else {
                expandedCardView
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: hudManager.isHUDCollapsed ? 19 : 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: hudManager.isHUDCollapsed ? 19 : 14, style: .continuous)
                .stroke(
                    LinearGradient(
                        colors: [Color.purple.opacity(0.6), Color(red: 0.8, green: 0.35, blue: 1.0).opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.purple.opacity(0.35), radius: 10, x: 0, y: 4)
        .onHover { isHovered in
            hoverOverControls = isHovered
        }
    }

    // MARK: - Collapsed Pill View
    private var collapsedPillView: some View {
        HStack(spacing: 8) {
            Image(systemName: "book.pages.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.purple)

            Text(currentTitle)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: 75, alignment: .leading)

            Text("Ch.\(currentChapterNumber)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.purple)

            Button {
                hudManager.setCollapsed(false)
            } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
            }
            .buttonStyle(.plain)
            .help("Expand Mini Player")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(width: 180, height: 38)
        .background(
            Color(red: 0.08, green: 0.08, blue: 0.12).opacity(0.92)
        )
        .onTapGesture(count: 2) {
            resumeReading()
        }
    }

    // MARK: - Expanded Card View
    private var expandedCardView: some View {
        HStack(spacing: 10) {
            // Left: Manga Cover Thumbnail
            Button {
                resumeReading()
            } label: {
                ZStack {
                    if let coverURL = currentCoverURL {
                        MangaCoverAsyncImage(url: coverURL)
                            .aspectRatio(2/3, contentMode: .fill)
                            .frame(width: 48, height: 72)
                            .clipped()
                            .cornerRadius(6)
                    } else {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(LinearGradient(colors: [.purple.opacity(0.4), .blue.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 48, height: 72)
                            .overlay(Image(systemName: "book.pages").foregroundColor(.white))
                    }

                    // Hover play indicator
                    if hoverOverControls {
                        Color.black.opacity(0.3)
                            .cornerRadius(6)
                        Image(systemName: "arrow.up.right.square.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.white)
                    }
                }
            }
            .buttonStyle(.plain)
            .help("Open in Reader")

            // Center: Details
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(currentTitle)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer()
                }

                HStack(spacing: 6) {
                    Text("Chapter \(currentChapterNumber)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.purple)

                    Text("•")
                        .font(.system(size: 8))
                        .foregroundColor(.secondary)

                    Text(currentProgressText)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }

                // Mini scrub / progress bar
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(Color.white.opacity(0.15))
                        .frame(height: 3)

                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(LinearGradient(colors: [.purple, Color(red: 0.8, green: 0.35, blue: 1.0)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 80, height: 3)
                }
                .frame(maxWidth: 130)
                .padding(.top, 2)

                // Controls row
                HStack(spacing: 8) {
                    Button {
                        jumpAdjacentChapter(offset: -1)
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                    .help("Previous Chapter")

                    Button {
                        resumeReading()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 9))
                            Text("Read")
                                .font(.system(size: 10, weight: .bold))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.purple)
                        .foregroundColor(.white)
                        .cornerRadius(4)
                    }
                    .buttonStyle(.plain)
                    .help("Open Chapter in Reader")

                    Button {
                        jumpAdjacentChapter(offset: 1)
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 10))
                            .foregroundColor(.white.opacity(0.8))
                    }
                    .buttonStyle(.plain)
                    .help("Next Chapter")
                }
                .padding(.top, 2)
            }

            Spacer(minLength: 0)

            // Right: Toolbar (Collapse & Close)
            VStack(alignment: .trailing, spacing: 14) {
                HStack(spacing: 8) {
                    Button {
                        hudManager.setCollapsed(true)
                    } label: {
                        Image(systemName: "arrow.down.right.and.arrow.up.left")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                    .help("Collapse to Mini Pill")

                    Button {
                        hudManager.hideHUD()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    .buttonStyle(.plain)
                    .help("Close Floating HUD")
                }

                Spacer()
            }
        }
        .padding(10)
        .frame(width: 330, height: 92)
        .background(
            Color(red: 0.08, green: 0.08, blue: 0.12).opacity(0.92)
        )
    }

    // MARK: - Actions
    private func resumeReading() {
        guard let mangaId = currentMangaId, let chapterId = currentChapterId else {
            WindowManager.shared.showMainWindow()
            return
        }

        let chapterEntity = db.getChapter(chapterID: chapterId)
        let chapter = Chapter(
            id: chapterId,
            mangaId: mangaId,
            chapterNumber: chapterEntity?.chapterNumber ?? currentChapterNumber,
            title: chapterEntity?.title
        )

        AppConfiguration.shared.openReader(chapter: chapter, mangaTitle: currentTitle, mangaId: mangaId)
    }

    private func jumpAdjacentChapter(offset: Int) {
        guard let mangaId = currentMangaId, let currentId = currentChapterId else { return }
        let entities = db.getChapters(mangaDexID: mangaId)
        let domainChapters = entities.map { e in
            Chapter(id: e.mangaDexChapterID, mangaId: e.mangaDexID, chapterNumber: e.chapterNumber, title: e.title)
        }
        let sorted = ReaderViewModel.sortChronologically(domainChapters)
        guard let currentIndex = sorted.firstIndex(where: { $0.id == currentId }) else { return }

        let targetIndex = currentIndex + offset
        guard targetIndex >= 0 && targetIndex < sorted.count else { return }

        let targetChapter = sorted[targetIndex]
        AppConfiguration.shared.openReader(chapter: targetChapter, mangaTitle: currentTitle, mangaId: mangaId, chapters: sorted)
    }
}
