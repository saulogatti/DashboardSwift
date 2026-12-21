import Foundation
import Testing
@testable import Dashboard

@MainActor
struct AuthManagerTests {
    @Test func expiredRefreshTokenLogsOutWithoutOAuth() async throws {
        let server = MockGitHubServer()
        let repository = try await server.repository(refreshLifetime: -1)
        await #expect(throws: URLError(.userAuthenticationRequired)) {
            try await repository.apiClient.request(endpoint: "user") as GitHubUser
        }
        #expect(server.refreshes == 0)
        #expect(server.retries == 0)
        #expect(try await server.store.read() == nil)
    }

    @Test func oldRequestCannotRefreshAnotherSession() async throws {
        let server = MockGitHubServer()
        let repository = try await server.repository()
        let manager = repository.authManager
        let original = try await manager.validToken()
        try await manager.logout()
        try await manager.startSession(TokenResponseDTO(
            accessToken: "other", refreshToken: "otherRefresh",
            expiresIn: 300, refreshExpiresIn: 3600
        ))
        await #expect(throws: URLError(.userAuthenticationRequired)) {
            try await manager.refreshToken(rejecting: original)
        }
        #expect(server.refreshes == 0)
        #expect(try await server.store.read()?.accessToken == "other")
    }

    @Test func logoutCancelsPendingRefresh() async throws {
        let server = MockGitHubServer()
        server.pauseRefresh = true
        let repository = try await server.repository()
        let request = Task<GitHubUser, Error> {
            try await repository.apiClient.request(endpoint: "user")
        }
        defer { request.cancel() }
        let deadline = ContinuousClock.now + .seconds(5)
        while server.refreshes == 0 {
            guard ContinuousClock.now < deadline else { throw URLError(.timedOut) }
            await Task.yield()
        }
        try await repository.authManager.logout()
        await #expect(throws: CancellationError.self) { try await request.value }
        #expect(try await server.store.read() == nil)
        #expect(server.retries == 0)
    }
}
