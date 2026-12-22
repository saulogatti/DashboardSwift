import Foundation
import Testing
@testable import Dashboard

@MainActor
struct GitHubClientTests {
    private func batch(_ client: GitHubClient, count: Int) async throws -> [Int] {
        try await withThrowingTaskGroup(of: Int.self) { group in
            for _ in 0..<count {
                group.addTask {
                    do {
                        let user: GitHubUser = try await client.request(endpoint: "user")
                        return user.id
                    } catch let error as URLError where error.code == .userAuthenticationRequired {
                        return -1
                    }
                }
            }
            var results: [Int] = []
            for try await result in group { results.append(result) }
            return results
        }
    }

    @Test(arguments: [false, true])
    func concurrentUnauthorizedRequestsShareRefresh(lateResponse: Bool) async throws {
        let server = MockGitHubServer()
        server.batchSize = 10
        server.delayLastUnauthorized = lateResponse
        let repository = try await server.repository()
        let results = try await batch(repository.apiClient, count: 10)
        #expect(results == Array(repeating: 42, count: 10))
        #expect(server.originals == 10)
        #expect(server.refreshes == 1)
        #expect(server.retries == 10)
    }

    @Test(arguments: ["bad_refresh_token", "invalid_grant", "expired_token"])
    func concurrentRefreshFailureLogsOut(error: String) async throws {
        let server = MockGitHubServer()
        server.batchSize = 10
        server.refreshBody = #"{"error":"\#(error)"}"#
        let repository = try await server.repository()
        let results = try await batch(repository.apiClient, count: 10)
        #expect(results == Array(repeating: -1, count: 10))
        #expect(server.originals == 10)
        #expect(server.refreshes == 1)
        #expect(server.retries == 0)
        #expect(repository.events.logoutCount == 1)
        #expect(try await server.store.read() == nil)
    }

    @Test func secondUnauthorizedDoesNotRefreshAgain() async throws {
        let server = MockGitHubServer()
        server.rejectRetry = true
        let repository = try await server.repository()
        let results = try await batch(repository.apiClient, count: 1)
        #expect(results == [-1])
        #expect(server.originals == 1)
        #expect(server.refreshes == 1)
        #expect(server.retries == 1)
    }

    @Test func temporaryRefreshFailurePreservesCredentials() async throws {
        let server = MockGitHubServer()
        server.refreshStatus = 503
        server.refreshBody = "{}"
        let repository = try await server.repository()
        await #expect(throws: URLError(.badServerResponse)) {
            try await repository.apiClient.request(endpoint: "user") as GitHubUser
        }
        #expect(server.refreshes == 1)
        #expect(server.retries == 0)
        #expect(try await server.store.read()?.refreshToken == "previous")
    }

    @Test func timeoutPreservesCredentials() async throws {
        let server = MockGitHubServer()
        server.refreshError = URLError(.timedOut)
        let repository = try await server.repository()
        await #expect(throws: URLError(.timedOut)) {
            try await repository.apiClient.request(endpoint: "user") as GitHubUser
        }
        #expect(try await server.store.read()?.accessToken == "old")
        #expect(server.retries == 0)
    }

    @Test func failedSavePreventsRetry() async throws {
        let server = MockGitHubServer(storage: FailingRotationStorage())
        let repository = try await server.repository()
        await #expect(throws: KeychainError.self) {
            try await repository.apiClient.request(endpoint: "user") as GitHubUser
        }
        #expect(server.refreshes == 1)
        #expect(server.retries == 0)
        #expect(try await server.store.read()?.accessToken == "old")
    }
}

private nonisolated struct FailingRotationStorage: CredentialStorage {
    private var data: Data?

    func read() throws -> Data? { data }

    mutating func save(_ data: Data) throws {
        guard self.data == nil else { throw KeychainError(status: -1) }
        self.data = data
    }

    mutating func delete() throws { data = nil }
}
