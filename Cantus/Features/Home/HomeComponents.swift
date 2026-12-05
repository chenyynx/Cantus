import SwiftUI

struct HomeEditorialCard: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let systemImage: String
    let colors: [Color]
    let isCompact: Bool

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        Group {
            if isCompact {
                compactContent
            } else {
                standardContent
            }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    // AM「音乐不间断」小卡：141.3×79.5，圆角 6.9，#F4F4F4 + 发丝描边，无阴影；下方 13pt 文字
    private var compactContent: some View {
        VStack(alignment: .leading, spacing: AMRadioMetrics.topCardCaptionGap) {
            let shape = RoundedRectangle(cornerRadius: AMRadioMetrics.topCardRadius, style: .continuous)
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 20, weight: .semibold))
                    .accessibilityHidden(true)
                Text(title)
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .padding(.horizontal, 8)
            .frame(width: AMRadioMetrics.topCardSize.width, height: AMRadioMetrics.topCardSize.height)
            .background(.amTileFill, in: shape)
            .overlay { shape.strokeBorder(.amTileStroke, lineWidth: 1 / displayScale) }

            Text(subtitle)
                .font(.system(size: AMRadioMetrics.topCardCaptionSize))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(width: AMRadioMetrics.topCardSize.width, alignment: .leading)
    }

    private var standardContent: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(eyebrow.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            Text(title)
                .font(.title3)
                .foregroundStyle(.primary)
                .lineLimit(1)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: colors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Image(systemName: systemImage)
                    .font(.system(size: 72, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.24))
                    .frame(
                        maxWidth: .infinity,
                        maxHeight: .infinity
                    )

                Text(title)
                    .font(.title.bold())
                    .foregroundStyle(.white)
                    .padding(18)
            }
            .aspectRatio(1.48, contentMode: .fit)
            .clipShape(.rect(cornerRadius: 14))
            .padding(.top, 8)
        }
    }
}

struct HomePlaylistCard: View {
    @Environment(\.musicShelfLayout) private var layout
    let playlist: Playlist

    var body: some View {
        // AM 广播页方块：109.4pt，圆角 20.8，描边 + 阴影
        HomeStationTile(title: playlist.name, artworkURL: playlist.artworkURL)
    }
}
