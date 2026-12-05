import SwiftUI

struct HomeRecommendationSectionView: View {
    @Environment(PlayerStore.self) private var player

    let section: HomeRecommendationSection

    var body: some View {
        switch section.content {
        case .playlists(let playlists):
            playlistSection(playlists)
        case .songs(let songs):
            songSection(songs)
        case .podcastPrograms(let programs):
            podcastSection(programs)
        }
    }

    private func playlistSection(
        _ playlists: [Playlist]
    ) -> some View {
        HomeMediaStrip(title: section.title) {
            ForEach(playlists) { playlist in
                let route = playlistRoute(for: playlist)
                NavigationLink(value: route) {
                    HomePlaylistCard(playlist: playlist)
                }
                .buttonStyle(.plain)
                .musicMatchedTransitionSource(for: route)
            }
        }
    }

    private func songSection(
        _ songs: [Song]
    ) -> some View {
        HomeSectionHeader(
            title: section.title,
            playAll: {
                Task { await player.playAll(songs) }
            }
        ) {
            HomePagedList(items: songs) { song, isLast in
                Button {
                    Task { await player.play(song, in: songs) }
                } label: {
                    HomePagedListRow(
                        title: song.name,
                        subtitle: song.artistText,
                        artworkURL: song.album?.artworkURL,
                        showsSeparator: !isLast
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func podcastSection(
        _ programs: [PodcastProgram]
    ) -> some View {
        HomeSectionHeader(title: section.title) {
            HomePagedList(items: programs) { program, isLast in
                NavigationLink(
                    value: MusicRoute.podcastProgram(program)
                ) {
                    HomePagedListRow(
                        title: program.name,
                        subtitle: program.radio.name,
                        artworkURL: program.artworkURL,
                        showsSeparator: !isLast
                    )
                }
                .buttonStyle(.plain)
                .musicMatchedTransitionSource(
                    for: MusicRoute.podcastProgram(program)
                )
            }
        }
    }

    private func playlistRoute(for playlist: Playlist) -> MusicRoute {
        section.slot == .charts
            ? .toplist(playlist)
            : .playlist(playlist)
    }
}

private struct HomeMediaStrip<Content: View>: View {
    @Environment(\.musicShelfLayout) private var layout
    let title: String
    var playAll: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: AMRadioMetrics.sectionTitleToContent) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 19, weight: .bold))   // AM 分区标题：大写高 13.3pt ≈ 19pt Bold

                Spacer()

                if let playAll {
                    Button(action: playAll) {
                        Label("ui.common.play_all", systemImage: "play.fill")
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel(L10n.format("ui.common.play_named", title))
                }
            }
            .padding(.horizontal, layout.horizontalPadding)

            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: AMRadioMetrics.tileSpacing) {
                    content()
                }
            }
            .contentMargins(.horizontal, layout.horizontalPadding, for: .scrollContent)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()   // 方块阴影 σ11 不被裁掉
        }
    }
}

/// 只有分区标题，内容自己排（分页列表用）。
private struct HomeSectionHeader<Content: View>: View {
    @Environment(\.musicShelfLayout) private var layout
    let title: String
    var playAll: (() -> Void)?
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: AMRadioMetrics.sectionTitleToContent) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 19, weight: .bold))
                Spacer()
                if let playAll {
                    Button(action: playAll) {
                        Label("ui.common.play_all", systemImage: "play.fill")
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.circle)
                    .accessibilityLabel(L10n.format("ui.common.play_named", title))
                }
            }
            .padding(.horizontal, layout.horizontalPadding)
            content()
        }
    }
}

private struct HomeSongCard: View {
    @Environment(\.musicShelfLayout) private var layout
    let song: Song

    var body: some View {
        MediaCardView(
            title: song.name,
            subtitle: song.artistText,
            artworkURL: song.album?.artworkURL,
            artworkSize: layout.artworkSize(compact: 154)
        )
        .frame(width: layout.artworkSize(compact: 154))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

private struct HomePodcastProgramCard: View {
    @Environment(\.musicShelfLayout) private var layout
    let program: PodcastProgram

    var body: some View {
        MediaCardView(
            title: program.name,
            subtitle: program.radio.name,
            artworkURL: program.artworkURL,
            artworkSize: layout.artworkSize(compact: 154)
        )
        .frame(width: layout.artworkSize(compact: 154))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
