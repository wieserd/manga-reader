import SwiftUI

public struct MangaCoverAsyncImage: View {
    public let url: URL?
    public let width: CGFloat?
    public let height: CGFloat?
    public let cornerRadius: CGFloat

    @State private var image: NSImage?
    @State private var isLoading = false

    public init(
        url: URL?,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        cornerRadius: CGFloat = 8
    ) {
        self.url = url
        self.width = width
        self.height = height
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        Group {
            if let image = image {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else if isLoading {
                ZStack {
                    Color.secondary.opacity(0.15)
                    ProgressView()
                        .scaleEffect(0.7)
                }
            } else {
                ZStack {
                    Color.secondary.opacity(0.15)
                    Image(systemName: "photo")
                        .foregroundColor(.secondary)
                        .font(.system(size: 20))
                }
            }
        }
        .frame(width: width, height: height)
        .clipped()
        .cornerRadius(cornerRadius)
        .task(id: url) {
            await loadImage()
        }
    }

    private func loadImage() async {
        guard let url = url else {
            image = nil
            return
        }

        if let cached = ImageCache.shared.image(for: url) {
            self.image = cached
            return
        }

        isLoading = true
        if let data = await ImageDownloadManager.shared.loadData(from: url),
           let downloaded = NSImage(data: data) {
            ImageCache.shared.store(downloaded, data: data, for: url)
            await MainActor.run {
                self.image = downloaded
                self.isLoading = false
            }
        } else {
            await MainActor.run {
                self.isLoading = false
            }
        }
    }
}
