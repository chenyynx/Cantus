import Foundation

struct LibraryContentSnapshot: Codable {
    static let cacheKey = "library.v1"

    let profile: AccountProfile
    let accountDetail: AccountDetail?
    let favoriteSongs: [Song]
    let favoriteSongIDs: [Int]
    let hasLoadedFavoriteSongs: Bool?
    let favoriteSongsNextOffset: Int
    let favoritePlaylists: [Playlist]
    let favoriteAlbums: [Album]
    let favoriteArtists: [Artist]
    let subscribedPodcasts: [Podcast]
    let subscribedPodcastTotalCount: Int
    let subscribedPodcastsNextOffset: Int
    let hasMoreSubscribedPodcasts: Bool
    let recentSongs: [Song]
    let likedPlaylistID: Int?
    /// 「我喜欢的音乐」本身（音乐库歌单宫格第一张卡要用封面和数字）。
    var likedPlaylist: Playlist? = nil
}
