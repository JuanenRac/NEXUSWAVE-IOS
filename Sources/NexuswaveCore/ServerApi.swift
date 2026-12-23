// =============================================================================
// NEXUSWAVE-IOS - ServerApi.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The requests of a signed in account to NEXUSWAVE-SERVER. Only an order to start a transmitter switches RF on.

import Foundation

public protocol ServerApi: Sendable {
    func login(_ target: Target, user: String, password: String, code: String) async -> Login
    func logout(_ session: Session) async
}

public struct NexuswaveApi: ServerApi {
    private let http: Http

    public init(_ http: Http) { self.http = http }

    public func login(_ target: Target, user: String, password: String, code: String) async -> Login {
        var body: [String: Any] = ["name": user, "password": password]
        if !code.isEmpty { body["code"] = code }
        let reply = await http.send(HttpRequest(target: target, method: "POST", route: "/api/v1/login", payload: .json(JSON.encode(body))))
        switch reply {
        case .none(let reason): return .none(reason)
        case .got(let status, let text):
            if status == 429 { return .tooMany }
            if status == 503 { return .noAccounts }
            if status == 401 { return JSON.object(text)?["error"].string == "code_required" ? .codeRequired : .refused }
            guard status == 200, let data = JSON.object(text), let token = data["token"].text, !token.isEmpty else { return .unexpected }
            return .ok(Session(
                target: target, token: token, name: data["name"].string, role: data["role"].string, twoFactor: data["totp"].bool,
                recoveryLeft: data["recovery_codes_left"].int))
        }
    }

    public func logout(_ session: Session) async {
        _ = await http.send(HttpRequest(
            target: session.target, method: "POST", route: "/api/v1/logout", bearer: session.token, payload: .json("{}")))
    }
}
