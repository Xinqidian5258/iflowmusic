import Foundation
import UIKit

/// 一首本地歌曲。iDroid 里音乐来自 iOS 文件 App 的「On My iPhone」目录。
struct Song: Codable, Equatable, Identifiable {
    let id: String
    let title: String
    let artist: String
    let album: String
    let duration: TimeInterval
    /// 文件在 App Documents 目录内的相对路径（导入时会复制到沙箱内）
    let relativePath: String
    /// 封面图文件名（可选，从音频元数据抽取）
    let coverName: String?

    var fileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(relativePath)
    }

    var coverURL: URL? {
        guard let coverName else { return nil }
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent(coverName)
    }

    var durationText: String {
        guard duration.isFinite, duration > 0 else { return "0:00" }
        let total = Int(duration)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func == (lhs: Song, rhs: Song) -> Bool { lhs.id == rhs.id }
}
