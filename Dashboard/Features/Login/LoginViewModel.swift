//
//  LoginViewModel.swift
//  Dashboard
//
//  Created by Saulo Gatti on 05/12/26.
//

import Foundation
import SwiftUI

@Observable
@MainActor
final class LoginViewModel {
    let repository: LoginRepositoryProtocol
    init(
        access: String,
        isLoading: Bool,
        repository: LoginRepositoryProtocol

    ) {
        self.access = access
        self.isLoading = isLoading
        self.repository = repository

    }
    var access: String = ""
    var isLoading: Bool = true

    func loadData() {
        let result = self.repository.loadGitHubAppToken();
        switch result {
            case .success(let token):
                print("\(token)")
                self.access = token
                self.isLoading = false
            case .failure(let error):
                print("\(error)")
                self.access = error.localizedDescription
                self.isLoading = false
        }
        
    }
    
    func login(userName: String, password : String, tokenKey: String) {
        let result = self.repository.makeLogin(userName: userName, password: password)
        print(" \(result)")
    }
}
