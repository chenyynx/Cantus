import SwiftUI

struct SearchDiscoveryView: View {
    @Environment(NeteaseAPI.self) private var api
    @Environment(AppSettings.self) private var settings

    @State private var recommendations: [Playlist] = []
    @State private var phase: LoadingPhase = .loading
    @State private var reloadToken = 0
    @State private var categoryArtwork: [String: UIImage] = [:]

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                recommendationSection

                VStack(alignment: .leading, spacing: 14) {
                    Text("ui.search.browse_categories")
                        .font(.title2.bold())

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(visibleCategories) { category in
                            NavigationLink(value: category.route) {
                                SearchCategoryCard(
                                    category: category,
                                    artwork: categoryArtwork[category.artworkKey]
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 22)   // AM 实测 21.8pt
            }
            .padding(.vertical, 8)
        }
        .refreshable {
            await loadRecommendations()
        }
        .task(id: reloadToken) {
            guard recommendations.isEmpty else { return }
            await loadRecommendations()
        }
        .task {
            await loadCategoryArtwork()
        }
    }

    private var visibleCategories: [SearchMusicCategory] {
        SearchMusicCategory.all.filter { category in
            guard let feature = category.requiredContentFeature else {
                return true
            }
            return settings.isContentFeatureEnabled(feature)
        }
    }

