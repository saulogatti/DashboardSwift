import Playgrounds
import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink("Login") {
                LoginView(
                    viewModel: LoginViewModel(
                        access: "Teste Saulo",
                        isLoading: true, repository: LoginRepository()
                    ),
                    viewUserModel: FormUserModel()
                )
            }
            NavigationLink("Abrir projeto") {
                ProjectBoardView()
            }
            .navigationTitle("Projetos")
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
                    viewModel: AppContainer(useInMemoryStorage: true)
                        .makeTaskListViewModel()
                )
            }
            .navigationTitle("TasksList")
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
    ContentView()
}
