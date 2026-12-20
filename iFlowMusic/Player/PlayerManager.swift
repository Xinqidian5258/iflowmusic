import Foundation
import AVFoundation

enum RepeatMode: String {
    case none, all, one
}

/// 播放管理器：基于 AVAudioPlayer 的单曲顺序/循环播放。
/// 用 AVAudioPlayer 而非 AVPlayer，兼容性更稳（iDroid 上更可能正常工作）。
final class PlayerManager: NSObject, AVAudioPlayerDelegate {

    static let shared = PlayerManager()

    private var player: AVAudioPlayer?
    private(set) var queue: [Song] = []
    private(set) var currentIndex: Int = -1
    private(set) var isPlaying: Bool = false
    private(set) var repeatMode: RepeatMode = .none

    /// 状态回调（播放/暂停、切歌、进度）
    var onStateChanged: (() -> Void)?
    var onTrackChanged: ((Song?) -> Void)?

    private var progressTimer: Timer?

    override private init() { super.init() }

    // MARK: - 队列

    func setQueue(_ songs: [Song], startAt index: Int = 0) {
        queue = songs
        currentIndex = songs.isEmpty ? -1 : min(max(index, 0), songs.count - 1)
        playCurrent()
    }

    private func playCurrent() {
        guard queue.indices.contains(currentIndex) else {
            stop()
            return
        }
        let song = queue[currentIndex]
        guard FileManager.default.fileExists(atPath: song.fileURL.path) else {
            print("[iFlowMusic] 文件不存在: \(song.title)")
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            player = try AVAudioPlayer(contentsOf: song.fileURL)
            player?.delegate = self
            player?.prepareToPlay()
            player?.play()
            isPlaying = true
            startTimer()
            onTrackChanged?(song)
            onStateChanged?()
        } catch {
            print("[iFlowMusic] 播放失败: \(error)")
            isPlaying = false
            onStateChanged?()
        }
    }

    // MARK: - 控制

    func toggle() {
        guard let player else { return }
        if player.isPlaying {
            player.pause()
            isPlaying = false
            stopTimer()
        } else {
            player.play()
            isPlaying = true
            startTimer()
        }
        onStateChanged?()
    }

    func next() {
        guard !queue.isEmpty else { return }
        if currentIndex + 1 < queue.count {
            currentIndex += 1
        } else if repeatMode == .all {
            currentIndex = 0
        } else {
            // 队列末尾且非循环：停止
            stop()
            return
        }
        playCurrent()
    }

    func previous() {
        guard !queue.isEmpty else { return }
        if currentIndex > 0 {
            currentIndex -= 1
        } else if repeatMode == .all {
            currentIndex = queue.count - 1
        } else {
            player?.currentTime = 0
            return
        }
        playCurrent()
    }

    func cycleRepeat() {
        switch repeatMode {
        case .none: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .none
        }
        onStateChanged?()
    }

    func stop() {
        player?.stop()
        player = nil
        isPlaying = false
        stopTimer()
        onStateChanged?()
    }

    var currentTime: TimeInterval { player?.currentTime ?? 0 }
    var duration: TimeInterval { player?.duration ?? 0 }

    func seek(to time: TimeInterval) {
        guard let player else { return }
        player.currentTime = min(max(time, 0), player.duration)
        onStateChanged?()
    }

    // MARK: - 进度轮询

    private func startTimer() {
        stopTimer()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.onStateChanged?()
        }
        RunLoop.main.add(progressTimer!, forMode: .common)
    }

    private func stopTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if repeatMode == .one {
            player.currentTime = 0
            player.play()
            isPlaying = true
            onStateChanged?()
        } else {
            next()
        }
    }
}
