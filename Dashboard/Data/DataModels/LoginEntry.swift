//
//  LoginEntry.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation
import SwiftData

@Model
class LoginEntry {
    
    var email: String
    var password: String
    init(email: String, password: String) {
        self.email = email
        self.password = password
    }
}
