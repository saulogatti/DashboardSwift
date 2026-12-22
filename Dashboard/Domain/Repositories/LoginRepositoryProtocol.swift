//
//  LoginRepositoryProtocol.swift
//  Dashboard
//
//  Created by Saulo Gatti on 10/12/26.
//

import Foundation

protocol LoginRepositoryProtocol {
    var events: SessionEvents { get }
    func authenticatedUser() async throws -> GitHubUser?
    func requestDeviceCode() async throws -> DeviceCodeResponseDTO
    func waitForAuthorization(_ code: DeviceCodeResponseDTO) async throws
}

enum DeviceAuthorizationError: Error {
    case expired
    case denied
    case disabled
    case invalidClient
}
