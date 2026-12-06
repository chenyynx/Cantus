import Combine
import QuartzCore
import SwiftUI
import UIKit

/// 首页顶部「每日推荐 / 热歌榜 / 心动模式…」卡片，AM Mix 封面风格：
/// 流光底 + 左上 Cantus 标 + 左下中文小标题与英文大字。
///
/// 流光移植自 Coda（https://github.com/Wow-CaiCai/Coda，AGPL-3.0）的 `FlowingMixArtwork`：
/// 4 团色云各自预先模糊成小位图，同一调色板的所有卡片共用；
/// 之后只交给 Core Animation 在渲染服务里做低帧率漂移，没有定时器、没有逐帧模糊，
/// 也不需要 SwiftUI 参与布局。无动效时色云停在设计位置。
/// 与 Coda 的差异：只保留 iOS 路径；可见性、前后台由卡片传入；
/// 取景按我们的横版小卡裁切（见 `HomeFlowCardMetrics.cloudShift`）。
enum HomeFlowCardMetrics {
    // 尺寸沿用原卡（AM 广播页「音乐不间断」小卡）
    static let size = AMRadioMetrics.topCardSize        // 141.3 × 79.5
    static let radius = AMRadioMetrics.topCardRadius    // 6.9
    static let spacing = AMRadioMetrics.tileSpacing
    static let captionGap = AMRadioMetrics.topCardCaptionGap
    static let captionSize = AMRadioMetrics.topCardCaptionSize
    static let inset: CGFloat = 9
    static let brandSize: CGFloat = 8.5
    static let kickerSize: CGFloat = 9
    static let titleSize: CGFloat = 21
    /// 色云设计画布（Coda 精选大卡 250×334）按等比缩放后居中裁切到小卡；
    /// 整体下移这么多点，让最浓的一团落在左上 Cantus 标和文字附近，白字更清晰。
    static let cloudShift: CGFloat = 12
}

