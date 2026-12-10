#if os(iOS)
import Foundation
import OSLog

/// 从 Apple Music 曲库拿专辑动态封面（和 AM 里看到的是同一份素材）。
///
/// - 不需要 Apple ID 或订阅：用 music.apple.com 网页播放器自带的公开令牌
///   （JS bundle 里的 JWT，iss = AMPWebPlay），调 amp-api 的 catalog 接口。
/// - 流程：按「歌名 + 歌手」搜歌 → 从歌曲 url 里取专辑 id →
///   albums/{id}?extend=editorialVideo → 3:4 竖版（motionDetailTall / motionTallVideo3x4），
///   没有就用 1:1（motionSquareVideo1x1 / motionDetailSquare）。
/// - 返回 HLS master playlist，最高 2048×2732，AVPlayer 直接播。
/// - 非公开接口：苹果改了就会失效，失效时静默返回 nil，播放器退回网易云源 / 静态封面。
actor AppleMusicMotionArtwork {
    static let shared = AppleMusicMotionArtwork()

    struct Motion: Sendable, Equatable {
        let url: URL
        /// 宽 / 高。3:4 竖版是 0.75，方形是 1。
        let aspectRatio: Double
    }

    private static let logger = Logger(subsystem: "moye.Cantus", category: "AnimatedArtwork")
    private static let storefronts = ["cn", "us"]
    private static let tokenDefaultsKey = "AppleMusicMotionArtwork.token"

    private var token: (value: String, expiry: Date)?
    private var tokenTask: Task<String?, Never>?
    /// 按网易云歌曲 id 缓存匹配结果（含「没有」），一次启动内不重复查。
    private var cache: [Int: Motion?] = [:]

    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 10
        return URLSession(configuration: configuration)
    }()

    func motion(for song: Song) async -> Motion? {
        guard song.id > 0, song.musicSource == nil, !song.isPodcastProgram,
              let artist = song.artists.first?.name, !artist.isEmpty else { return nil }
        if let cached = cache[song.id] { return cached }

        var result: Motion?
        for storefront in Self.storefronts {
            if let found = await lookup(song: song, artist: artist, storefront: storefront) {
                result = found
                break
            }
            if Task.isCancelled { return nil }
        }
        cache.updateValue(result, forKey: song.id)
        Self.logger.notice("AM motion artwork for song \(song.id, privacy: .public): \(result != nil, privacy: .public)")
        return result
    }

    // MARK: - Lookup

    private func lookup(song: Song, artist: String, storefront: String) async -> Motion? {
        guard let albumID = await matchAlbumID(song: song, artist: artist, storefront: storefront) else {
            return nil
        }
        return await editorialMotion(albumID: albumID, storefront: storefront)
    }

    private func matchAlbumID(song: Song, artist: String, storefront: String) async -> String? {
        let term = "\(song.name) \(artist)"
        guard let json = await get(
            "/v1/catalog/\(storefront)/search",
            query: ["term": term, "types": "songs", "limit": "10"]
        ),
            let results = json["results"] as? [String: Any],
            let songs = (results["songs"] as? [String: Any])?["data"] as? [[String: Any]]
        else { return nil }

        let wantedTitle = Self.normalized(song.name)
        let wantedArtists = song.artists.map { Self.normalized($0.name) }
        let wantedAlbum = song.album.map { Self.normalized($0.name) }
        let wantedDuration = Double(song.durationMS) / 1000

        // 歌名必须对上、歌手至少一个对上；同名多版本时优先专辑名、再看时长。
        var best: (score: Int, albumID: String)?
        for item in songs {
            guard let attributes = item["attributes"] as? [String: Any],
                  let name = attributes["name"] as? String,
                  let artistName = attributes["artistName"] as? String,
                  let urlString = attributes["url"] as? String,
                  let albumID = Self.albumID(fromSongURL: urlString) else { continue }
            let title = Self.normalized(name)
            guard title == wantedTitle || Self.stripParentheses(title) == Self.stripParentheses(wantedTitle) else { continue }
            let candidateArtist = Self.normalized(artistName)
            guard wantedArtists.contains(where: { !$0.isEmpty && candidateArtist.contains($0) }) else { continue }

            var score = 0
            if title == wantedTitle { score += 2 }
            if let wantedAlbum, let albumName = attributes["albumName"] as? String,
               Self.normalized(albumName) == wantedAlbum { score += 4 }
            if let ms = attributes["durationInMillis"] as? Double, wantedDuration > 0,
               abs(ms / 1000 - wantedDuration) < 3 { score += 1 }
            if best == nil || score > best!.score { best = (score, albumID) }
        }
        return best?.albumID
    }

    private func editorialMotion(albumID: String, storefront: String) async -> Motion? {
        guard let json = await get(
            "/v1/catalog/\(storefront)/albums/\(albumID)",
            query: ["extend": "editorialVideo"]
        ),
            let data = (json["data"] as? [[String: Any]])?.first,
            let attributes = data["attributes"] as? [String: Any],
            let video = attributes["editorialVideo"] as? [String: Any]
        else { return nil }

        let candidates: [(key: String, aspect: Double)] = [
            ("motionDetailTall", 0.75),
            ("motionTallVideo3x4", 0.75),
            ("motionSquareVideo1x1", 1),
            ("motionDetailSquare", 1),
        ]
        for candidate in candidates {
            if let entry = video[candidate.key] as? [String: Any],
               let string = entry["video"] as? String,
               let url = URL(string: string) {
                return Motion(url: url, aspectRatio: candidate.aspect)
            }
        }
        return nil
    }

    // MARK: - Networking

    private func get(_ path: String, query: [String: String], retried: Bool = false) async -> [String: Any]? {
        guard let token = await currentToken() else { return nil }
        var components = URLComponents(string: "https://amp-api.music.apple.com\(path)")!
        components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = components.url else { return nil }
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("https://music.apple.com", forHTTPHeaderField: "Origin")
        request.setValue("https://music.apple.com/", forHTTPHeaderField: "Referer")
        do {
            let (data, response) = try await session.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 401 || status == 403 {
                // 令牌被换了：丢掉重抓一次。
                invalidateToken()
                return retried ? nil : await get(path, query: query, retried: true)
            }
            guard status == 200 else { return nil }
            return try JSONSerialization.jsonObject(with: data) as? [String: Any]
        } catch {
            return nil
        }
    }

    private func currentToken() async -> String? {
        if let token, token.expiry > Date().addingTimeInterval(3600) { return token.value }
        if let stored = UserDefaults.standard.string(forKey: Self.tokenDefaultsKey),
           let expiry = Self.expiry(of: stored), expiry > Date().addingTimeInterval(3600) {
            token = (stored, expiry)
            return stored
        }
        if let tokenTask { return await tokenTask.value }
        let task = Task { await Self.scrapeToken(session: session) }
        tokenTask = task
        let value = await task.value
        tokenTask = nil
        if let value, let expiry = Self.expiry(of: value) {
            token = (value, expiry)
            UserDefaults.standard.set(value, forKey: Self.tokenDefaultsKey)
        }
        return value
    }

    private func invalidateToken() {
        token = nil
        UserDefaults.standard.removeObject(forKey: Self.tokenDefaultsKey)
    }

    /// 打开 AM 网页版首页，找到 /assets/index~xxxx.js，从里面取 JWT。
    private static func scrapeToken(session: URLSession) async -> String? {
        let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
        func fetch(_ url: URL) async -> String? {
            var request = URLRequest(url: url)
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            guard let (data, _) = try? await session.data(for: request) else { return nil }
            return String(decoding: data, as: UTF8.self)
        }
        guard let html = await fetch(URL(string: "https://music.apple.com/us/browse")!) else { return nil }
        let scripts = matches(of: #"/assets/index[^"'\s]*\.js"#, in: html)
        for script in scripts {
            guard let url = URL(string: "https://music.apple.com\(script)"),
                  let js = await fetch(url) else { continue }
            for jwt in matches(of: #"eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"#, in: js) {
                if let expiry = expiry(of: jwt), expiry > Date() { return jwt }
            }
        }
        logger.error("AM web token not found")
        return nil
    }

    // MARK: - Helpers

    private static func matches(of pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).compactMap {
            Range($0.range, in: text).map { String(text[$0]) }
        }
    }

    private static func expiry(of jwt: String) -> Date? {
        let parts = jwt.split(separator: ".")
        guard parts.count == 3 else { return nil }
        var base64 = String(parts[1])
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        while base64.count % 4 != 0 { base64 += "=" }
        guard let data = Data(base64Encoded: base64),
              let payload = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp = payload["exp"] as? Double else { return nil }
        return Date(timeIntervalSince1970: exp)
    }

    /// https://music.apple.com/cn/album/<slug>/1633408719?i=1633408721 → 1633408719
    private static func albumID(fromSongURL string: String) -> String? {
        guard let url = URL(string: string) else { return nil }
        let parts = url.pathComponents
        guard let index = parts.firstIndex(of: "album"), parts.count > index + 1,
              let last = parts.last, last.allSatisfy(\.isNumber) else { return nil }
        return last
    }

    private static func normalized(_ string: String) -> String {
        string
            .folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .applyingTransform(.init("Traditional-Simplified"), reverse: false)?
            .filter { !$0.isWhitespace && !"'’‘\"“”·・.,，-–—!！?？".contains($0) }
            ?? string.lowercased()
    }

    /// 去掉括号里的附注（如「(Remastered)」），用于宽松匹配。
    private static func stripParentheses(_ string: String) -> String {
        string.replacingOccurrences(
            of: #"[\(（\[【].*?[\)）\]】]"#,
            with: "",
            options: .regularExpression
        )
    }
}
#endif
