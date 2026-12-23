// =============================================================================
// NEXUSWAVE-IOS - Support.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// What the tests put in the place of the network and of the Keychain.

import Foundation
@testable import NexuswaveCore

final class Answers: Transport, @unchecked Sendable {
    private let lock = NSLock()
    private var seen: [HttpRequest] = []
    var answer: (HttpRequest) -> Reply

    init(_ answer: @escaping (HttpRequest) -> Reply = { _ in .got(status: 404, body: "{}") }) { self.answer = answer }

    var requests: [HttpRequest] {
        lock.lock()
        defer { lock.unlock() }
        return seen
    }

    func perform(_ request: HttpRequest, url: URL) async -> Reply {
        lock.lock()
        seen.append(request)
        lock.unlock()
        return answer(request)
    }
}

final class MemoryStore: SecretStore {
    var values: [String: String] = [:]
    func get(_ key: String) -> String? { values[key] }
    func put(_ key: String, _ value: String) { values[key] = value }
    func remove(_ key: String) { values[key] = nil }
}

let testTarget = Target(base: "https://192.0.2.10:443")

func body(_ request: HttpRequest) -> JSON {
    guard case .json(let text)? = request.payload, let read = JSON.object(text) else { return JSON(nil) }
    return read
}
