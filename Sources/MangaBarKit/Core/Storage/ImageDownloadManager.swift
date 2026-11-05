import Foundation
import AppKit

public actor ImageDownloadManager {
    public static let shared = ImageDownloadManager()

    private var inFlightTasks: [URL: Task<Data?, Never>] = [:]

    public func loadData(from url: URL) async -> Data? {
        if let existing = inFlightTasks[url] {
            return await existing.value
        }

        let task = Task<Data?, Never> {
            do {
                var request = URLRequest(url: url)
                request.setValue("MangaBar/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
                let (data, response) = try await URLSession.shared.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                    return nil
                }
                return data
            } catch {
                return nil
            }
        }

        inFlightTasks[url] = task
        let result = await task.value
        inFlightTasks.removeValue(forKey: url)
        return result
    }

    public func prefetch(urls: [URL]) {
        for url in urls {
            Task {
                if let data = await loadData(from: url), let img = NSImage(data: data) {
                    ImageCache.shared.store(img, data: data, for: url)
                }
            }
        }
    }
}
