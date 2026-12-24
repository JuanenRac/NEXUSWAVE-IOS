// =============================================================================
// NEXUSWAVE-IOS - ServerAddress.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Which server addresses are accepted. Only HTTPS.

import Foundation

/// The HTTPS port of an installed server.
public let defaultPort = 18543

/// An address as typed (`host`, `host:port` or `https://host:port`) as `https://host:port`; nil when it is not one.
public func baseOf(_ text: String) -> String? {
    let typed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if typed.isEmpty || typed.contains(where: { $0.isWhitespace }) { return nil }
    let full = typed.contains("://") ? typed : "https://" + typed
    if !full.lowercased().hasPrefix("https://") { return nil }
    let rest = String(full.dropFirst("https://".count))
    let authority = String(rest.prefix { $0 != "/" && $0 != "?" && $0 != "#" })
    let tail = rest.dropFirst(authority.count)
    if !(tail.isEmpty || tail == "/") || authority.contains("@") || authority.hasSuffix(":") { return nil }
    var host = authority
    var port = defaultPort
    if let colon = authority.lastIndex(of: ":") {
        host = String(authority[..<colon])
        let digits = authority[authority.index(after: colon)...]
        guard digits.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(digits) else { return nil }
        port = number
    }
    let allowed = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-")
    guard !host.isEmpty, host.allSatisfy({ allowed.contains($0) }), !host.hasPrefix("."), !host.hasPrefix("-"),
          (1...65535).contains(port) else { return nil }
    return "https://\(host):\(port)"
}

/// The SHA-256 of a certificate as 64 lower-case hexadecimal digits; colons and spaces are accepted.
public func parseFingerprint(_ text: String) -> String? {
    let digits = text.filter { $0 != ":" && !$0.isWhitespace }.lowercased()
    return digits.count == 64 && digits.allSatisfy { "0123456789abcdef".contains($0) } ? digits : nil
}

/// A fingerprint that cannot be read leaves no target, so a mistake never weakens the check.
public func targetOf(_ address: String, _ fingerprint: String) -> Target? {
    var pin: String?
    if !fingerprint.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
        guard let read = parseFingerprint(fingerprint) else { return nil }
        pin = read
    }
    return baseOf(address).map { Target(base: $0, pin: pin) }
}

/// Printable ASCII without spaces; anything else cannot travel in a header and no server gives it.
public func isToken(_ text: String) -> Bool {
    let scalars = text.unicodeScalars
    return (1...512).contains(scalars.count) && scalars.allSatisfy { (0x21...0x7E).contains($0.value) }
}
