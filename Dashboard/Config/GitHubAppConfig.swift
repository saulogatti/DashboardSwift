//
//  GitHubAppConfig.swift
//  Dashboard
//
//  Created by Saulo Gatti on 12/12/26.
//


import Foundation

nonisolated struct GitHubAppConfig: Decodable, Sendable {
    let clientID: String

    enum CodingKeys: String, CodingKey {
        case clientID = "GitHubClientID"
    }

    enum LoadError: Error {
        case missingFile
        case missingClientID
    }

    static func load(from bundle: Bundle = .main) throws -> GitHubAppConfig {
        guard let url = bundle.url(forResource: "GitHubApp", withExtension: "plist") else {
            throw LoadError.missingFile
        }
        let data = try Data(contentsOf: url)
        let config = try PropertyListDecoder().decode(GitHubAppConfig.self, from: data)
        guard !config.clientID.isEmpty, config.clientID != "COLOQUE_SEU_CLIENT_ID" else {
            throw LoadError.missingClientID
        }
        return config
    }
}