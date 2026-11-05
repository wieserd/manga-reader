import Foundation

@MainActor
public final class AuthenticationManager: ObservableObject {
    public static let shared = AuthenticationManager()

    @Published public private(set) var isAuthenticated: Bool = false
    @Published public private(set) var currentUsername: String?

    private let keychain = KeychainManager.shared
    private let tokenAccountKey = "mangadex_session_token"
    private let usernameKey = "mangadex_username"

    public init() {
        checkSavedCredentials()
    }

    private func checkSavedCredentials() {
        if let token = keychain.get(account: tokenAccountKey), !token.isEmpty {
            self.isAuthenticated = true
            self.currentUsername = UserDefaults.standard.string(forKey: usernameKey) ?? "MangaDex User"
        } else {
            self.isAuthenticated = false
            self.currentUsername = nil
        }
    }

    public func login(personalApiKey: String, username: String) -> Bool {
        guard !personalApiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return false
        }
        let saved = keychain.save(token: personalApiKey, for: tokenAccountKey)
        if saved {
            UserDefaults.standard.set(username, forKey: usernameKey)
            self.isAuthenticated = true
            self.currentUsername = username
            return true
        }
        return false
    }

    public func logout() {
        keychain.delete(account: tokenAccountKey)
        UserDefaults.standard.removeObject(forKey: usernameKey)
        self.isAuthenticated = false
        self.currentUsername = nil
    }

    public func getAuthToken() -> String? {
        keychain.get(account: tokenAccountKey)
    }
}
