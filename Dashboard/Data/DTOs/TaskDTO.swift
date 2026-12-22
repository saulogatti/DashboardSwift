//
//  TaskDTO.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//

import Foundation

nonisolated struct TaskDTO: Decodable, Sendable {
    let id: UUID
    let title: String
    let isCompleted: Bool
    
}
