import SwiftUI

struct RepositoryListView: View {
    @State private var viewModel: RepositoryListViewModel
    @State private var loadRequested = true

    init(viewModel: RepositoryListViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            ForEach(viewModel.repositories) { repository in
                RepositoryRow(repository: repository)
            }
            if !viewModel.repositories.isEmpty && (viewModel.hasNext || viewModel.errorMessage != nil) {
                pageControls
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
        }
        .overlay {
            if viewModel.repositories.isEmpty {
                if viewModel.hasNext || viewModel.errorMessage != nil {
                    pageControls
                } else {
                    ContentUnavailableView(
                        "Nenhum repositório disponível",
                        systemImage: "books.vertical",
                        description: Text("Confira quais repositórios estão acessíveis ao app no GitHub.")
                    )
                }
            }
        }
        .navigationTitle("Repositórios")
        .task(id: loadRequested) {
            guard loadRequested else { return }
            await viewModel.loadNextPage()
            if !Task.isCancelled { loadRequested = false }
        }
    }

    private var pageControls: some View {
        VStack(spacing: 12) {
            if let message = viewModel.errorMessage {
                Text(message)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
            if loadRequested {
                ProgressView("Carregando repositórios…")
            } else if viewModel.hasNext {
                Button(viewModel.errorMessage == nil ? "Carregar mais" : "Tentar novamente") {
                    loadRequested = true
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
    }
}

private struct RepositoryRow: View {
    let repository: GitHubRepository

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(repository.fullName)
                .font(.headline)
            if let description = repository.description, !description.isEmpty {
                Text(description)
                    .lineLimit(2)
            }
            HStack(spacing: 12) {
                Label(repository.visibilityLabel, systemImage: repository.isPrivate ? "lock" : "globe")
                if let language = repository.language {
                    Text(language)
                }
                Label(repository.stars.formatted(), systemImage: "star")
                    .accessibilityLabel("Estrelas: \(repository.stars)")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}
