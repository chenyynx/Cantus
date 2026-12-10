import SwiftUI

/// 音乐库首页，按 AM「资料库」排：
/// 上面一列图标行（歌手 / 专辑 / 播客 / 本地 / 下载 / 云盘 / 最近播放 / 听歌排行），
/// 下面「歌单」两列宫格，每个歌单一张首页「推荐歌单」同款方块卡，
/// 「我喜欢的音乐」排第一，点开都是歌单详情页。
struct LibraryOverviewView: View {
    let pages: [LibraryPage]

    @Environment(LibraryStore.self) private var library
    @Environment(AppSettings.self) private var settings

    @State private var viewportWidth: CGFloat = 393
    @State private var showsLogin = false
    @State private var showsCreation = false

    private static let horizontalPadding: CGFloat = 20
    private static let columnSpacing: CGFloat = 16
    private static let rowSpacing: CGFloat = 22

    /// 「收藏歌曲」和「收藏歌单」由下面的歌单宫格承担，不再单列。
    private var rowPages: [LibraryPage] {
        pages.filter { $0 != .songs && $0 != .playlists }
    }

    private var tileSide: CGFloat {
        let available = viewportWidth - Self.horizontalPadding * 2
        let columns = max(2, Int((available + Self.columnSpacing) / (220 + Self.columnSpacing)))
        return floor((available - Self.columnSpacing * CGFloat(columns - 1)) / CGFloat(columns))
    }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: tileSide, maximum: tileSide), spacing: Self.columnSpacing, alignment: .top)]
    }

    /// 「我喜欢的音乐」放最前（仓库里它不在 favoritePlaylists，要单独取），其余按网易云返回的顺序。
    private var playlists: [Playlist] {
        let others = library.favoritePlaylists.filter { $0.id != library.likedPlaylistID }
        guard let liked = library.likedPlaylist else { return others }
        return [liked] + others
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if !rowPages.isEmpty || library.profile != nil {
                    rows
                }
                playlistSection
            }
            .padding(.bottom, 32)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewportWidth = $0 }
        .refreshable { await library.refresh(force: true) }
        .task(id: settings.cookie) { await library.refresh() }
        .sheet(isPresented: $showsLogin) {
            NavigationStack { NeteaseLoginView() }
        }
        .sheet(isPresented: $showsCreation) {
            PlaylistCreationSheet { name, isPrivate in
                try await library.createPlaylist(name: name, isPrivate: isPrivate)
            }
            .presentationDetents([.medium])
        }
    }

    // MARK: 图标行

    private var rows: some View {
        VStack(spacing: 0) {
            ForEach(rowPages) { page in
                NavigationLink(value: MusicRoute.libraryPage(page)) {
                    LibraryOverviewRow(title: AppTab(libraryPage: page).title, systemImage: AppTab(libraryPage: page).systemImage)
                }
                .buttonStyle(.plain)
            }
            if library.isLoggedIn, let userID = library.profile?.id {
                NavigationLink {
                    UserListeningRankView(userID: userID)
                } label: {
                    LibraryOverviewRow(title: L10n.string("ui.library.my_listening_rank"), systemImage: "chart.bar.xaxis")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, Self.horizontalPadding)
    }

    // MARK: 歌单宫格

    @ViewBuilder
    private var playlistSection: some View {
        VStack(alignment: .leading, spacing: AMRadioMetrics.sectionTitleToContent + 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("ui.common.playlists")
                    .font(.system(size: 17, weight: .semibold))
                Spacer()
                if library.isLoggedIn {
                    Button("ui.playlists.create.title", systemImage: "plus") { showsCreation = true }
                        .labelStyle(.iconOnly)
                        .font(.system(size: 17, weight: .semibold))
                }
            }
            .padding(.horizontal, Self.horizontalPadding)

            if !library.isLoggedIn {
                loginPrompt
            } else if playlists.isEmpty {
                if library.phase == .loading {
                    ProgressView("ui.library.loading")
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    ContentUnavailableView("ui.playlists.empty", systemImage: "music.note.list")
                        .frame(maxWidth: .infinity, minHeight: 200)
                }
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: Self.rowSpacing) {
                    ForEach(playlists) { playlist in
                        let route = MusicRoute.playlist(playlist)
                        NavigationLink(value: route) {
                            HomeStationTile(
                                title: playlist.name,
                                artworkURL: playlist.artworkURL,
                                side: tileSide,
                                playCountBadge: Self.compactCount(playlist.playCount),
                                trackCountBadge: L10n.format("ui.common.track_count_short", playlist.trackCount)
                            )
                        }
                        .buttonStyle(.plain)
                        .musicMatchedTransitionSource(for: route)
                    }
                }
                .padding(.horizontal, Self.horizontalPadding)
            }
        }
    }

    private static func compactCount(_ count: Int) -> String {
        count.formatted(.number.notation(.compactName).locale(L10n.locale))
    }

    private var loginPrompt: some View {
        ContentUnavailableView {
            Label("ui.account.login_required", systemImage: "person.crop.circle.badge.exclamationmark")
        } description: {
            Text("ui.library.login_message")
        } actions: {
            Button("ui.account.login_netease") { showsLogin = true }
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, minHeight: 240)
    }
}

/// AM 资料库那种行：强调色图标 + 标题 + 右箭头，分割线从文字起。
private struct LibraryOverviewRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 0) {
            Image(systemName: systemImage)
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(.primary)
                .frame(width: 22)
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .padding(.leading, 16)
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .frame(height: 53)
        .contentShape(.rect)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(.separator)
                .frame(height: 0.5)
                .padding(.leading, 38)
        }
    }
}
