import SwiftUI

enum HomeQuickAction: String, CaseIterable, Identifiable {
    case dailySongs
    case hotSongs
    case heartMode
    case privateRadar
    case privateRoaming
    case similarSongs

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dailySongs:
            L10n.string("ui.home.action.daily_songs")
        case .hotSongs:
            L10n.string("ui.home.action.hot_songs")
        case .heartMode:
            L10n.string("ui.home.action.heart_mode")
        case .privateRadar:
            L10n.string("ui.home.action.private_radar")
        case .privateRoaming:
            L10n.string("ui.home.action.private_roaming")
        case .similarSongs:
            L10n.string("ui.home.action.similar_songs")
        }
    }

    var systemImage: String {
        switch self {
        case .dailySongs:
            "calendar"
        case .hotSongs:
            "flame.fill"
        case .heartMode:
            "heart.fill"
        case .privateRadar:
            "dot.radiowaves.left.and.right"
        case .privateRoaming:
            "figure.walk.motion"
        case .similarSongs:
            "music.note.list"
        }
    }

    var eyebrow: String {
        switch self {
        case .dailySongs:
            L10n.string("ui.home.action.daily_songs.eyebrow")
        case .hotSongs:
            L10n.string("ui.home.action.hot_songs.eyebrow")
        case .heartMode:
            L10n.string("ui.home.action.heart_mode.eyebrow")
        case .privateRadar:
            L10n.string("ui.home.action.private_radar.eyebrow")
        case .privateRoaming:
            L10n.string("ui.home.action.private_roaming.eyebrow")
        case .similarSongs:
            L10n.string("ui.home.action.similar_songs.eyebrow")
        }
    }

    var subtitle: String {
        switch self {
        case .dailySongs:
            L10n.string("ui.home.action.daily_songs.subtitle")
        case .hotSongs:
            L10n.string("ui.home.action.hot_songs.subtitle")
        case .heartMode:
            L10n.string("ui.home.action.heart_mode.subtitle")
        case .privateRadar:
            L10n.string("ui.home.action.private_radar.subtitle")
        case .privateRoaming:
            L10n.string("ui.home.action.private_roaming.subtitle")
        case .similarSongs:
            L10n.string("ui.home.action.similar_songs.subtitle")
        }
    }

    /// 流光卡配色：4 个由暗到亮的色阶 + 高光
    var flowPalette: HomeFlowPalette {
        switch self {
        case .dailySongs:
            HomeFlowPalette([0x5E0F2A, 0xB3203F, 0xE8455A, 0xF58A6E], highlight: 0xFFC2A8)
        case .hotSongs:
            HomeFlowPalette([0x6B1E08, 0xC2410C, 0xEE7A1E, 0xF8B84A], highlight: 0xFFE0A0)
        case .heartMode:
            HomeFlowPalette([0x3B1466, 0x8A2E8F, 0xD94C8F, 0xF59AB8], highlight: 0xFFD0E6)
        case .privateRadar:
            HomeFlowPalette([0x101D5C, 0x2F3FB0, 0x5B6CF0, 0x9AA8FF], highlight: 0xD3DAFF)
        case .privateRoaming:
            HomeFlowPalette([0x063F3D, 0x0E7A6A, 0x20A98A, 0x7DD8C0], highlight: 0xC9F5E8)
        case .similarSongs:
            HomeFlowPalette([0x4A2508, 0x9A5212, 0xD98E22, 0xF4C55A], highlight: 0xFFE8B0)
        }
    }

    /// 顶部卡的「电台台标」：AM 广播页风格的绿色压缩斜体字标 + 彩色点缀；
    /// 字组合里的中文名用 `title`（每日推荐…）。点缀坐标是卡面内的点（141.3 × 79.5）。
    var stationMark: HomeStationMark {
        typealias D = HomeStationDecor
        let y = HomeTuneInCardStyle.yellow, o = HomeTuneInCardStyle.orange
        let r = HomeTuneInCardStyle.red, b = HomeTuneInCardStyle.blue, p = HomeTuneInCardStyle.pink
        switch self {
        case .dailySongs:
            return HomeStationMark(lines: ["DAILY", "MIX"], smallLines: [1], decor: [
                D(kind: .bulb, color: r, x: 26, y: 16, size: 4, rotation: -30),
                D(kind: .bulb, color: y, x: 58, y: 12, size: 4, rotation: 20),
                D(kind: .bulb, color: b, x: 92, y: 14, size: 4, rotation: -15),
                D(kind: .bulb, color: o, x: 118, y: 22, size: 4, rotation: 35),
                D(kind: .bulb, color: y, x: 22, y: 50, size: 4, rotation: 25),
                D(kind: .bulb, color: b, x: 50, y: 55, size: 4, rotation: -20),
                D(kind: .bulb, color: o, x: 86, y: 54, size: 4, rotation: 15),
                D(kind: .bulb, color: r, x: 116, y: 49, size: 4, rotation: -35),
            ])
        case .hotSongs:
            return HomeStationMark(lines: ["TOP", "50"], smallLines: [0], decor: [
                D(kind: .star, color: y, x: 40, y: 16, size: 5, rotation: 10),
                D(kind: .star, color: r, x: 101, y: 14, size: 4, rotation: -12),
                D(kind: .star, color: b, x: 36, y: 48, size: 4, rotation: -8),
                D(kind: .star, color: o, x: 104, y: 47, size: 5, rotation: 14),
                D(kind: .dot, color: y, x: 113, y: 30, size: 1.6),
                D(kind: .dot, color: b, x: 28, y: 32, size: 1.6),
            ])
        case .heartMode:
            return HomeStationMark(lines: ["HEART", "BEAT"], smallLines: [1], decor: [
                D(kind: .heart, color: r, x: 24, y: 18, size: 5, rotation: -18),
                D(kind: .heart, color: p, x: 118, y: 16, size: 4.2, rotation: 16),
                D(kind: .heart, color: o, x: 20, y: 48, size: 3.6, rotation: 12),
                D(kind: .heart, color: r, x: 121, y: 47, size: 4.6, rotation: -10),
                D(kind: .dot, color: y, x: 70, y: 8, size: 1.6),
            ])
        case .privateRadar:
            return HomeStationMark(lines: ["PRIVATE", "RADAR"], smallLines: [0], decor: [
                D(kind: .arc, color: b, x: 70, y: 33, size: 52, rotation: 0),
                D(kind: .arc, color: y, x: 70, y: 33, size: 60, rotation: 0),
                D(kind: .arc, color: b, x: 70, y: 33, size: 52, rotation: 180),
                D(kind: .arc, color: y, x: 70, y: 33, size: 60, rotation: 180),
            ])
        case .privateRoaming:
            return HomeStationMark(lines: ["ROAM", "FREE"], smallLines: [1], decor: [
                D(kind: .dot, color: y, x: 22, y: 52, size: 2),
                D(kind: .dot, color: o, x: 30, y: 47, size: 2),
                D(kind: .dot, color: r, x: 38, y: 44, size: 2),
                D(kind: .dot, color: b, x: 104, y: 22, size: 2),
                D(kind: .dot, color: y, x: 112, y: 18, size: 2),
                D(kind: .dot, color: o, x: 120, y: 16, size: 2),
                D(kind: .star, color: b, x: 26, y: 18, size: 4),
                D(kind: .star, color: r, x: 118, y: 50, size: 4, rotation: 8),
            ])
        case .similarSongs:
            return HomeStationMark(lines: ["MORE LIKE", "THIS"], smallLines: [0], decor: [
                D(kind: .sparkle, color: y, x: 30, y: 16, size: 6),
                D(kind: .sparkle, color: b, x: 111, y: 18, size: 5),
                D(kind: .sparkle, color: o, x: 26, y: 47, size: 4),
                D(kind: .sparkle, color: r, x: 114, y: 48, size: 6),
                D(kind: .dot, color: y, x: 120, y: 32, size: 1.6),
            ])
        }
    }

    /// 卡面英文大字
    var englishTitle: String {
        switch self {
        case .dailySongs: "Daily"
        case .hotSongs: "Top 50"
        case .heartMode: "Heartbeat"
        case .privateRadar: "Radar"
        case .privateRoaming: "Roaming"
        case .similarSongs: "Similar"
        }
    }

    var colors: [Color] {
        switch self {
        case .dailySongs:
            [.pink, .red]
        case .hotSongs:
            [.orange, .red]
        case .heartMode:
            [.pink, .purple]
        case .privateRadar:
            [.indigo, .purple]
        case .privateRoaming:
            [.cyan, .blue]
        case .similarSongs:
            [.mint, .teal]
        }
    }
}

