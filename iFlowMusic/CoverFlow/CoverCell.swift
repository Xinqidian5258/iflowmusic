import UIKit

/// Cover Flow 中的单张封面卡片
/// 说明：iDroid 兼容层对 Auto Layout 支持不完整，全部采用手动 frame 布局。
final class CoverCell: UICollectionViewCell {

    static let reuseId = "CoverCell"

    private let imageView: UIImageView = {
        let iv = UIImageView()
        iv.contentMode = .scaleAspectFill
        iv.clipsToBounds = true
        return iv
    }()

    private let titleLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 13, weight: .semibold)
        l.textAlignment = .center
        l.numberOfLines = 1
        l.textColor = .label
        return l
    }()

    private let artistLabel: UILabel = {
        let l = UILabel()
        l.font = .systemFont(ofSize: 11, weight: .regular)
        l.textAlignment = .center
        l.numberOfLines = 1
        l.textColor = .secondaryLabel
        return l
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        contentView.addSubview(imageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(artistLabel)
        imageView.layer.cornerRadius = 10
        imageView.layer.masksToBounds = true
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let w = contentView.bounds.width
        let h = contentView.bounds.height
        let textH: CGFloat = 34
        let imgH = max(h - textH, 0)
        imageView.frame = CGRect(x: 0, y: 0, width: w, height: imgH)
        titleLabel.frame = CGRect(x: 4, y: imgH + 2, width: w - 8, height: 18)
        artistLabel.frame = CGRect(x: 4, y: imgH + 19, width: w - 8, height: 15)

        let isCenter = alpha > 0.95
        contentView.layer.shadowColor = UIColor.black.cgColor
        contentView.layer.shadowOpacity = isCenter ? 0.35 : 0.15
        contentView.layer.shadowRadius = isCenter ? 16 : 8
        contentView.layer.shadowOffset = CGSize(width: 0, height: 8)
        contentView.layer.masksToBounds = false
    }

    func configure(title: String, artist: String, cover: UIImage?) {
        titleLabel.text = title
        artistLabel.text = artist
        if let cover {
            imageView.image = cover
        } else {
            imageView.image = Self.placeholder(title: title)
        }
    }

    private static func placeholder(title: String) -> UIImage {
        let size = CGSize(width: 360, height: 480)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let colors = [
                UIColor(red: 0.36, green: 0.33, blue: 0.91, alpha: 1).cgColor,
                UIColor(red: 0.55, green: 0.30, blue: 0.82, alpha: 1).cgColor,
                UIColor(red: 0.20, green: 0.72, blue: 0.85, alpha: 1).cgColor
            ]
            let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.5, 1])!
            ctx.cgContext.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: size.width, y: size.height), options: [])
            let initial = String(title.prefix(1)).uppercased()
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = .center
            (initial as NSString).draw(
                in: CGRect(x: 0, y: size.height / 2 - 90, width: size.width, height: 180),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 140, weight: .bold),
                    .foregroundColor: UIColor.white.withAlphaComponent(0.9),
                    .paragraphStyle: paragraph
                ]
            )
        }
    }
}
