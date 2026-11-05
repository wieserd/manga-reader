import Foundation

// MARK: - Generic Envelopes

public struct MangaDexEntityResponse<T: Decodable & Sendable>: Decodable, Sendable {
    public let result: String
    public let response: String?
    public let data: MangaDexData<T>
}

public struct MangaDexListResponse<T: Decodable & Sendable>: Decodable, Sendable {
    public let result: String
    public let response: String?
    public let data: [MangaDexData<T>]
    public let limit: Int?
    public let offset: Int?
    public let total: Int?
}

public struct MangaDexData<T: Decodable & Sendable>: Decodable, Sendable {
    public let id: String
    public let type: String
    public let attributes: T
    public let relationships: [MangaDexRelationship]?
}

public struct MangaDexRelationship: Decodable, Sendable {
    public let id: String
    public let type: String
    public let related: String?
    public let attributes: MangaDexRelationshipAttributes?
}

public struct MangaDexRelationshipAttributes: Decodable, Sendable {
    public let name: String?
    public let fileName: String?
    public let username: String?
}

// MARK: - Manga Attributes

public struct MangaAttributesDTO: Decodable, Sendable {
    public let title: [String: String]?
    public let altTitles: [[String: String]]?
    public let description: [String: String]?
    public let isLocked: Bool?
    public let originalLanguage: String?
    public let lastVolume: String?
    public let lastChapter: String?
    public let publicationDemographic: String?
    public let status: String?
    public let year: Int?
    public let contentRating: String?
    public let tags: [MangaDexTagData]?
    public let state: String?
    public let createdAt: String?
    public let updatedAt: String?
    public let latestUploadedChapter: String?
}

public struct MangaDexTagData: Decodable, Sendable {
    public let id: String
    public let type: String
    public let attributes: TagAttributesDTO
}

public struct TagAttributesDTO: Decodable, Sendable {
    public let name: [String: String]?
    public let group: String?
}

// MARK: - Chapter Attributes

public struct ChapterAttributesDTO: Decodable, Sendable {
    public let volume: String?
    public let chapter: String?
    public let title: String?
    public let translatedLanguage: String?
    public let externalUrl: String?
    public let publishAt: String?
    public let readableAt: String?
    public let createdAt: String?
    public let updatedAt: String?
    public let pages: Int?
    public let version: Int?
}

// MARK: - MangaDex@Home Server Response

public struct AtHomeServerResponse: Decodable, Sendable {
    public let result: String
    public let baseUrl: String
    public let chapter: AtHomeChapterData
}

public struct AtHomeChapterData: Decodable, Sendable {
    public let hash: String
    public let data: [String]
    public let dataSaver: [String]
}

// MARK: - Cover Art Attributes

public struct CoverArtAttributesDTO: Decodable, Sendable {
    public let volume: String?
    public let fileName: String?
    public let description: String?
    public let locale: String?
    public let createdAt: String?
    public let updatedAt: String?
    public let version: Int?
}

// MARK: - Extensions & Mappers

extension MangaDexData where T == MangaAttributesDTO {
    public func toDomain() -> Manga {
        let titleString = attributes.title?["en"]
            ?? attributes.title?["ja-ro"]
            ?? attributes.title?["ja"]
            ?? attributes.title?.values.first
            ?? "Unknown Title"

        var altTitleStrings: [String] = []
        if let altTitles = attributes.altTitles {
            for dict in altTitles {
                for (_, val) in dict {
                    if !val.isEmpty && !altTitleStrings.contains(val) {
                        altTitleStrings.append(val)
                    }
                }
            }
        }

        let descString = attributes.description?["en"]
            ?? attributes.description?.values.first
            ?? ""

        var authorId: String?
        var authorName: String?
        var artistId: String?
        var artistName: String?
        var coverFileName: String?

        if let relationships = relationships {
            for rel in relationships {
                if rel.type == "author" {
                    authorId = rel.id
                    if let name = rel.attributes?.name { authorName = name }
                } else if rel.type == "artist" {
                    artistId = rel.id
                    if let name = rel.attributes?.name { artistName = name }
                } else if rel.type == "cover_art", let file = rel.attributes?.fileName {
                    coverFileName = file
                }
            }
        }

        let domainTags: [MangaTag] = attributes.tags?.compactMap { tagData in
            let tagName = tagData.attributes.name?["en"] ?? tagData.attributes.name?.values.first ?? "Unknown"
            return MangaTag(id: tagData.id, name: tagName, group: tagData.attributes.group ?? "general")
        } ?? []

        var coverURL: URL?
        if let coverFileName = coverFileName {
            coverURL = URL(string: "https://uploads.mangadex.org/covers/\(id)/\(coverFileName).512.jpg")
                ?? URL(string: "https://uploads.mangadex.org/covers/\(id)/\(coverFileName)")
        }

        let dateFormatter = ISO8601DateFormatter()
        let updatedDate = attributes.updatedAt.flatMap { dateFormatter.date(from: $0) }

        return Manga(
            id: id,
            title: titleString,
            alternativeTitles: altTitleStrings,
            description: descString,
            coverFileName: coverFileName,
            coverURL: coverURL,
            authorId: authorId,
            author: authorName,
            artistId: artistId,
            artist: artistName,
            status: attributes.status,
            contentRating: attributes.contentRating,
            originalLanguage: attributes.originalLanguage,
            publicationDemographic: attributes.publicationDemographic,
            year: attributes.year,
            tags: domainTags,
            lastUpdated: updatedDate
        )
    }
}

extension MangaDexData where T == ChapterAttributesDTO {
    public func toDomain(mangaId: String) -> Chapter {
        var groupName: String?
        if let relationships = relationships {
            for rel in relationships {
                if rel.type == "scanlation_group", let name = rel.attributes?.name {
                    groupName = name
                }
            }
        }

        let dateFormatter = ISO8601DateFormatter()
        let publishDate = attributes.publishAt.flatMap { dateFormatter.date(from: $0) }

        return Chapter(
            id: id,
            mangaId: mangaId,
            chapterNumber: attributes.chapter,
            volume: attributes.volume,
            title: attributes.title,
            language: attributes.translatedLanguage,
            scanlationGroup: groupName,
            publishedAt: publishDate,
            pagesCount: attributes.pages ?? 0,
            externalUrl: attributes.externalUrl
        )
    }
}
