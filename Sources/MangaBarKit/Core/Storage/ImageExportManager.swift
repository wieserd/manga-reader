import Foundation
import AppKit

@MainActor
public final class ImageExportManager {
    public static let shared = ImageExportManager()

    public func exportPage(
        image: NSImage,
        mangaTitle: String,
        chapterNumber: String?,
        pageNumber: Int,
        window: NSWindow? = nil
    ) {
        let cleanTitle = sanitizeFilename(mangaTitle)
        let chStr = chapterNumber?.replacingOccurrences(of: ".", with: "_") ?? "000"
        let pageStr = String(format: "%03d", pageNumber)
        let defaultFileName = "\(cleanTitle)_Chapter_\(chStr)_Page_\(pageStr).jpg"

        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = defaultFileName
        panel.allowedContentTypes = [.jpeg, .png]
        panel.isExtensionHidden = false

        let responseHandler: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let destinationURL = panel.url else { return }

            guard let tiffData = image.tiffRepresentation,
                  let bitmap = NSBitmapImageRep(data: tiffData) else {
                return
            }

            let fileExtension = destinationURL.pathExtension.lowercased()
            let storageType: NSBitmapImageRep.FileType = (fileExtension == "png") ? .png : .jpeg
            let properties: [NSBitmapImageRep.PropertyKey: Any] = (storageType == .jpeg) ? [.compressionFactor: 0.95] : [:]

            if let finalData = bitmap.representation(using: storageType, properties: properties) {
                try? finalData.write(to: destinationURL)
            }
        }

        if let window = window {
            panel.beginSheetModal(for: window, completionHandler: responseHandler)
        } else {
            panel.begin(completionHandler: responseHandler)
        }
    }

    private func sanitizeFilename(_ name: String) -> String {
        let invalidCharacters = CharacterSet(charactersIn: "\\/:*?\"<>| ")
        return name.components(separatedBy: invalidCharacters).filter { !$0.isEmpty }.joined(separator: "_")
    }
}
