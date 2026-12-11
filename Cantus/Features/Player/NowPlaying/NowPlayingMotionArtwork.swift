#if os(iOS)
import AVFoundation
import SwiftUI
import UIKit

/// AM 式动态封面：网易云「歌曲动态封面」的原始视频，静音循环，铺满屏宽、贴顶，
/// 下沿渐隐进播放器背景。只有有动态封面的歌才出现，其余照旧显示方形封面。
///
/// 来源：只用 Apple Music 专辑动态封面（HLS，最高 2048×2732），不回退网易云。
/// 清晰度：原片不转码不模糊；宽度按屏宽等比缩放，不为铺满整屏放大裁切；
/// 有画面就显示，不设分辨率门槛。
struct NowPlayingMotionArtwork: View {
    let videoURL: URL
    let isPlaying: Bool
    /// 视频真正有画面后回调，外面据此把方形封面收起来。
    /// 带上本实例的 id：换歌/重开时旧视图的「不可用」可能晚于新视图的「可用」才到，
    /// 外面只认当前持有者，避免新视频明明好了却被旧视图的消失回调盖掉。
    var onReadyChange: (UUID, Bool) -> Void = { _, _ in }

    @State private var instanceID = UUID()
    @State private var aspectRatio: CGFloat?
    @State private var isReady = false

    var body: some View {
        // AM：画面顶到屏幕最上沿（状态栏后面也是视频），上面不能露出底色。
        content
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onDisappear { onReadyChange(instanceID, false) }
    }

