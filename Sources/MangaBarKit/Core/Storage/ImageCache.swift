import Foundation
import AppKit
import OSLog

public final class ImageCache: @unchecked Sendable {
    public static let shared = ImageCache()

    private let memoryCache = NSCache<NSString, NSImage>()
    private let fileManager = FileManager.default
    private let cacheDirectory: URL
    private let logger = Logger(subsystem: "com.mangabar.app", category: "ImageCache")

    public init(maxMemoryCount: Int = 200) {
        memoryCache.countLimit = maxMemoryCount

        let paths = fileManager.urls(for: .cachesDirectory, in: .userDomainMask)
        let baseDir = paths.first ?? URL(fileURLWithPath: NSTemporaryDirectory())
        cacheDirectory = baseDir.appendingPathComponent("com.mangabar.images", isDirectory: true)

        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    private func diskKey(for url: URL) -> String {
        let stringKey = url.absoluteString
        return String(stringKey.utf8.reduce(5381) { ($0 << 5) &+ $0 &+ Int($1) })
    }

    private func filePath(for url: URL) -> URL {
        let filename = diskKey(for: url)
        let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
        return cacheDirectory.appendingPathComponent("\(filename).\(ext)")
    }

    public func image(for url: URL) -> NSImage? {
        let key = url.absoluteString as NSString
        if let memoryImage = memoryCache.object(forKey: key) {
            return memoryImage
        }

        let diskPath = filePath(for: url)
        if fileManager.fileExists(atPath: diskPath.path),
           let data = try? Data(contentsOf: diskPath),
           let diskImage = NSImage(data: data) {
            memoryCache.setObject(diskImage, forKey: key)
            return diskImage
        }

        return nil
    }

    public func store(_ image: NSImage, data: Data?, for url: URL) {
        let key = url.absoluteString as NSString
        memoryCache.setObject(image, forKey: key)

        let diskPath = filePath(for: url)
        if let data = data {
            try? data.write(to: diskPath)
        } else if let tiff = image.tiffRepresentation,
                  let bitmap = NSBitmapImageRep(data: tiff),
                  let jpegData = bitmap.representation(using: .jpeg, properties: [:]) {
            try? jpegData.write(to: diskPath)
        }
    }

    public func clearCache() {
        memoryCache.removeAllObjects()
        try? fileManager.removeItem(at: cacheDirectory)
        try? fileManager.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
    }

    public func diskCacheSizeInBytes() -> Int64 {
        guard let files = try? fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        var totalSize: Int64 = 0
        for file in files {
            if let resources = try? file.resourceValues(forKeys: [.fileSizeKey]),
               let size = resources.fileSize {
                totalSize += Int64(size)
            }
        }
        return totalSize
    }
}
