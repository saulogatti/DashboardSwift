import Foundation

struct APIClient: Sendable {
    let authManager: AuthManager
    let send: GitHubRequest

    func request<T: Decodable>(endpoint: String, allowRetry: Bool = true) async throws -> T {
        guard let baseURL = URL(string: "https://api.github.com/") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: baseURL.appendingPathComponent(endpoint))
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let token = try await authManager.validToken()
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await send(request)
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        if http.statusCode == 401 {
            guard allowRetry else { throw URLError(.userAuthenticationRequired) }
            _ = try await authManager.refreshToken()
            return try await self.request(endpoint: endpoint, allowRetry: false)
        }
        guard (200...299).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}
