import Foundation

nonisolated struct GitHubUser: Decodable, Identifiable, Sendable {
    let id: Int
    let login: String
    let name: String?
    let email: String?
    let avatarURL: URL?

    enum CodingKeys: String, CodingKey {
        case id, login, name, email
        case avatarURL = "avatar_url"
    }
}
