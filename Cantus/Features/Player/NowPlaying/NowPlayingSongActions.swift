import SwiftUI

struct NowPlayingSongActions: View {
    @Environment(\.openMusicRoute) private var openMusicRoute
    @Environment(AppSettings.self) private var settings
    @Environment(LibraryStore.self) private var library
    @Environment(PlayerStore.self) private var player
    @Environment(ListenTogetherStore.self) private var listenTogether
    @Environment(FloatingLyricsController.self) private var floatingLyrics

    let song: Song
    var showsFavoriteButton = true

    @State private var presentedSheet: NowPlayingSongSheet?
    var body: some View {
        HStack(spacing: 14) {
            if showsFavoriteButton, song.id > 0, !song.isPodcastProgram {
                favoriteButton
            }
            songMenu
        }
        .sheet(item: $presentedSheet) { sheet in
            switch sheet {
            case .addToPlaylist(let selectedSong):
                AddToPlaylistSheet(song: selectedSong)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            case .comments(let selectedSong):
                SongCommentsSheet(song: selectedSong)
            case .songWiki(let selectedSong):
                SongWikiSheet(song: selectedSong)
            case .listenTogether:
                ListenTogetherView()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            case .sleepTimer:
                PlaybackSleepTimerSheet()
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            case .beatNetDebug:
                BeatNetDebugSheet()
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
            }
        }
    }
    private var favoriteButton: some View {
        Button {
            library.toggle(song: song)
        } label: {
            Image(
                systemName: library.contains(song: song)
                    ? "star.fill"
                    : "star"
            )
            // AM：裸星星，跟三个点并排，不要圆底。
            .font(.system(size: 20.5, weight: .regular))
            .foregroundStyle(.white)
            .contentTransition(.symbolEffect(.replace))
            .frame(width: 32, height: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            library.contains(song: song)
                ? L10n.string("ui.common.unfavorite")
                : L10n.string("ui.common.favorite")
        )
    }
    private var songMenu: some View {
        Menu {
            lyricsSourceMenu

            Divider()
            // 小窗（画中画歌词）从底栏挪进菜单，底栏中间让给隔空播放（AM）。
            Button {
                floatingLyrics.toggle()
            } label: {
                Label(
                    floatingLyrics.isActive
                        ? L10n.string("ui.floating_lyrics.close")
                        : L10n.string("ui.floating_lyrics.open"),
                    systemImage: floatingLyrics.isActive
                        ? "pip.exit"
                        : "pip.enter"
                )
            }
            .disabled(!floatingLyrics.isActive && !floatingLyrics.isPossible)
            Button {
                presentedSheet = .sleepTimer
            } label: {
                Label(
                    player.sleepTimer.isActive
                        ? L10n.string("ui.sleep_timer.active")
                        : L10n.string("ui.sleep_timer.title"),
                    systemImage: "timer"
                )
            }

            Divider()
            if let podcast = song.podcastMetadata {
                Button {
                    player.addToPlaybackQueue(song)
                } label: {
                    Label(
                        "ui.player.add_to_queue",
                        systemImage: "text.badge.plus"
                    )
                }
                if settings.isContentFeatureEnabled(.podcasts) {
                    Button {
                        openMusicRoute(
                            .podcast(podcast.podcastSummary)
                        )
                    } label: {
                        Label(
                            L10n.format("ui.podcasts.go_to", podcast.radioName),
                            systemImage: "mic"
                        )
                    }
                }
            } else if song.id > 0 {
                ControlGroup {
                    Button {
                        presentedSheet = .addToPlaylist(song)
                    } label: {
                        Label(
                            "ui.playlists.add_to",
                            systemImage: "plus.circle"
                        )
                    }
                    Menu {
                        NeteaseShareMenuContent(resource: .song(song))
                    } label: {
                        Label("ui.common.share", systemImage: "square.and.arrow.up")
                    }
                }
                Button {
                    presentedSheet = .comments(song)
                } label: {
                    Label(
                        "ui.comments.view",
                        systemImage: "bubble.left.and.bubble.right"
                    )
                }
                Button {
                    presentedSheet = .songWiki(song)
                } label: {
                    Label(
                        "ui.song.credits.title",
                        systemImage: "info.circle"
                    )
                }
                Button {
                    presentedSheet = .listenTogether
                } label: {
                    Label(
                        listenTogether.isInRoom
                            ? L10n.string("ui.listen_together.room")
                            : L10n.string("ui.listen_together.start"),
                        systemImage: "person.2.wave.2"
                    )
                }

                Divider()
                Button {
                    player.addToPlaybackQueue(song)
                } label: {
                    Label(
                        "ui.player.add_to_queue",
                        systemImage: "text.badge.plus"
                    )
                }

                Divider()
                if let album = song.album {
                    Button {
                        openMusicRoute(.album(album))
                    } label: {
                        Label(
                            L10n.format("ui.album.go_to", album.name),
                            systemImage: "music.note.list"
                        )
                    }
                }
                if let artist = song.artists.first, song.artists.count == 1 {
                    Button {
                        openMusicRoute(.artist(artist.id))
                    } label: {
                        Label(
                            L10n.format("ui.artist.go_to", artist.name),
                            systemImage: "music.microphone"
                        )
                    }
                } else if !song.artists.isEmpty {
                    Menu {
                        ForEach(song.artists) { artist in
                            Button {
                                openMusicRoute(.artist(artist.id))
                            } label: {
                                Text(artist.name)
                            }
                        }
                    } label: {
                        Label("ui.artist.go_to_generic", systemImage: "music.microphone")
                    }
                }
                if settings.beatNetDebugEnabled {
                    Divider()
                    Button {
                        presentedSheet = .beatNetDebug
                    } label: {
                        Label(
                            "ui.beatnet.debug.title",
                            systemImage: "waveform.path.ecg"
                        )
                    }
                }
            }
        } label: {
            // AM：裸的三个点，没有圆底；右缘离进度条末端约 6pt。
            Image(systemName: "ellipsis")
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 32, height: 44)
                .contentShape(.rect)
        }
        .tint(.white)
        .menuOrder(.fixed)
        .accessibilityLabel("ui.common.more")
    }

    private var lyricsSourceMenu: some View {
        Menu {
            Picker(
                "ui.settings.lyrics.content.default_source",
                selection: Binding(
                    get: { settings.lyricsSourcePreference },
                    set: { settings.lyricsSourcePreference = $0 }
                )
            ) {
                ForEach(LyricSourcePreference.allCases) { preference in
                    Text(preference.title).tag(preference)
                }
            }
        } label: {
            Label(
                "ui.settings.lyrics.content.default_source",
                systemImage: "text.quote"
            )
        }
        .accessibilityValue(settings.lyricsSourcePreference.title)
    }
}
private enum NowPlayingSongSheet: Identifiable {
    case addToPlaylist(Song)
    case comments(Song)
    case songWiki(Song)
    case listenTogether
    case sleepTimer
    case beatNetDebug
    var id: String {
        switch self {
        case .addToPlaylist(let song):
            "add-to-playlist-\(song.id)"
        case .comments(let song):
            "comments-\(song.id)"
        case .songWiki(let song):
            "song-wiki-\(song.id)"
        case .listenTogether:
            "listen-together"
        case .sleepTimer:
            "sleep-timer"
        case .beatNetDebug:
            "beatnet-debug"
        }
    }
}
