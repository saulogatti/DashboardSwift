import Foundation

nonisolated struct GitHubRepository: Decodable, Identifiable, Sendable {
    let id: Int
    let fullName: String
    let description: String?
    let language: String?
    let stars: Int
    let isPrivate: Bool
    let visibility: String?

    var visibilityLabel: String {
        if visibility == "internal" { return "Interno" }
        return isPrivate ? "Privado" : "Público"
    }

    enum CodingKeys: String, CodingKey {
        case id, description, language, visibility
        case fullName = "full_name"
        case stars = "stargazers_count"
        case isPrivate = "private"
    }
}
