//
//  LoginView.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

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
                HStack {
                    Link("Continuar no GitHub", destination: verificationURL)
                        .buttonStyle(.borderedProminent)
                    Button("Copiar código", systemImage: "doc.on.doc") {
                        copyCode(userCode)
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.bordered)
                    .help("Copiar código")
                }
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

    private func copyCode(_ code: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = code
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(code, forType: .string)
        #endif
    }
}

#if DEBUG
private struct PreviewLoginRepository: LoginRepositoryProtocol {
    enum Scenario {
        case waitingForCode
        case waitingForAuthorization
        case error
        case expired
    }

    let scenario: Scenario
    let events = SessionEvents()

    func authenticatedUser() async throws -> GitHubUser? { nil }

    func requestDeviceCode() async throws -> DeviceCodeResponseDTO {
        switch scenario {
        case .waitingForCode:
            try await waitForCancellation()
        case .error:
            throw URLError(.notConnectedToInternet)
        case .waitingForAuthorization, .expired:
            guard let url = URL(string: "https://github.com/login/device") else {
                throw URLError(.badURL)
            }
            return DeviceCodeResponseDTO(
                deviceCode: "preview", userCode: "ABCD-1234",
                verificationUri: url, expiresIn: 900, interval: 5
            )
        }
    }

    func waitForAuthorization(_ code: DeviceCodeResponseDTO) async throws {
        if scenario == .expired { throw DeviceAuthorizationError.expired }
        try await waitForCancellation()
    }

    private func waitForCancellation() async throws -> Never {
        while true {
            try await Task.sleep(for: .seconds(3600))
        }
    }
}

private func loginPreview(_ scenario: PreviewLoginRepository.Scenario) -> some View {
    LoginView(viewModel: LoginViewModel(repository: PreviewLoginRepository(scenario: scenario)))
}

#Preview("Aguardando código") {
    loginPreview(.waitingForCode)
}

#Preview("Aguardando autorização") {
    loginPreview(.waitingForAuthorization)
}

#Preview("Erro") {
    loginPreview(.error)
}

#Preview("Código expirado") {
    loginPreview(.expired)
}
#endif
