// =============================================================================
// NEXUSWAVE-IOS - CredentialVault.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The optional remembered sign-in: off by default, one per server, kept in a place that seals it (the Keychain).

import Foundation

/// A place that keeps a secret sealed. The application gives the Keychain.
public protocol SecretStore {
    func get(_ key: String) -> String?
    func put(_ key: String, _ value: String)
    func remove(_ key: String)
}

public struct StoredCredentials: Equatable, Sendable {
    public let origin: String
    public let username: String
    public let password: String
}

public struct CredentialVault {
    private let store: SecretStore

    public init(_ store: SecretStore) { self.store = store }

    private func key(_ origin: String) -> String { "credentials|" + origin }

    /// A blank user or password keeps nothing.
    public func save(_ origin: String, _ username: String, _ password: String) {
        if [origin, username, password].contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) { return }
        // The fields are joined by line breaks: a value with one cannot be kept faithfully.
        if origin.unicodeScalars.contains("\n") || username.unicodeScalars.contains("\n") { return }
        store.put(key(origin), [origin, username, password].joined(separator: "\n"))
    }

    /// The sign-in kept for `origin`; what cannot be read is dropped.
    public func load(_ origin: String) -> StoredCredentials? {
        guard let kept = store.get(key(origin)) else { return nil }
        let parts = kept.split(separator: "\n", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 3, parts[0] == origin else {
            store.remove(key(origin))
            return nil
        }
        return StoredCredentials(origin: parts[0], username: parts[1], password: parts[2])
    }

    public func forget(_ origin: String) { store.remove(key(origin)) }
}
