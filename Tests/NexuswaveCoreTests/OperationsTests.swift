// =============================================================================
// NEXUSWAVE-IOS - OperationsTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// What is read of alarms, audio and chains, the catalogue, and what may be ordered and by whom.

import XCTest
@testable import NexuswaveCore

final class OperationsParsingTests: XCTestCase {
    func testAlarmsThatDoNotFollowTheContractAreLeftOut() {
        let alarms = alarmsOf("""
        {"active":[{"node_id":"tx-1","code":"level_silence","severity":"critical","acknowledged":true,"acknowledged_by":"ana"},
        {"node_id":"../x","code":"a","severity":"info"},{"node_id":"tx-1","code":"a","severity":"loud"}],"history":[]}
        """)
        XCTAssertEqual(alarms?.active, [Alarm("tx-1", "level_silence", .critical, "", true, "ana")])
        XCTAssertNil(alarmsOf("{}"))
        XCTAssertNil(alarmsOf("<html>"))
    }

    func testTheReadingTheTimeAndThePersonOfAnAlarmAreRead() {
        let alarms = alarmsOf("""
        {"active":[{"node_id":"mpx-1","code":"level_silence","severity":"critical","acknowledged":false,"message":"level_dbfs -70 [simulated]",
        "since_ms":5,"updated_ms":6}],"history":[{"node_id":"mpx-1","code":"level_silence","severity":"critical","kind":"acknowledged",
        "at_ms":1766000000000,"actor":"ana"}]}
        """)
        XCTAssertEqual(alarms?.active.first?.sinceMs, 5)
        XCTAssertEqual(alarms?.history, [AlarmChange(node: "mpx-1", code: "level_silence", severity: .critical, kind: "acknowledged",
                                                     atMs: 1_766_000_000_000, actor: "ana")])
        XCTAssertEqual(readingOf(alarms?.active.first?.message ?? ""), Reading(text: "level_dbfs -70", simulated: true))
        XCTAssertEqual(readingOf("[simulated]"), Reading(text: "", simulated: true))
        XCTAssertEqual(readingOf("temperature 70"), Reading(text: "temperature 70", simulated: false))
    }

    func testAClearedAlarmSaysHowLongItWasActive() {
        func at(_ kind: String, _ ms: Int, _ code: String = "level_silence") -> AlarmChange {
            AlarmChange(node: "mpx-1", code: code, severity: .critical, kind: kind, atMs: ms)
        }
        let history = [
            at("cleared", 200_000), at("raised", 90_000), at("raised", 80_000, "level_high"), at("acknowledged", 70_000),
            at("raised", 60_000), at("cleared", 50_000), at("raised", 10_000),
        ]
        XCTAssertEqual(lastedMs(history, 0), 140_000)
        XCTAssertEqual(lastedMs(history, 5), 40_000)
        XCTAssertNil(lastedMs(history, 1))
        XCTAssertNil(lastedMs([at("cleared", 5)], 0))
        XCTAssertEqual([8_200, 125_000, 12_000_000, -5].map(durationText), ["8 s", "2 min 5 s", "3 h 20 min", "0 s"])
    }

    func testANodeWithoutLevelIsNotInvented() {
        let chain = audioOf("""
        {"simulated":false,"nodes":[{"node_id":"a","level_dbfs":-12.5,"clock_drift_ppm":1.5,"rtp":{"received":10,"lost":1,"reordered":2},
        "peak_limiter":{"enabled":true,"active":false},"rds":{"pi":"E201","ps":"RADIO"}},{"node_id":"b"}]}
        """)
        XCTAssertEqual(chain?.nodes.map(\.node), ["a"])
        XCTAssertEqual(chain?.nodes.first?.received, 10)
        XCTAssertEqual(chain?.nodes.first?.ps, "RADIO")
        XCTAssertNil(audioOf("{}"))
    }

    func testChainsThatCannotBeOrderedAreNotOffered() {
        let state = redundancyOf("""
        {"simulated":true,"chains":[{"chain_id":"program","active":"main","mode":"manual","locks":["flapping"],
        "legs":[{"leg":"backup","health":"failed","usable":false,"reasons":["link"]}]},
        {"chain_id":"a/b","active":"main"},{"chain_id":"c","active":"other"}]}
        """)
        XCTAssertEqual(state?.chains.map(\.id), ["program"])
        XCTAssertEqual(state?.chains.first?.manual, true)
        XCTAssertEqual(state?.chains.first?.legs, [LegState(leg: .backup, health: "failed", usable: false, reasons: ["link"])])
    }

    func testTheNewestEventsComeFirstAndOnlyAFew() {
        let items = (1...8).map { "{\"sequence\":\($0),\"kind\":\"switch\"}" }.joined(separator: ",")
        XCTAssertEqual(eventsOf("{\"events\":[\(items)]}", keep: 3).map(\.sequence), [8, 7, 6])
        XCTAssertTrue(eventsOf("nonsense").isEmpty)
    }

    func testEveryAlarmOfTheCatalogueHasTheEightLanguages() {
        XCTAssertFalse(AlarmCatalogue.codes.isEmpty)
        for code in AlarmCatalogue.codes {
            for language in languages {
                let text = AlarmCatalogue.text(code, language)
                XCTAssertTrue(!text.title.isEmpty && !text.action.isEmpty && text.title != code, "\(code) \(language)")
            }
        }
        XCTAssertEqual(AlarmCatalogue.text("not_known", "es"), AlarmText("not_known", ""))
    }

    func testOnlyStartingATransmitterSwitchesRfOnAndOnlyAdminsAndTechniciansRestart() {
        XCTAssertEqual(OrderKind.allCases.filter(\.startsRf), [.start])
        XCTAssertEqual(ordersFor("admin"), OrderKind.allCases)
        XCTAssertEqual(ordersFor("technician"), OrderKind.allCases)
        XCTAssertEqual(ordersFor("operator"), [.identify, .start, .stop])
        XCTAssertTrue(ordersFor("observer").isEmpty)
    }

