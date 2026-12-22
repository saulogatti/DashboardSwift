import Foundation

actor GitHubClient {
    private let authManager: AuthManager
    private let send: GitHubRequest

    init(authManager: AuthManager, send: @escaping GitHubRequest) {
        self.authManager = authManager
        self.send = send
    }

    func request<T: Decodable & Sendable>(endpoint: String) async throws -> T {
        guard let baseURL = URL(string: "https://api.github.com/") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: baseURL.appendingPathComponent(endpoint))
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        let token = try await authManager.validToken()
        let first = try await response(for: request, token: token)
        if first.status == 401 {
            let renewed = try await authManager.refreshToken(rejecting: token)
            let retry = try await response(for: request, token: renewed)
            return try decode(retry)
        }
        return try decode(first)
    }

    private func response(for request: URLRequest, token: AuthManager.Token) async throws -> (data: Data, status: Int) {
        try Task.checkCancellation()
        var request = request
        request.setValue("Bearer \(token.value)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await send(request)
        try Task.checkCancellation()
        try await authManager.checkSession(for: token)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        return (data, http.statusCode)
    }

    private func decode<T: Decodable>(_ response: (data: Data, status: Int)) throws -> T {
        guard response.status != 401 else { throw URLError(.userAuthenticationRequired) }
        guard (200...299).contains(response.status) else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: response.data)
    }
}
