// =============================================================================
// NEXUSWAVE-IOS - AddressAndProfileTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The address rule (HTTPS only), the fingerprint and the saved servers.

import XCTest
@testable import NexuswaveCore

final class AddressAndProfileTests: XCTestCase {
    func testAddresses() {
        XCTAssertEqual(baseOf(" radio.local "), "https://radio.local:\(defaultPort)")
        XCTAssertEqual(baseOf("HTTPS://192.168.1.10:8443/"), "https://192.168.1.10:8443")
        for wrong in ["", "http://192.168.1.10", "radio.local/path", "a b", "radio.local:", "user@radio.local", "ftp://x",
                      "https://", "https:///path", "radio.local:0", "radio.local:70000", "radio.local:1a", "%", "http://["] {
            XCTAssertNil(baseOf(wrong), wrong)
        }
    }

    func testAFingerprintThatCannotBeReadLeavesNoTarget() {
        XCTAssertNil(targetOf("radio.local", "1234"))
        XCTAssertEqual(targetOf("radio.local", Array(repeating: "AB", count: 32).joined(separator: ":"))?.pin, String(repeating: "ab", count: 32))
        XCTAssertNotNil(targetOf("radio.local", "  "))
    }

    func testProfilesAreKeptAndTheLastOneIsOnlyEmptied() {
        let book = ProfileBook().update(Profile(" Site ", ["address": "radio.local"])).add().update(Profile("Lab"))
        let read = ProfileBook.decode(book.encode())
        XCTAssertEqual(read, book)
        XCTAssertEqual(read?.current.name, "Lab")
        XCTAssertEqual(read?.remove().current.name, "Site")
        XCTAssertEqual(read?.remove().remove(), ProfileBook())
        XCTAssertNil(ProfileBook.decode("nonsense"))
        var full = ProfileBook()
        for _ in 0..<20 { full = full.add() }
        XCTAssertEqual(full.profiles.count, profilesMax)
    }
}
