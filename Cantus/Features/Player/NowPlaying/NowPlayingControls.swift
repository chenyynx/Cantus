import AVKit
import MediaPlayer
import SwiftUI

struct NowPlayingProgressControl: View {
    @State private var scrub = PlaybackScrub()
    @Environment(PlayerStore.self) private var player

    let song: Song

    var body: some View {
        VStack(spacing: -1.7) {
            Slider(
                value: scrub.binding(for: player, maximum: progressMaximum),
                in: 0...progressMaximum,
                onEditingChanged: { scrub.editing($0, player: player) }
            )
            .sliderThumbVisibility(.hidden)
            .tint(.white)
            .accessibilityLabel("ui.scrub.position(for: player)")
            .accessibilityValue(
                L10n.format(
                    "ui.scrub.position(for: player)_accessibility",
                    formatTime(scrub.position(for: player)),
                    formatTime(progressMaximum)
                )
            )

            HStack {
                Text(formatTime(scrub.position(for: player)))

                Spacer()

                Text("−\(formatTime(max(player.duration - scrub.position(for: player), 0)))")
            }
            .overlay {
                Group {
                    if player.isAutoMixTransitioning {
                        NowPlayingAutoMixStatus()
                    } else {
                        NowPlayingQualityMenu()
                    }
                }
                .animation(
                    .smooth(duration: 0.25),
                    value: player.isAutoMixTransitioning
                )
            }
            // AM 逐像素（1797022202507 对比 IMG_0581）：数字高约 9.2pt → 13pt，
            // 亮度只有白色约 40%（之前 caption2 + 50% 偏小偏亮）。
            .font(.system(size: 13, weight: .medium).monospacedDigit())
            .foregroundStyle(.white.opacity(0.4))
        }
        .frame(height: 52)
    }

    private var progressMaximum: TimeInterval {
        max(player.duration, TimeInterval(song.durationMS) / 1_000, 1)
    }

    private func formatTime(_ value: TimeInterval) -> String {
        guard value.isFinite else { return "0:00" }
        let seconds = max(0, Int(value))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

private struct NowPlayingAutoMixStatus: View {
    @Environment(\.accessibilityReduceMotion)
    private var accessibilityReduceMotion
    @Environment(PlayerStore.self) private var player

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "waveform")
                .font(.system(size: 9, weight: .semibold))
                .symbolEffect(
                    .variableColor.iterative,
                    options: .repeating.speed(1.2),
                    isActive:
                        !accessibilityReduceMotion
                            && player.isAutoMixTransitioning
                )

            Text("ui.player.mixing")
                .fontWeight(.medium)

            ProgressView(
                value:
                    player.autoMixTransitionProgress
                        ?? 0
            )
            .progressViewStyle(.linear)
            .tint(.white)
            .frame(width: 30)

            Text(L10n.percentagePoints(Double(progressPercent)))
                .monospacedDigit()
                .frame(minWidth: 24, alignment: .trailing)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(
            .white.opacity(0.16),
            in: .rect(cornerRadius: 7)
        )
        .foregroundStyle(.white.opacity(0.86))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("ui.player.automix_active")
        .accessibilityValue(accessibilityValue)
    }

    private var accessibilityValue: String {
        if let songName =
            player.autoMixIncomingSongName {
            return L10n.format(
                "ui.player.transitioning_to",
                songName,
                progressPercent
            )
        }
        return L10n.percentagePoints(Double(progressPercent))
    }

    private var progressPercent: Int {
        Int(
            (
                player.autoMixTransitionProgress
                    ?? 0
            ) * 100
        )
    }
}

private struct NowPlayingQualityMenu: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppSettings.self) private var settings
    @Environment(NeteaseAPI.self) private var api

    var body: some View {
        Menu {
            if player.availablePlaybackQualities.isEmpty {
                Text("ui.player.loading_quality")
            } else {
                Picker("ui.player.quality", selection: qualityBinding) {
                    ForEach(player.availablePlaybackQualities) { quality in
                        Text(quality.title).tag(quality)
                    }
                }
            }
        } label: {
            // AM：胶囊高约 17.5pt，左右内边距约 8pt；底只比背景亮一点（白 8%），
            // 文字接近纯白（约 85%），不跟时间数字一起变灰。
            HStack(spacing: 5) {
                Image(systemName: "waveform")
                    .font(.system(size: 11, weight: .semibold))
                Text(displayedQualityTitle)
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(
                .white.opacity(0.08),
                in: .rect(cornerRadius: 6)
            )
            .contentShape(.rect)
        }
        .tint(.white)
        .accessibilityLabel("ui.player.playback_quality")
        .accessibilityValue(displayedQualityTitle)
        .accessibilityHint("ui.player.quality_hint")
    }

    private var displayedQualityTitle: String {
        player.effectivePlaybackQuality?.title ?? L10n.string("ui.player.quality")
    }

    private var qualityBinding: Binding<MusicQuality> {
        Binding(
            get: {
                api.isCellularData
                    ? settings.cellularQuality
                    : settings.quality
            },
            set: { player.selectPlaybackQuality($0) }
        )
    }
}

