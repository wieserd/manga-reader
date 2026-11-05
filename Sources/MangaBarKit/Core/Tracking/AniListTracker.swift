import Foundation
import OSLog

public struct AniListUser: Codable, Sendable {
    public let id: Int
    public let name: String
    public let avatarUrl: String?
}

@MainActor
public final class AniListTracker: ObservableObject {
    public static let shared = AniListTracker()

    @Published public private(set) var isAuthenticated: Bool = false
    @Published public private(set) var currentUser: AniListUser?
    @Published public private(set) var isScrobbling: Bool = false
    @Published public var autoScrobbleEnabled: Bool = true {
        didSet {
            UserDefaults.standard.set(autoScrobbleEnabled, forKey: "anilist_auto_scrobble")
        }
    }

    private let keychain = KeychainManager.shared
    private let tokenKey = "anilist_access_token"
    private let graphQLEndpoint = URL(string: "https://graphql.anilist.co")!
    private let logger = Logger(subsystem: "com.mangabar.app", category: "AniListTracker")

    // Cache of manga title -> AniList mediaId
    private var mediaIdCache: [String: Int] = [:]

    public init() {
        self.autoScrobbleEnabled = UserDefaults.standard.object(forKey: "anilist_auto_scrobble") as? Bool ?? true
        checkAuth()
    }

    private func checkAuth() {
        if let token = keychain.get(account: tokenKey), !token.isEmpty {
            self.isAuthenticated = true
            Task {
                await fetchCurrentUser()
            }
        } else {
            self.isAuthenticated = false
            self.currentUser = nil
        }
    }

    public func login(token: String) async -> Bool {
        guard !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
        let cleanToken = token.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = keychain.save(token: cleanToken, for: tokenKey)
        self.isAuthenticated = true

        let user = await fetchCurrentUser()
        if user != nil {
            return true
        } else {
            logout()
            return false
        }
    }

    public func logout() {
        keychain.delete(account: tokenKey)
        self.isAuthenticated = false
        self.currentUser = nil
    }

    @discardableResult
    public func fetchCurrentUser() async -> AniListUser? {
        guard let token = keychain.get(account: tokenKey) else { return nil }

        let query = """
        query {
            Viewer {
                id
                name
                avatar {
                    medium
                }
            }
        }
        """

        do {
            let data = try await performGraphQL(query: query, variables: [:], token: token)
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataDict = json["data"] as? [String: Any],
                  let viewer = dataDict["Viewer"] as? [String: Any],
                  let id = viewer["id"] as? Int,
                  let name = viewer["name"] as? String else {
                return nil
            }

            let avatarDict = viewer["avatar"] as? [String: Any]
            let avatarUrl = avatarDict?["medium"] as? String
            let user = AniListUser(id: id, name: name, avatarUrl: avatarUrl)

            self.currentUser = user
            return user
        } catch {
            logger.error("Failed to fetch AniList viewer: \(error.localizedDescription)")
            return nil
        }
    }

    public func scrobble(mangaTitle: String, chapterNumberString: String?) async {
        guard autoScrobbleEnabled, isAuthenticated,
              let chNumStr = chapterNumberString,
              let chNum = Int(chNumStr.components(separatedBy: ".").first ?? chNumStr) else { return }

        guard let token = keychain.get(account: tokenKey) else { return }

        isScrobbling = true
        defer { isScrobbling = false }

        do {
            // 1. Resolve Media ID
            let mediaId: Int
            if let cachedId = mediaIdCache[mangaTitle.lowercased()] {
                mediaId = cachedId
            } else {
                guard let foundId = try await searchMangaId(title: mangaTitle, token: token) else {
                    logger.warning("AniList search found no media matching '\(mangaTitle)'")
                    return
                }
                mediaId = foundId
                mediaIdCache[mangaTitle.lowercased()] = foundId
            }

            // 2. Update Progress Mutation
            let mutation = """
            mutation ($mediaId: Int, $progress: Int, $status: MediaListStatus) {
                SaveMediaListEntry(mediaId: $mediaId, progress: $progress, status: $status) {
                    id
                    progress
                    status
                }
            }
            """

            let variables: [String: Any] = [
                "mediaId": mediaId,
                "progress": chNum,
                "status": "CURRENT"
            ]

            _ = try await performGraphQL(query: mutation, variables: variables, token: token)
            logger.info("Successfully scrobbled '\(mangaTitle)' Ch. \(chNum) to AniList")
        } catch {
            logger.error("Failed to scrobble to AniList: \(error.localizedDescription)")
        }
    }

    private func searchMangaId(title: String, token: String) async throws -> Int? {
        let query = """
        query ($search: String) {
            Media(search: $search, type: MANGA) {
                id
                title {
                    romaji
                    english
                }
            }
        }
        """

        let data = try await performGraphQL(query: query, variables: ["search": title], token: token)
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataDict = json["data"] as? [String: Any],
              let media = dataDict["Media"] as? [String: Any],
              let id = media["id"] as? Int else {
            return nil
        }
        return id
    }

    private func performGraphQL(query: String, variables: [String: Any], token: String) async throws -> Data {
        var request = URLRequest(url: graphQLEndpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let body: [String: Any] = [
            "query": query,
            "variables": variables
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
        }
        return data
    }
}
