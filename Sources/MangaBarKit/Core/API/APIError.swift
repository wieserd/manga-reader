import Foundation

public enum APIError: LocalizedError, Sendable {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int, message: String?)
    case rateLimited(retryAfter: TimeInterval?)
    case decodingError(String)
    case networkError(String)
    case serverUnavailable
    case unauthorized

    public var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL requested."
        case .invalidResponse:
            return "Received an invalid response from the server."
        case .httpError(let code, let msg):
            return "Server returned error \(code): \(msg ?? "No details provided")."
        case .rateLimited(let retry):
            if let retry = retry {
                return "MangaDex rate limit reached. Please wait \(Int(retry)) seconds."
            }
            return "MangaDex rate limit reached. Please slow down."
        case .decodingError(let msg):
            return "Failed to parse data: \(msg)"
        case .networkError(let msg):
            return "Network connection issue: \(msg)"
        case .serverUnavailable:
            return "MangaDex server is currently unavailable. Please try again later."
        case .unauthorized:
            return "MangaDex authorization failed. Please check your credentials."
        }
    }
}
