//
//  LoginView.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//

import SwiftUI

struct LoginView: View {
    @State private var viewModel: LoginViewModel
    @State private var attempt = 0
    @Environment(\.dismiss) private var dismiss

    init(viewModel: LoginViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Entrar com o GitHub")
                .font(.title2.bold())

            switch viewModel.state {
            case .restoring:
                ProgressView("Carregando perfil…")
            case .profileUnavailable:
                Text("Não foi possível carregar o perfil do GitHub.")
                Button("Tentar novamente") {
                    attempt += 1
                }
            case .signedOut:
                Text("Sessão inválida. Entre novamente.")
                Button("Entrar") {
                    attempt += 1
                }
            case .loading:
                ProgressView("Solicitando código…")
            case let .ready(userCode, verificationURL):
                Text("Informe este código no GitHub para autorizar o Dashboard.")
                Text(userCode)
                    .font(.system(.largeTitle, design: .monospaced).bold())
                    .textSelection(.enabled)
                Link("Continuar no GitHub", destination: verificationURL)
                    .buttonStyle(.borderedProminent)
                ProgressView("Aguardando autorização…")
                Button("Gerar novo código") {
                    attempt += 1
                }
            case .authenticated:
                Label("Login realizado com sucesso", systemImage: "checkmark.circle.fill")
            case .failed(let message):
                Text(message)
                Button("Tentar novamente") {
                    attempt += 1
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(.primary)
        .padding(24)
        .navigationTitle("Login")
        .task(id: attempt) {
            if case .profileUnavailable = viewModel.state {
                await viewModel.restoreSession()
            } else {
                await viewModel.login()
            }
            if !Task.isCancelled, case .authenticated = viewModel.state {
                dismiss()
            }
        }
    }
}

#Preview {
    LoginView(viewModel: LoginViewModel(repository: LoginRepository()))
}