struct NowPlayingTransportControls: View {
    enum Presentation {
        case standard
        case tablet
    }

    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @Environment(PlayerStore.self) private var player

    var presentation: Presentation = .standard

    private var isTablet: Bool { presentation == .tablet }
    private var controlDiameter: CGFloat { isTablet ? 44 : 64 }

    var body: some View {
        if isTablet {
            buttons
        } else {
            // AM：上一首/下一首中心距播放键约 104.5pt（按钮 64 + 间距 40.5）。
            // 两边的 Spacer 不能吃 40.5 的间距：之前整行最小宽 354pt，比 393 屏
            // 减两边 32pt 的 329pt 还宽，把整块控件（进度条、音量、底栏）撑到
            // 左右只剩约 20pt，和歌名对不齐。
            buttons
                .frame(maxWidth: .infinity)
        }
    }

    private var buttons: some View {
        HStack(spacing: isTablet ? 0 : 40.5) {
            if isTablet {
                Button(action: player.toggleShuffle) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(player.isShuffled ? .red : .white.opacity(0.58))
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    player.isShuffled
                        ? L10n.string("ui.player.shuffle_off")
                        : L10n.string("ui.player.shuffle_on")
                )
                .accessibilityAddTraits(player.isShuffled ? .isSelected : [])
            }

            if isTablet { Spacer(minLength: 0) }

            Button {
                Task { await player.previous() }
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: isTablet ? 24 : 28, weight: .medium))
                    .frame(width: controlDiameter, height: controlDiameter)
                    .contentShape(.circle)
            }
            .buttonStyle(
                NowPlayingTransportButtonStyle(
                    reducesMotion: accessibilityReduceMotion,
                    diameter: controlDiameter
                )
            )
            .accessibilityLabel("ui.player.previous")

            if isTablet { Spacer(minLength: 0) }

            Button {
                player.togglePlayback()
            } label: {
                Group {
                    if player.isLoading {
                        ProgressView()
                            .controlSize(.large)
                            .tint(.white)
                    } else {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: isTablet ? 30 : 46, weight: .medium))
                            .contentTransition(
                                accessibilityReduceMotion
                                    ? .identity
                                    : .symbolEffect(
                                        .replace.downUp.wholeSymbol,
                                        options: .speed(1.6)
                                    )
                            )
                            .animation(
                                accessibilityReduceMotion
                                    ? nil
                                    : .snappy(duration: 0.2, extraBounce: 0),
                                value: player.isPlaying
                            )
                    }
                }
                .frame(width: controlDiameter, height: controlDiameter)
                .contentShape(.circle)
            }
            .buttonStyle(
                NowPlayingTransportButtonStyle(
                    reducesMotion: accessibilityReduceMotion,
                    diameter: controlDiameter
                )
            )
            .accessibilityLabel(
                player.isPlaying
                    ? L10n.string("ui.player.pause")
                    : L10n.string("ui.common.play")
            )

            if isTablet { Spacer(minLength: 0) }

            Button {
                Task { await player.next() }
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: isTablet ? 24 : 28, weight: .medium))
                    .frame(width: controlDiameter, height: controlDiameter)
                    .contentShape(.circle)
            }
            .buttonStyle(
                NowPlayingTransportButtonStyle(
                    reducesMotion: accessibilityReduceMotion,
                    diameter: controlDiameter
                )
            )
            .accessibilityLabel("ui.player.next")

            if isTablet { Spacer(minLength: 0) }

            if isTablet {
                Button(action: player.cycleRepeatMode) {
                    Image(systemName: player.repeatMode.systemImage)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(player.repeatMode == .off ? AnyShapeStyle(.white.opacity(0.58)) : AnyShapeStyle(.tint))
                        .frame(width: 44, height: 44)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(player.repeatMode.accessibilityTitle)
                .accessibilityAddTraits(player.repeatMode == .off ? [] : .isSelected)
            }
        }
        .frame(height: isTablet ? 52 : 82)
    }
}

