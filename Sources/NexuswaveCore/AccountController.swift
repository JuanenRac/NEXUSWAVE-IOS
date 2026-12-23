// =============================================================================
// NEXUSWAVE-IOS - AccountController.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The account of this run of the application. Nothing of it is written anywhere but the remembered sign-in, and only
// when the person asked. An answer that arrives after signing out is dropped.

import Combine
import Foundation

/// What the last action ended in.
public enum Notice: String, Sendable {
    case codeRequired = "notice_code_required", wrongLogin = "notice_wrong_login", tooMany = "notice_too_many"
    case noAccounts = "notice_no_accounts", unexpected = "notice_unexpected", expired = "notice_expired"
    case forbidden = "notice_forbidden", refused = "notice_refused", unreachable = "notice_unreachable"
    case certificate = "notice_certificate", noNetwork = "notice_no_network", tooLarge = "notice_too_large"
    case upToDate = "notice_up_to_date", planReady = "notice_plan_ready", started = "notice_started"
    case done = "notice_done", orderSent = "notice_order_sent"

    public init(_ reason: Lost) {
        switch reason {
        case .unreachable: self = .unreachable
        case .certificate: self = .certificate
        case .noNetwork: self = .noNetwork
        case .tooLarge: self = .tooLarge
        }
    }
}

@MainActor
public final class AccountController: ObservableObject {
    @Published public private(set) var session: Session?
    @Published public private(set) var busy = false
    @Published public private(set) var notice: Notice?
    /// The short reason the server gave, when it gave one.
    @Published public private(set) var detail = ""
    /// The latest orders, as the server lists them.
    @Published public private(set) var orders: [Sent]?

    private let api: ServerApi
    private let vault: CredentialVault
    private var epoch = 0

    public init(api: ServerApi, vault: CredentialVault) {
        self.api = api
        self.vault = vault
    }

    public var rights: Set<Right> { session.map { NexuswaveCore.rights(ofRole: $0.role) } ?? [] }

    public func remembered(_ target: Target) -> StoredCredentials? { vault.load(target.base) }

    public func forget(_ target: Target) { vault.forget(target.base) }

    public func clearNotice() {
        notice = nil
        detail = ""
    }

    /// One thing at a time; `done` runs only when nobody signed out in the meantime.
    private func start<Value>(_ ask: () async -> Value, _ done: (Value) async -> Void) async {
        if busy { return }
        busy = true
        clearNotice()
        let mine = epoch
        let result = await ask()
        if mine != epoch { return }
        busy = false
        await done(result)
    }

    public func signIn(_ target: Target, user: String, password: String, code: String, remember: Bool) async {
        await start({ await api.login(target, user: user, password: password, code: code) }) { result in
            switch result {
            case .ok(let given):
                session = given
                // Only what the server accepted is kept, and the one-time code never is.
                if remember { vault.save(target.base, user, password) } else { vault.forget(target.base) }
            case .codeRequired: notice = .codeRequired
            case .refused: notice = .wrongLogin
            case .tooMany: notice = .tooMany
            case .noAccounts: notice = .noAccounts
            case .unexpected: notice = .unexpected
            case .none(let reason): notice = Notice(reason)
            }
        }
    }

    /// Forgets the session on the phone at once, and then tells the server.
    public func signOut() async {
        guard let old = session else { return }
        drop()
        await api.logout(old)
    }

    /// The session is no longer usable: the server ended it, or the server configured is another one.
    public func drop() {
        epoch += 1
        session = nil
        orders = nil
        busy = false
        clearNotice()
    }

    private func asked<Value: Sendable>(_ ask: (Session) async -> Answered<Value>, _ done: (Value) async -> Void) async {
        guard let current = session else { return }
        await start({ await ask(current) }) { result in
            switch result {
            case .ok(let value): await done(value)
            case .expired:
                drop()
                notice = .expired
            case .forbidden: notice = .forbidden
            case .refused(let reason):
                detail = reason
                notice = .refused
            case .none(let reason): notice = Notice(reason)
            }
        }
    }

    /// Called only from the confirmation of the screen; the server decides again.
    public func acknowledge(_ alarm: Alarm) async {
        guard rights.contains(.acknowledge) else { return }
        await asked({ await api.acknowledge($0, alarm: alarm) }) { _ in notice = .done }
    }

    public func orderChain(_ chain: String, _ order: ChainOrder) async {
        guard rights.contains(.order) else { return }
        await asked({ await api.orderChain($0, chain: chain, order: order) }) { _ in notice = .done }
    }

    /// `allowStart` is the switch of the orders page: without it an order that switches RF on is never sent.
    public func order(_ node: String, _ kind: OrderKind, allowStart: Bool) async {
        guard let session, ordersFor(session.role).contains(kind), !kind.startsRf || allowStart else { return }
        await asked({ await api.order($0, node: node, kind: kind) }) { _ in await refreshOrders(after: .orderSent) }
    }

    public func refreshOrders(after: Notice? = nil) async {
        guard rights.contains(.order) else { return }
        await asked({ await api.orders($0) }) { list in
            orders = list
            notice = after
        }
    }
}
