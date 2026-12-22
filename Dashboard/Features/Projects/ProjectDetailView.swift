//
//  ProjectDetailView.swift
//  Dashboard
//
//  Created by Saulo Gatti on 21/12/26.
//
import SwiftUI

struct ProjectDetailView: View {
    let project: ProjectModel
    
    var body: some View {
        Text(project.name)
            .navigationTitle("Detalhes")
    }
}

#Preview {
    ProjectDetailView(project: ProjectModel(name: "Project", description: "Description", id: 1))
}
