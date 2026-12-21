import Playgrounds
import SwiftUI

struct ContentView: View {
    private let container: AppContainer
    @State private var session: LoginViewModel
    @State private var showingLogin = false
    @State private var retry = 0

    init(container: AppContainer) {
        self.container = container
        _session = State(initialValue: LoginViewModel(repository: container.loginRepository))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                switch session.state {
                case .restoring:
                    ProgressView("Carregando perfil…")
                case .authenticated(let user):
                    VStack {
                        Text(user.name ?? user.login).font(.headline)
                        Text("@\(user.login)").foregroundStyle(.secondary)
                    }
                case .profileUnavailable:
                    Text("Não foi possível carregar o perfil do GitHub.")
                    Button("Tentar novamente") { retry += 1 }
                default:
                    Button("Login") { showingLogin = true }
                }
                NavigationLink("Abrir projeto") {
                    ProjectBoardView()
                }
                NavigationLink("Abrir Lista") {
                    ListProjects(
                        listProjects: [
                            ProjectModel(
                                name: "Primeiro",
                                description: "Projeto teste",
                                id: 1
                            )
                        ]
                    )
                }
                NavigationLink("Abrir TasksList") {
                    TaskListView(
                        viewModel: container.makeTaskListViewModel()
                    )
                }
            }
            .navigationTitle("Dashboard")
            .navigationDestination(isPresented: $showingLogin) {
                LoginView(viewModel: session)
            }
        }
        .task(id: retry) {
            await session.restoreSession()
        }
    }
}

struct ProjectBoardView: View {
    var body: some View {
        NavigationLink("Abrir tarefa") {
            TaskDetailView()
        }
        .navigationTitle("Quadro")
    }
}

struct TaskDetailView: View {
    var body: some View {
        Text("Detalhes da tarefa")
            .navigationTitle("Tarefa")
    }
}

#Preview {
    ContentView(container: AppContainer(useInMemoryStorage: true))
}
