import NukeUI
import SwiftUI

/// 播放页大封面：先显示网易云封面，AM 曲库匹配到同一张专辑后，
/// 把 3000px 的 AM 封面淡入盖在上面。匹配不到就一直是网易云的。
struct NowPlayingHighResArtwork: View {
    let song: Song
    var cornerRadius: CGFloat = 12

    @State private var appleMusicURL: URL?

    var body: some View {
        ArtworkImage(url: song.album?.artworkURL, cornerRadius: cornerRadius)
            .overlay {
                if let appleMusicURL {
                    LazyImage(url: appleMusicURL, transaction: Transaction(animation: .easeOut(duration: 0.25))) { state in
                        if let image = state.image {
                            // 有些 AM 封面不是正方形（比如 3:4），scaledToFill 会把视图撑成长方形。
                            // 先用透明方块定死尺寸，再把图铺进去裁掉多出来的部分。
                            Color.clear
                                .overlay {
                                    image
                                        .resizable()
                                        .scaledToFill()
                                }
                                .clipped()
                                .transition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(.rect(cornerRadius: cornerRadius))
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .task(id: song.id) {
                appleMusicURL = nil
                #if os(iOS)
                let url = await AppleMusicMotionArtwork.shared.artworkURL(for: song)
                guard !Task.isCancelled else { return }
                appleMusicURL = url
                #endif
            }
    }
}
