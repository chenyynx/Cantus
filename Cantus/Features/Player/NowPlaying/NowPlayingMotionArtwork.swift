#if os(iOS)
import AVFoundation
import SwiftUI
import UIKit

/// AM 式动态封面：网易云「歌曲动态封面」的原始视频，静音循环，铺满屏宽、贴顶，
/// 下沿渐隐进播放器背景。只有有动态封面的歌才出现，其余照旧显示方形封面。
///
/// 清晰度：直接播网易云给的原始 mp4，不转码、不模糊；宽度按屏宽等比缩放，
/// 不为了铺满整屏放大裁切。视频第一帧画好前不显示，避免先闪一下低清。
struct NowPlayingMotionArtwork: View {
    let videoURL: URL
    let isPlaying: Bool
    /// 视频真正有画面后回调，外面据此把方形封面收起来。
    var onReadyChange: (Bool) -> Void = { _ in }

    @State private var aspectRatio: CGFloat?
    @State private var isReady = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = width / (aspectRatio ?? 0.75)
            MotionArtworkPlayerView(
                url: videoURL,
                isPlaying: isPlaying,
                onAspectRatio: { aspectRatio = $0 },
                onReady: { ready in
                    withAnimation(.easeInOut(duration: 0.45)) { isReady = ready }
                    onReadyChange(ready)
                }
            )
            .frame(width: width, height: height)
            .mask {
                // 下面 28% 渐隐进背景，跟 AM 一样画面和控件区自然过渡。
                LinearGradient(
                    stops: [
                        .init(color: .black, location: 0),
                        .init(color: .black, location: 0.72),
                        .init(color: .clear, location: 1),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .opacity(isReady ? 1 : 0)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onDisappear { onReadyChange(false) }
    }
}

private struct MotionArtworkPlayerView: UIViewRepresentable {
    let url: URL
    let isPlaying: Bool
    let onAspectRatio: (CGFloat) -> Void
    let onReady: (Bool) -> Void

    func makeUIView(context: Context) -> MotionArtworkUIView {
        let view = MotionArtworkUIView()
        view.onAspectRatio = onAspectRatio
        view.onReady = onReady
        view.load(url)
        view.setPlaying(isPlaying)
        return view
    }

    func updateUIView(_ view: MotionArtworkUIView, context: Context) {
        view.onAspectRatio = onAspectRatio
        view.onReady = onReady
        if view.loadedURL != url { view.load(url) }
        view.setPlaying(isPlaying)
    }

    static func dismantleUIView(_ view: MotionArtworkUIView, coordinator: ()) {
        view.tearDown()
    }
}

final class MotionArtworkUIView: UIView {
    override static var layerClass: AnyClass { AVPlayerLayer.self }
    private var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }

    var onAspectRatio: ((CGFloat) -> Void)?
    var onReady: ((Bool) -> Void)?
    private(set) var loadedURL: URL?

    private let player = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private var readyObservation: NSKeyValueObservation?
    private var loadTask: Task<Void, Never>?
    private var wantsPlaying = false
    /// iPhone 竖屏物理宽度约 1080–1320px；低于这个的片源一律不放。
    static let minimumPixelWidth: CGFloat = 1000

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        // 不抢音频会话，不影响正在放的歌。
        player.audiovisualBackgroundPlaybackPolicy = .pauses
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        readyObservation = playerLayer.observe(\.isReadyForDisplay, options: [.new]) { [weak self] layer, _ in
            let ready = layer.isReadyForDisplay
            Task { @MainActor in self?.onReady?(ready) }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func load(_ url: URL) {
        loadedURL = url
        loadTask?.cancel()
        looper?.disableLooping()
        player.removeAllItems()
        onReady?(false)

        let asset = AVURLAsset(url: url)
        loadTask = Task { @MainActor [weak self] in
            var isSharpEnough = false
            if let track = try? await asset.loadTracks(withMediaType: .video).first,
               let (size, transform) = try? await track.load(.naturalSize, .preferredTransform) {
                let oriented = size.applying(transform)
                let width = abs(oriented.width), height = abs(oriented.height)
                if width > 0, height > 0 { self?.onAspectRatio?(width / height) }
                // 低于屏幕物理宽度的片源放大会糊，宁可不放，退回静态封面。
                isSharpEnough = width >= Self.minimumPixelWidth
            }
            guard let self, !Task.isCancelled, self.loadedURL == url, isSharpEnough else { return }
            let item = AVPlayerItem(asset: asset)
            // 不限码率、不限分辨率：拿原片最高清那一路。
            item.preferredPeakBitRate = 0
            item.preferredMaximumResolution = .zero
            self.looper = AVPlayerLooper(player: self.player, templateItem: item)
            if self.wantsPlaying { self.player.play() }
        }
    }

    func setPlaying(_ playing: Bool) {
        wantsPlaying = playing
        playing ? player.play() : player.pause()
    }

    func tearDown() {
        loadTask?.cancel()
        readyObservation?.invalidate()
        looper?.disableLooping()
        player.pause()
        player.removeAllItems()
    }
}
#endif