    private var content: some View {
        // AM（1797022202507 / 1797022285194 / IMG_0574）：视频下沿不是淡进一块纯色底，
        // 而是把视频最下面一条拉长铺到屏幕底、再大半径模糊并压暗，看起来像画面自己
        // 延伸下去（eternal sunshine 底部能看到白边被竖向拉长的条纹）。
        // 之前用 alpha 渐隐到取色背景，浅色视频（Mitski）就会出现一段发灰的脏过渡。
        GeometryReader { proxy in
            MotionArtworkPlayerView(
                url: videoURL,
                isPlaying: isPlaying,
                onAspectRatio: { aspectRatio = $0 },
                onReady: { ready in
                    withAnimation(.easeInOut(duration: 0.45)) { isReady = ready }
                    onReadyChange(instanceID, ready)
                }
            )
            .frame(width: proxy.size.width, height: proxy.size.height)
            .opacity(isReady ? 1 : 0)
        }
        .ignoresSafeArea()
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
    /// 清晰的主画面：贴顶、铺满屏宽、按视频比例。
    private let playerLayer = AVPlayerLayer()
    /// 同一个 player 的第二个图层：只露出视频最底下一条，竖向拉长铺到屏幕底。
    private let extensionLayer = AVPlayerLayer()
    private let extensionContainer = CALayer()
    private let extensionBlur = UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterialDark))
    private let dimLayer = CAGradientLayer()
    private let mainMask = CAGradientLayer()
    private var videoAspect: CGFloat = 0.75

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
    /// 这一条视频已经出过画面。切后台再回来时 AVPlayerLayer 会短暂把
    /// isReadyForDisplay 置回 false（系统回收了视频图层），之前据此通知外面
    /// 「不可用」，方形封面就闪出来一下。出过画面后只在换片时才重置。
    private var hasShownFrame = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        clipsToBounds = true
        player.isMuted = true
        player.preventsDisplaySleepDuringVideoPlayback = false
        // 不抢音频会话，不影响正在放的歌。
        player.audiovisualBackgroundPlaybackPolicy = .pauses

        extensionLayer.player = player
        extensionLayer.videoGravity = .resize
        extensionContainer.masksToBounds = true
        extensionContainer.addSublayer(extensionLayer)
        layer.addSublayer(extensionContainer)

        // 模糊盖在拉长条上（UIVisualEffectView 模糊它后面的图层）。
        extensionBlur.isUserInteractionEnabled = false
        addSubview(extensionBlur)

        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        // 主画面只在最下面一小段淡出，淡进的是它自己的延伸，不会发灰。
        mainMask.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
        mainMask.locations = [0, 0.8, 1]
        playerLayer.mask = mainMask
        layer.addSublayer(playerLayer)

        // AM 底部比视频暗一截，保证白色控件看得清（Honey 底部约压暗 40%）。
        dimLayer.colors = [
            UIColor.black.withAlphaComponent(0).cgColor,
            UIColor.black.withAlphaComponent(0.28).cgColor,
            UIColor.black.withAlphaComponent(0.42).cgColor,
        ]
        layer.addSublayer(dimLayer)

        // 回前台立刻续播，让图层尽快重新出帧（policy 为 .pauses，后台会被系统停掉）。
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appWillEnterForeground),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )

        readyObservation = playerLayer.observe(\.isReadyForDisplay, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in self?.updateReady() }
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // AM 同一首歌（1797022285194 对比 IMG_0585）：视频比屏宽放大约 1.115 倍，
        // 左右裁掉，绕「屏宽 × 0.53 个视频高」那一点缩放（顶上也被裁掉约 32pt）。
        let width = bounds.width
        let baseHeight = width / max(videoAspect, 0.1)
        let zoom: CGFloat = 1.115
        let anchorY = baseHeight * 0.53
        let videoWidth = (width * zoom).rounded()
        let videoHeight = (baseHeight * zoom).rounded()
        let videoTop = anchorY - anchorY * zoom
        let videoBottom = videoTop + videoHeight
        playerLayer.frame = CGRect(
            x: (width - videoWidth) / 2,
            y: videoTop,
            width: videoWidth,
            height: videoHeight
        )
        mainMask.frame = playerLayer.bounds

        // 延伸区：从视频下沿往上叠 overlap，一直到屏幕底。
        let overlap = videoHeight * 0.2
        let top = max(videoBottom - overlap, 0)
        let containerHeight = max(bounds.height - top, 1)
        extensionContainer.frame = CGRect(x: 0, y: top, width: width, height: containerHeight)
        // 取视频最下面 6% 拉长到整个延伸区：整层按比例放大，只让底条落在容器里。
        let strip = max(videoHeight * 0.06, 1)
        let scale = containerHeight / strip
        let stretchedHeight = videoHeight * scale
        extensionLayer.frame = CGRect(
            x: playerLayer.frame.minX,
            y: containerHeight - stretchedHeight,
            width: videoWidth,
            height: stretchedHeight
        )
        extensionBlur.frame = extensionContainer.frame

        let dimTop = max(videoTop + videoHeight * 0.72, 0)
        dimLayer.frame = CGRect(x: 0, y: dimTop, width: width, height: max(bounds.height - dimTop, 1))
        CATransaction.commit()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func load(_ url: URL) {
        loadedURL = url
        loadTask?.cancel()
        sizeObservation?.invalidate()
        looper?.disableLooping()
        player.removeAllItems()
        isSharpEnough = false
        hasShownFrame = false
        updateReady()

        // HLS（Apple Music）和 mp4（网易云）都走这里。HLS 会先放低码率再升档，
        // Apple Music 那边已经直接选了最高一档。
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
        let aspect = size.width / size.height
        if abs(aspect - videoAspect) > 0.001 {
            videoAspect = aspect
            setNeedsLayout()
        }
        onAspectRatio?(aspect)
        // 不设清晰度门槛：有画面就露出。
        if !isSharpEnough {
            isSharpEnough = true
            updateReady()
        }
    }

    private func updateReady() {
        if isSharpEnough && playerLayer.isReadyForDisplay { hasShownFrame = true }
        onReady?(hasShownFrame)
    }

    @objc private func appWillEnterForeground() {
        if wantsPlaying { player.play() }
    }

    func setPlaying(_ playing: Bool) {
        wantsPlaying = playing
        playing ? player.play() : player.pause()
    }

    func tearDown() {
        NotificationCenter.default.removeObserver(self)
        loadTask?.cancel()
        readyObservation?.invalidate()
        sizeObservation?.invalidate()
        looper?.disableLooping()
        player.pause()
        player.removeAllItems()
    }
}
#endif
