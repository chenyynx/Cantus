import SwiftUI

struct SearchDiscoveryView: View {
    @Environment(AppSettings.self) private var settings

    private let columns = [
        GridItem(.flexible(), spacing: 11.5),
        GridItem(.flexible(), spacing: 11.5),
    ]

    var body: some View {
        ScrollView {
            // AM：搜索框下直接是分类宫格，无标题、无推荐货架
            // AM 实测搜索框底到宫格 28px ÷ 2.404 = 11.6pt；原来 11pt 顶距实测 20.8pt，减 9pt
            LazyVGrid(columns: columns, spacing: 11.5) {
                ForEach(visibleCategories) { category in
                    NavigationLink(value: category.route) {
                        SearchCategoryCard(category: category)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)   // AM 实测 48px ÷ 2.404 = 20.0pt
            .padding(.top, 2)
            .padding(.bottom, 24)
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
}

private struct SearchCategoryCard: View {
    let category: SearchMusicCategory

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // 离线烘焙的双色调人像（514×291 @3x），底色与人像都在图里
            Image(category.imageName)
                .resizable()
                .interpolation(.high)
                .scaledToFill()

            Text(category.localizedName)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.leading, 14)
                .padding(.bottom, 12)
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(.rect(cornerRadius: 15, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct SearchMusicCategory: Identifiable {
    let requestName: String
    let localizationKey: String
    let imageKey: String

    var id: String { requestName }

    var imageName: String { "SearchTile-\(imageKey)" }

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

    private static func make(_ requestName: String, _ key: String, _ imageKey: String) -> SearchMusicCategory {
        .init(requestName: requestName, localizationKey: key, imageKey: imageKey)
    }

    // 顺序照 AM：前 8 格主曲风互补色，其后长尾按色相渐变（图见 Assets.xcassets/SearchTiles）
    static let all: [SearchMusicCategory] = [
        make("排行榜", "ui.category.toplists", "toplists"),
        make("华语", "ui.category.chinese", "chinese"),
        make("流行", "ui.category.pop", "pop"),
        make("说唱", "ui.category.hip_hop", "hip_hop"),
        make("民谣", "ui.category.folk", "folk"),
        make("电子", "ui.category.electronic", "electronic"),
        make("摇滚", "ui.category.rock", "rock"),
        make("R&B/Soul", "ui.category.rnb_soul", "rnb_soul"),
        make("欧美", "ui.category.europe_america", "europe_america"),
        make("日语", "ui.category.japanese", "japanese"),
        make("韩语", "ui.category.korean", "korean"),
        make("粤语", "ui.category.cantonese", "cantonese"),
        make("古典", "ui.category.classical", "classical"),
        make("ACG", "ui.category.acg", "acg"),
        make("影视原声", "ui.category.soundtrack", "soundtrack"),
        make("播客", "ui.navigation.podcasts", "podcasts"),
        make("学习", "ui.category.study", "study"),
        make("工作", "ui.category.work", "work"),
        make("放松", "ui.category.relax", "relax"),
        make("夜晚", "ui.category.night", "night"),
    ]
}
