import SwiftUI

@MainActor
@Observable
final class SearchTabState {
    var query = ""
    var sourceID = ""
    var scope: SearchKind = .songs
    var suggestions: [String] = []
    /// 用户已经选定（点了联想词或按了搜索）的关键词。它不再拉联想，
    /// 否则联想列表会马上重新冒出来盖住结果，要再点一次才看得到歌。
    var acceptedQuery: String?
    var isPresented = false
}

struct SearchTabConfiguration: ViewModifier {
    @Environment(\.musicUsesSidebar) private var usesTabletNavigation
    @Environment(AppSettings.self) private var settings
    @Bindable var search: SearchTabState

    func body(content: Content) -> some View {
        content
            .searchable(text: $search.query, isPresented: $search.isPresented, placement: .navigationBarDrawer(displayMode: .always), prompt: "ui.search.prompt")  // AM：搜索框常驻大标题下方
            .searchSuggestions {
                if search.sourceID.isEmpty, settings.searchSuggestionsEnabled {
                    ForEach(search.suggestions, id: \.self) { suggestion in
                        Label { Text(verbatim: suggestion) } icon: { Image(systemName: "magnifyingglass") }
                            .searchCompletion(suggestion)
                    }
                }
            }
            .onSubmit(of: .search) {
                search.acceptedQuery = search.query
                search.suggestions = []
            }
            .searchScopes($search.scope) {
                if search.sourceID.isEmpty {
                    ForEach(SearchKind.allCases.filter {
                        $0 != .podcasts || settings.isContentFeatureEnabled(.podcasts)
                    }) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
            }
    }
}
