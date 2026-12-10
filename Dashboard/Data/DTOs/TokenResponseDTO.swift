import Foundation

// Durações em segundos, contadas a partir do recebimento da resposta.
nonisolated struct TokenResponseDTO: Codable, Sendable {
    let accessToken: String
    let refreshToken: String
    let expiresIn: TimeInterval
    let refreshExpiresIn: TimeInterval

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case refreshToken = "refresh_token"
        case expiresIn = "expires_in"
        case refreshExpiresIn = "refresh_expires_in"
    }
}

nonisolated struct RefreshTokenRequestDTO: Codable, Sendable {
    let refreshToken: String

    enum CodingKeys: String, CodingKey {
        case refreshToken = "refresh_token"
    }
}

nonisolated struct TokenCredential: Codable, Sendable, Equatable {
    let accessToken: String
    let refreshToken: String
    let accessTokenExpiresAt: Date
    let refreshTokenExpiresAt: Date

    init(response: TokenResponseDTO, receivedAt: Date) {
        accessToken = response.accessToken
        refreshToken = response.refreshToken
        accessTokenExpiresAt = receivedAt.addingTimeInterval(response.expiresIn)
        refreshTokenExpiresAt = receivedAt.addingTimeInterval(response.refreshExpiresIn)
    }

    func isAccessTokenExpired(at date: Date) -> Bool {
        date >= accessTokenExpiresAt
    }

    // Inclui tokens já expirados; margens negativas equivalem a zero.
    func isAccessTokenExpiringSoon(at date: Date, leeway: TimeInterval = 60) -> Bool {
        accessTokenExpiresAt.timeIntervalSince(date) <= max(0, leeway)
    }

    func isRefreshTokenExpired(at date: Date) -> Bool {
        date >= refreshTokenExpiresAt
    }
}
