//
//  LoginRepository.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation
import Combine
class LoginRepository : LoginRepositoryProtocol {
    func makeLogin(userName: String, password: String) -> Result<String, any Error> {
        return .success("Teste")
    }

    func loadGitHubAppToken() -> Result<String, any Error> {
        do {
            let githubApp = try GitHubAppConfig.load().clientID
            return .success(githubApp)
        } catch {
            return .failure(error)
        }
    }

    init(){
        
    }
    
}
