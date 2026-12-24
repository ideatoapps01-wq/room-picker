import ImageIO
import UIKit

/// Saves and loads reset photos as JPEG files in the app's private folder.
///
/// Privacy: the folder is protected while the iPhone is locked and is
/// excluded from iCloud Backup, so photos stay on this iPhone only.
nonisolated enum PhotoStore {
    static var folder: URL {
        URL.applicationSupportDirectory.appending(path: "ResetPhotos", directoryHint: .isDirectory)
    }

    static func url(for name: String) -> URL {
        folder.appending(path: name)
    }

    /// Writes the photo and returns its file name, or nil if saving failed.
    @concurrent
    static func save(_ image: UIImage) async -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        do {
            try prepareFolder()
            let name = UUID().uuidString + ".jpg"
            try data.write(to: url(for: name), options: [.atomic, .completeFileProtection])
            return name
        } catch {
            return nil
        }
    }

    /// The full photo, for the detail screen and sharing.
    @concurrent
    static func load(_ name: String) async -> UIImage? {
        UIImage(contentsOfFile: url(for: name).path(percentEncoded: false))
    }

    /// A small version for lists, decoded without loading the full photo.
    @concurrent
    static func thumbnail(_ name: String, maxPixels: Int = 600) async -> UIImage? {
        guard let source = CGImageSourceCreateWithURL(url(for: name) as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    static func delete(_ names: [String]) {
        for name in names {
            try? FileManager.default.removeItem(at: url(for: name))
        }
    }

    static func deleteAll() {
        try? FileManager.default.removeItem(at: folder)
    }

    private static func prepareFolder() throws {
        var folder = folder
        guard !FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) else { return }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
    }
}
