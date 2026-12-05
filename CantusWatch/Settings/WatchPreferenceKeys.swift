import Foundation

enum WatchPreferenceKey {
    static let streamingQuality = "cantus.watch.streamingQuality"
    static let autoPlaySelection = "cantus.watch.autoPlaySelection"
    static let previousButtonBehavior = "cantus.watch.previousButtonBehavior"
    static let restoresLastSession = "cantus.watch.restoresLastSession"
    static let resumesAfterInterruption = "cantus.watch.resumesAfterInterruption"
    static let volume = "cantus.watch.volume"

    static let showsTranslation = "cantus.watch.showsTranslation"
    static let showsRomanization = "cantus.watch.showsRomanization"
    static let wordByWord = "cantus.watch.wordByWord"
    static let lyricGlow = "cantus.watch.lyricGlow"
    static let lyricGlowIntensity = "cantus.watch.lyricGlowIntensity"
    static let lyricAdvanceTime = "cantus.watch.lyricAdvanceTime"
    static let lyricBlurIntensity = "cantus.watch.lyricBlurIntensity"
    static let lyricDistanceBlurScale = "cantus.watch.lyricDistanceBlurScale"
    static let lyricCurrentLineScale = "cantus.watch.lyricCurrentLineScale"
    static let lyricHighRefreshRate = "cantus.watch.lyricHighRefreshRate"
    static let lyricDimAmount = "cantus.watch.lyricDimAmount"
    static let lyricFocusPosition = "cantus.watch.lyricFocusPosition"
    static let lyricUniformBrowsingDimming =
        "cantus.watch.lyricUniformBrowsingDimming"
    static let lyricRomanizationFontScale =
        "cantus.watch.lyricRomanizationFontScale"
    static let lyricRomanizationOpacity =
        "cantus.watch.lyricRomanizationOpacity"
    static let lyricLiftMode = "cantus.watch.lyricLiftMode"
    static let lyricLongToneDetectionMode =
        "cantus.watch.lyricLongToneDetectionMode"
    static let lyricLongToneDurationThreshold =
        "cantus.watch.lyricLongToneDurationThreshold"
    static let lyricLongToneExpansionAmount =
        "cantus.watch.lyricLongToneExpansionAmount"

    static let shrinksPausedArtwork = "cantus.watch.shrinksPausedArtwork"
    static let showsArtist = "cantus.watch.showsArtist"
    static let playerBackgroundBlur = "cantus.watch.playerBackgroundBlur"
    static let playerBackgroundDim = "cantus.watch.playerBackgroundDim"
    static let playerBackgroundSaturation =
        "cantus.watch.playerBackgroundSaturation"
}

nonisolated enum WatchStreamingQuality:
    String,
    CaseIterable,
    Identifiable,
    Sendable
{
    case standard
    case high
    case lossless
    case hiResolution
    case highDefinitionSurround
    case immersiveSurround
    case ultraClearMaster

    var id: String { rawValue }

    var title: String {
        switch self {
        case .standard: L10n.string("ui.settings.audio_quality.standard")
        case .high: L10n.string("ui.settings.audio_quality.high")
        case .lossless: L10n.string("ui.settings.audio_quality.lossless")
        case .hiResolution: L10n.string("ui.settings.audio_quality.hi_res")
        case .highDefinitionSurround: L10n.string("ui.settings.audio_quality.hd_surround")
        case .immersiveSurround: L10n.string("ui.settings.audio_quality.immersive_surround")
        case .ultraClearMaster: L10n.string("ui.settings.audio_quality.master")
        }
    }

    var apiLevel: String {
        switch self {
        case .standard: "standard"
        case .high: "exhigh"
        case .lossless: "lossless"
        case .hiResolution: "hires"
        case .highDefinitionSurround: "jyeffect"
        case .immersiveSurround: "sky"
        case .ultraClearMaster: "jymaster"
        }
    }

    init?(apiLevel: String) {
        guard let quality = Self.allCases.first(where: {
            $0.apiLevel == apiLevel
        }) else {
            return nil
        }
        self = quality
    }

    var requiresImmersiveType: Bool {
        self == .immersiveSurround
    }

    var prefersExtendedBuffering: Bool {
        switch self {
        case .standard, .high:
            false
        case .lossless, .hiResolution,
             .highDefinitionSurround, .immersiveSurround,
             .ultraClearMaster:
            true
        }
    }

    var playbackFallbacks: [WatchStreamingQuality] {
        switch self {
        case .standard:
            [.standard]
        case .high:
            [.high, .standard]
        case .lossless:
            [.lossless, .high, .standard]
        case .hiResolution:
            [.hiResolution, .lossless, .high, .standard]
        case .highDefinitionSurround:
            [.highDefinitionSurround, .lossless, .high, .standard]
        case .immersiveSurround:
            [
                .immersiveSurround,
                .highDefinitionSurround,
                .lossless,
                .high,
                .standard,
            ]
        case .ultraClearMaster:
            [.ultraClearMaster, .hiResolution, .lossless, .high, .standard]
        }
    }

    func playbackCandidates(
        for availability: WatchSongAudioAvailability
    ) -> [WatchStreamingQuality] {
        playbackFallbacks.filter {
            availability.supports(apiLevel: $0.apiLevel) != false
        }
    }
}

