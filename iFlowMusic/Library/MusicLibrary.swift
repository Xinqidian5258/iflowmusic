import Foundation
import AVFoundation
import UIKit

/// 本地音乐库：导入文件、抽取元数据与封面、持久化索引。
/// 在 iDroid 中，用户通过「文件」App 或安卓分享菜单「发送到 iOS」把音乐放进
/// On My iPhone，再用本 App 的「导入音乐」选择这些文件。
final class MusicLibrary {

    static let shared = MusicLibrary()

    private let indexFile: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("library_index.json")
    }()

    private let audioDir: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Audio", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private let coverDir: URL = {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("Covers", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    private(set) var songs: [Song] = []

    private init() {
        loadIndex()
    }

    // MARK: - 持久化

    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexFile),
              let decoded = try? JSONDecoder().decode([Song].self, from: data) else { return }
        // 只保留文件实际存在的条目
        songs = decoded.filter { FileManager.default.fileExists(atPath: $0.fileURL.path) }
    }

    private func saveIndex() {
        guard let data = try? JSONEncoder().encode(songs) else { return }
        try? data.write(to: indexFile, options: .atomic)
    }

    // MARK: - 导入

    /// 从用户选择的文件 URL 导入（会做安全访问授权并复制到 App 沙箱）。
    /// - Returns: 成功导入的数量
    @discardableResult
    func importFiles(_ urls: [URL]) -> Int {
        var added = 0
        for url in urls {
            let didAccess = url.startAccessingSecurityScopedResource()
            defer { if didAccess { url.stopAccessingSecurityScopedResource() } }
            if importOne(url) { added += 1 }
        }
        if added > 0 { saveIndex() }
        return added
    }

    private func importOne(_ source: URL) -> Bool {
        let ext = source.pathExtension.lowercased()
        guard ["mp3", "m4a", "aac", "wav", "flac", "alac", "aiff"].contains(ext) else { return false }

        let asset = AVAsset(url: source)
        let duration = CMTimeGetSeconds(asset.duration)
        let (title, artist, album) = metadata(of: asset, fallback: source.deletingPathExtension().lastPathComponent)

        // 唯一文件名，避免覆盖
        let fileId = UUID().uuidString
        let destName = "\(fileId).\(ext)"
        let dest = audioDir.appendingPathComponent(destName)
        do {
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: source, to: dest)
        } catch {
            print("[iFlowMusic] 复制失败 \(source.lastPathComponent): \(error)")
            return false
        }

        // 抽取封面
        var coverName: String? = nil
        if let image = artwork(of: asset), let data = image.jpegData(compressionQuality: 0.8) {
            let name = "\(fileId).jpg"
            let coverPath = coverDir.appendingPathComponent(name)
            try? data.write(to: coverPath, options: .atomic)
            coverName = "Covers/\(name)"
        }

        let song = Song(
            id: fileId,
            title: title,
            artist: artist,
            album: album,
            duration: duration,
            relativePath: "Audio/\(destName)",
            coverName: coverName
        )
        songs.append(song)
        return true
    }

    func remove(song: Song) {
        guard let idx = songs.firstIndex(where: { $0.id == song.id }) else { return }
        songs.remove(at: idx)
        try? FileManager.default.removeItem(at: song.fileURL)
        if let cover = song.coverURL { try? FileManager.default.removeItem(at: cover) }
        saveIndex()
    }

    // MARK: - 元数据

    private func metadata(of asset: AVAsset, fallback: String) -> (String, String, String) {
        let items = asset.commonMetadata
        func value(_ key: AVMetadataKey) -> String? {
            items.first { $0.commonKey == key }?.stringValue
        }
        let title = value(.commonKeyTitle) ?? fallback
        let artist = value(.commonKeyArtist) ?? "未知艺术家"
        let album = value(.commonKeyAlbumName) ?? "未知专辑"
        return (title, artist, album)
    }

    private func artwork(of asset: AVAsset) -> UIImage? {
        guard let item = asset.commonMetadata.first(where: { $0.commonKey == .commonKeyArtwork }),
              let data = item.dataValue else { return nil }
        return UIImage(data: data)
    }

    func cover(for song: Song) -> UIImage? {
        guard let url = song.coverURL, let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
}
