// =============================================================================
// NEXUSWAVE-IOS - Profiles.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The servers saved on this phone. No secret is among their settings.

import Foundation

public struct Profile: Codable, Equatable, Sendable {
    public var name: String
    public var values: [String: String]

    public init(_ name: String = "", _ values: [String: String] = [:]) {
        self.name = name
        self.values = values
    }
}

public let profilesMax = 8
public let profileNameMax = 40

/// The saved servers and the one in use. There is always at least one.
public struct ProfileBook: Codable, Equatable, Sendable {
    public private(set) var profiles: [Profile]
    public private(set) var active: Int

    public init() {
        profiles = [Profile()]
        active = 0
    }

    private init(_ profiles: [Profile], _ active: Int) {
        self.profiles = profiles
        self.active = active
    }

    public var current: Profile { profiles[active] }

    public func select(_ index: Int) -> ProfileBook { profiles.indices.contains(index) ? ProfileBook(profiles, index) : self }

    public func update(_ profile: Profile) -> ProfileBook {
        var changed = profiles
        let name = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
        changed[active] = Profile(String(name.prefix(profileNameMax)), profile.values)
        return ProfileBook(changed, active)
    }

    /// A new empty one, in use at once.
    public func add() -> ProfileBook {
        profiles.count >= profilesMax ? self : ProfileBook(profiles + [Profile()], profiles.count)
    }

    /// Removes the one in use; the last one is only emptied.
    public func remove() -> ProfileBook {
        var left = profiles
        left.remove(at: active)
        return left.isEmpty ? ProfileBook() : ProfileBook(left, max(0, active - 1))
    }

    public func encode() -> String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    /// Nil when the text is not a saved book.
    public static func decode(_ text: String) -> ProfileBook? {
        guard let read = try? JSONDecoder().decode(ProfileBook.self, from: Data(text.utf8)), !read.profiles.isEmpty else { return nil }
        let kept = Array(read.profiles.prefix(profilesMax))
        return ProfileBook(kept, min(max(0, read.active), kept.count - 1))
    }
}
