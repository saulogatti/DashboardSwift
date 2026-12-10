import Foundation
import Security

nonisolated protocol CredentialStorage: Sendable {
    func read() throws -> Data?
    mutating func save(_ data: Data) throws
    mutating func delete() throws
}

nonisolated struct KeychainCredentialStorage: CredentialStorage {
    let service: String
    let account: String

    init(
        service: String = Bundle.main.bundleIdentifier ?? "Dashboard",
        account: String = "token-credential"
    ) {
        self.service = service
        self.account = account
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecUseDataProtectionKeychain as String: true,
        ]
    }

    func read() throws -> Data? {
        var query = query
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else {
            throw KeychainError(status: status)
        }
        guard let data = result as? Data else {
            throw KeychainError(status: errSecDecode)
        }
        return data
    }

    func save(_ data: Data) throws {
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String:
                kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        var status = SecItemUpdate(
            query as CFDictionary,
            attributes as CFDictionary
        )
        if status == errSecItemNotFound {
            let item = query.merging(attributes) { _, new in new }
            status = SecItemAdd(item as CFDictionary, nil)
        }
        guard status == errSecSuccess else {
            throw KeychainError(status: status)
        }
    }

    func delete() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError(status: status)
        }
    }
}

nonisolated struct KeychainError: Error {
    let status: OSStatus
}

actor TokenStore {
    private var storage: any CredentialStorage

    init(storage: any CredentialStorage = KeychainCredentialStorage()) {
        self.storage = storage
    }

    func save(_ response: TokenResponseDTO, receivedAt: Date = .now) throws {
        let credential = TokenCredential(
            response: response,
            receivedAt: receivedAt
        )
        try storage.save(JSONEncoder().encode(credential))
    }

    func read() throws -> TokenCredential? {
        guard let data = try storage.read() else { return nil }
        return try JSONDecoder().decode(TokenCredential.self, from: data)
    }

    func isAccessTokenExpired(at date: Date = .now) throws -> Bool {
        try read()?.isAccessTokenExpired(at: date) ?? true
    }

    func isAccessTokenExpiringSoon(
        at date: Date = .now,
        leeway: TimeInterval = 60
    ) throws -> Bool {
        try read()?.isAccessTokenExpiringSoon(at: date, leeway: leeway) ?? true
    }

    func logout() throws {
        try storage.delete()
    }
}
