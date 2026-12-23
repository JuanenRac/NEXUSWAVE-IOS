// =============================================================================
// NEXUSWAVE-IOS - LinkTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The probe of the server and the state of the link.

import XCTest
@testable import NexuswaveCore

final class LinkTests: XCTestCase {
    func testAServerThatAsksForASignInShowsNoData() async {
        let answers = Answers { $0.route == "/healthz" ? .got(status: 200, body: #"{"status":"ok"}"#) : .got(status: 401, body: "{}") }
        let attempt = await probe(Http(answers), testTarget, bearer: nil)
        XCTAssertEqual(attempt, .ok(Answer(version: nil, nodes: nil, locked: true)))
    }

    func testTheTokenReadsTheNodesAndTheHealthRouteNeverGetsIt() async {
        let answers = Answers { request in
            switch request.route {
            case "/healthz": return .got(status: 200, body: #"{"status":"ok"}"#)
            case "/api/v1/info": return .got(status: 200, body: #"{"name":"nexuswave-server","version":"0.0.2"}"#)
            case "/api/v1/nodes": return .got(status: 200, body: #"{"nodes":[{"node_id":"rds-1","online":true,"last_message":"status"}]}"#)
            default: return .got(status: 404, body: "{}")
            }
        }
        guard case .ok(let answer) = await probe(Http(answers), testTarget, bearer: "a-token") else { return XCTFail("no answer") }
        XCTAssertEqual(answer.nodes, [Node("rds-1", true, "status")])
        XCTAssertEqual(answer.version, "0.0.2")
        XCTAssertNil(answers.requests.first?.bearer)
        XCTAssertEqual(answers.requests.last?.bearer, "a-token")
    }

    func testAnotherServiceAndNoAnswerAreSaid() async {
        let other = Answers { _ in .got(status: 200, body: "<html>") }
        let attempt = await probe(Http(other), testTarget, bearer: nil)
        XCTAssertEqual(attempt, .failed(.notNexuswave))
        let silent = Answers { _ in .none(.certificate) }
        let refused = await probe(Http(silent), testTarget, bearer: "t")
        XCTAssertEqual(refused, .failed(.certificate))
        XCTAssertEqual(silent.requests.count, 1)
    }

    func testPlainHttpAndHeaderBreaksNeverReachTheNetwork() async {
        let answers = Answers()
        let http = Http(answers)
        _ = await http.send(HttpRequest(target: Target(base: "http://192.168.1.2:80"), method: "GET", route: "/healthz"))
        _ = await http.send(HttpRequest(target: testTarget, method: "GET", route: "/x", bearer: "a\r\nb"))
        XCTAssertTrue(answers.requests.isEmpty)
    }

    func testOldDataIsNotTheStateOfNow() {
        var tracker = LinkTracker()
        tracker.finished(tracker.begin(), .ok(Answer(version: "0.0.2", nodes: [], locked: false)), now: 0)
        XCTAssertEqual(tracker.view(configured: true, now: staleAfter).connection, .connected)
        XCTAssertEqual(tracker.view(configured: true, now: staleAfter + 1).connection, .stale)
        let before = tracker.begin()
        tracker.reset()
        tracker.finished(before, .failed(.unreachable), now: 0)
        XCTAssertEqual(tracker.view(configured: true, now: 0).connection, .connecting)
        XCTAssertEqual(tracker.view(configured: false, now: 0).connection, .notConfigured)
    }
}
