import Nuke
import NukeUI
import SwiftUI

struct ArtworkImage: View {
    let url: URL?
    var cornerRadius: CGFloat = 10
    var aspectRatio: CGFloat = 1
    /// AM 的封面都有一圈极淡的发丝描边，让浅色封面和背景分得开、有实物感。
    var showsHairline: Bool = true
    /// 已知的显示边长（pt）。给了就按它解码，不再跟着 GeometryReader 的临时尺寸走：
    /// 布局刚开始时尺寸会先是一个偏小的中间值，按它解码出小图放大就是糊的，
    /// 等尺寸定下来换请求重新加载才变清楚（音乐库歌单卡「刚打开糊、过会儿清楚」）。
    var decodeSide: CGFloat? = nil

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { proxy in
            LazyImage(
                request: imageRequest(for: proxy.size),
                transaction: Transaction(animation: imageLoadAnimation)
            ) { state in
                content(image: state.image, hasError: state.error != nil)
                    .frame(
                        width: proxy.size.width,
                        height: proxy.size.height
                    )
            }
            .onDisappear(.lowerPriority)
        }
        .aspectRatio(aspectRatio, contentMode: .fit)
        .clipShape(.rect(cornerRadius: cornerRadius))
        .overlay {
            if showsHairline {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1 / displayScale)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityHidden(true)
    }

    private func imageRequest(for size: CGSize) -> ImageRequest? {
        guard let url else { return nil }

        var request = ImageRequest(url: url)
        // 布局还没定下来时 GeometryReader 会先给个 0 或很小的尺寸，
        // 按它降采样会缓存一张极小的图再放大，看起来就糊。
        // 尺寸还是 0 时不降采样；正常尺寸按实际像素（再留 1.5 倍余量）解码。
        let side = decodeSide ?? max(size.width, size.height)
        guard side >= 8 else { return request }
        // 按 128px 一档向上取整，布局里一两个点的抖动不会换请求、重新加载。
        let pixels = ceil(side * displayScale * 1.5 / 128) * 128
        request.thumbnail = ImageRequest.ThumbnailOptions(
            size: CGSize(width: pixels, height: pixels),
            unit: .pixels,
            contentMode: .aspectFill
        )
        return request
    }

    private var imageLoadAnimation: Animation? {
        accessibilityReduceMotion ? nil : .easeOut(duration: 0.18)
    }

    @ViewBuilder
    private func content(image: Image?, hasError: Bool) -> some View {
        if let image {
            image
                .resizable()
                .scaledToFill()
                .transition(.opacity)
        } else if url == nil || hasError {
            placeholder
        } else {
            ZStack {
                Color.secondary.opacity(0.12)
                ProgressView()
            }
        }
    }

    private var placeholder: some View {
        ZStack {
            Color.secondary.opacity(0.12)
            Image(systemName: "music.note")
                .font(.title2)
                .foregroundStyle(.secondary)
        }
    }
}
