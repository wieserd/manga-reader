import Foundation

public enum APIEndpoint: Sendable {
    case searchManga(
        title: String?,
        limit: Int,
        offset: Int,
        includedTags: [String] = [],
        excludedTags: [String] = [],
        authors: [String] = [],
        artists: [String] = [],
        contentRatings: [String] = ["safe", "suggestive"],
        languages: [String] = ["en"],
        sortOrder: [String: String] = ["latestUploadedChapter": "desc"]
    )
    case mangaDetails(id: String)
    case mangaFeed(
        mangaId: String,
        limit: Int = 100,
        offset: Int = 0,
        languages: [String] = ["en"],
        order: [String: String] = ["chapter": "desc"]
    )
    case chapterDetails(id: String)
    case atHomeServer(chapterId: String)
    case tags

    public var path: String {
        switch self {
        case .searchManga:
            return "/manga"
        case .mangaDetails(let id):
            return "/manga/\(id)"
        case .mangaFeed(let mangaId, _, _, _, _):
            return "/manga/\(mangaId)/feed"
        case .chapterDetails(let id):
            return "/chapter/\(id)"
        case .atHomeServer(let chapterId):
            return "/at-home/server/\(chapterId)"
        case .tags:
            return "/manga/tag"
        }
    }

    public var queryItems: [URLQueryItem] {
        var items: [URLQueryItem] = []

        switch self {
        case .searchManga(let title, let limit, let offset, let includedTags, let excludedTags, let authors, let artists, let contentRatings, let languages, let sortOrder):
            items.append(URLQueryItem(name: "limit", value: "\(limit)"))
            items.append(URLQueryItem(name: "offset", value: "\(offset)"))
            
            if let title = title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                items.append(URLQueryItem(name: "title", value: title))
            }

            for tag in includedTags {
                items.append(URLQueryItem(name: "includedTags[]", value: tag))
            }
            for tag in excludedTags {
                items.append(URLQueryItem(name: "excludedTags[]", value: tag))
            }
            for author in authors {
                items.append(URLQueryItem(name: "authors[]", value: author))
            }
            for artist in artists {
                items.append(URLQueryItem(name: "artists[]", value: artist))
            }
            for rating in contentRatings {
                items.append(URLQueryItem(name: "contentRating[]", value: rating))
            }
            for lang in languages {
                items.append(URLQueryItem(name: "availableTranslatedLanguage[]", value: lang))
            }
            for (key, order) in sortOrder {
                items.append(URLQueryItem(name: "order[\(key)]", value: order))
            }

            // Always include relationships for rich data
            items.append(URLQueryItem(name: "includes[]", value: "cover_art"))
            items.append(URLQueryItem(name: "includes[]", value: "author"))
            items.append(URLQueryItem(name: "includes[]", value: "artist"))

        case .mangaDetails:
            items.append(URLQueryItem(name: "includes[]", value: "cover_art"))
            items.append(URLQueryItem(name: "includes[]", value: "author"))
            items.append(URLQueryItem(name: "includes[]", value: "artist"))

        case .mangaFeed(_, let limit, let offset, let languages, let order):
            items.append(URLQueryItem(name: "limit", value: "\(limit)"))
            items.append(URLQueryItem(name: "offset", value: "\(offset)"))
            for lang in languages {
                items.append(URLQueryItem(name: "translatedLanguage[]", value: lang))
            }
            for (key, val) in order {
                items.append(URLQueryItem(name: "order[\(key)]", value: val))
            }
            items.append(URLQueryItem(name: "includes[]", value: "scanlation_group"))
            items.append(URLQueryItem(name: "contentRating[]", value: "safe"))
            items.append(URLQueryItem(name: "contentRating[]", value: "suggestive"))
            items.append(URLQueryItem(name: "contentRating[]", value: "erotica"))

        case .chapterDetails:
            items.append(URLQueryItem(name: "includes[]", value: "scanlation_group"))

        case .atHomeServer:
            break

        case .tags:
            break
        }

        return items
    }

    public func makeURL(baseURL: URL = URL(string: "https://api.mangadex.org")!) -> URL? {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: true)
        let qItems = self.queryItems
        if !qItems.isEmpty {
            components?.queryItems = qItems
        }
        return components?.url
    }
}