struct NowPlayingVolumeControl: View {
    @Environment(PlayerStore.self) private var player
    @Environment(AppSettings.self) private var settings
    var showsRoutePicker = true

    var body: some View {
        HStack(spacing: 13) {
            if settings.playerVolumeControlMode != .hidden {
                // AM 逐像素：小喇叭左缘 33.4pt，条 55.5–328.3pt，大喇叭 341.3–358.8pt。
                Image(systemName: "speaker.fill")
                    .font(.system(size: 14, weight: .regular))
                    .frame(width: 10.3)
                volumeSlider
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
                    .layoutPriority(1)
                Image(systemName: "speaker.wave.3.fill")
                    .font(.system(size: 14, weight: .regular))
                    .frame(width: 19.7)
            }
            if showsRoutePicker {
                AudioRoutePicker()
                    .frame(width: 44, height: 44)
            }
        }
        .foregroundStyle(.white.opacity(0.62))
    }

    @ViewBuilder
    private var volumeSlider: some View {
        switch settings.playerVolumeControlMode {
        case .hidden:
            EmptyView()
        case .independent:
            AMVolumeBar(
                value: Binding(
                    get: { Double(player.volume) },
                    set: { player.setVolume(.init($0)) }
                )
            )
            .accessibilityLabel("ui.player.volume")
        case .system:
            SystemVolumeBar()
                .accessibilityLabel("ui.player.system_volume")
        }
    }
}

struct AudioRoutePicker: UIViewRepresentable {
    var tint: UIColor = .white

    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.prioritizesVideoDevices = false
        picker.tintColor = tint
        picker.activeTintColor = .systemPink
        return picker
    }

    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

private final class AlignedSystemVolumeView: MPVolumeView {
    override func volumeSliderRect(forBounds bounds: CGRect) -> CGRect {
        bounds
    }
}

private struct SystemVolumeSlider: UIViewRepresentable {
    func makeUIView(context: Context) -> AlignedSystemVolumeView {
        let volumeView = AlignedSystemVolumeView(
            frame: CGRect(x: 0, y: 0, width: 200, height: 32)
        )
        volumeView.backgroundColor = .clear
        volumeView.showsVolumeSlider = true
        volumeView.showsRouteButton = false
        volumeView.tintColor = .white
        return volumeView
    }

    func updateUIView(
        _ volumeView: AlignedSystemVolumeView,
        context: Context
    ) {
        volumeView.showsVolumeSlider = true
        volumeView.showsRouteButton = false
        volumeView.tintColor = .white
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        uiView: AlignedSystemVolumeView,
        context: Context
    ) -> CGSize? {
        CGSize(
            width: proposal.width ?? 200,
            height: proposal.height ?? 32
        )
    }
}

struct NowPlayingPageSelector: View {
    @Environment(\.accessibilityReduceMotion)
    private var accessibilityReduceMotion
    @Environment(PlayerStore.self) private var player

    @Binding var page: NowPlayingPage

    var body: some View {
        Group {
            if player.currentSong?.isPodcastProgram == true {
                HStack {
                    Spacer()

                    pageButton(
                        page: .queue,
                        systemImage: "list.bullet",
                        accessibilityLabel: L10n.string("ui.player.queue"),
                        badgeSystemImage:
                            page == .queue
                                ? nil
                                : player.queueModeBadgeSystemImage
                    )

                    Spacer()
                }
            } else {
                HStack {
                    pageButton(
                        page: .lyrics,
                        systemImage: "quote.bubble",
                        accessibilityLabel: L10n.string("ui.settings.lyrics.title")
                    )

                    Spacer()

                    // AM：中间是隔空播放，无圆圈。
                    // 系统按钮图标不能调字号：自己画 20pt 的图标（AM 实测与歌词/队列同为约 20pt），
                    // 上面盖一层几乎透明的系统按钮负责点击弹出选择器。
                    Image(systemName: "airplay.audio")
                        .font(.system(size: 20, weight: .regular))
                        .foregroundStyle(.white.opacity(0.72))
                        .frame(width: 44, height: 44)
                        .overlay {
                            AudioRoutePicker(tint: .white)
                                .opacity(0.02)
                        }
                        .accessibilityElement(children: .contain)

                    Spacer()

                    pageButton(
                        page: .queue,
                        systemImage: "list.bullet",
                        accessibilityLabel: L10n.string("ui.player.queue"),
                        badgeSystemImage:
                            page == .queue
                                ? nil
                                : player.queueModeBadgeSystemImage
                    )
                }
            }
        }
        .padding(.horizontal, 32)
        .foregroundStyle(.white.opacity(0.72))
        .frame(height: 50)
    }

