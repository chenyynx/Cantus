import SwiftUI
import UIKit

private extension UIColor {
    /// 0–255 的 Display P3 分量。
    convenience init(displayPreset rgb: (CGFloat, CGFloat, CGFloat)) {
        self.init(displayP3Red: rgb.0 / 255, green: rgb.1 / 255, blue: rgb.2 / 255, alpha: 1)
    }
}

/// 首页顶部「每日推荐 / 热歌榜 / 心动模式…」卡片，按 AM 广播页「音乐不间断」那排小卡复刻：
/// 浅灰底 + 发丝描边，卡面是一枚「电台台标」——AM 绿色压缩斜体黑体字标，
/// 周围点缀几颗彩色小元素（对应 AM「HOLIDAY HITS」四周的彩灯），
/// 底部中文名（对应「music radio」）。卡下一行说明文字。
///
/// 量自 iPhone 截图（卡宽 141.3pt ↔ 340px，≈2.41px/pt）：
/// 底色 #F4F4F4，描边约 #E2E2E2（0.5pt）；
/// 字标绿 Display P3 (68,164,58)（纯色，无渐变）；彩灯四色：黄 #F4C444、橙 #E45424、红 #E43424、蓝 #1434F0。
enum HomeTuneInCardMetrics {
    static let size = AMRadioMetrics.topCardSize        // 141.3 × 79.5
    static let radius = AMRadioMetrics.topCardRadius    // 6.9
    static let spacing = AMRadioMetrics.tileSpacing
    static let captionGap = AMRadioMetrics.topCardCaptionGap
    static let captionSize = AMRadioMetrics.topCardCaptionSize
    static let hairline: CGFloat = 0.5
    /// 量自 AM「HOLIDAY HITS」（IMG_0576）：主词大写字高 19.5pt、修饰词 9.5pt，
    /// 两行字身间距 3pt；整组字标中心比卡片中心高 3.6pt。
    static let wordmarkSize: CGFloat = 24
    static let smallWordmarkSize: CGFloat = 13
    static let wordmarkLineGap: CGFloat = 3
    static let wordmarkLift: CGFloat = 3.6
    /// 中文名（对应「music radio」字组合），字形底距卡底 6pt。
    static let lockupSize: CGFloat = 9
    static let lockupBottom: CGFloat = 5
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

    /// AM 广播页台标绿。截图是 Display P3，取到的是 P3 数值 (68,164,58)；按 sRGB 写会偏黄发灰。
    static let green = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(displayPreset: (93, 187, 76))
            : UIColor(displayPreset: (68, 164, 58))
    })

    /// 字组合里的「Cantus」，对应 AM「music」的深灰。
    static let lockupInk = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.86, alpha: 1)
            : UIColor(red: 0x3C / 255, green: 0x3C / 255, blue: 0x40 / 255, alpha: 1)
    })

    /// 彩灯灯座
    static let bulbSocket = Color(red: 60 / 255, green: 80 / 255, blue: 52 / 255)

    // 彩灯四色 + 粉
    static let yellow = Color(red: 0xF4 / 255, green: 0xC4 / 255, blue: 0x44 / 255)
    static let orange = Color(red: 0xE4 / 255, green: 0x54 / 255, blue: 0x24 / 255)
    static let red = Color(red: 0xE4 / 255, green: 0x34 / 255, blue: 0x24 / 255)
    static let blue = Color(red: 0x14 / 255, green: 0x34 / 255, blue: 0xF0 / 255)
    static let pink = Color(red: 0xEC / 255, green: 0x48 / 255, blue: 0x8C / 255)
}

/// 压在主词前面的一颗点缀（AM 彩灯那样贴着字母边缘、部分盖住笔画）。
/// `u` / `v` 是相对主词「大写字身框」的比例坐标（0…1，可超出），`size` 是半径（pt）。
struct HomeStationDecor {
    enum Kind {
        /// 带灯座的彩灯泡，`rotation` 0 为灯座朝上
        case bulb
        case star
        /// 四角闪光
        case sparkle
        case heart
        case dot
        /// 信号弧：从 `rotation` 起顺时针 `span` 度
        case arc
    }

    let kind: Kind
    let color: Color
    let u: CGFloat
    let v: CGFloat
    let size: CGFloat
    var rotation: Double = 0
    var span: Double = 90
}

/// 一枚台标：字标行 + 点缀。
struct HomeStationMark {
    let lines: [String]
    /// 小字行的下标。AM 台标是一大一小的组合（主词大、修饰词小）。
    var smallLines: Set<Int> = []
    /// 画在主词（第一行非小字）前面。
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
            wordmark
                .offset(y: -HomeTuneInCardMetrics.wordmarkLift)

