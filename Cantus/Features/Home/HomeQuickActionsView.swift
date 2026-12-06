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
            LazyHStack(alignment: .top, spacing: HomeFlowCardMetrics.spacing) {
                ForEach(HomeQuickAction.allCases) { action in
                    Button {
                        perform(action)
                    } label: {
                        HomeFlowCard(
                            title: action.title,
                            subtitle: action.subtitle,
                            englishTitle: action.englishTitle,
                            palette: action.flowPalette,
                            seed: Double(HomeQuickAction.allCases.firstIndex(of: action) ?? 0)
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