    private func pageButton(
        page destination: NowPlayingPage,
        systemImage: String,
        accessibilityLabel: String,
        badgeSystemImage: String? = nil
    ) -> some View {
        let isSelected = page == destination

        return Button {
            let targetPage: NowPlayingPage =
                isSelected ? .artwork : destination
            withAnimation(
                accessibilityReduceMotion
                    ? nil
                    : NowPlayingPageTransition
                        .selectionAnimation(
                            from: page,
                            to: targetPage
                        )
            ) {
                page = targetPage
            }
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: systemImage)
                    .symbolVariant(isSelected ? .fill : .none)
                    .font(.system(size: 20, weight: .regular))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(
                        isSelected
                            ? .black.opacity(0.68)
                            : .white.opacity(0.72)
                    )
                    .background(
                        .white.opacity(isSelected ? 0.68 : 0),
                        in: .circle
                    )

                if let badgeSystemImage {
                    Image(systemName: badgeSystemImage)
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(
                            isSelected
                                ? .white.opacity(0.9)
                                : .black.opacity(0.74)
                        )
                        .frame(width: 15, height: 15)
                        .background(
                            isSelected
                                ? .black.opacity(0.58)
                                : .white.opacity(0.82),
                            in: .circle
                        )
                        .offset(x: 3, y: 1)
                }
            }
            .frame(width: 44, height: 44)
            .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// AM 音量条：约 7pt 粗、无滑块，按住时变粗变亮。
struct AMVolumeBar: View {
    @Binding var value: Double
    var onEditingChanged: (Bool) -> Void = { _ in }

    @State private var isDragging = false
    @State private var dragStartValue: Double = 0

    var body: some View {
        GeometryReader { proxy in
            let width = max(proxy.size.width, 1)
            let height: CGFloat = isDragging ? 12 : 7
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(isDragging ? 0.28 : 0.22))
                Capsule()
                    .fill(.white.opacity(isDragging ? 0.92 : 0.66))
                    .frame(width: width * min(max(value, 0), 1))
            }
            .frame(height: height)
            .clipShape(.capsule)
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !isDragging {
                            dragStartValue = value
                            isDragging = true
                            onEditingChanged(true)
                        }
                        let delta = gesture.translation.width / width
                        value = min(max(dragStartValue + delta, 0), 1)
                    }
                    .onEnded { _ in
                        isDragging = false
                        onEditingChanged(false)
                    }
            )
            .animation(.snappy(duration: 0.2), value: isDragging)
        }
        .accessibilityElement()
        .accessibilityValue(Text("\(Int((value * 100).rounded()))%"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(value + 0.0625, 1)
            case .decrement: value = max(value - 0.0625, 0)
            @unknown default: break
            }
        }
    }
}

/// 系统音量：画 AM 条，背后藏一个 MPVolumeView 用来真正改音量（也能压掉系统音量 HUD）。
private struct SystemVolumeBar: View {
    @State private var model = SystemVolumeModel()

    var body: some View {
        AMVolumeBar(
            value: Binding(
                get: { model.volume },
                set: { model.setVolume($0) }
            )
        )
        .background {
            HiddenSystemVolumeView(model: model)
                .frame(width: 1, height: 1)
                .opacity(0.01)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

@MainActor
@Observable
private final class SystemVolumeModel {
    var volume: Double = Double(AVAudioSession.sharedInstance().outputVolume)
    @ObservationIgnored weak var slider: UISlider?
    @ObservationIgnored private var observation: NSKeyValueObservation?

    init() {
        observation = AVAudioSession.sharedInstance().observe(
            \.outputVolume,
            options: [.new]
        ) { [weak self] _, change in
            guard let newValue = change.newValue else { return }
            Task { @MainActor in self?.volume = Double(newValue) }
        }
    }

    func setVolume(_ newValue: Double) {
        volume = newValue
        guard let slider else { return }
        slider.value = Float(newValue)
        slider.sendActions(for: .valueChanged)
    }
}

private struct HiddenSystemVolumeView: UIViewRepresentable {
    let model: SystemVolumeModel

    func makeUIView(context: Context) -> MPVolumeView {
        let view = MPVolumeView(frame: CGRect(x: 0, y: 0, width: 1, height: 1))
        view.showsRouteButton = false
        DispatchQueue.main.async {
            model.slider = view.subviews.compactMap { $0 as? UISlider }.first
        }
        return view
    }

    func updateUIView(_ uiView: MPVolumeView, context: Context) {
        if model.slider == nil {
            model.slider = uiView.subviews.compactMap { $0 as? UISlider }.first
        }
    }
}
