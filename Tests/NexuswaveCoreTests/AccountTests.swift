// =============================================================================
// NEXUSWAVE-IOS - AccountTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Signing in and out, the roles and the remembered sign-in.

import XCTest
@testable import NexuswaveCore

@MainActor
final class AccountTests: XCTestCase {
    private let password = "a long password"

    private func server(role: String = "admin", status: Int = 200, error: String = "") -> Answers {
        Answers { request in
            guard request.route == "/api/v1/login" else { return .got(status: 200, body: "{}") }
            if status != 200 { return .got(status: status, body: "{\"error\":\"\(error)\"}") }
            return .got(status: 200, body: "{\"token\":\"t\",\"name\":\"maria\",\"role\":\"\(role)\",\"totp\":true}")
        }
    }

    private func controller(_ answers: Answers, _ store: MemoryStore = MemoryStore()) -> AccountController {
        AccountController(api: NexuswaveApi(Http(answers)), vault: CredentialVault(store))
    }

    func testARememberedSignInIsKeptOnlyWhenAskedAndNeverTheCode() async {
        let store = MemoryStore()
        let account = controller(server(), store)
        await account.signIn(testTarget, user: "maria", password: password, code: "123456", remember: false)
        XCTAssertEqual(account.session?.role, "admin")
        XCTAssertTrue(store.values.isEmpty)
        await account.signOut()
        XCTAssertNil(account.session)
        await account.signIn(testTarget, user: "maria", password: password, code: "123456", remember: true)
        XCTAssertEqual(account.remembered(testTarget)?.password, password)
        XCTAssertFalse(store.values.values.contains { $0.contains("123456") })
        XCTAssertNil(account.remembered(Target(base: "https://192.0.2.99:443")))
    }

    func testTheAnswersOfASignIn() async {
        let cases: [(Int, String, Notice)] = [
            (401, "code_required", .codeRequired), (401, "unauthorized", .wrongLogin), (429, "", .tooMany),
            (503, "no_storage", .noAccounts), (500, "", .unexpected),
        ]
        for (status, error, notice) in cases {
            let store = MemoryStore()
            let account = controller(server(status: status, error: error), store)
            await account.signIn(testTarget, user: "maria", password: password, code: "", remember: true)
            XCTAssertNil(account.session)
            XCTAssertEqual(account.notice, notice)
            XCTAssertTrue(store.values.isEmpty)
        }
    }

    func testTheCodeTravelsOnlyWhenWritten() async {
        let answers = server()
        let account = controller(answers)
        await account.signIn(testTarget, user: "maria", password: password, code: "", remember: false)
        await account.signOut()
        XCTAssertFalse(body(answers.requests[0])["code"].exists)
        XCTAssertEqual(answers.requests[1].route, "/api/v1/logout")
        XCTAssertEqual(answers.requests[1].bearer, "t")
    }

    func testRolesAreTheOnesOfTheServer() {
        XCTAssertEqual(rights(ofRole: "admin"), Set(Right.allCases))
        XCTAssertEqual(rights(ofRole: "technician"), [.seeUpdates, .checkUpdates, .acknowledge, .order])
        XCTAssertEqual(rights(ofRole: "operator"), [.acknowledge, .order])
        XCTAssertTrue(rights(ofRole: "observer").isEmpty)
        XCTAssertTrue(rights(ofRole: "boss").isEmpty)
        XCTAssertEqual(roleKey("boss"), "role_unknown")
    }
}
