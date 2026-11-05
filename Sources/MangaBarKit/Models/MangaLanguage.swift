import Foundation

public struct MangaLanguage: Identifiable, Hashable, Sendable {
    public let code: String
    public let name: String
    public let flag: String

    public var id: String { code }

    public init(code: String, name: String, flag: String) {
        self.code = code
        self.name = name
        self.flag = flag
    }

    public static let supportedLanguages: [MangaLanguage] = [
        MangaLanguage(code: "en", name: "English", flag: "🇬🇧"),
        MangaLanguage(code: "ja", name: "Japanese", flag: "🇯🇵"),
        MangaLanguage(code: "de", name: "German", flag: "🇩🇪"),
        MangaLanguage(code: "es", name: "Spanish (ES)", flag: "🇪🇸"),
        MangaLanguage(code: "es-la", name: "Spanish (LATAM)", flag: "🇲🇽"),
        MangaLanguage(code: "fr", name: "French", flag: "🇫🇷"),
        MangaLanguage(code: "pt-br", name: "Portuguese (BR)", flag: "🇧🇷"),
        MangaLanguage(code: "it", name: "Italian", flag: "🇮🇹"),
        MangaLanguage(code: "ru", name: "Russian", flag: "🇷🇺"),
        MangaLanguage(code: "id", name: "Indonesian", flag: "🇮🇩"),
        MangaLanguage(code: "vi", name: "Vietnamese", flag: "🇻🇳"),
        MangaLanguage(code: "zh", name: "Chinese (Simp.)", flag: "🇨🇳"),
        MangaLanguage(code: "zh-hk", name: "Chinese (Trad.)", flag: "🇭🇰"),
        MangaLanguage(code: "ko", name: "Korean", flag: "🇰🇷"),
        MangaLanguage(code: "pl", name: "Polish", flag: "🇵🇱"),
        MangaLanguage(code: "tr", name: "Turkish", flag: "🇹🇷"),
        MangaLanguage(code: "ar", name: "Arabic", flag: "🇸🇦")
    ]

    public static func language(for code: String?) -> MangaLanguage? {
        guard let code = code else { return nil }
        return supportedLanguages.first { $0.code == code }
    }
}
