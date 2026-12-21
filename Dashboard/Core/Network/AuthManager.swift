import Foundation
import Observation

@MainActor
@Observable
final class SessionEvents {
    private(set) var logoutCount = 0

    func didLogout() {
        logoutCount += 1
    }
}

actor AuthManager {
    struct Token: Sendable {
        let value: String
        fileprivate let session: UUID
    }

    private var session = UUID()
    private var changingSession = false
    private var refreshVersion = 0
    private var refreshTask: Task<Token, Error>?
    private let tokenStore: TokenStore
    private let oauth: GitHubOAuthClient
    private let events: SessionEvents

    @MainActor
    init(tokenStore: TokenStore, oauth: GitHubOAuthClient, events: SessionEvents = SessionEvents()) {
        self.tokenStore = tokenStore
        self.oauth = oauth
        self.events = events
    }

    func checkSession(for token: Token) throws {
        guard !changingSession, token.session == session else {
            throw URLError(.userAuthenticationRequired)
        }
    }

    func validToken() async throws -> Token {
        guard !changingSession else { throw URLError(.userAuthenticationRequired) }
        if let refreshTask { return try await refreshTask.value }
        let current = session
        guard let credential = try await tokenStore.read(), !changingSession, current == session else {
            throw URLError(.userAuthenticationRequired)
        }
        let token = Token(value: credential.accessToken, session: current)
        if credential.isAccessTokenExpiringSoon(at: .now) {
            return try await refreshToken(rejecting: token)
        }
        return token
    }

    func refreshToken(rejecting token: Token) async throws -> Token {
        try checkSession(for: token)
        if let refreshTask { return try await refreshTask.value }

        // Uma renovação pode começar ou terminar enquanto o Keychain é consultado.
        let version = refreshVersion
        guard let credential = try await tokenStore.read() else {
            throw URLError(.userAuthenticationRequired)
        }
        try checkSession(for: token)
        if let refreshTask { return try await refreshTask.value }
        if version != refreshVersion { return try await validToken() }
        if credential.accessToken != token.value {
            return Token(value: credential.accessToken, session: token.session)
        }

        let task = Task<Token, Error> {
            defer { refreshTask = nil }
            try Task.checkCancellation()
            let tokens: TokenResponseDTO
            do {
                guard !credential.isRefreshTokenExpired(at: .now) else {
                    throw URLError(.userAuthenticationRequired)
                }
                tokens = try await oauth.refresh(credential.refreshToken)
            } catch let error as URLError where error.code == .userAuthenticationRequired {
                try Task.checkCancellation()
                // Não chamar logout() aqui, pois ele aguarda a própria tarefa de refresh.
                try await invalidateSession()
                throw error
            }
            try Task.checkCancellation()
            try await tokenStore.save(tokens)
            refreshVersion += 1
            return Token(value: tokens.accessToken, session: token.session)
        }
        refreshTask = task
        return try await task.value
    }

    private func invalidateSession() async throws {
        session = UUID()
        try await tokenStore.logout()
        await events.didLogout()
    }

    func startSession(_ tokens: TokenResponseDTO) async throws {
        try await replaceSession(with: tokens)
    }

    func logout() async throws {
        try await replaceSession(with: nil)
    }

    private func replaceSession(with tokens: TokenResponseDTO?) async throws {
        guard !changingSession else { throw URLError(.userAuthenticationRequired) }
        changingSession = true
        defer { changingSession = false }
        let pending = refreshTask
        pending?.cancel()
        _ = await pending?.result
        if let tokens {
            try Task.checkCancellation()
            session = UUID()
            try await tokenStore.save(tokens)
        } else {
            try await invalidateSession()
        }
    }
}
