import Foundation
import Testing
@testable import Dashboard

@MainActor
final class MockGitHubServer {
    let store: TokenStore
    var refreshError: URLError?
    var pauseRefresh = false

    init(storage: any CredentialStorage = MemoryCredentialStorage()) {
        store = TokenStore(storage: storage)
    }

    var batchSize = 1
    var delayLastUnauthorized = false
    var rejectRetry = false
    var refreshStatus = 200
    var refreshBody = """
    {"access_token":"new","refresh_token":"rotated","expires_in":300,"refresh_token_expires_in":3600}
    """
    private(set) var originals = 0
    private(set) var retries = 0
    private(set) var refreshes = 0

    func repository(refreshLifetime: TimeInterval = 3600) async throws -> LoginRepository {
        try await store.save(TokenResponseDTO(
            accessToken: "old", refreshToken: "previous",
            expiresIn: 300, refreshExpiresIn: refreshLifetime
        ))
        return LoginRepository(tokenStore: store, loadClientID: { "test" }, send: { request in
            try await self.respond(to: request)
        })
    }

    private func respond(to request: URLRequest) async throws -> (Data, URLResponse) {
        let url = try #require(request.url)
        let status: Int
        let body: String
        if url.absoluteString == "https://github.com/login/oauth/access_token" {
            refreshes += 1
            if let refreshError { throw refreshError }
            if pauseRefresh { try await Task.sleep(for: .seconds(5)) }
            status = refreshStatus
            body = refreshBody
        } else {
            #expect(url.host == "api.github.com")
            body = #"{"id":42,"login":"octo"}"#
            switch request.value(forHTTPHeaderField: "Authorization") {
            case "Bearer old":
                originals += 1
                let holdUntilRetry = delayLastUnauthorized && originals == batchSize
                // Só libera os 401 depois que todo o lote enviou o token antigo.
                let deadline = ContinuousClock.now + .seconds(5)
                while originals < batchSize || (holdUntilRetry && retries == 0) {
                    guard ContinuousClock.now < deadline else { throw URLError(.timedOut) }
                    try Task.checkCancellation()
                    await Task.yield()
                }
                status = 401
            case "Bearer new":
                let saved = try await store.read()
                #expect(saved?.accessToken == "new")
                #expect(saved?.refreshToken == "rotated")
                retries += 1
                status = rejectRetry ? 401 : 200
            default:
                Issue.record("Token de acesso inesperado")
                throw URLError(.badServerResponse)
            }
        }
        let response = try #require(HTTPURLResponse(
            url: url, statusCode: status, httpVersion: nil, headerFields: nil
        ))
        return (Data(body.utf8), response)
    }
}
