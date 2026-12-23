// =============================================================================
// NEXUSWAVE-IOS - AccountModel.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Accounts and roles as the application sees them.

import Foundation

/// What an account may be offered. The server decides again on every request.
public enum Right: CaseIterable, Sendable {
    case seeUpdates, checkUpdates, installUpdates, backup
    /// Acknowledge an alarm.
    case acknowledge
    /// Give orders to nodes and chains.
    case order
}

public func rights(ofRole role: String) -> Set<Right> {
    switch role {
    case "admin": return Set(Right.allCases)
    case "technician": return [.seeUpdates, .checkUpdates, .acknowledge, .order]
    case "operator": return [.acknowledge, .order]
    default: return []
    }
}

/// The key of the words of a role.
public func roleKey(_ role: String) -> String {
    ["admin", "technician", "operator", "observer"].contains(role) ? "role_" + role : "role_unknown"
}

/// A signed in account. `recoveryLeft` is set when it signed in with a recovery code. Kept in memory only and tied to
/// the server it was given by.
public struct Session: Equatable, Sendable {
    public let target: Target
    public let token: String
    public let name: String
    public let role: String
    public let twoFactor: Bool
    public let recoveryLeft: Int?

    public init(target: Target, token: String, name: String, role: String, twoFactor: Bool, recoveryLeft: Int? = nil) {
        self.target = target
        self.token = token
        self.name = name
        self.role = role
        self.twoFactor = twoFactor
        self.recoveryLeft = recoveryLeft
    }
}

public enum Login: Equatable, Sendable {
    case ok(Session)
    /// The password was right and the account asks for a one-time code.
    case codeRequired
    case refused
    case tooMany
    /// The server keeps no accounts.
    case noAccounts
    case unexpected
    case none(Lost)
}

/// The answer to a request of a signed in account.
public enum Answered<Value: Sendable>: Sendable {
    case ok(Value)
    /// The session is over.
    case expired
    case forbidden
    /// The server said no, with its own short reason.
    case refused(String)
    case none(Lost)
}
