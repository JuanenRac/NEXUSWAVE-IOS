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
    func acknowledge(_ session: Session, alarm: Alarm) async -> Answered<Void>
    func orderChain(_ session: Session, chain: String, order: ChainOrder) async -> Answered<Void>
    func order(_ session: Session, node: String, kind: OrderKind) async -> Answered<Void>
    func orders(_ session: Session) async -> Answered<[Sent]>
    func updates(_ session: Session) async -> Answered<UpdateStatus>
    func check(_ session: Session, component: String) async -> Answered<Checked>
    func install(_ session: Session, plan: Plan) async -> Answered<Void>
    func rollback(_ session: Session, component: String) async -> Answered<Void>
    func upload(_ session: Session, upload: Upload) async -> Answered<Void>
    /// The encrypted file, as text.
    func backup(_ session: Session, passphrase: String) async -> Answered<String>
}

private let updateRoute = "/api/v1/update"
private let downloadTimeout: TimeInterval = 180

private func nonEmpty(_ json: JSON) -> String? { json.string.isEmpty ? nil : json.string }

func statusOf(_ data: JSON) -> UpdateStatus {
    guard data["enabled"].bool else { return UpdateStatus(enabled: false) }
    let keyed = data["keyConfigured"].bool
    let components = data["components"].object ?? [:]
    let programs = components.keys.sorted().map { id -> Program in
        let entry = data["components"][id]
        let installed = nonEmpty(entry["installed"])
        let previous = nonEmpty(entry["previous"])
        return Program(id: id, installed: installed, canRestore: previous != nil && previous != installed)
    }
    let planData = data["plan"]
    let plan = planData.object == nil ? nil : Plan(
        id: planData["id"].string, component: planData["component"].string, version: planData["version"].string,
        current: nonEmpty(planData["current"]), installable: true)
    let job = data["job"]
    let last: JSON? = job.object != nil ? job : data["history"].list?.first
    let names = job.object != nil ? ["kind", "component", "version", "state", "error"] : ["kind", "component", "to", "result", "error"]
    let report = last.map { entry in names.compactMap { nonEmpty(entry[$0]) }.joined(separator: " ") }
    return UpdateStatus(
        enabled: true, github: keyed && data["sources"]["github"].bool, upload: keyed && data["sources"]["package"].bool,
        busy: job["state"].string == "running", programs: programs, plan: plan, report: report)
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

    public func acknowledge(_ session: Session, alarm: Alarm) async -> Answered<Void> {
        await call(session, "POST", "/api/v1/alarms/acknowledge", body: ["node_id": alarm.node, "code": alarm.code]) { _, _ in () }
    }

    // The identifiers are checked to be plain path segments before they are written in a route.
    public func orderChain(_ session: Session, chain: String, order: ChainOrder) async -> Answered<Void> {
        guard isIdentifier(chain) else { return .refused("") }
        let action: String
        var body: [String: Any] = [:]
        switch order {
        case .select(let leg):
            action = "override"
            body = ["leg": leg.rawValue]
        case .release: action = "release"
        case .unlock: action = "unlock"
        }
        return await call(session, "POST", "/api/v1/redundancy/\(chain)/\(action)", body: body) { _, _ in () }
    }

    public func order(_ session: Session, node: String, kind: OrderKind) async -> Answered<Void> {
        guard isIdentifier(node) else { return .refused("") }
        var body: [String: Any] = ["name": kind.rawValue]
        if kind.startsRf { body["confirm"] = true }
        return await call(session, "POST", "/api/v1/nodes/\(node)/commands", body: body) { _, _ in () }
    }

    public func orders(_ session: Session) async -> Answered<[Sent]> {
        await call(session, "GET", "/api/v1/commands", limit: 262_144) { _, text in commandsOf(text) ?? [] }
    }

    public func updates(_ session: Session) async -> Answered<UpdateStatus> {
        await call(session, "GET", updateRoute) { data, _ in statusOf(data) }
    }

    public func check(_ session: Session, component: String) async -> Answered<Checked> {
        await call(session, "POST", updateRoute + "/check", body: ["component": component], timeout: downloadTimeout) { data, _ in
            data["upToDate"].bool ? Checked.upToDate : Checked.planReady
        }
    }

    public func install(_ session: Session, plan: Plan) async -> Answered<Void> {
        await call(session, "POST", updateRoute + "/apply", body: ["plan": plan.id, "confirm": plan.component]) { _, _ in () }
    }

    public func rollback(_ session: Session, component: String) async -> Answered<Void> {
        await call(session, "POST", updateRoute + "/rollback", body: ["component": component, "confirm": component]) { _, _ in () }
    }

    public func upload(_ session: Session, upload: Upload) async -> Answered<Void> {
        guard ["server", "studio"].contains(upload.component) else { return .refused("") }
        return await call(
            session, "POST", "\(updateRoute)/package?component=\(upload.component)", payload: .file(upload.file),
            headers: ["x-nexuswave-signature": Data(upload.signature.utf8).base64EncodedString()], timeout: downloadTimeout) { _, _ in () }
    }

    public func backup(_ session: Session, passphrase: String) async -> Answered<String> {
        await call(session, "POST", "/api/v1/backup", body: ["passphrase": passphrase], limit: backupMaxBytes) { _, text in text }
    }

    private func call<Value: Sendable>(
        _ session: Session, _ method: String, _ route: String, body: [String: Any]? = nil, payload: Payload? = nil,
        headers: [String: String] = [:], timeout: TimeInterval = 30, limit: Int = 65_536, read: (JSON, String) -> Value
    ) async -> Answered<Value> {
        let sent = payload ?? body.map { .json(JSON.encode($0)) }
        let reply = await http.send(HttpRequest(
            target: session.target, method: method, route: route, bearer: session.token, payload: sent, headers: headers,
            limit: limit, timeout: timeout))
        switch reply {
        case .none(let reason): return .none(reason)
        case .got(let status, let text):
            if status == 401 { return .expired }
            let reason = JSON.object(text)?["error"].string ?? ""
            if status == 403 && reason == "forbidden" { return .forbidden }
            if !(200...299).contains(status) { return .refused(reason) }
            guard let data = JSON.object(text) else { return .refused("") }
            return .ok(read(data, text))
        }
    }
}
