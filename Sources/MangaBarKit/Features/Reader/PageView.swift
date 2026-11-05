import SwiftUI

public struct PageView: View {
    public let page: ChapterPage
    public let isZoomed: Bool

    @State private var image: NSImage?
    @State private var isLoading = true
    @State private var errorOccurred = false

    public init(page: ChapterPage, isZoomed: Bool = false) {
        self.page = page
        self.isZoomed = isZoomed
    }

    public var body: some View {
        GeometryReader { proxy in
            ZStack {
                Color.black

                if let image = image {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: isZoomed ? .fill : .fit)
                        .frame(maxWidth: proxy.size.width, maxHeight: proxy.size.height)
                } else if isLoading {
                    VStack(spacing: 12) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .tint(.white)
                        Text("Page \(page.pageNumber)")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                    }
                } else if errorOccurred {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        Text("Failed to load page \(page.pageNumber)")
                            .font(.caption)
                            .foregroundColor(.white)
                        Button("Retry") {
                            Task { await loadPageImage() }
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                    }
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .task(id: page.url) {
            await loadPageImage()
        }
    }

    private func loadPageImage() async {
        isLoading = true
        errorOccurred = false

        if page.url.isFileURL {
            if let data = try? Data(contentsOf: page.url), let img = NSImage(data: data) {
                self.image = img
                self.isLoading = false
                return
            }
        }

        if let cached = ImageCache.shared.image(for: page.url) {
            self.image = cached
            self.isLoading = false
            return
        }

        var downloadedData = await ImageDownloadManager.shared.loadData(from: page.url)

        // Try fallback URL if main failed
        if downloadedData == nil, let fallback = page.fallbackURL {
            downloadedData = await ImageDownloadManager.shared.loadData(from: fallback)
        }

        if let data = downloadedData, let img = NSImage(data: data) {
            ImageCache.shared.store(img, data: data, for: page.url)
            await MainActor.run {
                self.image = img
                self.isLoading = false
            }
        } else {
            await MainActor.run {
                self.isLoading = false
                self.errorOccurred = true
            }
        }
    }
}
