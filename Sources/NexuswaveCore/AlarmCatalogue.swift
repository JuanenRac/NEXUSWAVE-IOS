// =============================================================================
// NEXUSWAVE-IOS - AlarmCatalogue.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Title and action of an alarm code. alarm_codes.json is a copy of the one of NEXUSWAVE-CORE: change it there.

import Foundation

public struct AlarmText: Equatable, Sendable {
    public let title: String
    public let action: String

    public init(_ title: String, _ action: String) {
        self.title = title
        self.action = action
    }
}

public enum AlarmCatalogue {
    private static func load() -> JSON {
        guard let url = Bundle.module.url(forResource: "alarm_codes", withExtension: "json"),
              let text = try? String(contentsOf: url, encoding: .utf8), let read = JSON.object(text) else { return JSON(nil) }
        return read
    }

    public static var codes: [String] { (load().object.map { Array($0.keys) } ?? []).sorted() }

    /// A code that is not in the catalogue is shown as it is, with no action.
    public static func text(_ code: String, _ language: String) -> AlarmText {
        let texts = load()[code]["text"]
        let entry = texts[language].exists ? texts[language] : texts["en"]
        guard entry.exists else { return AlarmText(code, "") }
        return AlarmText(entry["title"].string, entry["action"].string)
    }
}