            lockup
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, HomeTuneInCardMetrics.lockupBottom)
        }
        .frame(width: HomeTuneInCardMetrics.size.width, height: HomeTuneInCardMetrics.size.height)
    }

    private var mainLine: Int? {
        mark.lines.indices.first { !mark.smallLines.contains($0) }
    }

    /// 每行收成「大写字身框」高（去掉上下留白），这样行距和点缀坐标都按字形本身算。
    private var wordmark: some View {
        VStack(spacing: HomeTuneInCardMetrics.wordmarkLineGap) {
            ForEach(Array(mark.lines.enumerated()), id: \.offset) { index, line in
                let size = mark.smallLines.contains(index)
                    ? HomeTuneInCardMetrics.smallWordmarkSize
                    : HomeTuneInCardMetrics.wordmarkSize
                let metrics = HomeStationFontMetrics(size: size)
                Text(verbatim: line)
                    .font(.system(size: size, weight: .black).width(.compressed))
                    .italic()
                    .tracking(-0.3)
                    .lineLimit(1)
                    .fixedSize()
                    .frame(height: metrics.capHeight)
                    .offset(y: metrics.capCenterOffset)
                    .overlay {
                        if index == mainLine {
                            GeometryReader { proxy in
                                ForEach(mark.decor.indices, id: \.self) { i in
                                    HomeStationDecorView(decor: mark.decor[i], box: proxy.size)
                                }
                            }
                        }
                    }
            }
        }
        .foregroundStyle(HomeTuneInCardStyle.green)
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

/// 压缩黑斜体的字形度量，用来把 Text 的行框收成大写字身框。
private struct HomeStationFontMetrics {
    let capHeight: CGFloat
    /// Text 在字身框里居中后，需要再移多少才让大写字母正好填满框。
    let capCenterOffset: CGFloat

    init(size: CGFloat) {
        let font = UIFont.systemFont(ofSize: size, weight: .black, width: .compressed)
        capHeight = font.capHeight
        // 行框中心 = (ascender + descender) / 2（descender 为负）；大写字中心 = ascender - capHeight / 2。
        // 把大写字中心对齐到框中心：向上移 ((ascender - capHeight/2) - (ascender - descender)/2)。
        capCenterOffset = -((font.ascender - capHeight / 2) - (font.ascender - font.descender) / 2)
    }
}

private struct HomeStationDecorView: View {
    let decor: HomeStationDecor
    /// 主词大写字身框
    let box: CGSize

    var body: some View {
        shape
            .position(x: decor.u * box.width, y: decor.v * box.height)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var shape: some View {
        let r = decor.size
        switch decor.kind {
        case .bulb:
            // 灯座 1.0r×0.7r 在上，灯泡 1.56r×2.25r；绕灯座与灯泡交界处旋转。
            VStack(spacing: -0.15 * r) {
                Rectangle()
                    .fill(HomeTuneInCardStyle.bulbSocket)
                    .frame(width: r, height: 0.7 * r)
                Ellipse()
                    .fill(decor.color)
                    .frame(width: 1.56 * r, height: 2.25 * r)
            }
            .frame(width: 1.56 * r, height: 2.8 * r)
            .rotationEffect(.degrees(-decor.rotation), anchor: UnitPoint(x: 0.5, y: 0.9 / 2.8))
            .offset(y: (1.4 - 0.9) * r)
        case .star:
            HomeStarShape(points: 5, innerRatio: 0.42)
                .fill(decor.color)
                .frame(width: 2 * r, height: 2 * r)
                .rotationEffect(.degrees(decor.rotation))
        case .sparkle:
            HomeStarShape(points: 4, innerRatio: 0.28)
                .fill(decor.color)
                .frame(width: 2 * r, height: 2 * r)
                .rotationEffect(.degrees(decor.rotation))
        case .heart:
            HomeHeartShape()
                .fill(decor.color)
                .frame(width: 2 * r, height: 2 * r)
                .rotationEffect(.degrees(decor.rotation))
        case .dot:
            Circle()
                .fill(decor.color)
                .frame(width: 2 * r, height: 2 * r)
        case .arc:
            HomeStationArc(start: decor.rotation, span: decor.span)
                .stroke(decor.color, style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                .frame(width: 2 * r, height: 2 * r)
        }
    }
}

/// 从 `start` 度起、屏幕上顺时针扫 `span` 度的圆弧。
private struct HomeStationArc: Shape {
    let start: Double
    let span: Double

    func path(in rect: CGRect) -> Path {
        Path { path in
            path.addArc(
                center: CGPoint(x: rect.midX, y: rect.midY),
                radius: rect.width / 2,
                startAngle: .degrees(start),
                endAngle: .degrees(start + span),
                clockwise: false
            )
        }
    }
}

/// n 角星，外接圆即 rect。
private struct HomeStarShape: Shape {
    let points: Int
    let innerRatio: CGFloat

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        return Path { path in
            for i in 0..<(points * 2) {
                let radius = i.isMultiple(of: 2) ? outer : outer * innerRatio
                let angle = Double.pi / Double(points) * Double(i) - Double.pi / 2
                let p = CGPoint(x: c.x + radius * cos(angle), y: c.y + radius * sin(angle))
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.closeSubpath()
        }
    }
}

/// 经典心形参数曲线，半宽约等于 rect 半宽。
private struct HomeHeartShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let scale = min(rect.width, rect.height) / 2 / 17
        return Path { path in
            for i in 0...120 {
                let t = 2 * Double.pi * Double(i) / 120
                let x = 16 * pow(sin(t), 3)
                let y = -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
                let p = CGPoint(x: c.x + x * scale, y: c.y + y * scale)
                if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
            }
            path.closeSubpath()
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
