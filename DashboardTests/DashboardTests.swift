import Foundation
import Testing
@testable import Dashboard

nonisolated private struct MemoryCredentialStorage: CredentialStorage {
    private var data: Data?

    func read() throws -> Data? { data }
    mutating func save(_ data: Data) throws { self.data = data }
    mutating func delete() throws { data = nil }
}

struct TokenStoreTests {
    private let receivedAt = Date(timeIntervalSince1970: 1_000)
    private var response: TokenResponseDTO {
        TokenResponseDTO(
            accessToken: "access",
            refreshToken: "refresh",
            expiresIn: 300,
            refreshExpiresIn: 3_600
        )
    }

    @Test(arguments: [299.0, 300.0, 301.0])
    func `Access token expires at the exact deadline`(elapsed: TimeInterval) async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        try await store.save(response, receivedAt: receivedAt)
        let expired = try await store.isAccessTokenExpired(at: receivedAt.addingTimeInterval(elapsed))
        #expect(expired == (elapsed >= 300))
    }

    @Test(arguments: [239.0, 240.0, 241.0, 300.0, 301.0])
    func `Near expiration includes the leeway boundary and expired tokens`(elapsed: TimeInterval) async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        try await store.save(response, receivedAt: receivedAt)
        let expiring = try await store.isAccessTokenExpiringSoon(
            at: receivedAt.addingTimeInterval(elapsed), leeway: 60
        )
        #expect(expiring == (elapsed >= 240))
    }

    @Test(arguments: [0.0, -60.0])
    func `Nonpositive leeway only includes expired tokens`(leeway: TimeInterval) async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        try await store.save(response, receivedAt: receivedAt)
        let before = try await store.isAccessTokenExpiringSoon(
            at: receivedAt.addingTimeInterval(299), leeway: leeway
        )
        let deadline = try await store.isAccessTokenExpiringSoon(
            at: receivedAt.addingTimeInterval(300), leeway: leeway
        )
        #expect(!before)
        #expect(deadline)
    }

    @Test func `Missing credential requires authentication`() async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        #expect(try await store.read() == nil)
        #expect(try await store.isAccessTokenExpired(at: receivedAt))
        #expect(try await store.isAccessTokenExpiringSoon(at: receivedAt))
    }

    @Test func `Save preserves both tokens and expiration dates and replaces the credential`() async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        try await store.save(response, receivedAt: receivedAt)
        let credential = try #require(try await store.read())
        #expect(credential.accessToken == "access")
        #expect(credential.refreshToken == "refresh")
        #expect(credential.accessTokenExpiresAt == receivedAt.addingTimeInterval(300))
        #expect(credential.refreshTokenExpiresAt == receivedAt.addingTimeInterval(3_600))
        #expect(!credential.isRefreshTokenExpired(at: receivedAt.addingTimeInterval(3_599)))
        #expect(credential.isRefreshTokenExpired(at: receivedAt.addingTimeInterval(3_600)))
        try await store.save(response, receivedAt: receivedAt.addingTimeInterval(100))
        #expect(try await store.read()?.accessTokenExpiresAt == receivedAt.addingTimeInterval(400))
    }

    @Test func `Logout deletes the entire credential and is idempotent`() async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        try await store.save(response, receivedAt: receivedAt)
        let authManager = AuthManager(
            refreshURL: URL(fileURLWithPath: "/unused"),
            tokenStore: store
        )
        try await authManager.logout()
        #expect(try await store.read() == nil)
        try await authManager.logout()
        #expect(try await store.read() == nil)
    }

    @Test(arguments: [0.0, -1.0])
    func `Nonpositive lifetime is already expired`(lifetime: TimeInterval) async throws {
        let store = TokenStore(storage: MemoryCredentialStorage())
        let response = TokenResponseDTO(
            accessToken: "access", refreshToken: "refresh",
            expiresIn: lifetime, refreshExpiresIn: lifetime
        )
        try await store.save(response, receivedAt: receivedAt)
        #expect(try await store.isAccessTokenExpired(at: receivedAt))
        #expect(try await store.read()?.isRefreshTokenExpired(at: receivedAt) == true)
    }

    @Test func `Token DTO decodes and encodes snake case fields`() throws {
        let data = Data("""
        {"access_token":"access","refresh_token":"refresh","expires_in":300,"refresh_expires_in":3600}
        """.utf8)
        let decoded = try JSONDecoder().decode(TokenResponseDTO.self, from: data)
        let encoded = try JSONEncoder().encode(decoded)
        let roundTrip = try JSONDecoder().decode(TokenResponseDTO.self, from: encoded)
        #expect(roundTrip.accessToken == response.accessToken)
        #expect(roundTrip.refreshToken == response.refreshToken)
        #expect(roundTrip.expiresIn == response.expiresIn)
        #expect(roundTrip.refreshExpiresIn == response.refreshExpiresIn)
    }
}
