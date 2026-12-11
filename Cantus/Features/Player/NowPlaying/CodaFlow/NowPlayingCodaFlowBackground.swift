import SwiftUI

/// 「流动封面」背景：移植自 Coda（github.com/Wow-CaiCai/Coda）的 NowPlayingFluidBackground。
/// 同一张模糊封面分几层各自慢转、折叠，中间再叠一张轻微漂移的封面主体；
/// 开了「随音乐律动」时，六个频段像透镜一样把画面局部放大、扭转。
/// Coda 用自建 MTKView；这里改成 SwiftUI colorEffect，跟 Apple Music 背景共用取图与降分辨率逻辑。
struct NowPlayingCodaFlowBackground: View {
    private static let standardRenderDimension: CGFloat = 480
    private static let lowPowerRenderDimension: CGFloat = 320

    @Environment(PlayerStore.self) private var player
    @Environment(\.accessibilityDimFlashingLights)
    private var accessibilityDimFlashingLights
    @Environment(\.accessibilityReduceMotion)
    private var accessibilityReduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced
    @Environment(\.scenePhase) private var scenePhase

    let artworkURL: URL?
    let motionIntensity: Double
    let saturation: Double
    let audioResponseEnabled: Bool
    let renderQuality: PlayerBackgroundRenderQuality

    @State private var driver = CodaFlowMotionDriver()
    @State private var isLowPowerModeEnabled =
        ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var thermalState =
        ProcessInfo.processInfo.thermalState
    @State private var isObservingAudioSpectrum = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let surfaceSize = renderPointSize(for: size)
            let isDownscaled = surfaceSize.width < size.width - 0.5
                || surfaceSize.height < size.height - 0.5

