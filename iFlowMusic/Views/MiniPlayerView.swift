import UIKit

/// 底部播放控制条：封面 + 歌名 + 进度 + 播放控制
/// 说明：iDroid 兼容层对 Auto Layout 支持不完整，全部采用手动 frame 布局。
final class MiniPlayerView: UIView {

    private let coverView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 8
        iv.image = UIImage(systemName: "music.note")
        iv.tintColor = .white
        iv.backgroundColor = UIColor.white.withAlphaComponent(0.15)
        return iv
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.text = "未播放"
        l.font = .systemFont(ofSize: 14, weight: .semibold)
        l.textColor = .white
        return l
    }()

    private let timeLabel: UILabel = {
        let l = UILabel()
        l.text = "0:00 / 0:00"
        l.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        l.textColor = UIColor.white.withAlphaComponent(0.7)
        return l
    }()

    private lazy var prevButton: UIButton = makeButton(systemName: "backward.fill", action: #selector(prevTapped))
    private lazy var playButton: UIButton = makeButton(systemName: "play.fill", action: #selector(playTapped))
    private lazy var nextButton: UIButton = makeButton(systemName: "forward.fill", action: #selector(nextTapped))
    private lazy var repeatButton: UIButton = makeButton(systemName: "repeat", action: #selector(repeatTapped))

    private let progressSlider: UISlider = {
        let s = UISlider()
        s.minimumValue = 0
        s.maximumValue = 1
        s.value = 0
        s.tintColor = UIColor(red: 0.55, green: 0.45, blue: 1.0, alpha: 1)
        return s
    }()

    private var isSeeking = false
    private var currentSong: Song?
    private var currentPlayIcon = "play.fill"
    private var currentRepeatIcon = "repeat"
    private var blurView: UIVisualEffectView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func makeButton(systemName: String, action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: systemName), for: .normal)
        b.tintColor = .white
        b.addTarget(self, action: action, for: .touchUpInside)
        return b
    }

    private func setup() {
        backgroundColor = UIColor.white.withAlphaComponent(0.10)
        layer.cornerRadius = 16
        let blur = UIBlurEffect(style: .dark)
        let bv = UIVisualEffectView(effect: blur)
        bv.layer.cornerRadius = 16
        bv.clipsToBounds = true
        insertSubview(bv, at: 0)
        blurView = bv

        addSubview(coverView)
        addSubview(titleLabel)
        addSubview(timeLabel)
        addSubview(progressSlider)
        addSubview(prevButton)
        addSubview(playButton)
        addSubview(nextButton)
        addSubview(repeatButton)

        progressSlider.addTarget(self, action: #selector(sliderDown), for: .touchDown)
        progressSlider.addTarget(self, action: #selector(sliderChanged), for: .valueChanged)
        progressSlider.addTarget(self, action: #selector(sliderUp), for: [.touchUpInside, .touchUpOutside])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = bounds.width
        let h = bounds.height
        blurView?.frame = bounds

        let coverSize: CGFloat = 46
        coverView.frame = CGRect(x: 12, y: 10, width: coverSize, height: coverSize)

        let controlsW: CGFloat = 150
        let textW = max(w - coverSize - 24 - 12 - controlsW, 60)
        titleLabel.frame = CGRect(x: 12 + coverSize + 12, y: 10, width: textW, height: 22)
        timeLabel.frame = CGRect(x: titleLabel.frame.minX, y: 34, width: textW, height: 18)

        let btnY = 16
        let btnSize: CGFloat = 30
        let gap: CGFloat = 36
        let baseX = w - 12 - controlsW
        prevButton.frame = CGRect(x: baseX, y: btnY + 2, width: btnSize, height: btnSize)
        playButton.frame = CGRect(x: baseX + gap, y: btnY, width: btnSize + 4, height: btnSize + 4)
        nextButton.frame = CGRect(x: baseX + gap * 2, y: btnY + 2, width: btnSize, height: btnSize)
        repeatButton.frame = CGRect(x: baseX + gap * 3, y: btnY + 3, width: btnSize - 4, height: btnSize - 4)

        progressSlider.frame = CGRect(x: 14, y: h - 24, width: w - 28, height: 20)
    }

    func setSong(_ song: Song?) {
        currentSong = song
        titleLabel.text = song?.title ?? "未播放"
        if let song, let cover = MusicLibrary.shared.cover(for: song) {
            coverView.image = cover
        } else {
            coverView.image = UIImage(systemName: "music.note")
        }
        update()
    }

    func update() {
        let pm = PlayerManager.shared
        let playing = pm.isPlaying
        let name = playing ? "pause.fill" : "play.fill"
        if currentPlayIcon != name {
            playButton.setImage(UIImage(systemName: name), for: .normal)
            currentPlayIcon = name
        }

        let repeatIcon: String
        switch pm.repeatMode {
        case .none: repeatIcon = "repeat"
        case .all: repeatIcon = "repeat"
        case .one: repeatIcon = "repeat.1"
        }
        if currentRepeatIcon != repeatIcon {
            repeatButton.setImage(UIImage(systemName: repeatIcon), for: .normal)
            currentRepeatIcon = repeatIcon
        }
        repeatButton.tintColor = pm.repeatMode == .none
            ? UIColor.white.withAlphaComponent(0.6)
            : UIColor(red: 0.55, green: 0.45, blue: 1.0, alpha: 1)

        let duration = pm.duration
        if !isSeeking {
            progressSlider.value = duration > 0 ? Float(pm.currentTime / duration) : 0
        }
        timeLabel.text = "\(formatTime(pm.currentTime)) / \(formatTime(duration))"
    }

    private func formatTime(_ t: TimeInterval) -> String {
        guard t.isFinite, t > 0 else { return "0:00" }
        let total = Int(t)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    @objc private func playTapped() { PlayerManager.shared.toggle() }
    @objc private func prevTapped() { PlayerManager.shared.previous() }
    @objc private func nextTapped() { PlayerManager.shared.next() }
    @objc private func repeatTapped() { PlayerManager.shared.cycleRepeat() }

    @objc private func sliderDown() { isSeeking = true }
    @objc private func sliderChanged() {
        let d = PlayerManager.shared.duration
        if d > 0 { timeLabel.text = "\(formatTime(Double(progressSlider.value) * d)) / \(formatTime(d))" }
    }
    @objc private func sliderUp() {
        let d = PlayerManager.shared.duration
        if d > 0 { PlayerManager.shared.seek(to: Double(progressSlider.value) * d) }
        isSeeking = false
    }
}