enum WatchPreviousButtonBehavior: String, CaseIterable, Identifiable {
    case restartAfterFiveSeconds
    case alwaysPrevious

    var id: String { rawValue }

    var title: String {
        switch self {
        case .restartAfterFiveSeconds: L10n.string("ui.watch.playback.previous.restart")
        case .alwaysPrevious: L10n.string("ui.watch.playback.previous.always")
        }
    }
}

enum WatchLyricsRefreshRate: String, CaseIterable, Identifiable {
    case smooth
    case powerSaving

    var id: String { rawValue }

    var title: String {
        switch self {
        case .smooth: L10n.string("ui.watch.lyrics.refresh.smooth")
        case .powerSaving: L10n.string("ui.watch.lyrics.refresh.power_saving")
        }
    }

    var minimumInterval: TimeInterval {
        switch self {
        case .smooth: 1.0 / 60.0
        case .powerSaving: 1.0 / 30.0
        }
    }
}

enum WatchLyricTimingMode:
    String,
    CaseIterable,
    Identifiable,
    Sendable
{
    case word
    case character

    var id: String { rawValue }

    var liftTitle: String {
        switch self {
        case .word: L10n.string("ui.settings.lyrics.lift.word")
        case .character: L10n.string("ui.settings.lyrics.lift.character")
        }
    }

    var detectionTitle: String {
        switch self {
        case .word: L10n.string("ui.settings.lyrics.long_syllable.word")
        case .character: L10n.string("ui.settings.lyrics.long_syllable.character")
        }
    }
}

enum WatchPreferenceDefaults {
    static func register() {
        UserDefaults.standard.register(
            defaults: [
                WatchPreferenceKey.streamingQuality:
                    WatchStreamingQuality.high.rawValue,
                WatchPreferenceKey.autoPlaySelection: true,
                WatchPreferenceKey.previousButtonBehavior:
                    WatchPreviousButtonBehavior.restartAfterFiveSeconds.rawValue,
                WatchPreferenceKey.restoresLastSession: true,
                WatchPreferenceKey.resumesAfterInterruption: true,
                WatchPreferenceKey.volume: 1.0,
                WatchPreferenceKey.showsTranslation: true,
                WatchPreferenceKey.showsRomanization: false,
                WatchPreferenceKey.wordByWord: true,
                WatchPreferenceKey.lyricGlow: true,
                WatchPreferenceKey.lyricGlowIntensity: 1.0,
                WatchPreferenceKey.lyricAdvanceTime: 0.2,
                WatchPreferenceKey.lyricBlurIntensity: 0.8,
                WatchPreferenceKey.lyricDistanceBlurScale: 1.05,
                WatchPreferenceKey.lyricCurrentLineScale: 1.02,
                WatchPreferenceKey.lyricHighRefreshRate:
                    WatchLyricsRefreshRate.smooth.rawValue,
                WatchPreferenceKey.lyricDimAmount: 1.0,
                WatchPreferenceKey.lyricFocusPosition: 0.25,
                WatchPreferenceKey.lyricUniformBrowsingDimming: true,
                WatchPreferenceKey.lyricRomanizationFontScale: 0.65,
                WatchPreferenceKey.lyricRomanizationOpacity: 0.9,
                WatchPreferenceKey.lyricLiftMode:
                    WatchLyricTimingMode.character.rawValue,
                WatchPreferenceKey.lyricLongToneDetectionMode:
                    WatchLyricTimingMode.character.rawValue,
                WatchPreferenceKey.lyricLongToneDurationThreshold: 0.95,
                WatchPreferenceKey.lyricLongToneExpansionAmount: 0.05,
                WatchPreferenceKey.shrinksPausedArtwork: false,
                WatchPreferenceKey.showsArtist: true,
                WatchPreferenceKey.playerBackgroundBlur: 18.0,
                WatchPreferenceKey.playerBackgroundDim: 0.62,
                WatchPreferenceKey.playerBackgroundSaturation: 1.15
            ]
        )
    }
}
