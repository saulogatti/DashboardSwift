//
//  ListProjects.swift
//  MyApp
//
//  Created by Saulo Gatti on 29/11/26.
//

import SwiftUI

struct ListProjects: View {
    var listProjects: [ProjectModel] = []
    @State var showMessage = false
    var body: some View {
       
        List(listProjects) { project in
            
            NavigationLink {
                ProjectDetailView(project: project)
            } label: {
                ProjectRowView(projectModel: project)
            }
   

        }
        .navigationTitle("Projetos")
        
        
        
    
       
        

    }
}


extension View {
    func simpleMessage(
        _ message: String,
        isPresented: Binding<Bool>
    ) -> some View {
        alert("Aviso", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(message)
        }
    }
}
#Preview {
    ListProjects(
        listProjects: [
            ProjectModel(name: "teste 1", description: "Saulo", id: 1),
            ProjectModel(name: "teste 2", description: "Saulo 2", id: 2)
        ]

    )
}
