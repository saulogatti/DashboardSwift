//
//  LoginRepository.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation
import Combine
class LoginRepository : LoginRepositoryProtocol {
    init(){
        
    }
    func makeLogin(userName: String, password: String) -> AnyPublisher<Bool, any Error> {
        // TODO: implementar quando ter rede
        Result<Bool, Error>.success(true).publisher.eraseToAnyPublisher()
    }
    
}
