import UIKit

/// 经典 Cover Flow 布局：中间的封面正对屏幕，两侧封面按角度 3D 翻转并后退。
final class CoverFlowLayout: UICollectionViewFlowLayout {

    /// 单元格宽度（高度由 collectionView 决定）
    var coverWidth: CGFloat = 180
    /// 单元格间距
    var coverSpacing: CGFloat = 24
    /// 最大翻转角度（弧度）
    var maxAngle: CGFloat = CGFloat.pi / 3  // 60°
    /// 两侧封面的缩放比例
    var sideScale: CGFloat = 0.82
    /// 两侧封面的透明度下限
    var sideAlpha: CGFloat = 0.55
    /// 两侧封面沿 z 轴后退距离
    var zOffset: CGFloat = -240

    override init() {
        super.init()
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    private func configure() {
        scrollDirection = .horizontal
        minimumLineSpacing = coverSpacing
        itemSize = CGSize(width: coverWidth, height: coverWidth * 1.35)
        sectionInset = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
    }

    override func prepare() {
        super.prepare()
        minimumLineSpacing = coverSpacing
        itemSize = CGSize(width: coverWidth, height: coverWidth * 1.35)
    }

    /// 让滚动停留在「卡片居中」位置，实现翻页吸附感
    override func targetContentOffset(
        forProposedContentOffset proposedContentOffset: CGPoint,
        withScrollingVelocity velocity: CGPoint
    ) -> CGPoint {
        guard let cv = collectionView else { return proposedContentOffset }
        let centerX = proposedContentOffset.x + cv.bounds.width / 2
        let layout = cv.collectionViewLayout as! CoverFlowLayout
        let step = layout.coverWidth + layout.coverSpacing

        // 根据速度倾向决定吸附到前一张还是后一张
        var page = round(centerX / step)
        if velocity.x > 0.5 { page = floor(centerX / step) + 1 }
        else if velocity.x < -0.5 { page = ceil(centerX / step) - 1 }

        let targetX = page * step - (cv.bounds.width - layout.coverWidth) / 2
        return CGPoint(x: max(0, targetX), y: proposedContentOffset.y)
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard let attrs = super.layoutAttributesForElements(in: rect),
              let cv = collectionView else { return nil }
        let centerX = cv.contentOffset.x + cv.bounds.width / 2
        return attrs.map { applyTransform(to: $0, centerX: centerX) }
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard let attr = super.layoutAttributesForItem(at: indexPath),
              let cv = collectionView else { return nil }
        let centerX = cv.contentOffset.x + cv.bounds.width / 2
        return applyTransform(to: attr, centerX: centerX)
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        return true
    }

    private func applyTransform(
        to attr: UICollectionViewLayoutAttributes,
        centerX: CGFloat
    ) -> UICollectionViewLayoutAttributes {
        guard let cv = collectionView else { return attr }
        let itemCenterX = attr.center.x
        // 归一化距离：0=正中，±1=相邻一张
        let step = coverWidth + coverSpacing
        var ratio = (itemCenterX - centerX) / step
        ratio = max(-1.6, min(1.6, ratio))
        let absRatio = abs(ratio)

        var transform = CATransform3DIdentity
        transform.m34 = -1.0 / 900   // 透视强度
        // Y 轴旋转：左侧封面朝右转、右侧封面朝左转
        let angle = -ratio * maxAngle
        transform = CATransform3DRotate(transform, angle, 0, 1, 0)
        // z 轴后退
        transform = CATransform3DTranslate(transform, 0, 0, zOffset * absRatio)
        // 缩放
        let scale = 1 - (1 - sideScale) * absRatio
        transform = CATransform3DScale(transform, scale, scale, 1)

        attr.transform3D = transform
        attr.zIndex = Int(100 - absRatio * 100)
        attr.alpha = 1 - (1 - sideAlpha) * min(absRatio, 1)
        return attr
    }
}
