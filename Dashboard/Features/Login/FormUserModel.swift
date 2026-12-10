//
//  FormUserModel.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation


@Observable
final class FormUserModel {
    var userName : String = ""
    var password : String = ""
    var tokenKey : String = ""
    init(userName: String = "", password: String = "", tokenKey: String = "") {
        self.userName = userName
        self.password = password
        self.tokenKey = tokenKey
    }
    
    
}
