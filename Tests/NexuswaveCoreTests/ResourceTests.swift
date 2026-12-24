// =============================================================================
// NEXUSWAVE-IOS - ResourceTests.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The themes, the eight languages and the version written in the project.

import XCTest
@testable import NexuswaveCore

final class ResourceTests: XCTestCase {
    /// Relative luminance and contrast ratio as WCAG 2 defines them.
    private func luminance(_ colour: UInt32) -> Double {
        func channel(_ shift: UInt32) -> Double {
            let value = Double((colour >> shift) & 0xFF) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }

    private func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    func testEveryThemeReachesLevelAaAndTheHighContrastOnesLevelAaa() {
        XCTAssertEqual(Themes.all.count, 18)
        for theme in Themes.all {
            let minimum = theme.highContrast ? 7.0 : 4.5
            for ground in [theme.bg, theme.panel] {
                for colour in [theme.text, theme.muted, theme.accent, theme.ok, theme.warn, theme.error] {
                    XCTAssertGreaterThanOrEqual(contrast(colour, ground), minimum, theme.id)
                }
                XCTAssertGreaterThanOrEqual(contrast(theme.line, ground), 3, theme.id)
            }
            XCTAssertGreaterThanOrEqual(contrast(theme.onAccent, theme.accent), minimum, theme.id)
        }
    }

    func testFollowingTheSystemPaintsTheBrandTheme() {
        XCTAssertEqual(Themes.resolve(Themes.system, systemDark: true).id, "nexuswave")
        XCTAssertEqual(Themes.resolve(Themes.system, systemDark: false).id, "nexuswave-light")
        XCTAssertEqual(Themes.resolve("ruby", systemDark: false).id, "ruby")
        XCTAssertEqual(Themes.resolve("gone", systemDark: true).id, "nexuswave")
        XCTAssertFalse(Themes.isChoice(nil))
    }

    private func places(_ text: String) -> Set<String> {
        var found: Set<String> = []
        for number in 1...6 where text.contains("{\(number)}") { found.insert("\(number)") }
        return found
    }

    func testTheEightLanguagesHaveTheSameTextsWithTheSamePlaces() {
        let english = Strings.load("en")
        XCTAssertGreaterThan(english.count, 150)
        for language in languages {
            let other = Strings.load(language)
            XCTAssertEqual(Set(other.keys), Set(english.keys), language)
            for (key, words) in english {
                XCTAssertEqual(places(other[key] ?? ""), places(words), "\(language) \(key)")
                XCTAssertFalse((other[key] ?? "").contains("%"), "\(language) \(key)")
            }
        }
    }

    func testPlacesAreFilledOnce() {
        let strings = Strings("en")
        XCTAssertEqual(strings("signed_in_as", "{2}", "admin"), "Signed in as {2} (admin)")
        XCTAssertEqual(strings("no_such_key"), "no_such_key")
        XCTAssertEqual(languageCode(["pt-PT", "en"]), "pt")
        XCTAssertEqual(languageCode(["nl-NL"]), "en")
    }

    func testTheProjectAndTheManifestSayTheSameVersion() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0..<3 { root.deleteLastPathComponent() }
        let manifest = try String(contentsOf: root.appendingPathComponent("nexuswave.project.json"), encoding: .utf8)
        let project = try String(contentsOf: root.appendingPathComponent("project.yml"), encoding: .utf8)
        let version = try XCTUnwrap(JSON.object(manifest)?["version"].text)
        XCTAssertTrue(project.contains("MARKETING_VERSION: \"\(version)\""))
        XCTAssertTrue(project.contains("CFBundleShortVersionString: \"\(version)\""))
    }
}
