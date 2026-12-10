//
//  AppContainer.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//


// App/AppContainer.swift
import Foundation
import SwiftData

@MainActor
final class AppContainer {
    let modelContainer: ModelContainer
    let tokenStore: TokenStore
    let authManager: AuthManager
    let apiClient: APIClient
    let taskRepository: TaskRepositoryProtocol
    
    init(useInMemoryStorage: Bool = false) {
        // 1. Configura o SwiftData (em disco para o app ou em memória para Previews/Testes)
        let schema = Schema([TaskEntity.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: useInMemoryStorage)
        
        do {
            self.modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        } catch {
            fatalError("Falha ao inicializar o ModelContainer do SwiftData: \(error)")
        }
        

        // 2. Cria o cliente de API (struct sem estado)
        let baseURL = URL(string: "https://api.github.com/")!
        self.tokenStore = TokenStore()
        self.authManager = AuthManager(refreshURL: baseURL, tokenStore: tokenStore)
        self.apiClient = APIClient(
            baseURL: baseURL,
            authManager: authManager
        )
        
        // 3. Cria o Repository (actor isolado) injetando o container e a API
        self.taskRepository = TaskRepository(
            modelContainer: modelContainer,
            apiClient: apiClient
        )
        
        // 💡 Dica: Se quiser testar com CoreData no futuro, basta comentar acima e usar:
        // self.taskRepository = CoreDataTaskRepository(apiClient: apiClient)
    }
    
    // Fábrica (Factory) para criar as ViewModels já com suas dependências injetadas
    func makeTaskListViewModel() -> TaskListViewModel {
        TaskListViewModel(repository: taskRepository)
    }
}
