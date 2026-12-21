//
//  LoginViewModel.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//

import Foundation
import Observation

@Observable
@MainActor
final class LoginViewModel {
    enum State {
        case restoring
        case signedOut
        case profileUnavailable
        case loading
        case ready(userCode: String, verificationURL: URL)
        case authenticated(GitHubUser)
        case failed(String)
    }

    private let repository: LoginRepositoryProtocol
    private var lastLogout = 0
    private var currentState: State = .restoring
    private(set) var state: State {
        get { lastLogout == repository.events.logoutCount ? currentState : .signedOut }
        set {
            lastLogout = repository.events.logoutCount
            currentState = newValue
        }
    }

    init(repository: LoginRepositoryProtocol) {
        self.repository = repository
        lastLogout = repository.events.logoutCount
    }

    func restoreSession() async {
        state = .restoring
        do {
            let user = try await repository.authenticatedUser()
            try Task.checkCancellation()
            if let user {
                state = .authenticated(user)
            } else {
                state = .signedOut
            }
        } catch {
            guard !Task.isCancelled else { return }
            state = .profileUnavailable
        }
    }

    func login() async {
        state = .loading
        do {
            let code = try await repository.requestDeviceCode()
            try Task.checkCancellation()
            state = .ready(userCode: code.userCode, verificationURL: code.verificationUri)
            try await repository.waitForAuthorization(code)
            try Task.checkCancellation()
            await restoreSession()
        } catch {
            guard !Task.isCancelled else { return }
            switch error {
            case DeviceAuthorizationError.expired:
                state = .failed("O código expirou. Solicite um novo código.")
            case DeviceAuthorizationError.denied:
                state = .failed("Você recusou o acesso no GitHub.")
            case DeviceAuthorizationError.disabled:
                state = .failed("Ative o Device Flow nas configurações do GitHub App.")
            case is GitHubAppConfig.LoadError, DeviceAuthorizationError.invalidClient:
                state = .failed("Verifique o Client ID em GitHubApp.plist.")
            case is KeychainError:
                state = .failed("Não foi possível salvar o acesso no Keychain.")
            default:
                state = .failed("Não foi possível concluir o login com o GitHub. Tente novamente.")
            }
        }
    }
}
