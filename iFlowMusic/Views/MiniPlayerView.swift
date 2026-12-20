import UIKit

/// 底部播放控制条：封面 + 歌名 + 进度 + 播放控制
final class MiniPlayerView: UIView {

    private let coverView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        iv.layer.cornerRadius = 8
        iv.image = UIImage(systemName: "music.note")
        iv.tintColor = .white
        iv.backgroundColor = UIColor.white.withAlphaComponent(0.15)
        iv.translatesAutoresizingMaskIntoConstraints = false
        return iv
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.text = "未播放"
        l.font = .systemFont(ofSize: 14, weight: .semibold)
        l.textColor = .white
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let timeLabel: UILabel = {
        let l = UILabel()
        l.text = "0:00 / 0:00"
        l.font = .monospacedDigitSystemFont(ofSize: 11, weight: .regular)
        l.textColor = UIColor.white.withAlphaComponent(0.7)
        l.translatesAutoresizingMaskIntoConstraints = false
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
        s.translatesAutoresizingMaskIntoConstraints = false
        return s
    }()

    private var isSeeking = false
    private var currentSong: Song?
    private var currentPlayIcon = "play.fill"
    private var currentRepeatIcon = "repeat"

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
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }

    private func setup() {
        backgroundColor = UIColor.white.withAlphaComponent(0.10)
        layer.cornerRadius = 16
        // 毛玻璃
        let blur = UIBlurEffect(style: .dark)
        let blurView = UIVisualEffectView(effect: blur)
        blurView.frame = bounds
        blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        blurView.layer.cornerRadius = 16
        blurView.clipsToBounds = true
        insertSubview(blurView, at: 0)

        addSubview(coverView)
        addSubview(titleLabel)
        addSubview(timeLabel)
        addSubview(progressSlider)
        let controls = UIStackView(arrangedSubviews: [prevButton, playButton, nextButton, repeatButton])
        controls.axis = .horizontal
        controls.spacing = 18
        controls.alignment = .center
        controls.distribution = .equalCentering
        controls.translatesAutoresizingMaskIntoConstraints = false
        addSubview(controls)

        NSLayoutConstraint.activate([
            coverView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            coverView.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            coverView.widthAnchor.constraint(equalToConstant: 46),
            coverView.heightAnchor.constraint(equalToConstant: 46),

            titleLabel.leadingAnchor.constraint(equalTo: coverView.trailingAnchor, constant: 12),
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: repeatButton.leadingAnchor, constant: -8),

            timeLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            timeLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),

            progressSlider.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            progressSlider.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            progressSlider.topAnchor.constraint(equalTo: coverView.bottomAnchor, constant: 8),

            controls.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            controls.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            playButton.widthAnchor.constraint(equalToConstant: 34),
            playButton.heightAnchor.constraint(equalToConstant: 34)
        ])

        progressSlider.addTarget(self, action: #selector(sliderDown), for: .touchDown)
        progressSlider.addTarget(self, action: #selector(sliderChanged), for: .valueChanged)
        progressSlider.addTarget(self, action: #selector(sliderUp), for: [.touchUpInside, .touchUpOutside])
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
