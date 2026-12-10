#if os(iOS)
import AVFoundation
import SwiftUI
import UIKit

/// AM 式动态封面：网易云「歌曲动态封面」的原始视频，静音循环，铺满屏宽、贴顶，
/// 下沿渐隐进播放器背景。只有有动态封面的歌才出现，其余照旧显示方形封面。
///
/// 来源：Apple Music 专辑动态封面（HLS，最高 2048×2732）优先，没有再用网易云动态封面（mp4）。
/// 清晰度：原片不转码不模糊；宽度按屏宽等比缩放，不为铺满整屏放大裁切；
/// 实际显示分辨率不到 1000px 宽时不露出，退回静态封面。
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
    private var sizeObservation: NSKeyValueObservation?
    private var isSharpEnough = false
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
        readyObservation = playerLayer.observe(\.isReadyForDisplay, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in self?.updateReady() }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func load(_ url: URL) {
        loadedURL = url
        loadTask?.cancel()
        sizeObservation?.invalidate()
        looper?.disableLooping()
        player.removeAllItems()
        isSharpEnough = false
        updateReady()

        // HLS（Apple Music）和 mp4（网易云）都走这里。HLS 会先放低码率再升档，
        // 所以按「当前真正在显示的分辨率」判断，够清晰才露出来，绝不显示低清那几秒。
        let item = AVPlayerItem(url: url)
        item.preferredPeakBitRate = 0
        item.preferredMaximumResolution = .zero
        item.preferredForwardBufferDuration = 4
        let looper = AVPlayerLooper(player: player, templateItem: item)
        self.looper = looper
        sizeObservation = player.observe(\.currentItem?.presentationSize, options: [.initial, .new]) { [weak self] player, _ in
            let size = player.currentItem?.presentationSize ?? .zero
            Task { @MainActor in self?.handlePresentationSize(size) }
        }
        if wantsPlaying { player.play() }
    }

    private func handlePresentationSize(_ size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        onAspectRatio?(size.width / size.height)
        let sharp = size.width >= Self.minimumPixelWidth
        // 一旦清晰过就保持显示，循环切换片段时不来回闪。
        if sharp, !isSharpEnough {
            isSharpEnough = true
            updateReady()
        }
    }

    private func updateReady() {
        onReady?(isSharpEnough && playerLayer.isReadyForDisplay)
    }

    func setPlaying(_ playing: Bool) {
        wantsPlaying = playing
        playing ? player.play() : player.pause()
    }

    func tearDown() {
        loadTask?.cancel()
        readyObservation?.invalidate()
        sizeObservation?.invalidate()
        looper?.disableLooping()
        player.pause()
        player.removeAllItems()
    }
}
#endif
