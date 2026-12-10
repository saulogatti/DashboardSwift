//
//  LoginRepositoryProtocol.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation
import Combine
protocol LoginRepositoryProtocol {
    func makeLogin(userName: String, password: String) -> AnyPublisher<Bool, Error>
}