struct HomeQuickActionsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.musicShelfLayout) private var layout

    let activeAction: HomeQuickAction?
    let perform: (HomeQuickAction) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(alignment: .top, spacing: HomeTuneInCardMetrics.spacing) {
                ForEach(HomeQuickAction.allCases) { action in
                    Button {
                        perform(action)
                    } label: {
                        HomeTuneInCard(
                            mark: action.stationMark,
                            kicker: action.title,
                            caption: action.subtitle
                        )
                        .overlay {
                            if activeAction == action {
                                ProgressView()
                                    .controlSize(.regular)
                                    .padding(14)
                                    .background(.regularMaterial)
                                    .clipShape(.circle)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(activeAction != nil)
                    .accessibilityHint(accessibilityHint(for: action))
                    .accessibilityIdentifier("home-action-\(action.id)")
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.horizontal, layout.horizontalPadding, for: .scrollContent)
        .scrollIndicators(.hidden)
        .scrollTargetBehavior(.viewAligned)
    }

    private func accessibilityHint(
        for action: HomeQuickAction
    ) -> String {
        switch action {
        case .dailySongs, .hotSongs, .privateRadar:
            L10n.format("ui.home.action.open_hint", action.title)
        case .heartMode, .privateRoaming, .similarSongs:
            L10n.format("ui.home.action.play_hint", action.title)
        }
    }
}