    func testTheProbeReadsTheOperationsAndAChainWithItsEvents() async {
        let answers = Answers { request in
            let text: String
            switch request.route {
            case "/healthz": text = #"{"status":"ok"}"#
            case "/api/v1/info": text = #"{"name":"nexuswave-server","version":"0.0.2"}"#
            case "/api/v1/nodes": text = #"{"nodes":[]}"#
            case "/api/v1/alarms": text = #"{"active":[],"history":[]}"#
            case "/api/v1/redundancy": text = #"{"chains":[{"chain_id":"program-sim","active":"backup","legs":[]}]}"#
            case "/api/v1/redundancy/program-sim/events": text = #"{"events":[{"sequence":1,"kind":"switch","leg":"backup"}]}"#
            default: return .got(status: 404, body: "{}")
            }
            return .got(status: 200, body: text)
        }
        guard case .ok(let answer) = await probe(Http(answers), testTarget, bearer: "t") else { return XCTFail("no answer") }
        XCTAssertNotNil(answer.alarms)
        XCTAssertNil(answer.audio)
        XCTAssertEqual(answer.redundancy?.chains.first?.events.first?.kind, "switch")
    }
}

@MainActor
final class OrderTests: XCTestCase {
    private func signedIn(_ role: String, answer: Reply = .got(status: 202, body: "{}")) async -> (AccountController, Answers) {
        let answers = Answers { request in
            if request.route == "/api/v1/login" { return .got(status: 200, body: "{\"token\":\"t\",\"name\":\"m\",\"role\":\"\(role)\"}") }
            if request.route == "/api/v1/commands" { return .got(status: 200, body: #"{"commands":[{"node_id":"tx-1","name":"identify","status":"sent"}]}"#) }
            return answer
        }
        let account = AccountController(api: NexuswaveApi(Http(answers)), vault: CredentialVault(MemoryStore()))
        await account.signIn(testTarget, user: "m", password: "a long password", code: "", remember: false)
        return (account, answers)
    }

    private func sent(_ answers: Answers) -> [HttpRequest] { answers.requests.filter { $0.route != "/api/v1/login" && $0.route != "/api/v1/commands" } }

    func testStartingATransmissionNeedsTheSwitchOfThePageAndOnlyItCarriesTheConfirmation() async {
        let (account, answers) = await signedIn("operator")
        await account.order("tx-1", .start, allowStart: false)
        XCTAssertTrue(sent(answers).isEmpty)
        await account.order("tx-1", .stop, allowStart: false)
        await account.order("tx-1", .start, allowStart: true)
        let requests = sent(answers)
        XCTAssertEqual(requests.map(\.route), ["/api/v1/nodes/tx-1/commands", "/api/v1/nodes/tx-1/commands"])
        XCTAssertFalse(body(requests[0])["confirm"].exists)
        XCTAssertTrue(body(requests[1])["confirm"].bool)
        XCTAssertEqual(account.notice, .orderSent)
        XCTAssertEqual(account.orders?.count, 1)
        await account.signOut()
        XCTAssertNil(account.orders)
    }

    func testAnOperatorNeverAsksToRestartANodeAndATechnicianDoes() async {
        let (operatorAccount, operatorAnswers) = await signedIn("operator")
        await operatorAccount.order("tx-1", .restart, allowStart: true)
        XCTAssertTrue(sent(operatorAnswers).isEmpty)
        let (technician, technicianAnswers) = await signedIn("technician")
        await technician.order("tx-1", .restart, allowStart: false)
        XCTAssertEqual(body(sent(technicianAnswers)[0])["name"].string, "restart")
    }

    func testAnObserverOrdersNothingAndAnOddIdentifierIsNotSent() async {
        let (observer, answers) = await signedIn("observer")
        await observer.acknowledge(Alarm("tx-1", "level_silence", .critical, "", false, ""))
        await observer.orderChain("program", .unlock)
        await observer.order("tx-1", .identify, allowStart: true)
        await observer.refreshOrders()
        XCTAssertEqual(answers.requests.count, 1)
        let (admin, other) = await signedIn("admin")
        await admin.order("../backup", .identify, allowStart: false)
        XCTAssertTrue(sent(other).isEmpty)
        XCTAssertEqual(admin.notice, .refused)
    }

    func testTheChainOrdersAndTheAcknowledgement() async {
        let (account, answers) = await signedIn("operator")
        await account.orderChain("program", .select(.backup))
        await account.orderChain("program", .release)
        await account.acknowledge(Alarm("tx-1", "level_silence", .critical, "", false, ""))
        XCTAssertEqual(sent(answers).map(\.route),
                       ["/api/v1/redundancy/program/override", "/api/v1/redundancy/program/release", "/api/v1/alarms/acknowledge"])
        XCTAssertEqual(body(sent(answers)[0])["leg"].string, "backup")
        XCTAssertEqual(account.notice, .done)
    }

    func testAnEndedSessionIsForgottenAndARefusalKeepsItsReason() async {
        let (account, _) = await signedIn("admin", answer: .got(status: 503, body: #"{"error":"no_broker"}"#))
        await account.order("tx-1", .identify, allowStart: false)
        XCTAssertEqual(account.notice, .refused)
        XCTAssertEqual(account.detail, "no_broker")
        let (other, _) = await signedIn("admin", answer: .got(status: 401, body: "{}"))
        await other.orderChain("program", .unlock)
        XCTAssertNil(other.session)
        XCTAssertEqual(other.notice, .expired)
    }
}
