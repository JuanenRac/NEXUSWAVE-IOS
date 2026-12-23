// =============================================================================
// NEXUSWAVE-IOS - Operations.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Alarms, audio and RDS, main and backup chains and orders, as the server answers them.

import Foundation

func isIdentifier(_ text: String) -> Bool {
    let first = Set("abcdefghijklmnopqrstuvwxyz0123456789")
    guard let start = text.first, first.contains(start), text.count <= 63 else { return false }
    return text.allSatisfy { first.contains($0) || $0 == "-" }
}

private func isCode(_ text: String) -> Bool {
    (1...64).contains(text.count) && text.allSatisfy { "abcdefghijklmnopqrstuvwxyz0123456789_".contains($0) }
}

public enum Severity: String, Sendable { case info, warning, critical }

private func severityOf(_ text: String) -> Severity? { Severity(rawValue: text.lowercased()) }

public struct Alarm: Equatable, Sendable {
    public let node: String
    public let code: String
    public let severity: Severity
    public let message: String
    public let acknowledged: Bool
    public let acknowledgedBy: String

    public init(_ node: String, _ code: String, _ severity: Severity, _ message: String, _ acknowledged: Bool, _ acknowledgedBy: String) {
        self.node = node
        self.code = code
        self.severity = severity
        self.message = message
        self.acknowledged = acknowledged
        self.acknowledgedBy = acknowledgedBy
    }
}

public struct AlarmChange: Equatable, Sendable {
    public let node: String
    public let code: String
    public let severity: Severity
    public let kind: String
}

public struct Alarms: Equatable, Sendable {
    public let active: [Alarm]
    public let history: [AlarmChange]
}

/// The figures of a node of the audio chain, with what it says of its RDS.
public struct AudioNode: Equatable, Sendable {
    public let node: String
    public let levelDbfs: Double
    public let driftPpm: Double
    public let received: Int
    public let lost: Int
    public let reordered: Int
    public let limiterEnabled: Bool
    public let limiterActive: Bool
    public let pi: String
    public let ps: String
}

public struct AudioChain: Equatable, Sendable {
    public let simulated: Bool
    public let nodes: [AudioNode]
}

public enum Leg: String, Sendable { case main, backup }

public struct LegState: Equatable, Sendable {
    public let leg: Leg
    public let health: String
    public let usable: Bool
    public let reasons: [String]
}

public struct SwitchEvent: Equatable, Sendable {
    public let sequence: Int
    public let kind: String
    public let reason: String
    public let leg: Leg?
    public let by: String
}

/// A main and backup chain. `locks` are the reasons that stop automatic switching.
public struct Chain: Equatable, Sendable {
    public let id: String
    public let active: Leg
    public let manual: Bool
    public let locks: [String]
    public let legs: [LegState]
    public var events: [SwitchEvent] = []
}

public struct Redundancy: Equatable, Sendable {
    public let simulated: Bool
    public var chains: [Chain]
}

private func words(_ list: JSON) -> [String] { (list.list ?? []).map { String($0.string.prefix(64)) } }

/// Entries that do not follow the contract are left out; nil when the answer is not one of the alarms.
public func alarmsOf(_ body: String) -> Alarms? {
    guard let data = JSON.object(body), let active = data["active"].list, let history = data["history"].list else { return nil }
    return Alarms(
        active: active.compactMap { item in
            let node = item["node_id"].string
            let code = item["code"].string
            guard let severity = severityOf(item["severity"].string), isIdentifier(node), isCode(code) else { return nil }
            return Alarm(node, code, severity, String(item["message"].string.prefix(256)), item["acknowledged"].bool,
                         String(item["acknowledged_by"].string.prefix(64)))
        },
        history: history.compactMap { item in
            guard let severity = severityOf(item["severity"].string) else { return nil }
            return AlarmChange(node: item["node_id"].string, code: item["code"].string, severity: severity, kind: item["kind"].string)
        })
}

public func audioOf(_ body: String) -> AudioChain? {
    guard let data = JSON.object(body), let nodes = data["nodes"].list else { return nil }
    return AudioChain(simulated: data["simulated"].bool, nodes: nodes.compactMap { item in
        // A node without a level is not invented.
        guard let level = item["level_dbfs"].double else { return nil }
        let rtp = item["rtp"], limiter = item["peak_limiter"], rds = item["rds"]
        return AudioNode(
            node: item["node_id"].string, levelDbfs: level, driftPpm: item["clock_drift_ppm"].double ?? 0,
            received: rtp["received"].int ?? 0, lost: rtp["lost"].int ?? 0, reordered: rtp["reordered"].int ?? 0,
            limiterEnabled: limiter["enabled"].bool, limiterActive: limiter["active"].bool,
            pi: String(rds["pi"].string.prefix(4)), ps: String(rds["ps"].string.prefix(8)))
    })
}

/// A chain without an identifier or whose selected leg is neither main nor backup is not shown: nothing could be ordered
/// of it safely.
private func chainOf(_ data: JSON) -> Chain? {
    let id = data["chain_id"].string
    guard isIdentifier(id), let active = Leg(rawValue: data["active"].string) else { return nil }
    let legs = (data["legs"].list ?? []).compactMap { item -> LegState? in
        guard let leg = Leg(rawValue: item["leg"].string) else { return nil }
        return LegState(leg: leg, health: item["health"].string, usable: item["usable"].bool, reasons: words(item["reasons"]))
    }
    return Chain(id: id, active: active, manual: data["mode"].string == "manual", locks: words(data["locks"]), legs: legs)
}

public func redundancyOf(_ body: String) -> Redundancy? {
    guard let data = JSON.object(body), let chains = data["chains"].list else { return nil }
    return Redundancy(simulated: data["simulated"].bool, chains: chains.compactMap(chainOf))
}

/// The newest `keep` events, newest first.
public func eventsOf(_ body: String, keep: Int = 5) -> [SwitchEvent] {
    let events = (JSON.object(body)?["events"].list ?? []).map { item in
        SwitchEvent(sequence: item["sequence"].int ?? 0, kind: item["kind"].string, reason: String(item["reason"].string.prefix(64)),
                    leg: Leg(rawValue: item["leg"].string), by: String(item["by"].string.prefix(64)))
    }
    return Array(events.sorted { $0.sequence > $1.sequence }.prefix(keep))
}

/// The orders a node takes. `startsRf` switches RF on and is only sent with the confirmation the server asks for.
public enum OrderKind: String, CaseIterable, Sendable {
    case identify
    case restart
    case start = "transmitter.start"
    case stop = "transmitter.stop"

    public var startsRf: Bool { self == .start }
}

/// The orders the account of `role` is offered. Restarting a node is for administrators and technicians only.
public func ordersFor(_ role: String) -> [OrderKind] {
    guard rights(ofRole: role).contains(.order) else { return [] }
    return OrderKind.allCases.filter { $0 != .restart || role == "admin" || role == "technician" }
}

/// An order about the chains: it changes which leg is selected and nothing else.
public enum ChainOrder: Equatable, Sendable {
    case select(Leg)
    case release
    case unlock
}

public struct Sent: Equatable, Sendable {
    public let node: String
    public let name: String
    public let status: String
    public let reason: String
}

public func commandsOf(_ body: String, keep: Int = 10) -> [Sent]? {
    guard let commands = JSON.object(body)?["commands"].list else { return nil }
    return commands.prefix(keep).map {
        Sent(node: $0["node_id"].string, name: $0["name"].string, status: $0["status"].string, reason: String($0["reason"].string.prefix(128)))
    }
}
