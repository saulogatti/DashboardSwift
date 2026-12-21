//
//  LoginRepository.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation

struct LoginRepository: LoginRepositoryProtocol {
    let tokenStore: TokenStore
    let events = SessionEvents()
    let authManager: AuthManager
    let apiClient: GitHubClient
    private let oauth: GitHubOAuthClient
    var sleep: (Duration) async throws -> Void

    init(
        tokenStore: TokenStore = TokenStore(),
        loadClientID: @escaping @MainActor @Sendable () throws -> String = { try GitHubAppConfig.load().clientID },
        send: @escaping GitHubRequest = { try await URLSession.shared.data(for: $0) },
        sleep: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.tokenStore = tokenStore
        self.oauth = GitHubOAuthClient(loadClientID: loadClientID, send: send)
        self.authManager = AuthManager(tokenStore: tokenStore, oauth: oauth, events: events)
        self.apiClient = GitHubClient(authManager: authManager, send: send)
        self.sleep = sleep
    }

    func authenticatedUser() async throws -> GitHubUser? {
        guard try await tokenStore.read() != nil else { return nil }
        do {
            return try await apiClient.request(endpoint: "user") as GitHubUser
        } catch let error as URLError where error.code == .userAuthenticationRequired {
            try Task.checkCancellation()
            return nil
        }
    }

    func requestDeviceCode() async throws -> DeviceCodeResponseDTO {
        let data = try await oauth.post("device/code", fields: [
            URLQueryItem(name: "scope", value: "offline_access")
        ])
        let code = try JSONDecoder().decode(DeviceCodeResponseDTO.self, from: data)
        guard !code.userCode.isEmpty, !code.deviceCode.isEmpty,
              code.expiresIn > 0, code.interval > 0,
              code.verificationUri.absoluteString == "https://github.com/login/device" else {
            throw URLError(.cannotParseResponse)
        }
        return code
    }

    func waitForAuthorization(_ code: DeviceCodeResponseDTO) async throws {
        let deadline = ContinuousClock.now + .seconds(code.expiresIn)
        var interval = Duration.seconds(code.interval)
        let fields = [
            URLQueryItem(name: "device_code", value: code.deviceCode),
            URLQueryItem(name: "grant_type", value: "urn:ietf:params:oauth:grant-type:device_code")
        ]

        while ContinuousClock.now < deadline {
            let remaining = ContinuousClock.now.duration(to: deadline)
            try await sleep(min(interval, remaining))
            try Task.checkCancellation()
            guard interval < remaining, ContinuousClock.now < deadline else { break }

            let data: Data
            do {
                data = try await oauth.post("oauth/access_token", fields: fields)
            } catch let failure as GitHubOAuthClient.OAuthError {
                switch failure.error {
                case "authorization_pending":
                    continue
                case "slow_down":
                    interval = max(interval + .seconds(5), .seconds(failure.interval ?? 0))
                    continue
                default:
                    throw failure
                }
            }

            let tokens = try oauth.decodeTokens(data)
            try Task.checkCancellation()
            try await authManager.startSession(tokens)
            return
        }
        throw DeviceAuthorizationError.expired
    }
}
