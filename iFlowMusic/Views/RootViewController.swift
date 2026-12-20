import UIKit
import UniformTypeIdentifiers

/// 主界面：顶部工具栏 + Cover Flow 封面流 + 底部播放控制条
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
        cv.translatesAutoresizingMaskIntoConstraints = false
        return cv
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.text = "iFlow Music"
        l.font = .systemFont(ofSize: 26, weight: .heavy)
        l.textColor = .white
        l.translatesAutoresizingMaskIntoConstraints = false
        return l
    }()

    private let subtitleLabel: UILabel = {
        let l = UILabel()
        l.text = "横向滑动，翻阅你的专辑"
        l.font = .systemFont(ofSize: 13, weight: .medium)
        l.textColor = UIColor.white.withAlphaComponent(0.75)
        l.translatesAutoresizingMaskIntoConstraints = false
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
        b.translatesAutoresizingMaskIntoConstraints = false
        return b
    }()

    private let emptyLabel: UILabel = {
        let l = UILabel()
        l.text = "还没有音乐\n\n点右上角「导入音乐」\n从「On My iPhone」或文件 App 选择歌曲"
        l.font = .systemFont(ofSize: 15, weight: .medium)
        l.textColor = UIColor.white.withAlphaComponent(0.85)
        l.numberOfLines = 0
        l.textAlignment = .center
        l.translatesAutoresizingMaskIntoConstraints = false
        l.isHidden = true
        return l
    }()

    // 播放条
    private let miniPlayer = MiniPlayerView()

    private var songs: [Song] { MusicLibrary.shared.songs }
    private var currentCenterIndex: Int = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        setupGradient()
        setupLayout()
        bindPlayer()
        collectionView.reloadData()
        updateEmptyState()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        // 首次布局后居中第一张
        if currentCenterIndex == 0, songs.count > 0, collectionView.contentOffset.x == 0 {
            let layout = collectionView.collectionViewLayout as! CoverFlowLayout
            let inset = (collectionView.bounds.width - layout.coverWidth) / 2
            collectionView.contentInset = UIEdgeInsets(top: 0, left: inset, bottom: 0, right: inset)
        }
    }

    private func setupGradient() {
        let gradient = CAGradientLayer()
        gradient.frame = view.bounds
        gradient.colors = [
            UIColor(red: 0.09, green: 0.09, blue: 0.16, alpha: 1).cgColor,
            UIColor(red: 0.16, green: 0.11, blue: 0.28, alpha: 1).cgColor,
            UIColor(red: 0.05, green: 0.10, blue: 0.18, alpha: 1).cgColor
        ]
        gradient.locations = [0, 0.5, 1]
        view.layer.insertSublayer(gradient, at: 0)
    }

    private func setupLayout() {
        let header = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        header.axis = .vertical
        header.spacing = 4
        header.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(header)
        view.addSubview(importButton)
        view.addSubview(collectionView)
        view.addSubview(emptyLabel)
        view.addSubview(miniPlayer)

        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            header.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),

            importButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 18),
            importButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),

            collectionView.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 24),
            collectionView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: miniPlayer.topAnchor, constant: -12),

            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: collectionView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            emptyLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),

            miniPlayer.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            miniPlayer.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            miniPlayer.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            miniPlayer.heightAnchor.constraint(equalToConstant: 92)
        ])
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
        // 点中间卡片直接播放；点侧边卡片先滚动到中间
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
        let clamped = min(max(idx, 0), songs.count - 1)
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
