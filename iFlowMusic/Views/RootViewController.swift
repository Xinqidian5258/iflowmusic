import UIKit
import UniformTypeIdentifiers

/// 主界面：顶部工具栏 + Cover Flow 封面流 + 底部播放控制条
/// 说明：iDroid 兼容层对 Auto Layout 支持不完整，全部采用手动 frame 布局以最大化兼容性。
final class RootViewController: UIViewController {

    private lazy var collectionView: UICollectionView = {
        let layout = CoverFlowLayout()
        let cv = UICollectionView(frame: .zero, collectionViewLayout: layout)
        cv.backgroundColor = .clear
        cv.showsHorizontalScrollIndicator = false
        cv.decelerationRate = .fast
        cv.register(CoverCell.self, forCellWithReuseIdentifier: CoverCell.reuseId)
        cv.dataSource = self
        cv.delegate = self
        return cv
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.text = "iFlow Music"
        l.font = .systemFont(ofSize: 26, weight: .heavy)
        l.textColor = .white
        return l
    }()

    private let subtitleLabel: UILabel = {
        let l = UILabel()
        l.text = "横向滑动，翻阅你的专辑"
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = UIColor.white.withAlphaComponent(0.75)
        return l
    }()

    private lazy var importButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "导入音乐"
        config.image = UIImage(systemName: "plus")
        config.imagePadding = 6
        config.baseBackgroundColor = UIColor.white.withAlphaComponent(0.18)
        config.baseForegroundColor = .white
        let b = UIButton(configuration: config)
        b.addTarget(self, action: #selector(importMusic), for: .touchUpInside)
        return b
    }()

    private let emptyLabel: UILabel = {
        let l = UILabel()
        l.text = "还没有音乐\n\n点右上角「导入音乐」\n从「On My iPhone」或文件 App 选择歌曲"
        l.font = .systemFont(ofSize: 15, weight: .medium)
        l.textColor = UIColor.white.withAlphaComponent(0.85)
        l.numberOfLines = 0
        l.textAlignment = .center
        l.isHidden = true
        return l
    }()

    private let miniPlayer = MiniPlayerView()

    private var songs: [Song] { MusicLibrary.shared.songs }
    private var currentCenterIndex: Int = 0
    private var gradientLayer: CAGradientLayer?

    override func viewDidLoad() {
        super.viewDidLoad()
        setupGradient()
        view.addSubview(collectionView)
        view.addSubview(emptyLabel)
        view.addSubview(titleLabel)
        view.addSubview(subtitleLabel)
        view.addSubview(importButton)
        view.addSubview(miniPlayer)
        bindPlayer()
        collectionView.reloadData()
        updateEmptyState()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutFrames()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // iDroid 上 viewDidLayoutSubviews 有时不触发，这里强制补一次布局
        layoutFrames()
        view.layoutIfNeeded()
    }

    private func setupGradient() {
        let gradient = CAGradientLayer()
        gradient.colors = [
            UIColor(red: 0.09, green: 0.09, blue: 0.16, alpha: 1).cgColor,
            UIColor(red: 0.16, green: 0.11, blue: 0.28, alpha: 1).cgColor,
            UIColor(red: 0.05, green: 0.10, blue: 0.18, alpha: 1).cgColor
        ]
        gradient.locations = [0, 0.5, 1]
        gradient.frame = view.bounds
        view.layer.insertSublayer(gradient, at: 0)
        gradientLayer = gradient
    }

    /// 纯 frame 布局：不依赖 Auto Layout，兼容 iDroid。
    private func layoutFrames() {
        let w = view.bounds.width
        let h = view.bounds.height
        let topSafe = view.safeAreaInsets.top
        let bottomSafe = view.safeAreaInsets.bottom
        gradientLayer?.frame = view.bounds

        let headerTop = topSafe > 0 ? topSafe + 10 : 44
        titleLabel.frame = CGRect(x: 20, y: headerTop, width: max(w - 170, 120), height: 34)
        subtitleLabel.frame = CGRect(x: 20, y: titleLabel.frame.maxY + 2, width: max(w - 170, 120), height: 20)
        importButton.frame = CGRect(x: w - 138, y: headerTop + 4, width: 118, height: 40)

        let playerH: CGFloat = 92
        let playerY = h - bottomSafe - playerH - 12
        miniPlayer.frame = CGRect(x: 16, y: playerY, width: w - 32, height: playerH)

        let colTop = subtitleLabel.frame.maxY + 16
        let colH = max(playerY - 12 - colTop, 60)
        collectionView.frame = CGRect(x: 0, y: colTop, width: w, height: colH)

        emptyLabel.frame = CGRect(x: 40, y: colTop + colH / 2 - 90, width: w - 80, height: 180)

        // 封面流左右留白，让第一张居中
        if songs.count > 0 {
            let layout = collectionView.collectionViewLayout as! CoverFlowLayout
            let inset = (w - layout.coverWidth) / 2
            if abs(collectionView.contentInset.left - inset) > 1 {
                collectionView.contentInset = UIEdgeInsets(top: 0, left: inset, bottom: 0, right: inset)
            }
        }
    }

    private func updateEmptyState() {
        emptyLabel.isHidden = !songs.isEmpty
        collectionView.isHidden = songs.isEmpty
    }

    private func bindPlayer() {
        let pm = PlayerManager.shared
        pm.onStateChanged = { [weak self] in
            self?.miniPlayer.update()
        }
        pm.onTrackChanged = { [weak self] song in
            self?.miniPlayer.setSong(song)
        }
    }

    @objc private func importMusic() {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.audio, .mp3, .wav, .aiff], asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = self
        present(picker, animated: true)
    }
}

// MARK: - UICollectionViewDataSource / Delegate
extension RootViewController: UICollectionViewDataSource, UICollectionViewDelegate {

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        songs.count
    }

    func collectionView(_ cv: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: CoverCell.reuseId, for: indexPath) as! CoverCell
        let song = songs[indexPath.item]
        cell.configure(title: song.title, artist: song.artist, cover: MusicLibrary.shared.cover(for: song))
        return cell
    }

    func collectionView(_ cv: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if indexPath.item == currentCenterIndex {
            PlayerManager.shared.setQueue(songs, startAt: indexPath.item)
        } else {
            cv.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: true)
        }
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let centerX = scrollView.contentOffset.x + scrollView.bounds.width / 2
        let layout = collectionView.collectionViewLayout as! CoverFlowLayout
        let step = layout.coverWidth + layout.coverSpacing
        let idx = Int(round((centerX - layout.coverWidth / 2) / step))
        let clamped = min(max(idx, 0), max(songs.count - 1, 0))
        if clamped != currentCenterIndex {
            currentCenterIndex = clamped
        }
    }
}

// MARK: - UIDocumentPickerDelegate
extension RootViewController: UIDocumentPickerDelegate {

    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        let count = MusicLibrary.shared.importFiles(urls)
        collectionView.reloadData()
        collectionView.contentInset = .zero
        currentCenterIndex = 0
        view.setNeedsLayout()
        updateEmptyState()
        let alert = UIAlertController(
            title: "导入完成",
            message: "成功导入 \(count) 首歌曲。\n点中间的封面开始播放。",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "好", style: .default))
        present(alert, animated: true)
    }
}
