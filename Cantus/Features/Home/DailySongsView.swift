import SwiftUI

/// 「每日推荐」详情页，和歌单详情同一套版式（MusicCollectionDetailLayoutView + 同款歌曲列表）：
/// 封面用第一首歌的专辑图（背景取色、模糊底图也跟歌单一样从封面来），
/// 下方标题 / 副标题 / 信息行，再是「随机 · 播放 · 换一批」三个按钮。
/// 每日推荐没有真实歌单可收藏，所以歌单页的「+」换成「换一批」。
struct DailySongsView: View {
    @Environment(NeteaseAPI.self) private var api
    @Environment(PlayerStore.self) private var player
    @Environment(\.colorScheme) private var colorScheme

    @State private var songs: [Song] = []
    @State private var phase: LoadingPhase = .loading
    @State private var reloadToken = 0
    @State private var isRefreshing = false
    @State private var refreshErrorMessage: String?
    @State private var searchQuery = ""
    @State private var artworkPalette: ArtworkDetailPalette?
    @State private var blurredBackdropImage: CGImage?

    /// 每日推荐不是网易云歌单，播放来源用一个固定的占位 ID。
    static let sourceID = -20_240_601

    var body: some View {
        MusicCollectionDetailLayoutView(
            palette: resolvedPalette,
            blurredBackdropImage: blurredBackdropImage,
            onRefresh: { await load() }
        ) {
            DailySongsHero(
                artworkURL: artworkURL,
                songCount: songs.count,
                isRefreshing: isRefreshing,
                isEmpty: songs.isEmpty,
                onPlayAll: playAll,
                onRefresh: { Task { await refresh() } }
            )
        } tracks: {
            MusicCollectionTrackContent(
                tracks: songs,
                searchQuery: searchQuery,
                sourceID: Self.sourceID,
                loadingTitle: L10n.string("ui.home.daily_songs.loading"),
                isLoading: phase == .loading && songs.isEmpty,
                failureMessage: failureMessage,
                onRetry: { reloadToken += 1 }
            )
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $searchQuery,
            placement: .navigationBarDrawer(displayMode: .automatic),
            prompt: Text("ui.playlists.search_prompt")
        )
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(resolvedPalette.colorScheme, for: .navigationBar, .tabBar)
        .environment(\.colorScheme, resolvedPalette.colorScheme)
        .task(id: artworkURL) {
            let assets = await ArtworkAccentColorProvider.shared.detailAssets(
                for: artworkURL,
                fallbackPrefersDarkAppearance: colorScheme == .dark
            )
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                artworkPalette = assets.palette
                blurredBackdropImage = assets.blurredBackdropImage
            }
        }
        .task(id: reloadToken) {
            guard phase != .loaded else { return }
            await load()
        }
        .alert(
            "ui.home.daily_songs.refresh_failed",
            isPresented: Binding(
                get: { refreshErrorMessage != nil },
                set: { if !$0 { refreshErrorMessage = nil } }
            )
        ) {
            Button("ui.common.ok", role: .cancel) { refreshErrorMessage = nil }
        } message: {
            Text(refreshErrorMessage ?? L10n.string("ui.error.try_again_later"))
        }
    }

    private var artworkURL: URL? {
        songs.first?.album?.artworkURL
    }

    private var resolvedPalette: ArtworkDetailPalette {
        artworkPalette ?? .fallback(prefersDarkAppearance: colorScheme == .dark)
    }

    private var failureMessage: String? {
        if case .failed(let message) = phase, songs.isEmpty { return message }
        return nil
    }

    private func playAll(shuffled: Bool) async {
        guard !songs.isEmpty else { return }
        await player.playAll(shuffled ? songs.shuffled() : songs, sourceID: Self.sourceID)
    }

    private func load() async {
        if songs.isEmpty { phase = .loading }
        do {
            songs = try await api.dailySongs()
            phase = .loaded
        } catch is CancellationError {
            return
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }

    private func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let refreshedSongs = try await api.dailySongs(afresh: true)
            try Task.checkCancellation()
            songs = refreshedSongs
        } catch is CancellationError {
            return
        } catch {
            refreshErrorMessage = error.localizedDescription
        }
    }
}

private struct DailySongsHero: View {
    let artworkURL: URL?
    let songCount: Int
    let isRefreshing: Bool
    let isEmpty: Bool
    let onPlayAll: (Bool) async -> Void
    let onRefresh: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.musicCollectionDetailMetrics) private var detailMetrics

    var body: some View {
        VStack(spacing: 0) {
            ArtworkImage(url: artworkURL, cornerRadius: 12)
                .containerRelativeFrame(.horizontal) { width, _ in
                    min(width * 0.68, 300)
                }
                .shadow(color: .black.opacity(0.18), radius: 18, y: 10)

            Text("ui.home.action.daily_songs")
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .padding(.top, 24)
                .padding(.horizontal, 24)

            Text(verbatim: "Cantus")
                .font(.title3)
                .lineLimit(1)
                .padding(.top, 8)

            Text(metadataText)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.top, 7)

            actions
                .padding(.top, 17)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 26)
        .padding(.bottom, 22)
    }

    private var metadataText: String {
        songCount > 0
            ? L10n.format("ui.common.song_count", songCount) + " · " + L10n.string("ui.home.daily_songs.updates_daily")
            : L10n.string("ui.home.daily_songs.updates_daily")
    }

    private var actions: some View {
        GlassEffectContainer(spacing: 14) {
            HStack(spacing: 14) {
                Button {
                    Task { await onPlayAll(true) }
                } label: {
                    Image(systemName: "shuffle")
                        .font(.title2.weight(.semibold))
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .disabled(isEmpty)
                .accessibilityLabel("ui.player.shuffle")

                Button {
                    Task { await onPlayAll(false) }
                } label: {
                    Label("ui.common.play", systemImage: "play.fill")
                        .font(.title3.weight(.bold))
                        .frame(minWidth: 116, minHeight: 30)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .tint(colorScheme == .dark ? .white : .black)
                .foregroundStyle(colorScheme == .dark ? .black : .white)
                .disabled(isEmpty)

                Button(action: onRefresh) {
                    Group {
                        if isRefreshing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.title2.weight(.semibold))
                        }
                    }
                    .frame(width: 30, height: 30)
                }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .disabled(isRefreshing)
                .accessibilityLabel(
                    isRefreshing
                        ? L10n.string("ui.home.daily_songs.refreshing_accessibility")
                        : L10n.string("ui.home.daily_songs.refresh_accessibility")
                )
                .accessibilityHint("ui.home.daily_songs.refresh_hint")
            }
        }
    }
}
