import SwiftUI

struct SearchDiscoveryView: View {
    @Environment(NeteaseAPI.self) private var api
    @Environment(AppSettings.self) private var settings

    @State private var categoryArtwork: [String: UIImage] = [:]

    private let columns = [
        GridItem(.flexible(), spacing: 11.5),
        GridItem(.flexible(), spacing: 11.5),
    ]

    var body: some View {
        ScrollView {
            // AM：搜索框下 12pt 直接是分类宫格，无标题、无推荐货架
            // AM 实测 27–28px ÷ 2.404 = 11.2–11.6pt
            LazyVGrid(columns: columns, spacing: 11.5) {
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
            .padding(.horizontal, 20)   // AM 实测 48px ÷ 2.404 = 20.0pt
            .padding(.top, 11)
            .padding(.bottom, 24)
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
                .font(.system(size: 15, weight: .bold))   // AM 实测：拉丁大写高 10.9pt、中文字身 12.9pt ≈ 15pt
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.leading, 14)
                .padding(.bottom, 12)
        }
        .aspectRatio(16 / 9, contentMode: .fit)             // AM 171.4 × 96.9pt
        .clipShape(.rect(cornerRadius: 15, style: .continuous))   // AM 圆弧拟合 13.7–15.1pt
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
