import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

/// 首页顶部「每日推荐 / 热歌榜 / 心动模式…」卡片，AM Mix 封面风格：
/// 深色流光底 + 左上 Cantus 标 + 左下中文小标题与英文大字。
/// 流光：4×4 MeshGradient，顶点按多组无理数比频率的正弦叠加漂移（不出现明显周期），
/// 顶点颜色在调色板里缓慢游走；叠底部压暗和细颗粒，增加质感。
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
}

struct HomeFlowCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    let title: String
    let subtitle: String
    let englishTitle: String
    let palette: HomeFlowPalette
    /// 每张卡相位不同，避免几张卡同步摆动。
    let seed: Double

    @State private var isVisible = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: HomeFlowCardMetrics.radius, style: .continuous)

        VStack(alignment: .leading, spacing: HomeFlowCardMetrics.captionGap) {
            ZStack(alignment: .topLeading) {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: isPaused)) { context in
                    let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                    HomeFlowField(palette: palette, time: t, seed: seed)
                }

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

    private var isPaused: Bool {
        reduceMotion || scenePhase != .active || !isVisible
    }
}

/// 流光底。
private struct HomeFlowField: View {
    let palette: HomeFlowPalette
    let time: TimeInterval
    let seed: Double

    var body: some View {
        // 慢时间轴：整体节奏约 10–25 秒一个起伏
        let t = time * 0.55 + seed * 37.1

        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                MeshGradient(
                    width: 4,
                    height: 4,
                    points: meshPoints(t),
                    colors: meshColors(t),
                    background: palette.stops[0],
                    smoothsColors: true,
                    colorSpace: .perceptual
                )

                // 底部压暗，托住文字
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.35),
                        .init(color: .black.opacity(0.28), location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                // 细颗粒，去掉数码渐变的塑料感
                HomeFlowGrain.image
                    .resizable(resizingMode: .tile)
                    .blendMode(.overlay)
                    .opacity(0.10)
            }
        }
        .drawingGroup(opaque: true)
    }

    /// 两个无理数比频率的正弦叠加，结果约在 -1…1，看不出循环。
    private func wave(_ t: Double, _ f1: Double, _ p1: Double, _ f2: Double, _ p2: Double) -> Double {
        0.62 * sin(t * f1 * 2 * .pi + p1) + 0.38 * sin(t * f2 * 2 * .pi * 1.414_213 + p2)
    }

    private func meshPoints(_ t: Double) -> [SIMD2<Float>] {
        var points: [SIMD2<Float>] = []
        points.reserveCapacity(16)
        for row in 0..<4 {
            for col in 0..<4 {
                let i = Double(row * 4 + col)
                var x = Double(col) / 3
                var y = Double(row) / 3
                let isEdgeX = col == 0 || col == 3
                let isEdgeY = row == 0 || row == 3
                // 内点二维漂移，边点只沿边滑动，角点固定
                if !isEdgeX {
                    x += 0.13 * wave(t, 0.050 + i * 0.0031, i * 1.7, 0.033 + i * 0.0023, i * 0.9)
                }
                if !isEdgeY {
                    y += 0.13 * wave(t, 0.044 + i * 0.0027, i * 2.3, 0.029 + i * 0.0019, i * 1.3)
                }
                points.append(SIMD2(Float(min(max(x, 0), 1)), Float(min(max(y, 0), 1))))
            }
        }
        return points
    }

    private func meshColors(_ t: Double) -> [Color] {
        let stops = palette.stops
        let n = Double(stops.count)
        return (0..<16).map { index in
            let row = index / 4
            let col = index % 4
            // 左下偏暗、右上偏亮的底色走向 + 缓慢游走
            let base = (Double(col) - Double(row) + 3) / 6 * (n - 1)
            let drift = 0.9 * wave(t, 0.021 + Double(index) * 0.0013, Double(index), 0.013, Double(index) * 0.5)
            let position = min(max(base + drift, 0), n - 1)
            let lower = Int(position.rounded(.down))
            let upper = min(lower + 1, stops.count - 1)
            return stops[lower].mix(with: stops[upper], by: position - Double(lower), in: .perceptual)
        }
    }
}

/// 128×128 灰度噪点，生成一次后复用。
private enum HomeFlowGrain {
    static let image: Image = {
        let side = 128
        let noise = CIFilter.randomGenerator().outputImage?
            .cropped(to: CGRect(x: 0, y: 0, width: side, height: side))
            .applyingFilter("CIColorControls", parameters: [kCIInputSaturationKey: 0])
        let context = CIContext(options: [.useSoftwareRenderer: false])
        if let noise, let cg = context.createCGImage(noise, from: noise.extent) {
            return Image(decorative: cg, scale: 2)
        }
        return Image(systemName: "circle").renderingMode(.template)
    }()
}

struct HomeFlowPalette {
    /// 由暗到亮的 4 个色阶
    let stops: [Color]
    let highlight: Color

    init(_ hexes: [UInt32], highlight: UInt32) {
        stops = hexes.map(Color.init(hex:))
        self.highlight = Color(hex: highlight)
    }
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
