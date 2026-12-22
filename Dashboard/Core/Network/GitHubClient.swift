import Foundation

actor GitHubClient {
    private let authManager: AuthManager
    private let send: GitHubRequest

    init(authManager: AuthManager, send: @escaping GitHubRequest) {
        self.authManager = authManager
        self.send = send
    }

    func request<T: Decodable & Sendable>(endpoint: String) async throws -> T {
        let response = try await authenticatedResponse(endpoint: endpoint, query: [])
        return try JSONDecoder().decode(T.self, from: response.data)
    }

    func page<Item: Decodable & Sendable>(
        endpoint: String, query: [URLQueryItem]
    ) async throws -> (items: [Item], hasNext: Bool) {
        let response = try await authenticatedResponse(endpoint: endpoint, query: query)
        let items = try JSONDecoder().decode([Item].self, from: response.data)
        let links = response.http.value(forHTTPHeaderField: "Link")
        return (items, links?.contains(#"rel="next""#) == true)
    }

    private func authenticatedResponse(
        endpoint: String, query: [URLQueryItem]
    ) async throws -> (data: Data, http: HTTPURLResponse) {
        guard let baseURL = URL(string: "https://api.github.com/") else {
            throw URLError(.badURL)
        }
        var url = baseURL.appendingPathComponent(endpoint)
        if !query.isEmpty { url.append(queryItems: query) }
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        let token = try await authManager.validToken()
        var result = try await response(for: request, token: token)
        if result.http.statusCode == 401 {
            let renewed = try await authManager.refreshToken(rejecting: token)
            result = try await response(for: request, token: renewed)
        }
        guard result.http.statusCode != 401 else { throw URLError(.userAuthenticationRequired) }
        guard (200...299).contains(result.http.statusCode) else { throw URLError(.badServerResponse) }
        return result
    }

    private func response(
        for request: URLRequest, token: AuthManager.Token
    ) async throws -> (data: Data, http: HTTPURLResponse) {
        try Task.checkCancellation()
        var request = request
        request.setValue("Bearer \(token.value)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await send(request)
        try Task.checkCancellation()
        try await authManager.checkSession(for: token)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        return (data, http)
    }
}
