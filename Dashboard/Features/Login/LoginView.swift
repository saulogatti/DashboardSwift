//
//  LoginView.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//

import SwiftUI

struct LoginView: View {
    @State private var viewModel: LoginViewModel
    private var viewUserModel: FormUserModel
    init(viewModel: LoginViewModel, viewUserModel: FormUserModel) {
        _viewModel = State(initialValue: viewModel)
        self.viewUserModel = viewUserModel
    }
    var body: some View {
        VStack {
            Text("Dados de acesso")
            Text(viewModel.access)
            FormUserView(viewModel: viewUserModel)
            HStack {
                Spacer()
                Button("Login") {
                    viewModel.isLoading = true
                    viewModel
                        .login(
                            userName: viewUserModel.userName,
                            password: viewUserModel.password,
                            tokenKey: viewUserModel.tokenKey
                        )
                }
                .disabled(viewModel.isLoading)
                .buttonStyle(.bordered)
                Spacer()
            }
        }
        .padding(16)
        .overlay(content: {
            if viewModel.isLoading {
                ProgressView()
            }
        })
        .task {
            viewModel.loadData()
        }
        .navigationTitle("Login")

    }
}

#Preview {
    LoginView(
        viewModel: LoginViewModel(
            access: "Teste1",
            isLoading: true,
            repository: LoginRepository()
        ),
        viewUserModel: FormUserModel(
            userName: "teste",
            password: "123456",
            tokenKey: ""
        )
    )
}
