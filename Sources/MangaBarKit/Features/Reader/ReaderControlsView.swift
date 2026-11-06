import SwiftUI

public struct ReaderControlsView: View {
    @ObservedObject public var viewModel: ReaderViewModel
    public let onClose: () -> Void
    public let onNextChapter: (() -> Void)?
    public let onPreviousChapter: (() -> Void)?

    public init(
        viewModel: ReaderViewModel,
        onClose: @escaping () -> Void,
        onNextChapter: (() -> Void)? = nil,
        onPreviousChapter: (() -> Void)? = nil
    ) {
        self.viewModel = viewModel
        self.onClose = onClose
        self.onNextChapter = onNextChapter
        self.onPreviousChapter = onPreviousChapter
    }

    public var body: some View {
        VStack {
            // Top Bar
            HStack(spacing: 16) {
                Button(action: onClose) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .bold))
                    Text("Close")
                }
                .buttonStyle(.plain)
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial)
                .cornerRadius(6)

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.mangaTitle)
                        .font(.headline)
                        .foregroundColor(.white)
                        .lineLimit(1)
                    HStack(spacing: 8) {
                        Text(viewModel.chapter.displayTitle)
                            .font(.subheadline)
                            .foregroundColor(.white.opacity(0.8))
                        if let group = viewModel.chapter.scanlationGroup {
                            Text("• Group: \(group)")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                }

                Spacer()

                // Save page
                Button {
                    viewModel.saveCurrentPageImage(window: NSApp.keyWindow)
                } label: {
                    Label("Save Page", systemImage: "arrow.down.doc")
                }
                .buttonStyle(.plain)
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial)
                .cornerRadius(6)

                // Reader Mode / Settings Menu
                Menu {
                    Picker("Reading Mode", selection: $viewModel.readingMode) {
                        Label("Single Page", systemImage: "doc").tag("single")
                        Label("Double Page", systemImage: "book").tag("double")
                        Label("Vertical Scroll", systemImage: "arrow.up.and.down").tag("vertical")
                    }

                    Picker("Direction", selection: $viewModel.readingDirection) {
                        Label("Right to Left (Manga)", systemImage: "arrow.left").tag("rtl")
                        Label("Left to Right", systemImage: "arrow.right").tag("ltr")
                    }

                    Toggle("Zoom Fit/Fill", isOn: $viewModel.isZoomed)
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(8)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [Color.black.opacity(0.85), Color.black.opacity(0.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )

            Spacer()

            // Bottom Bar
            HStack(spacing: 20) {
                if let onPreviousChapter = onPreviousChapter {
                    Button(action: onPreviousChapter) {
                        Image(systemName: "backward.fill")
                        Text("Prev Ch.")
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(viewModel.hasPreviousChapter ? .white : .white.opacity(0.3))
                    .padding(8)
                    .background(.ultraThinMaterial)
                    .cornerRadius(6)
                    .disabled(!viewModel.hasPreviousChapter)
                }

                Button(action: {
                    if viewModel.readingDirection == "rtl" {
                        viewModel.nextPage()
                    } else {
                        viewModel.previousPage()
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundColor(.white)
                .disabled(viewModel.currentPageIndex == 0 && viewModel.readingDirection == "ltr")

                // Page slider & info
                HStack(spacing: 12) {
                    Text("\(viewModel.currentPageIndex + 1)")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.white)

                    if !viewModel.pages.isEmpty {
                        Slider(
                            value: Binding(
                                get: { Double(viewModel.currentPageIndex) },
                                set: { viewModel.jumpToPage(Int($0)) }
                            ),
                            in: 0...Double(max(0, viewModel.pages.count - 1)),
                            step: 1
                        )
                        .frame(width: 220)
                    }

                    Text("/ \(viewModel.pages.count)")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(.white.opacity(0.8))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial)
                .cornerRadius(20)

                Button(action: {
                    if viewModel.readingDirection == "rtl" {
                        viewModel.previousPage()
                    } else {
                        viewModel.nextPage()
                    }
                }) {
                    Image(systemName: "chevron.right")
                        .font(.title2)
                }
                .buttonStyle(.plain)
                .foregroundColor(.white)

                if let onNextChapter = onNextChapter {
                    Button(action: onNextChapter) {
                        Text("Next Ch.")
                        Image(systemName: "forward.fill")
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(viewModel.hasNextChapter ? .white : .white.opacity(0.3))
                    .padding(8)
                    .background(.ultraThinMaterial)
                    .cornerRadius(6)
                    .disabled(!viewModel.hasNextChapter)
                }

                // MangaDex Attribution link (Acceptable Use Policy requirement)
                Link("Powered by MangaDex", destination: URL(string: "https://mangadex.org")!)
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.6))
            }
            .padding()
            .background(
                LinearGradient(
                    colors: [Color.black.opacity(0.0), Color.black.opacity(0.85)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
    }
}
