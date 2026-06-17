//
//  ImageStore.swift
//  BuildLedger
//
//  Persists site photos to the app's Documents directory and loads them back.
//  Keeps image data out of UserDefaults so the project JSON stays small.
//

import UIKit

enum ImageStore {
    private static var dir: URL {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("SitePhotos", isDirectory: true)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        return url
    }

    /// Saves a JPEG and returns the generated file name.
    @discardableResult
    static func save(_ image: UIImage) -> String {
        let name = UUID().uuidString + ".jpg"
        let url = dir.appendingPathComponent(name)
        if let data = image.jpegData(compressionQuality: 0.7) {
            try? data.write(to: url)
        }
        return name
    }

    static func load(_ name: String) -> UIImage? {
        let url = dir.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }

    static func delete(_ name: String) {
        let url = dir.appendingPathComponent(name)
        try? FileManager.default.removeItem(at: url)
    }
}
