import Foundation
import UIKit

struct WallpaperManifest: Codable {
    let city: String
    let day: String
    let files: [String]
    let savedAt: TimeInterval
}

final class WallpaperCache {
    static let shared = WallpaperCache()

    private let fm = FileManager.default
    private let directory: URL
    private let manifestURL: URL

    private init() {
        let caches = fm.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        directory = caches.appendingPathComponent("YLCTWallpapers", isDirectory: true)
        manifestURL = directory.appendingPathComponent("manifest.json")
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func loadImages() -> [UIImage] {
        guard let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(WallpaperManifest.self, from: data) else {
            return []
        }
        return manifest.files.compactMap { name in
            let url = directory.appendingPathComponent(name)
            guard let data = try? Data(contentsOf: url) else { return nil }
            return UIImage(data: data)
        }
    }

    func save(images: [UIImage], city: String, day: String) {
        guard !images.isEmpty else { return }
        try? fm.removeItem(at: directory)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)

        var files: [String] = []
        for (index, image) in images.enumerated() {
            guard let data = image.jpegData(compressionQuality: 0.86) else { continue }
            let name = String(format: "wall_%02d.jpg", index)
            do {
                try data.write(to: directory.appendingPathComponent(name), options: .atomic)
                files.append(name)
            } catch {
                continue
            }
        }
        guard !files.isEmpty else { return }
        let manifest = WallpaperManifest(city: city, day: day, files: files, savedAt: Date().timeIntervalSince1970)
        if let data = try? JSONEncoder().encode(manifest) {
            try? data.write(to: manifestURL, options: .atomic)
        }
    }
}
