import Foundation
import UIKit

enum MediaHelper {
    static let mediaDirectoryName = "FitSyncMedia"

    // MARK: – Directory

    static var mediaDirectoryURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(mediaDirectoryName)
    }

    static func ensureMediaDirectoryExists() {
        let url = mediaDirectoryURL
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url,
                                                     withIntermediateDirectories: true)
        }
    }

    // MARK: – Save

    /// Saves image data to the FitSyncMedia directory and returns the file name.
    @discardableResult
    static func saveImageData(_ data: Data, fileExtension: String = "jpg") -> String? {
        ensureMediaDirectoryExists()
        let fileName = "\(UUID().uuidString).\(fileExtension)"
        let fileURL = mediaDirectoryURL.appendingPathComponent(fileName)
        do {
            try data.write(to: fileURL)
            return fileName
        } catch {
            #if DEBUG
            print("MediaHelper: failed to save image – \(error)")
            #endif
            return nil
        }
    }

    // MARK: – Load

    /// Returns the full URL for a stored file name.
    static func localURL(for fileName: String) -> URL {
        mediaDirectoryURL.appendingPathComponent(fileName)
    }

    /// Loads image data for a stored file name.
    static func loadImage(named fileName: String) -> UIImage? {
        let url = localURL(for: fileName)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    // MARK: – Delete

    static func deleteFile(named fileName: String) {
        let url = localURL(for: fileName)
        try? FileManager.default.removeItem(at: url)
    }
}
