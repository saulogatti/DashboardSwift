import Foundation
import Observation

@MainActor
@Observable
final class RepositoryListViewModel {
    private let client: GitHubClient
    private var nextPage = 1
    private(set) var repositories: [GitHubRepository] = []
    private(set) var hasNext = true
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    init(client: GitHubClient) {
        self.client = client
    }

    func loadNextPage() async {
        guard hasNext, !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            let page = try await client.repositories(page: nextPage)
            try Task.checkCancellation()
            // A ordem pode mudar se um repositório for atualizado entre páginas.
            var ids = Set(repositories.map(\.id))
            repositories.append(contentsOf: page.items.filter { ids.insert($0.id).inserted })
            hasNext = page.hasNext
            nextPage += 1
        } catch {
            guard !Task.isCancelled else { return }
            if let error = error as? URLError, error.code == .userAuthenticationRequired {
                repositories = []
                errorMessage = "Sessão inválida. Volte ao Dashboard e entre novamente."
                hasNext = false
            } else {
                errorMessage = "Não foi possível carregar os repositórios."
            }
        }
    }
}
