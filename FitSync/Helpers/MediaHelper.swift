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
        guard !fileExtension.isEmpty, fileExtension.count <= 12,
              fileExtension.allSatisfy({ $0.isLetter || $0.isNumber }) else { return nil }
        ensureMediaDirectoryExists()
        let fileName = "\(UUID().uuidString).\(fileExtension)"
        let fileURL = mediaDirectoryURL.appendingPathComponent(fileName)
        do {
            try data.write(to: fileURL)
            return fileName
        } catch {
            #if DEBUG
            print("MediaHelper: failed to save image")
            #endif
            return nil
        }
    }

    // MARK: – Load

    /// Returns the full URL for a stored file name.
    private static func localURL(for fileName: String) -> URL? {
        guard !fileName.isEmpty, fileName != ".", fileName != "..",
              !fileName.contains("/"), !fileName.contains("\0") else { return nil }
        let url = mediaDirectoryURL.appendingPathComponent(fileName)
        guard url.resolvingSymlinksInPath().deletingLastPathComponent().standardizedFileURL ==
              mediaDirectoryURL.resolvingSymlinksInPath().standardizedFileURL else { return nil }
        return url
    }

    /// Loads image data for a stored file name.
    static func loadImage(named fileName: String) -> UIImage? {
        guard let url = localURL(for: fileName), let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    // MARK: – Delete

    static func deleteFile(named fileName: String) {
        guard let url = localURL(for: fileName) else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
