//
//  TaskRepository.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//


import SwiftData
import Foundation

actor TaskRepository: ModelActor, TaskRepositoryProtocol {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor
    private let apiClient: GitHubClient
    

    init(modelContainer: ModelContainer, apiClient: GitHubClient) {
        self.apiClient = apiClient
        self.modelContainer = modelContainer
        self.modelExecutor = DefaultSerialModelExecutor(modelContext: ModelContext(modelContainer))
        self.modelExecutor.modelContext.insert(TaskEntity(
            id: UUID(),
            title: "Title 1",
            isCompleted: false
        ))
        self.modelExecutor.modelContext.insert(TaskEntity(
            id: UUID(),
            title: "Title 2",
            isCompleted: false
        ))
    }
    
    func fetchTasks() async throws -> [TaskItem] {
        let descriptor = FetchDescriptor<TaskEntity>(sortBy: [SortDescriptor(\.title)])
        let entities = try modelContext.fetch(descriptor)
        return entities.map { $0.toDomain() }
    }
    
    func syncFromAPI() async throws {
        // 1. Busca DTOs da API
        let dtos: [TaskDTO] = try await apiClient.request(endpoint: "/tasks")
        
        // 2. Salva/Atualiza no SwiftData
        for dto in dtos {
            let entity = TaskEntity(id: dto.id, title: dto.title, isCompleted: dto.isCompleted)
            modelContext.insert(entity)
        }
        try modelContext.save()
    }
}
