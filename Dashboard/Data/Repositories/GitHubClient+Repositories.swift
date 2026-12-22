import Foundation

extension GitHubClient {
    func repositories(page number: Int) async throws -> (items: [GitHubRepository], hasNext: Bool) {
        try await page(endpoint: "user/repos", query: [
            URLQueryItem(name: "sort", value: "updated"),
            URLQueryItem(name: "direction", value: "desc"),
            URLQueryItem(name: "per_page", value: "30"),
            URLQueryItem(name: "page", value: String(number))
        ])
    }
}