            // Coda：封面先缩到约 320px 再高斯模糊 14，之后每帧只改 uniform。
            AppleMusicBackdropArtwork(
                artworkURL: artworkURL,
                blurRadius: 14,
                isLowPower: usesLowPowerArtwork
            ) { image in
                TimelineView(
                    .animation(
                        minimumInterval: frameInterval,
                        paused: pausesAnimation
                    )
                ) { context in
                    let frame = driver.frame(
                        at: context.date,
                        spectrum: effectiveSpectrum,
                        flowing: !pausesAnimation,
                        speed: motionIntensity
                    )
                    let shader = ShaderLibrary.codaArtworkFlow(
                        .float2(surfaceSize),
                        .image(Image(uiImage: image)),
                        .float4(frame.time, 1, frame.energy, frame.pulse),
                        .float4(frame.bands[0], frame.bands[1], frame.bands[2], frame.bands[3]),
                        .float4(frame.bands[4], frame.bands[5], frame.melody, frame.detail),
                        .float4(
                            frame.melodyPulse,
                            Float(saturation),
                            Float(size.width / max(surfaceSize.width, 1) * max(displayScale, 1)),
                            0
                        )
                    )

                    if isDownscaled {
                        Color.white
                            .frame(width: surfaceSize.width, height: surfaceSize.height)
                            .colorEffect(shader)
                            .drawingGroup(opaque: true)
                            .scaleEffect(
                                x: size.width / surfaceSize.width,
                                y: size.height / surfaceSize.height
                            )
                            .frame(width: size.width, height: size.height)
                    } else {
                        Color.white
                            .frame(width: size.width, height: size.height)
                            .colorEffect(shader)
                    }
                }
                .frame(width: size.width, height: size.height)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .onChange(of: needsAudioSpectrum, initial: true) { _, needsSpectrum in
            updateAudioSpectrumObservation(needsSpectrum)
        }
        .onDisappear {
            updateAudioSpectrumObservation(false)
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: Notification.Name.NSProcessInfoPowerStateDidChange
            )
        ) { _ in
            isLowPowerModeEnabled = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: ProcessInfo.thermalStateDidChangeNotification
            )
        ) { _ in
            thermalState = ProcessInfo.processInfo.thermalState
        }
    }

    private var pausesAnimation: Bool {
        accessibilityReduceMotion
            || isLuminanceReduced
            || scenePhase != .active
            || !player.isPlaying
    }

    private var usesLowPowerArtwork: Bool {
        isLowPowerModeEnabled
            || renderQuality == .low
            || thermalState == .critical
    }

    private var needsAudioSpectrum: Bool {
        audioResponseEnabled
            && !pausesAnimation
            && !accessibilityDimFlashingLights
    }

    private var effectiveSpectrum: PlaybackAudioSpectrumSnapshot {
        guard needsAudioSpectrum else { return .zero }
        return player.currentAudioSpectrum
    }

    /// Coda 固定 30fps；律动或「高」画质时提到 60。
    private var frameInterval: TimeInterval {
        if thermalState == .critical { return 0.85 / 15.0 }
        if isLowPowerModeEnabled || renderQuality == .low { return 0.85 / 20.0 }
        if thermalState == .serious { return 0.85 / 24.0 }
        if needsAudioSpectrum || renderQuality == .high { return 0.85 / 60.0 }
        return 0.85 / 30.0
    }

    private var resolvedRenderPixelLimit: CGFloat? {
        switch renderQuality {
        case .automatic:
            if isLowPowerModeEnabled || thermalState == .critical {
                return Self.lowPowerRenderDimension
            }
            return Self.standardRenderDimension
        case .high:
            return nil
        case .standard:
            return Self.standardRenderDimension
        case .low:
            return Self.lowPowerRenderDimension
        }
    }

    private func renderPointSize(for size: CGSize) -> CGSize {
        guard size.width > 0, size.height > 0 else {
            return CGSize(width: 1, height: 1)
        }
        guard let pixelLimit = resolvedRenderPixelLimit else { return size }
        let scale = max(displayScale, 1)
        let longestPixelEdge = max(size.width * scale, size.height * scale)
        guard longestPixelEdge > pixelLimit else { return size }
        let downscale = pixelLimit / longestPixelEdge
        return CGSize(
            width: max((size.width * downscale).rounded(.up), 1),
            height: max((size.height * downscale).rounded(.up), 1)
        )
    }

    private func updateAudioSpectrumObservation(_ shouldObserve: Bool) {
        guard shouldObserve != isObservingAudioSpectrum else { return }
        isObservingAudioSpectrum = shouldObserve
        if shouldObserve {
            player.beginAudioSpectrumObservation()
        } else {
            player.endAudioSpectrumObservation()
        }
    }
}

/// 每帧推进 Coda 的运动模型。引用类型，TimelineView 每次重绘都在同一个实例上累加时间。
@MainActor
final class CodaFlowMotionDriver {
    struct Frame {
        var time: Float
        var energy: Float
        var pulse: Float
        var melodyPulse: Float
        var melody: Float
        var detail: Float
        var bands: [Float]
    }

    private var motion = CodaFlowMotion()
    private var lastDate: Date?
    private var previousLow: Double = 0
    private var previousMid: Double = 0

    func frame(
        at date: Date,
        spectrum: PlaybackAudioSpectrumSnapshot,
        flowing: Bool,
        speed: Double
    ) -> Frame {
        let delta = lastDate.map { date.timeIntervalSince($0) } ?? 0
        lastDate = date
        // 我们的频谱只有低/中/高三段，按 Coda 的六段（kick、bass、低中、中、高、空气）摊开。
        let low = Double(spectrum.low)
        let mid = Double(spectrum.mid)
        let high = Double(spectrum.high)
        let levels = [low, low * 0.85 + mid * 0.15, mid * 0.7 + low * 0.3, mid, high * 0.8 + mid * 0.2, high]
        // 起音：本帧比上一帧突然抬高的量。
        let bassOnset = min(max((low - previousLow) * 4, 0), 1)
        let melodyOnset = min(max((mid - previousMid) * 4, 0), 1)
        previousLow = low
        previousMid = mid
        motion.advance(
            delta: delta * max(speed, 0),
            levels: levels,
            bassOnset: bassOnset,
            melodyOnset: melodyOnset,
            flowing: flowing
        )
        return Frame(
            time: Float(motion.time.truncatingRemainder(dividingBy: 10_000)),
            energy: Float(motion.energy),
            pulse: Float(motion.pulse),
            melodyPulse: Float(motion.melodyPulse),
            melody: Float(motion.melody),
            detail: Float(motion.detail),
            bands: motion.bands.map { Float($0) }
        )
    }
}

