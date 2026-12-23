// =============================================================================
// NEXUSWAVE-IOS - Link.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The state of the link with the server and what it reads. Orders are sent only by ServerApi.swift, after a confirmation.

import Foundation

public struct Node: Equatable, Sendable {
    public let id: String
    public let online: Bool
    public let lastMessage: String

    public init(_ id: String, _ online: Bool, _ lastMessage: String) {
        self.id = id
        self.online = online
        self.lastMessage = lastMessage
    }
}

public enum Connection: Equatable, Sendable { case notConfigured, connecting, connected, stale, notConnected }

public enum Failure: Equatable, Sendable { case unreachable, certificate, notNexuswave }

/// `nodes` is nil when the server did not let them be read: `locked` then says it asks for a sign-in.
public struct Answer: Equatable, Sendable {
    public var version: String?
    public var nodes: [Node]?
    public var locked: Bool
    /// Nil when the server did not answer them, as one older than these routes does.
    public var alarms: Alarms?
    public var audio: AudioChain?
    public var redundancy: Redundancy?

    public init(version: String?, nodes: [Node]?, locked: Bool, alarms: Alarms? = nil, audio: AudioChain? = nil, redundancy: Redundancy? = nil) {
        self.version = version
        self.nodes = nodes
        self.locked = locked
        self.alarms = alarms
        self.audio = audio
        self.redundancy = redundancy
    }
}

public enum Attempt: Equatable, Sendable {
    case ok(Answer)
    case failed(Failure)
}

public func nodesOf(_ body: String) -> [Node]? {
    guard let list = JSON.object(body)?["nodes"].list else { return nil }
    return list.filter { $0.object != nil }.map { Node($0["node_id"].string, $0["online"].bool, $0["last_message"].string) }
}

private let probeTimeout: TimeInterval = 4

private func failureOf(_ reason: Lost) -> Failure { reason == .certificate ? .certificate : .unreachable }

private func read(_ http: Http, _ target: Target, _ route: String, _ secret: String?, limit: Int = 65_536) async -> String? {
    let reply = await http.send(HttpRequest(target: target, method: "GET", route: route, bearer: secret, limit: limit, timeout: probeTimeout))
    if case .got(200, let body) = reply { return body }
    return nil
}

/// The health route gets no secret; the others get the session or the read token, when there is one.
public func probe(_ http: Http, _ target: Target, bearer: String?) async -> Attempt {
    let health = await http.send(HttpRequest(target: target, method: "GET", route: "/healthz", limit: 4_096, timeout: probeTimeout))
    switch health {
    case .none(let reason): return .failed(failureOf(reason))
    case .got(let status, let body):
        guard status == 200, JSON.object(body)?["status"].text == "ok" else { return .failed(.notNexuswave) }
    }
    let secret = bearer.flatMap { isToken($0) ? $0 : nil }
    let info = await http.send(HttpRequest(
        target: target, method: "GET", route: "/api/v1/info", bearer: secret, limit: 4_096, timeout: probeTimeout))
    let version: String
    switch info {
    case .none(let reason): return .failed(failureOf(reason))
    case .got(let status, let body):
        if status == 401 || status == 429 { return .ok(Answer(version: nil, nodes: nil, locked: true)) }
        guard status == 200, let name = JSON.object(body), name["name"].string.lowercased().contains("nexuswave") else {
            return .failed(.notNexuswave)
        }
        version = String(name["version"].string.prefix(32))
    }
    let nodes = await read(http, target, "/api/v1/nodes", secret).flatMap(nodesOf)
    // Without the nodes there is no permission to read; the other routes are not tried.
    if nodes == nil { return .ok(Answer(version: version, nodes: nil, locked: false)) }
    let alarms = await read(http, target, "/api/v1/alarms", secret, limit: 524_288).flatMap(alarmsOf)
    let audio = await read(http, target, "/api/v1/chain", secret).flatMap(audioOf)
    let redundancy = await redundancyWithEvents(http, target, secret)
    return .ok(Answer(version: version, nodes: nodes, locked: false, alarms: alarms, audio: audio, redundancy: redundancy))
}

private let chainsWithEvents = 4

private func redundancyWithEvents(_ http: Http, _ target: Target, _ secret: String?) async -> Redundancy? {
    guard var state = await read(http, target, "/api/v1/redundancy", secret).flatMap(redundancyOf) else { return nil }
    for index in state.chains.indices.prefix(chainsWithEvents) {
        let route = "/api/v1/redundancy/\(state.chains[index].id)/events"
        if let body = await read(http, target, route, secret, limit: 262_144) { state.chains[index].events = eventsOf(body) }
    }
    return state
}

/// An answer older than this is no longer the current state. In seconds.
public let staleAfter: TimeInterval = 10

public struct LinkView: Equatable, Sendable {
    public var connection: Connection
    public var answer: Answer?
    public var age: TimeInterval?
    public var failure: Failure?

    public init(connection: Connection, answer: Answer? = nil, age: TimeInterval? = nil, failure: Failure? = nil) {
        self.connection = connection
        self.answer = answer
        self.age = age
        self.failure = failure
    }
}

/// The state of the link from the attempts. Times are of a monotonic clock, in seconds; a result of an attempt started
/// before the last `reset` is dropped: it belongs to other settings.
public struct LinkTracker: Sendable {
    private var generation = 0
    private var answer: Answer?
    private var answeredAt: TimeInterval = 0
    private var failure: Failure?

    public init() {}

    public mutating func reset() {
        generation += 1
        answer = nil
        failure = nil
    }

    /// The ticket to give back with the result of an attempt.
    public func begin() -> Int { generation }

    public mutating func finished(_ ticket: Int, _ attempt: Attempt, now: TimeInterval) {
        guard ticket == generation else { return }
        switch attempt {
        case .ok(let result):
            answer = result
            answeredAt = now
            failure = nil
        case .failed(let reason):
            failure = reason
        }
    }

    public func view(configured: Bool, now: TimeInterval) -> LinkView {
        guard configured else { return LinkView(connection: .notConfigured) }
        let age = answer == nil ? nil : max(0, now - answeredAt)
        let connection: Connection
        if failure != nil {
            connection = .notConnected
        } else if let age {
            connection = age > staleAfter ? .stale : .connected
        } else {
            connection = .connecting
        }
        return LinkView(connection: connection, answer: answer, age: age, failure: failure)
    }
}
