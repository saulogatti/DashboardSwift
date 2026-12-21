import Foundation

actor AuthManager {
    private var isLoggingOut = false
    private var refreshTask: Task<String, Error>?
    private let tokenStore: TokenStore
    private let oauth: GitHubOAuthClient

    init(tokenStore: TokenStore, oauth: GitHubOAuthClient) {
        self.tokenStore = tokenStore
        self.oauth = oauth
    }

    func validToken() async throws -> String {
        guard !isLoggingOut else { throw URLError(.userAuthenticationRequired) }
        if let credential = try await tokenStore.read(),
           !credential.isAccessTokenExpiringSoon(at: .now) {
            return credential.accessToken
        }
        return try await refreshToken()
    }

    func refreshToken() async throws -> String {
        guard !isLoggingOut else { throw URLError(.userAuthenticationRequired) }
        if let refreshTask {
            return try await refreshTask.value
        }

        let task = Task { () throws -> String in
            defer { refreshTask = nil }
            guard let credential = try await tokenStore.read(),
                  !credential.isRefreshTokenExpired(at: .now) else {
                throw URLError(.userAuthenticationRequired)
            }

            let tokens = try await oauth.refresh(credential.refreshToken)
            try Task.checkCancellation()
            try await tokenStore.save(tokens)
            return tokens.accessToken
        }
        refreshTask = task
        return try await task.value
    }

    func logout() async throws {
        isLoggingOut = true
        defer { isLoggingOut = false }
        let pendingRefresh = refreshTask
        pendingRefresh?.cancel()
        // Aguarda uma renovação em andamento para que ela não restaure a credencial após apagar.
        _ = await pendingRefresh?.result
        try await tokenStore.logout()
    }
}