/// Coda 的 FluidBackgroundMotion 原样移植：每个频段先过一个「快升慢落」的包络，
/// 再过一个对称低通，透镜在一拍内鼓起再落下，不会单帧跳变。
struct CodaFlowMotion {
    static let bandCount = 6

    private(set) var time: Double = 0
    private(set) var bands = [Double](repeating: 0, count: bandCount)
    private(set) var energy: Double = 0
    private var envelopes = [Double](repeating: 0, count: bandCount)
    private(set) var pulse: Double = 0
    private(set) var melodyPulse: Double = 0
    private(set) var melody: Double = 0
    private(set) var detail: Double = 0
    private var pulseTarget: Double = 0
    private var melodyPulseTarget: Double = 0

    private static let rise: [Double] = [0.06, 0.06, 0.07, 0.07, 0.05, 0.05]
    private static let fall: [Double] = [0.32, 0.30, 0.34, 0.34, 0.26, 0.22]
    private static let settle: [Double] = [0.07, 0.07, 0.08, 0.08, 0.06, 0.06]
    static let flowRate = 1.47
    private static let flowBoost = 0.55
    private static let pulseBoost = 0.16
    private static let accentRise = 0.05
    private static let floor = 0.12

    mutating func advance(
        delta: Double,
        levels: [Double],
        bassOnset: Double = 0,
        melodyOnset: Double = 0,
        flowing: Bool = true
    ) {
        guard delta.isFinite else { return }
        let dt = min(max(delta, 0), 0.1)
        guard dt > 0 else { return }
        func unit(_ value: Double) -> Double { value.isFinite ? min(max(value, 0), 1) : 0 }
        func level(_ i: Int) -> Double { i < levels.count ? unit(levels[i]) : 0 }
        pulseTarget = max(unit(bassOnset), pulseTarget * exp(-dt / 0.23))
        melodyPulseTarget = max(unit(melodyOnset), melodyPulseTarget * exp(-dt / 0.28))
        pulse += (pulseTarget - pulse) * (1 - exp(-dt / (pulseTarget > pulse ? Self.accentRise : 0.08)))
        melodyPulse += (melodyPulseTarget - melodyPulse)
            * (1 - exp(-dt / (melodyPulseTarget > melodyPulse ? Self.accentRise : 0.08)))
        let melodicSample = level(2) * 0.35 + level(3) * 0.65
        melody += (melodicSample - melody) * (1 - exp(-dt / (melodicSample > melody ? 0.22 : 0.65)))
        let treble = (level(4) + level(5)) * 0.5
        detail += (treble - detail) * (1 - exp(-dt / (treble > detail ? 0.18 : 0.40)))
        if flowing {
            time += dt * Self.flowRate * (1 + energy * Self.flowBoost + pulse * Self.pulseBoost)
        }
        var total = 0.0
        for i in 0..<Self.bandCount {
            let raw = level(i)
            let target = max(0, raw - Self.floor) / (1 - Self.floor)
            let envelope = envelopes[i]
            let constant = target > envelope ? Self.rise[i] : Self.fall[i]
            envelopes[i] = envelope + (target - envelope) * (1 - exp(-dt / constant))
            bands[i] += (envelopes[i] - bands[i]) * (1 - exp(-dt / Self.settle[i]))
            total += bands[i]
        }
        let overall = total / Double(Self.bandCount)
        energy += (overall - energy) * (1 - exp(-dt / 0.8))
    }
}
