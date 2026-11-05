import Foundation
import OSLog

public final class MangaDexAPIClient: @unchecked Sendable {
    public static let shared = MangaDexAPIClient()

    private let session: URLSession
    private let rateLimiter: RateLimiter
    private let decoder: JSONDecoder
    private let logger = Logger(subsystem: "com.mangabar.app", category: "APIClient")
    private let userAgent = "MangaBar/1.0 (macOS; Native)"

    public init(session: URLSession = .shared, rateLimiter: RateLimiter = RateLimiter()) {
        self.session = session
        self.rateLimiter = rateLimiter
        self.decoder = JSONDecoder()
    }

    public func searchManga(
        query: String? = nil,
        limit: Int = 20,
        offset: Int = 0,
        includedTags: [String] = [],
        excludedTags: [String] = [],
        authors: [String] = [],
        artists: [String] = [],
        contentRatings: [String] = ["safe", "suggestive"],
        languages: [String] = ["en"],
        sortOrder: [String: String] = ["latestUploadedChapter": "desc"]
    ) async throws -> [Manga] {
        let endpoint = APIEndpoint.searchManga(
            title: query,
            limit: limit,
            offset: offset,
            includedTags: includedTags,
            excludedTags: excludedTags,
            authors: authors,
            artists: artists,
            contentRatings: contentRatings,
            languages: languages,
            sortOrder: sortOrder
        )

        let response: MangaDexListResponse<MangaAttributesDTO> = try await performRequest(endpoint: endpoint)
        return response.data.map { $0.toDomain() }
    }

    public func getMangaDetails(id: String) async throws -> Manga {
        let endpoint = APIEndpoint.mangaDetails(id: id)
        let response: MangaDexEntityResponse<MangaAttributesDTO> = try await performRequest(endpoint: endpoint)
        return response.data.toDomain()
    }

    public func getMangaFeed(
        mangaId: String,
        limit: Int = 100,
        offset: Int = 0,
        languages: [String] = ["en"],
        order: [String: String] = ["chapter": "desc"]
    ) async throws -> [Chapter] {
        let endpoint = APIEndpoint.mangaFeed(
            mangaId: mangaId,
            limit: limit,
            offset: offset,
            languages: languages,
            order: order
        )
        let response: MangaDexListResponse<ChapterAttributesDTO> = try await performRequest(endpoint: endpoint)
        return response.data.map { $0.toDomain(mangaId: mangaId) }
    }

    public func getChapterDetails(id: String) async throws -> Chapter {
        let endpoint = APIEndpoint.chapterDetails(id: id)
        let response: MangaDexEntityResponse<ChapterAttributesDTO> = try await performRequest(endpoint: endpoint)
        return response.data.toDomain(mangaId: "")
    }

    public func getAtHomeServer(chapterId: String) async throws -> AtHomeServerResponse {
        let endpoint = APIEndpoint.atHomeServer(chapterId: chapterId)
        return try await performRequest(endpoint: endpoint)
    }

    public func getChapterPages(chapterId: String, dataSaver: Bool = false) async throws -> [ChapterPage] {
        let serverInfo = try await getAtHomeServer(chapterId: chapterId)
        let baseUrl = serverInfo.baseUrl
        let hash = serverInfo.chapter.hash
        let filenames = dataSaver ? serverInfo.chapter.dataSaver : serverInfo.chapter.data
        let qualityFolder = dataSaver ? "data-saver" : "data"

        return filenames.enumerated().compactMap { index, filename in
            let pageNum = index + 1
            guard let url = URL(string: "\(baseUrl)/\(qualityFolder)/\(hash)/\(filename)") else {
                return nil
            }
            // Fallback to high quality or saver if available
            let fallbackURL: URL?
            if dataSaver {
                fallbackURL = URL(string: "\(baseUrl)/data/\(hash)/\(filename)")
            } else {
                fallbackURL = URL(string: "\(baseUrl)/data-saver/\(hash)/\(filename)")
            }
            return ChapterPage(pageNumber: pageNum, url: url, fallbackURL: fallbackURL)
        }
    }

    // MARK: - Core Networking

    private func performRequest<T: Decodable & Sendable>(
        endpoint: APIEndpoint,
        retryCount: Int = 0
    ) async throws -> T {
        guard let url = endpoint.makeURL() else {
            throw APIError.invalidURL
        }

        await rateLimiter.waitIfNeeded()

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 20

        do {
            let (data, response) = try await session.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                throw APIError.invalidResponse
            }

            if httpResponse.statusCode == 429 {
                let retryAfterSec = httpResponse.value(forHTTPHeaderField: "Retry-After").flatMap { Double($0) }
                await rateLimiter.recordRateLimitHit(retryAfter: retryAfterSec)

                if retryCount < 2 {
                    logger.warning("Rate limit hit (429). Retrying after backoff...")
                    return try await performRequest(endpoint: endpoint, retryCount: retryCount + 1)
                } else {
                    throw APIError.rateLimited(retryAfter: retryAfterSec)
                }
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                let message = String(data: data, encoding: .utf8)
                throw APIError.httpError(statusCode: httpResponse.statusCode, message: message)
            }

            do {
                return try decoder.decode(T.self, from: data)
            } catch {
                logger.error("JSON decode error: \(error.localizedDescription)")
                throw APIError.decodingError(error.localizedDescription)
            }
        } catch let apiError as APIError {
            throw apiError
        } catch {
            logger.error("Network error: \(error.localizedDescription)")
            throw APIError.networkError(error.localizedDescription)
        }
    }
}
