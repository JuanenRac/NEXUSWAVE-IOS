// =============================================================================
// NEXUSWAVE-IOS - JSON.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The answers of the server read field by field: what is not there, or is of another kind, is not invented.

import Foundation

public struct JSON {
    public let value: Any?

    public init(_ value: Any?) { self.value = value is NSNull ? nil : value }

    /// Nil when the text is not a JSON object.
    public static func object(_ text: String) -> JSON? {
        guard let data = text.data(using: .utf8), let read = try? JSONSerialization.jsonObject(with: data),
              read is [String: Any] else { return nil }
        return JSON(read)
    }

    public subscript(_ key: String) -> JSON { JSON((value as? [String: Any])?[key]) }

    public var exists: Bool { value != nil }
    public var object: [String: Any]? { value as? [String: Any] }
    /// The items of a list; nil when this is not one.
    public var list: [JSON]? { (value as? [Any])?.map { JSON($0) } }
    public var text: String? { value as? String }
    /// The text, or an empty one.
    public var string: String { text ?? "" }
    public var bool: Bool { (value as? Bool) ?? false }
    public var double: Double? { (value as? NSNumber)?.doubleValue }
    public var int: Int? { (value as? NSNumber)?.intValue }

    /// The text of a JSON object made of `values`, with its keys in order.
    public static func encode(_ values: [String: Any]) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: values, options: [.sortedKeys, .withoutEscapingSlashes]) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }
}
