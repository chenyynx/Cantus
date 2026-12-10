import SwiftUI

/// 首页顶部「每日推荐 / 热歌榜 / 心动模式…」卡片，按 AM 广播页「音乐不间断」那排小卡复刻：
/// 浅灰底 + 发丝描边，卡面是一枚「电台台标」——AM 绿色压缩斜体黑体字标，
/// 周围点缀几颗彩色小元素（对应 AM「HOLIDAY HITS」四周的彩灯），
/// 底部中文名（对应「music radio」）。卡下一行说明文字。
///
/// 量自 iPhone 截图（卡宽 141.3pt ↔ 340px，≈2.41px/pt）：
/// 底色 #F4F4F4，描边约 #E2E2E2（0.5pt）；
/// 字标绿 #48A03A（纯色，无渐变）；彩灯四色：黄 #F4C444、橙 #E45424、红 #E43424、蓝 #1434F0。
/// 字组合字号原为 ≈8.6pt，带中文放大到 10pt，保证可读。
enum HomeTuneInCardMetrics {
    static let size = AMRadioMetrics.topCardSize        // 141.3 × 79.5
    static let radius = AMRadioMetrics.topCardRadius    // 6.9
    static let spacing = AMRadioMetrics.tileSpacing
    static let captionGap = AMRadioMetrics.topCardCaptionGap
    static let captionSize = AMRadioMetrics.topCardCaptionSize
    static let hairline: CGFloat = 0.5
    /// 单行字标字号；两行时用 `stackedWordmarkSize`，行距收紧到字身以内。
    static let wordmarkSize: CGFloat = 34
    static let stackedWordmarkSize: CGFloat = 27
    static let stackedLineSpacing: CGFloat = -9
    /// 台标里的小字行（AM「HOLIDAY HITS」这类一大一小的组合）。
    static let smallWordmarkSize: CGFloat = 14
    /// 字标视觉中心略高于卡片中心，给下方字组合留位置。
    static let wordmarkLift: CGFloat = 6
    static let lockupSize: CGFloat = 10
    static let lockupBottom: CGFloat = 7
}

enum HomeTuneInCardStyle {
    static let background = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0x1C / 255, green: 0x1C / 255, blue: 0x1E / 255, alpha: 1)
            : UIColor(red: 0xF4 / 255, green: 0xF4 / 255, blue: 0xF4 / 255, alpha: 1)
    })

    static let border = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.08)
            : UIColor(white: 0, alpha: 0.07)
    })

    /// AM 广播页台标绿。
    static let green = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0x5D / 255, green: 0xBB / 255, blue: 0x4C / 255, alpha: 1)
            : UIColor(red: 0x48 / 255, green: 0xA0 / 255, blue: 0x3A / 255, alpha: 1)
    })

    /// 字组合里的「Cantus」，对应 AM「music」的深灰。
    static let lockupInk = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.86, alpha: 1)
            : UIColor(red: 0x3C / 255, green: 0x3C / 255, blue: 0x40 / 255, alpha: 1)
    })

    // 彩灯四色 + 粉
    static let yellow = Color(red: 0xF4 / 255, green: 0xC4 / 255, blue: 0x44 / 255)
    static let orange = Color(red: 0xE4 / 255, green: 0x54 / 255, blue: 0x24 / 255)
    static let red = Color(red: 0xE4 / 255, green: 0x34 / 255, blue: 0x24 / 255)
    static let blue = Color(red: 0x14 / 255, green: 0x34 / 255, blue: 0xF0 / 255)
    static let pink = Color(red: 0xEC / 255, green: 0x48 / 255, blue: 0x8C / 255)
}

/// 台标周围的一颗点缀，坐标是卡面内的点（卡面 141.3 × 79.5）。
struct HomeStationDecor {
    enum Kind {
        /// 彩灯：竖向小椭圆
        case bulb
        case star
        /// 四角闪光
        case sparkle
        case heart
        case dot
        /// 字标两侧的电波弧，`rotation` 0 为右侧、180 为左侧
        case arc
    }

    let kind: Kind
    let color: Color
    let x: CGFloat
    let y: CGFloat
    /// 半径（arc 为弧半径）
    let size: CGFloat
    var rotation: Double = 0
}

/// 一枚台标：字标行 + 点缀。
struct HomeStationMark {
    let lines: [String]
    /// 小字行的下标。AM 台标是一大一小的组合（主词大、修饰词小），不全是同样大。
    var smallLines: Set<Int> = []
    let decor: [HomeStationDecor]
}

