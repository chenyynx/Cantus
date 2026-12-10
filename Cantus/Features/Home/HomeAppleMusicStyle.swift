import SwiftUI

/// Apple Music「广播」页实测规格（393pt 屏截图，2.404 px/pt）。
enum AMRadioMetrics {
    // 顶部小卡（音乐不间断）
    static let topCardSize = CGSize(width: 141.3, height: 79.5)
    static let topCardRadius: CGFloat = 6.9
    static let topCardCaptionGap: CGFloat = 7        // 卡底 → 文字顶 17px
    static let topCardCaptionSize: CGFloat = 13      // 中文字身 11.3pt

    // 方块（电台 3 列宫格）
    static let tileSide: CGFloat = 109.4
    static let tileRadius: CGFloat = 20.8
    static let tileSpacing: CGFloat = 12.2
    static let tileShadowOpacity = 0.14
    static let tileShadowRadius: CGFloat = 11.2      // 拟合高斯 σ
    static let tileShadowY: CGFloat = 14.2

    // 横向分页列表（立即订阅 / 本地电台）
    static let listColumnWidth: CGFloat = 293.7
    static let listColumnSpacing: CGFloat = 12.1
    static let listRowHeight: CGFloat = 101.9
    static let listArtwork: CGFloat = 88.0
    static let listArtworkRadius: CGFloat = 4.2      // 角弧 10px
    static let listTextLeading: CGFloat = 12.0       // 封面右 → 文字 29px
    static let listSeparatorLeading: CGFloat = 114.0 // 列首 → 分割线 274px
    static let listMoreTrailing: CGFloat = 16.2
    static let listTextSize: CGFloat = 14            // 拉丁大写高 9.2–9.7pt

    static let sectionTitleToContent: CGFloat = 10   // 字底 → 内容 14.1pt，减去字下沿
}

extension ShapeStyle where Self == Color {
    /// #F4F4F4 / 深色 #1C1C1E
    static var amTileFill: Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(red: 0.11, green: 0.11, blue: 0.118, alpha: 1)
            : UIColor(red: 0.957, green: 0.957, blue: 0.957, alpha: 1) })
    }
    /// #E0E0E0 / 深色 白 12%
    static var amTileStroke: Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.12)
            : UIColor(red: 0.878, green: 0.878, blue: 0.878, alpha: 1) })
    }
}

/// 广播页方块：封面 + 发丝描边 + 阴影，下方 13pt 标题。
struct HomeStationTile: View {
    @Environment(\.displayScale) private var displayScale
    let title: String
    let artworkURL: URL?
    /// 方块边长；默认是首页 109.4pt，音乐库两列宫格传更大的值，圆角按比例放大。
    var side: CGFloat = AMRadioMetrics.tileSide
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: AMRadioMetrics.topCardCaptionGap) {
            let radius = AMRadioMetrics.tileRadius * side / AMRadioMetrics.tileSide
            let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
            ArtworkImage(url: artworkURL, cornerRadius: 0)
                .frame(width: side, height: side)
                .background(.amTileFill)
                .clipShape(shape)
                .overlay { shape.strokeBorder(.amTileStroke, lineWidth: 1 / displayScale) }
                .shadow(
                    color: .black.opacity(AMRadioMetrics.tileShadowOpacity),
                    radius: AMRadioMetrics.tileShadowRadius,
                    y: AMRadioMetrics.tileShadowY
                )
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: AMRadioMetrics.topCardCaptionSize))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: AMRadioMetrics.topCardCaptionSize))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(width: side, alignment: .leading)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// 广播页分页列表的一行。
struct HomePagedListRow: View {
    let title: String
    let subtitle: String?
    let artworkURL: URL?
    var showsSeparator = true
    var onMore: (() -> Void)?

    var body: some View {
        HStack(spacing: AMRadioMetrics.listTextLeading) {
            ArtworkImage(url: artworkURL, cornerRadius: AMRadioMetrics.listArtworkRadius)
                .frame(width: AMRadioMetrics.listArtwork, height: AMRadioMetrics.listArtwork)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: AMRadioMetrics.listTextSize))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: AMRadioMetrics.listTextSize))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            Image(systemName: "ellipsis")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.secondary)
                .padding(.trailing, AMRadioMetrics.listMoreTrailing)
                .accessibilityHidden(true)
        }
        .frame(width: AMRadioMetrics.listColumnWidth, height: AMRadioMetrics.listRowHeight)
        .overlay(alignment: .bottom) {
            if showsSeparator {
                Divider().padding(.leading, AMRadioMetrics.listSeparatorLeading)
            }
        }
        .contentShape(.rect)
    }
}

/// 每列 3 行、横向翻页。
struct HomePagedList<Item: Identifiable, Row: View>: View {
    @Environment(\.musicShelfLayout) private var layout
    let items: [Item]
    var rowsPerColumn = 3
    @ViewBuilder let row: (Item, _ isLastInColumn: Bool) -> Row

    private var columns: [[Item]] {
        stride(from: 0, to: items.count, by: rowsPerColumn).map {
            Array(items[$0 ..< min($0 + rowsPerColumn, items.count)])
        }
    }

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: AMRadioMetrics.listColumnSpacing) {
                ForEach(Array(columns.enumerated()), id: \.offset) { _, column in
                    VStack(spacing: 0) {
                        ForEach(Array(column.enumerated()), id: \.element.id) { index, item in
                            row(item, index == column.count - 1)
                        }
                    }
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, layout.horizontalPadding, for: .scrollContent)
        .scrollTargetBehavior(.viewAligned)
        .scrollIndicators(.hidden)
    }
}
