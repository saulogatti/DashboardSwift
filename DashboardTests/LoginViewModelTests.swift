import Foundation
import Testing
@testable import Dashboard

@MainActor
struct LoginViewModelTests {
    private let device = """
    {
        "device_code": "internal",
        "user_code": "ABCD-1234",
        "verification_uri": "https://github.com/login/device",
        "expires_in": 900,
        "interval": 5
    }
    """
    private let profile = #"{"id":42,"login":"octo","name":"Octo","email":null,"avatar_url":"https://avatars.githubusercontent.com/u/42"}"#
    private let success = """
    {"access_token":"access","refresh_token":"refresh","expires_in":300,"refresh_token_expires_in":3600}
    """

    @MainActor
    private final class Server {
        var responses: [String]
        var statuses: [Int] = []
        var requests: [URLRequest] = []
        var delays: [Duration] = []
        let store = TokenStore(storage: MemoryCredentialStorage())

        init(_ responses: [String]) {
            self.responses = responses
        }

        func seed(accessLifetime: TimeInterval = 300, refreshLifetime: TimeInterval = 3600) async throws {
            try await store.save(TokenResponseDTO(
                accessToken: "saved", refreshToken: "previous",
                expiresIn: accessLifetime, refreshExpiresIn: refreshLifetime
            ))
        }

