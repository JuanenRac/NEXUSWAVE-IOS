// =============================================================================
// NEXUSWAVE-IOS - MaintenanceTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Updates and backup: what the server says, what each role may ask and what travels.

import XCTest
@testable import NexuswaveCore

@MainActor
final class MaintenanceTests: XCTestCase {
    private let ready = #"{"enabled":true,"keyConfigured":true,"sources":{"github":true,"package":true},"components":{"server":{"installed":"0.0.2","previous":"0.0.1"}},"plan":{"id":"p1","component":"server","version":"0.0.3","current":"0.0.2"},"job":null}"#

    private func signedIn(_ role: String, status: String) async -> (AccountController, Answers) {
        let answers = Answers { request in
            switch request.route {
            case "/api/v1/login": return .got(status: 200, body: "{\"token\":\"t\",\"name\":\"m\",\"role\":\"\(role)\"}")
            case "/api/v1/update": return .got(status: 200, body: status)
            case "/api/v1/backup": return .got(status: 200, body: #"{"sealed":"x"}"#)
            default: return .got(status: 202, body: "{}")
            }
        }
        let account = AccountController(api: NexuswaveApi(Http(answers)), vault: CredentialVault(MemoryStore()))
        await account.signIn(testTarget, user: "m", password: "a long password", code: "", remember: false)
        return (account, answers)
    }

    private func posts(_ answers: Answers) -> [HttpRequest] { answers.requests.filter { $0.method == "POST" && $0.route != "/api/v1/login" } }

    func testWhatTheServerDoesNotSayIsOff() {
        XCTAssertEqual(statusOf(JSON.object(#"{"enabled":false}"#)!), UpdateStatus(enabled: false))
        let status = statusOf(JSON.object(ready)!)
        XCTAssertTrue(status.github && status.upload && !status.busy)
        XCTAssertEqual(status.programs, [Program(id: "server", installed: "0.0.2", canRestore: true)])
        XCTAssertNil(status.report)
    }

    func testInstallingAndGoingBackAreConfirmedByName() async {
        let (account, answers) = await signedIn("admin", status: ready)
        await account.install()
        XCTAssertTrue(posts(answers).isEmpty)
        await account.refreshUpdates()
        await account.install()
        await account.rollback("server")
        await account.rollback("studio")
        XCTAssertEqual(posts(answers).map(\.route), ["/api/v1/update/apply", "/api/v1/update/rollback"])
        XCTAssertEqual(body(posts(answers)[0])["confirm"].string, "server")
        XCTAssertEqual(account.notice, .started)
    }

    func testATechnicianChecksButNeverInstalls() async {
        let (account, answers) = await signedIn("technician", status: ready)
        await account.refreshUpdates()
        await account.install()
        await account.rollback("server")
        await account.makeBackup("a long passphrase")
        XCTAssertTrue(posts(answers).isEmpty)
        await account.check("server")
        XCTAssertEqual(posts(answers).map(\.route), ["/api/v1/update/check"])
        XCTAssertEqual(account.notice, .planReady)
    }

    func testAnOperatorSeesNoUpdates() async {
        let (account, answers) = await signedIn("operator", status: ready)
        await account.refreshUpdates()
        await account.check("server")
        XCTAssertEqual(answers.requests.count, 1)
    }

    func testAPackageTravelsWithItsSignature() async {
        let (account, answers) = await signedIn("admin", status: ready)
        await account.refreshUpdates()
        let file = URL(fileURLWithPath: "/tmp/nexuswave-server-0.0.3.tgz")
        await account.upload(Upload(component: "server", signature: "{}", file: file))
        let sent = posts(answers)[0]
        XCTAssertEqual(sent.route, "/api/v1/update/package?component=server")
        XCTAssertEqual(sent.headers["x-nexuswave-signature"], "e30=")
        XCTAssertEqual(sent.payload, .file(file))
    }

    func testABackupNeedsALongPassphraseAndGoesWithTheSession() async {
        let (account, answers) = await signedIn("admin", status: ready)
        await account.makeBackup("short")
        XCTAssertNil(account.backup)
        await account.makeBackup("a long passphrase")
        XCTAssertEqual(account.backup, #"{"sealed":"x"}"#)
        XCTAssertEqual(body(posts(answers)[0])["passphrase"].string, "a long passphrase")
        await account.signOut()
        XCTAssertNil(account.backup)
    }

    func testPackageNamesSayWhichProgramTheyAre() {
        XCTAssertEqual(componentOfPackage("nexuswave-server-1.2.3.tgz"), "server")
        XCTAssertEqual(componentOfPackage("nexuswave-studio-0.0.2.tgz"), "studio")
        for wrong in ["other-server-1.2.3.tgz", "nexuswave-server-1.2.3.zip", "nexuswave-server-1.2.tgz", "nexuswave-server-1..3.tgz"] {
            XCTAssertNil(componentOfPackage(wrong), wrong)
        }
    }
}