    @ViewBuilder
    private var recommendationSection: some View {
        if !recommendations.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text("ui.search.popular_recommendations")
                    .font(.title2.bold())
                    .padding(.horizontal)

                ScrollView(.horizontal) {
                    LazyHStack(alignment: .top, spacing: 14) {
                        ForEach(recommendations) { playlist in
                            NavigationLink(value: MusicRoute.playlist(playlist)) {
                                MediaCardView(
                                    title: playlist.name,
                                    subtitle: playlist.copywriter ?? playlist.creator?.nickname,
                                    artworkURL: playlist.artworkURL,
                                    artworkSize: 172
                                )
                                .frame(width: 172)
                            }
                            .buttonStyle(.plain)
                            .musicMatchedTransitionSource(for: MusicRoute.playlist(playlist))
                        }
                    }
                }
                .contentMargins(.horizontal, 16, for: .scrollContent)
                .scrollIndicators(.hidden)
            }
        } else if phase == .loading {
            HStack {
                Spacer()
                ProgressView("ui.search.loading_recommendations")
                Spacer()
            }
            .padding(.vertical, 24)
        } else if case .failed(let message) = phase {
            ContentUnavailableView {
                Label("ui.search.recommendations_failed", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("ui.common.retry") {
                    reloadToken += 1
                }
            }
        }
    }

    private func loadCategoryArtwork() async {
        let renderer = SearchCategoryArtworkRenderer.shared
        for category in visibleCategories {
            if let hit = await renderer.cached(key: category.artworkKey) {
                categoryArtwork[category.artworkKey] = hit
            }
        }
        for category in visibleCategories where categoryArtwork[category.artworkKey] == nil {
            guard let candidates = await artworkCandidates(for: category), !candidates.isEmpty else { continue }
            if let image = await renderer.render(
                key: category.artworkKey,
                tint: category.tint,
                candidates: candidates
            ) {
                withAnimation(.easeOut(duration: 0.25)) {
                    categoryArtwork[category.artworkKey] = image
                }
            }
        }
    }

    /// 精确同名优先；每位歌手先试大图 picUrl，再试方形头像。
    private func artworkCandidates(for category: SearchMusicCategory) async -> [URL]? {
        let artists: [Artist]
        switch category.artist {
        case .none:
            return nil
        case .topChart:
            artists = Array(((try? await api.topArtists()) ?? []).prefix(5))
        case .named(let name):
            let found = (try? await api.search(name, kind: .artists, limit: 5).artists) ?? []
            let exact = found.filter { $0.name == name || $0.aliases.contains(name) }
            artists = exact + found.filter { !exact.contains($0) }
        }
        return artists.flatMap { artist in
            [originalNeteaseImageURL(artist.picURL), originalNeteaseImageURL(artist.avatarURL)].compactMap { $0 }
        }
    }

    private func loadRecommendations() async {
        phase = .loading
        do {
            recommendations = try await api.recommendedPlaylists(limit: 10)
            phase = .loaded
        } catch is CancellationError {
            return
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}

private struct SearchCategoryCard: View {
    let category: SearchMusicCategory
    let artwork: UIImage?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            category.tint.color

            GeometryReader { proxy in
                let w = proxy.size.width, h = proxy.size.height
                if let artwork {
                    // 头顶距卡顶约 6%，身体出血到卡底外，略偏右（照 AM）
                    Image(uiImage: artwork)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(width: w * 0.86, height: h * 1.12, alignment: .top)
                        .position(x: w * 0.56, y: h * 0.06 + h * 0.56)
                        .transition(.opacity)
                } else {
                    Image(systemName: category.systemImage)
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(.white.opacity(0.22))
                        .frame(width: w, height: h, alignment: .topTrailing)
                        .padding(14)
                }
            }

            Text(category.localizedName)
                .font(.system(size: 17, weight: .bold))   // AM 实测：拉丁大写高约 11pt
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.leading, 15)
                .padding(.bottom, 14)
        }
        .aspectRatio(16 / 9, contentMode: .fit)             // AM 187.5 × 106pt
        .clipShape(.rect(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct SearchMusicCategory: Identifiable {
    enum ArtistSource: Hashable {
        case none
        case topChart
        case named(String)
    }

    let requestName: String
    let localizationKey: String
    let systemImage: String
    let tint: DuotoneTint
    let artist: ArtistSource

    var id: String { requestName }

    var artworkKey: String {
        switch artist {
        case .none: "\(id)-none"
        case .topChart: "\(id)-top-\(tint.hex)"
        case .named(let name): "\(id)-\(name)-\(tint.hex)"
        }
    }

    var localizedName: String {
        L10n.string(localizationKey)
    }

    var requiredContentFeature: ContentFeature? {
        localizationKey == "ui.navigation.podcasts" ? .podcasts : nil
    }

    var route: MusicRoute {
        switch requestName {
        case "排行榜":
            .toplists
        case "播客":
            .podcasts
        default:
            .playlistCategory(requestName)
        }
    }

    private static func make(_ index: Int, _ requestName: String, _ key: String, _ symbol: String, _ artist: ArtistSource) -> SearchMusicCategory {
        .init(
            requestName: requestName,
            localizationKey: key,
            systemImage: symbol,
            tint: DuotoneTint.palette[index % DuotoneTint.palette.count],
            artist: artist
        )
    }

    // 歌手可随意替换：写网易云上的准确名字即可
    static let all: [SearchMusicCategory] = [
        make(0, "排行榜", "ui.category.toplists", "chart.bar.fill", .topChart),
        make(1, "播客", "ui.navigation.podcasts", "mic.fill", .none),
        make(2, "华语", "ui.category.chinese", "character.book.closed.fill", .named("周杰伦")),
        make(3, "欧美", "ui.category.europe_america", "globe.americas.fill", .named("Taylor Swift")),
        make(4, "日语", "ui.category.japanese", "sun.max.fill", .named("米津玄師")),
        make(5, "韩语", "ui.category.korean", "sparkles", .named("IU")),
        make(6, "粤语", "ui.category.cantonese", "waveform", .named("陈奕迅")),
        make(7, "流行", "ui.category.pop", "music.mic", .named("G.E.M.邓紫棋")),
        make(8, "摇滚", "ui.category.rock", "guitars.fill", .named("五月天")),
        make(9, "民谣", "ui.category.folk", "music.note", .named("赵雷")),
        make(10, "电子", "ui.category.electronic", "waveform.path.ecg", .named("Alan Walker")),
        make(11, "说唱", "ui.category.hip_hop", "mic.fill", .named("GAI周延")),
        make(12, "R&B/Soul", "ui.category.rnb_soul", "heart.fill", .named("陶喆")),
        make(13, "古典", "ui.category.classical", "pianokeys", .named("郎朗")),
        make(14, "ACG", "ui.category.acg", "gamecontroller.fill", .named("初音ミク")),
        make(15, "影视原声", "ui.category.soundtrack", "film.fill", .named("Hans Zimmer")),
        make(16, "学习", "ui.category.study", "book.closed.fill", .named("久石让")),
        make(17, "工作", "ui.category.work", "laptopcomputer", .named("林俊杰")),
        make(18, "放松", "ui.category.relax", "leaf.fill", .named("王菲")),
        make(19, "夜晚", "ui.category.night", "moon.stars.fill", .named("Lana Del Rey")),
    ]
}
