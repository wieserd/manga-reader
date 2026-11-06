import SwiftUI
import AppKit

public struct CreatePDFSheet: View {
    public let manga: Manga
    public let chapters: [Chapter]
    @Environment(\.dismiss) private var dismiss

    @State private var selectedChapterIds: Set<String> = []
    @State private var isExporting: Bool = false
    @State private var progressValue: Double = 0.0
    @State private var progressStatus: String = ""
    @State private var completedURL: URL?
    @State private var errorMessage: String?
    @State private var exportTask: Task<Void, Never>?

    private let maxChapters: Int = 10

    public init(manga: Manga, chapters: [Chapter]) {
        self.manga = manga
        self.chapters = chapters
    }

    private var sortedChapters: [Chapter] {
        ReaderViewModel.sortChronologically(chapters)
    }

    public var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(LinearGradient(colors: [Color.purple, Color.pink], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 38, height: 38)
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Export Chapters to PDF")
                        .font(.headline)
                    Text(manga.title)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    cancelAndDismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()
            .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            if let completedURL = completedURL {
                // Success View
                VStack(spacing: 18) {
                    Spacer()

                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 52))
                        .foregroundColor(.green)

                    VStack(spacing: 6) {
                        Text("PDF Export Complete!")
                            .font(.title2.bold())
                        Text("Successfully compiled \(selectedChapterIds.count) chapters into PDF.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    VStack(spacing: 4) {
                        Text("Saved to Downloads:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(completedURL.lastPathComponent)
                            .font(.system(.body, design: .monospaced).weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.secondary.opacity(0.12))
                            .cornerRadius(6)
                    }
                    .padding(.top, 4)

                    HStack(spacing: 12) {
                        Button {
                            NSWorkspace.shared.activateFileViewerSelecting([completedURL])
                        } label: {
                            Label("Reveal in Finder", systemImage: "folder.fill")
                        }
                        .buttonStyle(.bordered)

                        Button {
                            NSWorkspace.shared.open(completedURL)
                        } label: {
                            Label("Open PDF", systemImage: "arrow.up.right.square.fill")
                        }
                        .buttonStyle(.borderedProminent)

                        Button("Done") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(.top, 10)

                    Spacer()
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else if isExporting {
                // Exporting Progress View
                VStack(spacing: 20) {
                    Spacer()

                    ProgressView(value: progressValue, total: 1.0)
                        .progressViewStyle(.linear)
                        .frame(width: 360)
                        .tint(.purple)

                    VStack(spacing: 8) {
                        Text(progressStatus.isEmpty ? "Preparing export..." : progressStatus)
                            .font(.headline)
                            .foregroundColor(.primary)

                        Text("\(Int(progressValue * 100))%")
                            .font(.system(.title3, design: .monospaced).bold())
                            .foregroundColor(.secondary)
                    }

                    if let err = errorMessage {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text(err)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        .padding(.horizontal)
                    }

                    Button("Cancel Export") {
                        cancelAndDismiss()
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 8)

                    Spacer()
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            } else {
                // Chapter Selection View
                VStack(spacing: 0) {
                    // Selection toolbar & helpers
                    HStack {
                        HStack(spacing: 6) {
                            Text("Selected:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text("\(selectedChapterIds.count) / \(maxChapters)")
                                .font(.subheadline.bold())
                                .foregroundColor(selectedChapterIds.count == maxChapters ? .orange : .accentColor)
                        }

                        if selectedChapterIds.count == maxChapters {
                            Text("Max limit reached")
                                .font(.caption2.bold())
                                .foregroundColor(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.12))
                                .cornerRadius(6)
                        }

                        Spacer()

                        // Quick Select Helpers
                        Button("First 5") {
                            selectFirst(5)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        Button("First 10") {
                            selectFirst(10)
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)

                        if !selectedChapterIds.isEmpty {
                            Button("Clear") {
                                selectedChapterIds.removeAll()
                            }
                            .buttonStyle(.plain)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.leading, 4)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.secondary.opacity(0.06))

                    Divider()

                    // Chapters List
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(sortedChapters) { chapter in
                                let isSelected = selectedChapterIds.contains(chapter.id)
                                let canSelect = isSelected || selectedChapterIds.count < maxChapters

                                HStack(spacing: 12) {
                                    Toggle(isOn: Binding(
                                        get: { isSelected },
                                        set: { selected in
                                            if selected {
                                                if selectedChapterIds.count < maxChapters {
                                                    selectedChapterIds.insert(chapter.id)
                                                }
                                            } else {
                                                selectedChapterIds.remove(chapter.id)
                                            }
                                        }
                                    )) {
                                        EmptyView()
                                    }
                                    .toggleStyle(.checkbox)
                                    .disabled(!canSelect)

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(chapter.displayTitle)
                                            .font(.body)
                                            .foregroundColor(canSelect ? .primary : .secondary)

                                        HStack(spacing: 8) {
                                            if let group = chapter.scanlationGroup {
                                                Text(group)
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                            }
                                            if chapter.pagesCount > 0 {
                                                Text("• \(chapter.pagesCount) pages")
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                            }
                                            if let lang = chapter.language {
                                                Text("• [\(lang.uppercased())]")
                                                    .font(.caption2)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    }

                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(isSelected ? Color.accentColor.opacity(0.08) : Color.clear)
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if isSelected {
                                        selectedChapterIds.remove(chapter.id)
                                    } else if selectedChapterIds.count < maxChapters {
                                        selectedChapterIds.insert(chapter.id)
                                    }
                                }
                                Divider()
                            }
                        }
                    }
                    .frame(height: 320)

                    Divider()

                    // Footer Buttons
                    HStack {
                        Text("PDF will be saved to your Downloads folder.")
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        Spacer()

                        Button("Cancel") {
                            dismiss()
                        }
                        .buttonStyle(.bordered)

                        Button {
                            startExport()
                        } label: {
                            Label("Create PDF (\(selectedChapterIds.count))", systemImage: "arrow.down.doc.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(selectedChapterIds.isEmpty)
                    }
                    .padding(14)
                    .background(Color(nsColor: .windowBackgroundColor))
                }
            }
        }
        .frame(width: 520, height: 460)
    }

    private func selectFirst(_ count: Int) {
        selectedChapterIds.removeAll()
        for ch in sortedChapters.prefix(count) {
            selectedChapterIds.insert(ch.id)
        }
    }

    private func startExport() {
        guard !selectedChapterIds.isEmpty else { return }

        let chaptersToExport = sortedChapters.filter { selectedChapterIds.contains($0.id) }
        isExporting = true
        progressValue = 0.0
        progressStatus = "Starting export..."
        errorMessage = nil

        exportTask = Task {
            do {
                let url = try await PDFExportManager.shared.exportChaptersToPDF(
                    manga: manga,
                    chapters: chaptersToExport
                ) { progress, status in
                    self.progressValue = progress
                    self.progressStatus = status
                }
                self.completedURL = url
                self.isExporting = false
            } catch {
                if !Task.isCancelled {
                    self.errorMessage = error.localizedDescription
                    self.isExporting = false
                }
            }
        }
    }

    private func cancelAndDismiss() {
        exportTask?.cancel()
        dismiss()
    }
}