        func repository() -> LoginRepository {
            LoginRepository(
                tokenStore: store,
                loadClientID: { "client" },
                send: { request in
                    self.requests.append(request)
                    let url = try #require(request.url)
                    let response = try #require(HTTPURLResponse(
                        url: url,
                        statusCode: self.statuses.isEmpty ? 200 : self.statuses.removeFirst(),
                        httpVersion: nil,
                        headerFields: nil
                    ))
                    let json = try #require(self.responses.first)
                    self.responses.removeFirst()
                    return (Data(json.utf8), response)
                },
                sleep: { self.delays.append($0) }
            )
        }
    }

    @Test func pollsUntilAuthorizedAndStoresTokens() async throws {
        let server = Server([
            device,
            #"{"error":"authorization_pending"}"#,
            #"{"error":"slow_down","interval":12}"#,
            #"{"error":"authorization_pending"}"#,
            success, profile
        ])
        let model = LoginViewModel(repository: server.repository())
        await model.login()
        guard case .authenticated = model.state else {
            Issue.record("Esperava login concluído")
            return
        }
        #expect(server.delays == [.seconds(5), .seconds(5), .seconds(12), .seconds(12)])
        for request in server.requests.dropFirst().dropLast() {
            #expect(request.httpMethod == "POST")
            #expect(request.url?.absoluteString == "https://github.com/login/oauth/access_token")
            let body = String(decoding: try #require(request.httpBody), as: UTF8.self)
            #expect(body.contains("client_id=client"))
            #expect(body.contains("device_code=internal"))
            #expect(body.contains("grant_type=urn:ietf:params:oauth:grant-type:device_code"))
        }
        let credential = try await server.store.read()
        #expect(credential?.accessToken == "access")
        #expect(credential?.refreshToken == "refresh")
    }

    @Test(arguments: ["access_denied", "expired_token", "incorrect_device_code"])
    func stopsOnTerminalError(_ error: String) async throws {
        let server = Server([device, #"{"error":"\#(error)"}"#])
        let model = LoginViewModel(repository: server.repository())
        await model.login()
        #expect(server.requests.count == 2)
        #expect(try await server.store.read() == nil)
        guard case .failed(let message) = model.state else {
            Issue.record("Esperava uma mensagem de erro")
            return
        }
        #expect(message.contains(error == "access_denied" ? "recusou" : "expirou"))
    }

    @Test func expiresBeforeFirstPoll() async throws {
        let server = Server([device.replacingOccurrences(of: "900", with: "2")])
        let model = LoginViewModel(repository: server.repository())
        await model.login()
        #expect(server.requests.count == 1)
        guard case .failed(let message) = model.state else {
            Issue.record("O código expirado ainda está visível")
            return
        }
        #expect(message.contains("expirou"))
    }

    @Test func displaysUserCodeAndCancelsBeforePolling() async throws {
        let server = Server([device])
        var repository = server.repository()
        repository.sleep = { _ in
            withUnsafeCurrentTask { $0?.cancel() }
        }
        let model = LoginViewModel(repository: repository)
        await Task { await model.login() }.value
        guard case let .ready(code, url) = model.state else {
            Issue.record("Esperava o código de autorização")
            return
        }
        #expect(code == "ABCD-1234")
        #expect(url.absoluteString == "https://github.com/login/device")
        #expect(server.requests.count == 1)
        #expect(try await server.store.read() == nil)
    }

    @Test func invalidResponseShowsError() async {
        let server = Server(["{}"])
        let model = LoginViewModel(repository: server.repository())
        await model.login()
        guard case .failed = model.state else {
            Issue.record("Esperava uma mensagem de erro")
            return
        }
    }

    @Test func restoresSavedSessionWithoutDeviceFlow() async throws {
        let server = Server([profile])
        try await server.seed()
        let model = LoginViewModel(repository: server.repository())
        await model.restoreSession()
        guard case .authenticated(let user) = model.state else {
            Issue.record("Esperava sessão restaurada")
            return
        }
        #expect(user.id == 42)
        #expect(user.login == "octo")
        #expect(user.name == "Octo")
        #expect(user.email == nil)
        #expect(user.avatarURL?.lastPathComponent == "42")
        #expect(server.requests.count == 1)
        let request = try #require(server.requests.first)
        #expect(request.httpMethod == "GET")
        #expect(request.url?.absoluteString == "https://api.github.com/user")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer saved")
    }

    @Test(arguments: [true, false])
    func restoresAfterExpirationOrUnauthorized(expired: Bool) async throws {
        let server = Server(expired ? [success, profile] : ["{}", success, profile])
        if !expired { server.statuses = [401] }
        try await server.seed(accessLifetime: expired ? -1 : 300)
        let model = LoginViewModel(repository: server.repository())
        await model.restoreSession()
        guard case .authenticated = model.state else {
            Issue.record("Esperava sessão renovada")
            return
        }
        let refresh = server.requests[expired ? 0 : 1]
        #expect(refresh.url?.absoluteString == "https://github.com/login/oauth/access_token")
        let body = String(decoding: try #require(refresh.httpBody), as: UTF8.self)
        #expect(body.contains("client_id=client"))
        #expect(body.contains("grant_type=refresh_token"))
        #expect(body.contains("refresh_token=previous"))
        #expect(server.requests.last?.value(forHTTPHeaderField: "Authorization") == "Bearer access")
        #expect(try await server.store.read()?.refreshToken == "refresh")
    }

    @Test func missingOrExpiredCredentialsDoNotStartDeviceFlow() async throws {
        let server = Server([])
        let model = LoginViewModel(repository: server.repository())
        for expired in [false, true] {
            if expired { try await server.seed(accessLifetime: -2, refreshLifetime: -1) }
            await model.restoreSession()
            guard case .signedOut = model.state else {
                Issue.record("Esperava a opção de entrar")
                return
            }
            #expect(server.requests.isEmpty)
            #expect(try await server.store.read() == nil)
        }
    }

    @Test func rejectedRefreshRequiresLogin() async throws {
        let server = Server([#"{"error":"bad_refresh_token"}"#])
        try await server.seed(accessLifetime: -1)
        let model = LoginViewModel(repository: server.repository())
        await model.restoreSession()
        guard case .signedOut = model.state else {
            Issue.record("Esperava novo login")
            return
        }
        #expect(try await server.store.read() == nil)
    }

    @Test func temporaryFailurePreservesCredentialsForRetry() async throws {
        let server = Server(["{}", #"{"id":42,"login":"octo"}"#])
        server.statuses = [503, 200]
        try await server.seed()
        let model = LoginViewModel(repository: server.repository())
        await model.restoreSession()
        guard case .profileUnavailable = model.state else {
            Issue.record("Esperava opção de tentar novamente")
            return
        }
        #expect(try await server.store.read()?.accessToken == "saved")
        await model.restoreSession()
        guard case .authenticated(let user) = model.state else {
            Issue.record("Esperava perfil após nova tentativa")
            return
        }
        #expect(user.name == nil)
    }

    @Test func rejectedRefreshOutsideLoginSignsOutActiveProfile() async throws {
        let server = Server([profile, "{}", #"{"error":"bad_refresh_token"}"#])
        server.statuses = [200, 401, 400]
        try await server.seed()
        let repository = server.repository()
        let model = LoginViewModel(repository: repository)
        await model.restoreSession()
        guard case .authenticated = model.state else {
            Issue.record("Esperava sessão autenticada")
            return
        }
        await #expect(throws: URLError(.userAuthenticationRequired)) {
            try await repository.apiClient.request(endpoint: "user") as GitHubUser
        }
        guard case .signedOut = model.state else {
            Issue.record("A sessão deveria refletir o logout iniciado pelo cliente")
            return
        }
    }
}
