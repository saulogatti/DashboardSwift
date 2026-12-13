//
//  LoginRepositoryProtocol.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation

protocol LoginRepositoryProtocol {
    func makeLogin(userName: String, password: String) -> Result<String, Error>
    func loadGitHubAppToken() -> Result<String, Error>
}