struct HomeFlowCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    let title: String
    let subtitle: String
    let englishTitle: String
    let palette: HomeFlowPalette
    /// 每张卡相位不同、奇偶卡左右镜像，避免几张卡同步摆动。
    let seed: Double

    @State private var isVisible = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: HomeFlowCardMetrics.radius, style: .continuous)

        VStack(alignment: .leading, spacing: HomeFlowCardMetrics.captionGap) {
            ZStack(alignment: .topLeading) {
                HomeFlowField(
                    palette: palette,
                    seed: seed,
                    reduceMotion: reduceMotion,
                    isPaused: scenePhase != .active || !isVisible
                )

                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: "Cantus")
                        .font(.system(size: HomeFlowCardMetrics.brandSize, weight: .bold))
                        .tracking(0.2)
                        .foregroundStyle(.white.opacity(0.92))

                    Spacer(minLength: 0)

                    Text(title)
                        .font(.system(size: HomeFlowCardMetrics.kickerSize, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)

                    Text(verbatim: englishTitle)
                        .font(.system(size: HomeFlowCardMetrics.titleSize, weight: .black))
                        .tracking(-0.4)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(HomeFlowCardMetrics.inset)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
            }
            .frame(width: HomeFlowCardMetrics.size.width, height: HomeFlowCardMetrics.size.height)
            .clipShape(shape)

            Text(subtitle)
                .font(.system(size: HomeFlowCardMetrics.captionSize))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(width: HomeFlowCardMetrics.size.width, alignment: .leading)
        .contentShape(.rect)
        .onScrollVisibilityChange(threshold: 0.05) { isVisible = $0 }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - 流光底

/// 渐变底 + 漂移色云 + 底部压深（托住文字）。
private struct HomeFlowField: View {
    let palette: HomeFlowPalette
    let seed: Double
    let reduceMotion: Bool
    let isPaused: Bool

    var body: some View {
        let colors = palette.cloudColors
        ZStack {
            LinearGradient(colors: [colors[1], colors[3]], startPoint: .top, endPoint: .bottom)
            HomeFlowClouds(palette: palette, seed: seed, reduceMotion: reduceMotion, isPaused: isPaused)
            LinearGradient(
                stops: [
                    .init(color: colors[0].opacity(0), location: 0.5),
                    .init(color: colors[2].opacity(0.55), location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
        .frame(width: HomeFlowCardMetrics.size.width, height: HomeFlowCardMetrics.size.height)
        .allowsHitTesting(false)
    }
}

private struct HomeFlowClouds: UIViewRepresentable {
    let palette: HomeFlowPalette
    let seed: Double
    let reduceMotion: Bool
    let isPaused: Bool

    func makeUIView(context: Context) -> HomeFlowCloudsView { HomeFlowCloudsView() }

    func updateUIView(_ view: HomeFlowCloudsView, context: Context) {
        view.update(palette: palette, seed: seed, reduceMotion: reduceMotion, isPaused: isPaused)
    }
}

/// 色云设计画布，沿用 Coda 精选大卡的尺寸，所有偏移、尺寸、漂移幅度都以它为准，
/// 再由 `HomeFlowCloudsView.placeClouds()` 等比缩放进实际卡片。
private enum HomeFlowDesign {
    static let width: CGFloat = 250
    static let height: CGFloat = 334
}

/// 一团模糊椭圆，以及它相对自己位置的漂移范围。
private struct HomeFlowCloud {
    /// 调色板角色：0 浓、1 浅、2 深、3 淡（见 `HomeFlowPalette.cloudColors`）。
    let color: Int
    let opacity: Double
    let size: CGSize
    let blur: CGFloat
    /// 相对画布中心的偏移（未镜像版本）。
    let offset: CGPoint
    let degrees: CGFloat
    let drift: CGSize
    let swing: CGFloat
    /// 从漂移一端到另一端的秒数；三个轴不等长，轨迹才不会来回重合成一条线。
    let seconds: (x: Double, y: Double, swing: Double)

    static let all: [HomeFlowCloud] = {
        let width = HomeFlowDesign.width, height = HomeFlowDesign.height
        return [
            HomeFlowCloud(color: 0, opacity: 1, size: CGSize(width: width * 1.1, height: height * 0.26), blur: 26,
                          offset: CGPoint(x: -width * 0.22, y: -height * 0.24), degrees: 28,
                          drift: CGSize(width: 52, height: 34), swing: 16, seconds: (7.5, 6.1, 9.7)),
            HomeFlowCloud(color: 3, opacity: 0.9, size: CGSize(width: width * 0.8, height: height * 0.3), blur: 24,
                          offset: CGPoint(x: -width * 0.25, y: -height * 0.02), degrees: -18,
                          drift: CGSize(width: 64, height: 40), swing: 20, seconds: (8.3, 6.7, 10.9)),
            HomeFlowCloud(color: 2, opacity: 1, size: CGSize(width: width * 0.5, height: height * 0.11), blur: 16,
                          offset: CGPoint(x: width * 0.16, y: -height * 0.06), degrees: -14,
                          drift: CGSize(width: 58, height: 46), swing: 28, seconds: (6.7, 7.9, 8.9)),
            HomeFlowCloud(color: 0, opacity: 0.85, size: CGSize(width: width * 0.95, height: height * 0.12), blur: 24,
                          offset: CGPoint(x: width * 0.02, y: height * 0.17), degrees: -24,
                          drift: CGSize(width: 60, height: 38), swing: 18, seconds: (9.1, 7.1, 10.1)),
        ]
    }()

    /// 足够宽，让模糊边缘完全淡出。
    var bounds: CGRect {
        CGRect(x: 0, y: 0, width: size.width + blur * 6, height: size.height + blur * 6)
    }

    @MainActor private static var images: [String: [CGImage?]] = [:]

    /// 每点 1/4 像素对这么软的边缘已经足够；同一调色板的卡片共用一份。
    @MainActor
    static func images(of palette: HomeFlowPalette) -> [CGImage?] {
        if let cached = images[palette.key] { return cached }
        let colors = palette.cloudColors
        let rendered = all.map { cloud in
            let renderer = ImageRenderer(
                content: Ellipse().fill(colors[cloud.color].opacity(cloud.opacity))
                    .frame(width: cloud.size.width, height: cloud.size.height)
                    .blur(radius: cloud.blur)
                    .frame(width: cloud.bounds.width, height: cloud.bounds.height))
            renderer.scale = 0.25
            return renderer.cgImage
        }
        images[palette.key] = rendered
        return rendered
    }
}

private final class HomeFlowCloudsView: UIView {
    private let canvas = CALayer()
    private var clouds: [CALayer] = []
    private var paletteKey: String?
    private var seed = 0.0
    private var mirrored = false
    private var reduceMotion = false
    private var isPaused = false
    private var flowing = false
    private var observers: Set<AnyCancellable> = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        clipsToBounds = true
        canvas.masksToBounds = true
        for cloud in HomeFlowCloud.all {
            let layer = CALayer()
            layer.bounds = cloud.bounds
            layer.contentsGravity = .resize
            layer.magnificationFilter = .linear
            canvas.addSublayer(layer)
            clouds.append(layer)
        }
        layer.addSublayer(canvas)
        // 低电量模式下不动。
        NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)
            .map { _ in }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] in MainActor.assumeIsolated { self?.updateFlow() } }
            .store(in: &observers)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func update(palette: HomeFlowPalette, seed: Double, reduceMotion: Bool, isPaused: Bool) {
        let artworkChanged = palette.key != paletteKey || seed != self.seed
        self.reduceMotion = reduceMotion
        self.isPaused = isPaused
        if artworkChanged {
            paletteKey = palette.key
            self.seed = seed
            mirrored = Int(seed.rounded()) % 2 != 0
            let images = HomeFlowCloud.images(of: palette)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for (layer, image) in zip(clouds, images) { layer.contents = image }
            CATransaction.commit()
            placeClouds()
            stopFlow()
        }
        updateFlow()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        placeClouds()
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        // 离开窗口可能丢掉动画，所以重新开始。
        stopFlow()
        updateFlow()
    }

    private func placeClouds() {
        let flip: CGFloat = mirrored ? -1 : 1
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // 位置与 bounds 不带动画，和画布时钟无关。
        // 色云用设计画布的坐标，由画布等比缩放进卡片。
        let design = CGRect(x: 0, y: 0, width: HomeFlowDesign.width, height: HomeFlowDesign.height)
        let scale = max(bounds.width / design.width, bounds.height / design.height)
        canvas.bounds = design
        canvas.position = CGPoint(x: bounds.midX, y: bounds.midY + HomeFlowCardMetrics.cloudShift)
        canvas.transform = CATransform3DMakeScale(scale, scale, 1)
        for (cloud, layer) in zip(HomeFlowCloud.all, clouds) {
            layer.position = CGPoint(x: design.midX + cloud.offset.x * flip, y: design.midY + cloud.offset.y)
            layer.transform = CATransform3DMakeRotation(cloud.degrees * flip * .pi / 180, 0, 0, 1)
        }
        CATransaction.commit()
    }

    // MARK: - 漂移

    private func updateFlow() {
        guard paletteKey != nil, window != nil, !reduceMotion, !ProcessInfo.processInfo.isLowPowerModeEnabled else {
            stopFlow()
            return
        }
        if !flowing {
            guard !isPaused else { return }
            startFlow()
        }
        setPaused(isPaused)
    }

    private func stopFlow() {
        guard flowing else { return }
        flowing = false
        for layer in clouds { layer.removeAllAnimations() }
        setPaused(false)
    }

    private func startFlow() {
        flowing = true
        // 相位跟系统时钟走：卡片滑出再滑回来会接着动；每张卡各有自己的偏移，邻居不同步。
        let now = CACurrentMediaTime() + seed * 7.4
        for (index, (cloud, layer)) in zip(HomeFlowCloud.all, clouds).enumerated() {
            let shift = Double(index) * 2.3
            add("position.x", amount: cloud.drift.width, seconds: cloud.seconds.x, phase: now + shift, to: layer)
            add("position.y", amount: cloud.drift.height, seconds: cloud.seconds.y, phase: now + shift * 1.7, to: layer)
            add("transform.rotation.z", amount: cloud.swing * .pi / 180, seconds: cloud.seconds.swing,
                phase: now + shift * 0.6, to: layer)
        }
    }

    /// 让 key path 在色云自身位置两侧各摆 `amount`。
    private func add(_ keyPath: String, amount: CGFloat, seconds: Double, phase: Double, to layer: CALayer) {
        let animation = CABasicAnimation(keyPath: keyPath)
        animation.isAdditive = true
        animation.fromValue = -amount
        animation.toValue = amount
        animation.duration = seconds
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        animation.timeOffset = phase.truncatingRemainder(dividingBy: seconds * 2)
        animation.isRemovedOnCompletion = false
        // 这么柔的色块，远低于屏幕刷新率也看着是连续的。
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 24)
        layer.add(animation, forKey: keyPath)
    }

    /// 暂停画布时钟：色云停在原地，恢复时不会跳。
    private func setPaused(_ paused: Bool) {
        guard paused != (canvas.speed == 0) else { return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if paused {
            let time = canvas.convertTime(CACurrentMediaTime(), from: nil)
            canvas.speed = 0
            canvas.timeOffset = time
        } else {
            let pausedTime = canvas.timeOffset
            canvas.speed = 1
            canvas.timeOffset = 0
            canvas.beginTime = 0
            canvas.beginTime = canvas.convertTime(CACurrentMediaTime(), from: nil) - pausedTime
        }
        CATransaction.commit()
    }
}

// MARK: - 调色板

struct HomeFlowPalette {
    /// 由暗到亮的 4 个色阶
    let stops: [Color]
    let highlight: Color
    /// 同一调色板的色云位图共用，按它缓存。
    let key: String

    init(_ hexes: [UInt32], highlight: UInt32) {
        stops = hexes.map(Color.init(hex:))
        self.highlight = Color(hex: highlight)
        key = (hexes + [highlight]).map { String($0, radix: 16) }.joined(separator: "-")
    }

    /// 色云的四个角色，对应 Coda 的平台调色板：浓、浅、深、淡。
    /// 由我们的「暗→亮」色阶和高光映射而来。
    var cloudColors: [Color] { [stops[2], stops[3], stops[1], highlight] }
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
