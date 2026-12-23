// =============================================================================
// NEXUSWAVE-IOS - PinnedCertificateTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The pinned certificate against a real TLS server on this computer: only on macOS, where the tests run.

#if os(macOS)
import XCTest
@testable import NexuswaveCore

final class PinnedCertificateTests: XCTestCase {
    private var folder: URL!
    private var server: Process!
    private var port = 0
    private var pin = ""

    private func tool(_ arguments: [String]) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = arguments
        process.currentDirectoryURL = folder
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 0, arguments.joined(separator: " "))
    }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("nexuswave-tls-" + UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try tool(["openssl", "req", "-x509", "-newkey", "rsa:2048", "-nodes", "-keyout", "key.pem", "-out", "cert.pem",
                 "-days", "2", "-subj", "/CN=nexuswave-test"])
        try tool(["openssl", "x509", "-in", "cert.pem", "-outform", "DER", "-out", "cert.der"])
        pin = fingerprint(of: try Data(contentsOf: folder.appendingPathComponent("cert.der")))
        let script = """
        import http.server, ssl
        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self):
                if self.path == "/away":
                    self.send_response(302)
                    self.send_header("Location", "/healthz")
                    self.send_header("Content-Length", "0")
                    self.end_headers()
                    return
                body = b'{"status":"ok"}'
                self.send_response(200)
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)
        server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.load_cert_chain("cert.pem", "key.pem")
        server.socket = context.wrap_socket(server.socket, server_side=True)
        print(server.server_address[1], flush=True)
        server.serve_forever()
        """
        try script.write(to: folder.appendingPathComponent("server.py"), atomically: true, encoding: .utf8)
        server = Process()
        server.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        server.arguments = ["python3", "server.py"]
        server.currentDirectoryURL = folder
        let output = Pipe()
        server.standardOutput = output
        server.standardError = FileHandle.nullDevice
        try server.run()
        let line = String(decoding: output.fileHandleForReading.availableData, as: UTF8.self)
        port = try XCTUnwrap(Int(line.trimmingCharacters(in: .whitespacesAndNewlines)), "the test server did not start")
    }

    override func tearDown() {
        server?.terminate()
        if let folder { try? FileManager.default.removeItem(at: folder) }
    }

    private func ask(_ route: String, pin: String) async -> Reply {
        let target = Target(base: "https://127.0.0.1:\(port)", pin: pin)
        return await Http().send(HttpRequest(target: target, method: "GET", route: route, timeout: 10))
    }

    func testOnlyTheCertificateOfTheEquipmentIsAccepted() async {
        let good = await ask("/healthz", pin: pin)
        XCTAssertEqual(good, .got(status: 200, body: #"{"status":"ok"}"#))
        let other = await ask("/healthz", pin: String(repeating: "0", count: 64))
        XCTAssertEqual(other, .none(.certificate))
    }

    func testARedirectIsNotFollowed() async {
        let reply = await ask("/away", pin: pin)
        guard case .got(let status, _) = reply else { return XCTFail("\(reply)") }
        XCTAssertEqual(status, 302)
    }
}
#endif
