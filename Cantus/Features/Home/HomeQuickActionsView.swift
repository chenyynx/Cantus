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

    /// 顶部卡的「电台台标」：AM 广播页风格的绿色压缩斜体字标，点缀压在主词前面、
    /// 贴着字母边缘（学 AM「HOLIDAY HITS」的彩灯）。坐标是相对主词大写字身框的比例。
    var stationMark: HomeStationMark {
        typealias D = HomeStationDecor
        let y = HomeTuneInCardStyle.yellow, o = HomeTuneInCardStyle.orange
        let r = HomeTuneInCardStyle.red, b = HomeTuneInCardStyle.blue, p = HomeTuneInCardStyle.pink
        switch self {
        case .dailySongs:
            return HomeStationMark(lines: ["DAILY", "MIX"], smallLines: [1], decor: [
                D(kind: .bulb, color: r, u: -0.04, v: 0.15, size: 2.7, rotation: 60),
                D(kind: .bulb, color: y, u: 0.22, v: -0.08, size: 2.7, rotation: -15),
                D(kind: .bulb, color: b, u: 0.47, v: 0.02, size: 2.7, rotation: 20),
                D(kind: .bulb, color: o, u: 0.74, v: -0.1, size: 2.7, rotation: -25),
                D(kind: .bulb, color: r, u: 1.02, v: 0.2, size: 2.7, rotation: -60),
                D(kind: .bulb, color: y, u: 0.05, v: 0.95, size: 2.7, rotation: 160),
                D(kind: .bulb, color: o, u: 0.36, v: 1.05, size: 2.7, rotation: 195),
                D(kind: .bulb, color: b, u: 0.66, v: 0.98, size: 2.7, rotation: 165),
                D(kind: .bulb, color: y, u: 0.95, v: 0.9, size: 2.7, rotation: 200),
            ])
        case .hotSongs:
            return HomeStationMark(lines: ["TOP", "50"], smallLines: [0], decor: [
                D(kind: .star, color: y, u: 0.02, v: 0.08, size: 4.2, rotation: -12),
                D(kind: .star, color: r, u: 0.98, v: 0.12, size: 3.4, rotation: 14),
                D(kind: .star, color: b, u: 0, v: 0.95, size: 3, rotation: 8),
                D(kind: .star, color: o, u: 1.04, v: 0.86, size: 4.6, rotation: -10),
            ])
        case .heartMode:
            return HomeStationMark(lines: ["HEART", "BEAT"], smallLines: [1], decor: [
                D(kind: .heart, color: r, u: -0.03, v: 0.12, size: 4.6),
                D(kind: .heart, color: p, u: 1.02, v: 0.08, size: 3.8),
                D(kind: .heart, color: r, u: 0.97, v: 0.98, size: 4.2),
                D(kind: .heart, color: o, u: 0.05, v: 1.05, size: 3.2),
            ])
        case .privateRadar:
            // R 右上角发出的三道信号弧 + 红点，左下角一颗黄点
            return HomeStationMark(lines: ["PRIVATE", "RADAR"], smallLines: [0], decor: [
                D(kind: .arc, color: o, u: 1, v: 0.05, size: 4, rotation: -80, span: 90),
                D(kind: .arc, color: y, u: 1, v: 0.05, size: 7.5, rotation: -80, span: 90),
                D(kind: .arc, color: b, u: 1, v: 0.05, size: 11, rotation: -80, span: 90),
                D(kind: .dot, color: r, u: 1, v: 0.05, size: 1.6),
                D(kind: .dot, color: y, u: 0, v: 1, size: 2),
            ])
        case .privateRoaming:
            // 一串彩点从左下穿过 ROAM 漫游到右上，尽头一颗蓝星
            return HomeStationMark(lines: ["ROAM", "FREE"], smallLines: [1], decor: [
                D(kind: .dot, color: y, u: -0.08, v: 1.05, size: 1.1),
                D(kind: .dot, color: o, u: 0.009, v: 1.021, size: 1.1),
                D(kind: .dot, color: r, u: 0.098, v: 0.979, size: 1.1),
                D(kind: .dot, color: b, u: 0.188, v: 0.912, size: 1.1),
                D(kind: .dot, color: y, u: 0.277, v: 0.816, size: 1.1),
                D(kind: .dot, color: o, u: 0.366, v: 0.693, size: 1.1),
                D(kind: .dot, color: r, u: 0.455, v: 0.55, size: 1.1),
                D(kind: .dot, color: b, u: 0.545, v: 0.4, size: 1.1),
                D(kind: .dot, color: y, u: 0.634, v: 0.257, size: 1.1),
                D(kind: .dot, color: o, u: 0.723, v: 0.134, size: 1.1),
                D(kind: .dot, color: r, u: 0.812, v: 0.038, size: 1.1),
                D(kind: .dot, color: b, u: 0.902, v: -0.029, size: 1.1),
                D(kind: .dot, color: y, u: 0.991, v: -0.071, size: 1.1),
                D(kind: .star, color: b, u: 1.08, v: -0.1, size: 4.2, rotation: 11.5),
            ])
        case .similarSongs:
            return HomeStationMark(lines: ["MORE LIKE", "THIS"], smallLines: [0], decor: [
                D(kind: .sparkle, color: y, u: -0.03, v: 0.1, size: 5.2),
                D(kind: .sparkle, color: b, u: 1.03, v: 0.05, size: 4.2),
                D(kind: .sparkle, color: o, u: 0, v: 1, size: 3.6),
                D(kind: .sparkle, color: r, u: 1, v: 0.95, size: 5.6),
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
