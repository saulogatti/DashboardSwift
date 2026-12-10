import Foundation

actor AuthManager {
    private var isLoggingOut = false
    private var refreshTask: Task<String, Error>?
    private let tokenStore: TokenStore
    private let session: URLSession
    private let refreshURL: URL

    init(refreshURL: URL, tokenStore: TokenStore, session: URLSession = .shared) {
        self.refreshURL = refreshURL
        self.tokenStore = tokenStore
        self.session = session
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

            var request = URLRequest(url: refreshURL)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(
                RefreshTokenRequestDTO(refreshToken: credential.refreshToken)
            )

            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse,
                  (200...299).contains(response.statusCode) else {
                throw URLError(.badServerResponse)
            }
            let tokens = try JSONDecoder().decode(TokenResponseDTO.self, from: data)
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
