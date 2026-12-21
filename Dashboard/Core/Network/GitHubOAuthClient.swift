import Foundation

typealias GitHubRequest = @MainActor @Sendable (URLRequest) async throws -> (Data, URLResponse)

@MainActor
struct GitHubOAuthClient: Sendable {
    struct OAuthError: Decodable, Error {
        let error: String
        let interval: Int?
    }

    var loadClientID: @MainActor @Sendable () throws -> String = { try GitHubAppConfig.load().clientID }
    var send: GitHubRequest = {
        try await URLSession.shared.data(for: $0)
    }

    func refresh(_ refreshToken: String) async throws -> TokenResponseDTO {
        do {
            let data = try await post("oauth/access_token", fields: [
                URLQueryItem(name: "grant_type", value: "refresh_token"),
                URLQueryItem(name: "refresh_token", value: refreshToken)
            ])
            return try decodeTokens(data)
        } catch let failure as OAuthError where ["bad_refresh_token", "invalid_grant"].contains(failure.error) {
            throw URLError(.userAuthenticationRequired)
        } catch DeviceAuthorizationError.expired {
            throw URLError(.userAuthenticationRequired)
        }
    }

    func decodeTokens(_ data: Data) throws -> TokenResponseDTO {
        let tokens = try JSONDecoder().decode(TokenResponseDTO.self, from: data)
        guard !tokens.accessToken.isEmpty, !tokens.refreshToken.isEmpty,
              tokens.expiresIn > 0, tokens.refreshExpiresIn > 0 else {
            throw URLError(.cannotParseResponse)
        }
        return tokens
    }

    func post(_ path: String, fields: [URLQueryItem]) async throws -> Data {
        guard let url = URL(string: "https://github.com/login/\(path)") else {
            throw URLError(.badURL)
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var form = URLComponents()
        form.queryItems = [URLQueryItem(name: "client_id", value: try loadClientID())] + fields
        request.httpBody = form.percentEncodedQuery?.data(using: .utf8)

        let (data, response) = try await send(request)
        try Task.checkCancellation()
        guard let http = response as? HTTPURLResponse, http.statusCode < 500 else {
            throw URLError(.badServerResponse)
        }
        if let failure = try? JSONDecoder().decode(OAuthError.self, from: data) {
            switch failure.error {
            case "access_denied": throw DeviceAuthorizationError.denied
            case "expired_token", "incorrect_device_code": throw DeviceAuthorizationError.expired
            case "device_flow_disabled": throw DeviceAuthorizationError.disabled
            case "incorrect_client_credentials": throw DeviceAuthorizationError.invalidClient
            default: throw failure
            }
        }
        guard http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
