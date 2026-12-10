import Foundation
import Observation

@MainActor
@Observable
final class NavigationTabLayout {
    private static let storageKey = "cantus.navigation.pageLayout"
    private let defaults: UserDefaults
    private var sections: [AppPagePlacement: OrderedNavigationItems<AppTab>]

    init(defaults: UserDefaults) {
        self.defaults = defaults
        if let stored = defaults.dictionary(forKey: Self.storageKey) as? [String: [String: [String]]] {
            sections = Self.defaultSections(stored: stored)
            return
        }
        // Earlier releases stored a single placement for each page.
        let separatedIDs = defaults.stringArray(forKey: "cantus.navigation.separatedLibraryPages")
        let separated = Set(separatedIDs?.compactMap(LibraryPage.init(rawValue:)) ?? [])
        let separatedPages = LibraryPage.availableCases.filter(separated.contains)
        let home = Self.legacyHomeOrder(
            defaults.stringArray(forKey: "cantus.navigation.homeTabOrder")?.compactMap(AppTab.init(rawValue:))
                ?? [.recommended],
            separatedLibraryPages: separatedPages
        )
        let tabs = Self.legacyTabOrder(
            defaults.stringArray(forKey: "cantus.navigation.tabOrder")?.compactMap(AppTab.init(rawValue:)) ?? [],
            separatedLibraryPages: separatedPages, homeTabs: home
        )
        sections = Self.sections(home: home, library: LibraryPage.availableCases.filter { !separated.contains($0) },
                                 tabBar: tabs, stored: [:])
    }

    subscript(_ placement: AppPagePlacement) -> OrderedNavigationItems<AppTab> {
        // All three sections are initialized together, including when empty.
        sections[placement]!
    }

    func setTab(_ tab: AppTab, visible: Bool, in placement: AppPagePlacement) {
        guard sections[placement]?.order.contains(tab) == true else { return }
        sections[placement]?.setVisible(tab, visible)
        save()
    }

    func reorder(_ tabs: [AppTab], in placement: AppPagePlacement) {
        sections[placement]?.reorder(tabs)
        save()
    }

    func reset() {
        sections = Self.defaultSections(stored: [:])
        save()
    }

    private static let homeExcludedPages: Set<AppTab> = [.music, .podcasts]

    private static func defaultSections(stored: [String: [String: [String]]]) -> [AppPagePlacement: OrderedNavigationItems<AppTab>] {
        sections(home: [.recommended], library: LibraryPage.availableCases,
                 tabBar: [.home, .explore, .library], stored: stored)
    }

    private static func sections(home: [AppTab], library: [LibraryPage], tabBar: [AppTab],
                                 stored: [String: [String: [String]]]) -> [AppPagePlacement: OrderedNavigationItems<AppTab>] {
        [
            // 「音乐」「播客」已作为「发现」的片子（新歌新碟 / 播客），不再能放进首页；
            // 旧版本存下的首页布局里的这两项会被候选过滤掉。仍可单独放到标签栏。
            .home: .init(candidates: [.recommended] + AppTab.configurablePages.filter { !homeExcludedPages.contains($0) }, initiallyVisible: home, stored: stored["home"]),
            .library: .init(candidates: AppTab.libraryContentPages, initiallyVisible: library.map { AppTab(libraryPage: $0) }, stored: stored["library"]),
            .tabBar: .init(candidates: [.home, .recommended] + AppTab.configurablePages, initiallyVisible: tabBar, stored: stored["tabBar"]),
        ]
    }

    private func save() {
        defaults.set(Dictionary(uniqueKeysWithValues: sections.map { ($0.key.rawValue, $0.value.storedValue) }),
                     forKey: Self.storageKey)
    }

    private static func legacyHomeOrder(
        _ tabs: [AppTab],
        separatedLibraryPages: [LibraryPage]
    ) -> [AppTab] {
        let allowedTabs = Set(
            AppTab.movablePrimaryContentPages
                + separatedLibraryPages.map { AppTab(libraryPage: $0) }
        )
        var seen: Set<AppTab> = [.recommended]
        var normalized: [AppTab] = [.recommended]

        for tab in tabs
        where allowedTabs.contains(tab)
            && seen.insert(tab).inserted {
            normalized.append(tab)
        }
        return normalized
    }

    private static func legacyTabOrder(
        _ tabs: [AppTab],
        separatedLibraryPages: [LibraryPage],
        homeTabs: [AppTab]
    ) -> [AppTab] {
        let separatedSet = Set(separatedLibraryPages)
        let embeddedPages = LibraryPage.availableCases.filter {
            !separatedSet.contains($0)
        }
        let homeTabSet = Set(homeTabs)
        var defaultVisibleTabs: [AppTab] = [.home]

        for tab in AppTab.movablePrimaryContentPages
        where !homeTabSet.contains(tab) {
            if tab != .library || !embeddedPages.isEmpty {
                defaultVisibleTabs.append(tab)
            }
        }
        defaultVisibleTabs.append(
            contentsOf: separatedLibraryPages
                .map { AppTab(libraryPage: $0) }
                .filter { !homeTabSet.contains($0) }
        )
        defaultVisibleTabs.append(.search)

        let allowedTabs = Set(defaultVisibleTabs)
        var seen = Set<AppTab>()
        var normalized = tabs.filter {
            allowedTabs.contains($0) && seen.insert($0).inserted
        }

        for tab in defaultVisibleTabs
        where !seen.contains(tab) {
            let defaultIndex = defaultVisibleTabs.firstIndex(of: tab)
                ?? defaultVisibleTabs.endIndex
            let followingTab = defaultVisibleTabs
                .dropFirst(defaultIndex + 1)
                .first(where: normalized.contains)

            if let followingTab,
               let insertionIndex = normalized.firstIndex(of: followingTab) {
                normalized.insert(tab, at: insertionIndex)
            } else {
                normalized.append(tab)
            }
            seen.insert(tab)
        }

        normalized.removeAll(where: { $0 == .home })
        normalized.insert(.home, at: 0)
        normalized.removeAll(where: { $0 == .search })
        normalized.append(.search)

        return normalized
    }
}