struct HomeTuneInCard: View {
    let mark: HomeStationMark
    /// 功能中文名（每日推荐 / 热歌榜…），放在台标底部。
    let kicker: String
    let caption: String

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: HomeTuneInCardMetrics.radius, style: .continuous)

        VStack(alignment: .leading, spacing: HomeTuneInCardMetrics.captionGap) {
            HomeStationFace(mark: mark, kicker: kicker)
                .background(HomeTuneInCardStyle.background, in: shape)
                .overlay {
                    shape.strokeBorder(HomeTuneInCardStyle.border, lineWidth: HomeTuneInCardMetrics.hairline)
                }
                .clipShape(shape)

            Text(caption)
                .font(.system(size: HomeTuneInCardMetrics.captionSize))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(width: HomeTuneInCardMetrics.size.width, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// 台标卡面本身（不含底色和描边），141.3 × 79.5pt。
/// 首页小卡和「每日推荐」详情页封面共用。
struct HomeStationFace: View {
    let mark: HomeStationMark
    let kicker: String

    var body: some View {
        ZStack {
            ForEach(mark.decor.indices, id: \.self) { index in
                HomeStationDecorView(decor: mark.decor[index])
            }

            wordmark
                .offset(y: -HomeTuneInCardMetrics.wordmarkLift)

            lockup
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, HomeTuneInCardMetrics.lockupBottom)
        }
        .frame(width: HomeTuneInCardMetrics.size.width, height: HomeTuneInCardMetrics.size.height)
    }

    private var wordmark: some View {
        let largeCount = mark.lines.indices.filter { !mark.smallLines.contains($0) }.count
        let size = largeCount > 1 ? HomeTuneInCardMetrics.stackedWordmarkSize : HomeTuneInCardMetrics.wordmarkSize
        return VStack(spacing: largeCount > 1 ? HomeTuneInCardMetrics.stackedLineSpacing : -4) {
            ForEach(Array(mark.lines.enumerated()), id: \.offset) { index, line in
                let isSmall = mark.smallLines.contains(index)
                Text(verbatim: line)
                    .font(.system(size: isSmall ? HomeTuneInCardMetrics.smallWordmarkSize : size, weight: .black).width(.compressed))
                    .italic()
                    .tracking(-0.3)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .foregroundStyle(HomeTuneInCardStyle.green)
        .padding(.horizontal, 14)
        .accessibilityHidden(true)
    }

    private var lockup: some View {
        Text(kicker)
        .foregroundStyle(HomeTuneInCardStyle.green)
        .font(.system(size: HomeTuneInCardMetrics.lockupSize, weight: .heavy))
        .tracking(-0.1)
        .lineLimit(1)
    }
}

private struct HomeStationDecorView: View {
    let decor: HomeStationDecor

    var body: some View {
        shape
            .position(x: decor.x, y: decor.y)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var shape: some View {
        let side = decor.size * 2
        switch decor.kind {
        case .bulb:
            Ellipse()
                .fill(decor.color)
                .frame(width: decor.size * 1.0, height: decor.size * 1.7)
                .rotationEffect(.degrees(decor.rotation))
        case .star:
            Image(systemName: "star.fill")
                .font(.system(size: side))
                .foregroundStyle(decor.color)
                .rotationEffect(.degrees(decor.rotation))
        case .sparkle:
            Image(systemName: "sparkle")
                .font(.system(size: side, weight: .bold))
                .foregroundStyle(decor.color)
        case .heart:
            Image(systemName: "heart.fill")
                .font(.system(size: side * 0.9))
                .foregroundStyle(decor.color)
                .rotationEffect(.degrees(decor.rotation))
        case .dot:
            Circle()
                .fill(decor.color)
                .frame(width: side, height: side)
        case .arc:
            HomeStationArc(rotation: decor.rotation)
                .stroke(decor.color, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                .frame(width: side, height: side)
        }
    }
}

/// 以 `rotation` 方向为中心、左右各 22° 的一段圆弧。
private struct HomeStationArc: Shape {
    let rotation: Double

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addArc(
                center: CGPoint(x: rect.midX, y: rect.midY),
                radius: rect.width / 2,
                startAngle: .degrees(rotation - 22),
                endAngle: .degrees(rotation + 22),
                clockwise: false
            )
        }
    }
}

#Preview {
    HStack(alignment: .top, spacing: HomeTuneInCardMetrics.spacing) {
        HomeTuneInCard(mark: HomeQuickAction.dailySongs.stationMark, kicker: "每日推荐", caption: "为你定制的歌曲")
        HomeTuneInCard(mark: HomeQuickAction.hotSongs.stationMark, kicker: "热歌榜", caption: "大家都在听")
    }
    .padding()
}
