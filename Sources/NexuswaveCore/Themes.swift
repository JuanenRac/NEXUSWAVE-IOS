// =============================================================================
// NEXUSWAVE-IOS - Themes.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The colour themes, the same catalogue as NEXUSWAVE-STUDIO. The brand one (white, silver and blue) is the default.

import Foundation

/// Colours as 0xRRGGBB, so the contrast can be tested without a device.
public struct AppTheme: Equatable, Sendable {
    public let id: String
    public let family: String
    public let dark: Bool
    public let highContrast: Bool
    public let bg, panel, line, text, muted, accent, onAccent, ok, warn, error: UInt32

    /// `colours`: ground, panel, line, text, muted, accent, on accent, ok, warning, error.
    init(_ id: String, _ family: String, _ dark: Bool, _ highContrast: Bool, _ colours: [UInt32]) {
        self.id = id
        self.family = family
        self.dark = dark
        self.highContrast = highContrast
        (bg, panel, line, text, muted) = (colours[0], colours[1], colours[2], colours[3], colours[4])
        (accent, onAccent, ok, warn, error) = (colours[5], colours[6], colours[7], colours[8], colours[9])
    }
}

public enum Themes {
    /// Not a theme of its own: the brand theme that matches what the system asks for.
    public static let system = "system"

    public static let all: [AppTheme] = [
        AppTheme("nexuswave", "nexuswave", true, false, [0x020817, 0x0A1A38, 0x5B7399, 0xF8FAFC, 0xB6C2D4, 0x38BDF8, 0x020817, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("nexuswave-light", "nexuswave", false, false, [0xF8FAFC, 0xFFFFFF, 0x6B7C93, 0x020817, 0x475569, 0x1D4ED8, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("silver", "silver", true, false, [0x0F1115, 0x1A1E25, 0x737D8C, 0xF4F6F8, 0xBAC2CD, 0xD5DCE6, 0x101318, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("silver-light", "silver", false, false, [0xE9ECF0, 0xF7F8FA, 0x666F7C, 0x14171C, 0x454D59, 0x3F4B5C, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("ocean", "ocean", true, false, [0x03161C, 0x08262F, 0x3F7F8E, 0xECFBFF, 0xA5CDD6, 0x4FE0F0, 0x03161C, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("ocean-light", "ocean", false, false, [0xEEF9FB, 0xFFFFFF, 0x4E7E88, 0x06232B, 0x355D66, 0x0B6573, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("forest", "forest", true, false, [0x06150D, 0x0D2618, 0x4A8260, 0xEDFFF3, 0xA9D0B7, 0x6FE39A, 0x06150D, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("forest-light", "forest", false, false, [0xF1F9F3, 0xFFFFFF, 0x5A8268, 0x0B2314, 0x3B5C47, 0x146A38, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("amber", "amber", true, false, [0x181005, 0x2A1D0A, 0x8F7137, 0xFFF8E8, 0xDDC79A, 0xFFC24B, 0x1C1200, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("amber-light", "amber", false, false, [0xFDF7EA, 0xFFFFFF, 0x8A7240, 0x261B03, 0x665222, 0x855500, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("violet", "violet", true, false, [0x100A1F, 0x1D1236, 0x7560AD, 0xF6F0FF, 0xC4B4E6, 0xC4A6FF, 0x170B30, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("violet-light", "violet", false, false, [0xF7F4FD, 0xFFFFFF, 0x7C6BA8, 0x1B1030, 0x54457A, 0x5B2DB0, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("ruby", "ruby", true, false, [0x1B070C, 0x2E0E16, 0x9C5262, 0xFFF0F2, 0xE0B0B9, 0xFF97A8, 0x2A0610, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("ruby-light", "ruby", false, false, [0xFDF3F4, 0xFFFFFF, 0x9A6872, 0x2A0A11, 0x6D3A44, 0xA3163A, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("graphite", "graphite", true, false, [0x111111, 0x1C1C1C, 0x757575, 0xF2F2F2, 0xBDBDBD, 0xE6E6E6, 0x111111, 0x5EE08F, 0xFFC857, 0xFF9C9C]),
        AppTheme("graphite-light", "graphite", false, false, [0xF2F2F2, 0xFFFFFF, 0x6E6E6E, 0x111111, 0x4A4A4A, 0x262626, 0xFFFFFF, 0x14653A, 0x7A4D00, 0xA8101C]),
        AppTheme("contrast-dark", "contrast", true, true, [0x000000, 0x000000, 0xFFFFFF, 0xFFFFFF, 0xE6E6E6, 0xFFE600, 0x000000, 0x00FF85, 0xFFD500, 0xFF9D9D]),
        AppTheme("contrast-light", "contrast", false, true, [0xFFFFFF, 0xFFFFFF, 0x000000, 0x000000, 0x1A1A1A, 0x00247D, 0xFFFFFF, 0x004D1F, 0x5C3A00, 0x8B0000]),
    ]

    public static func isChoice(_ value: String?) -> Bool { value == system || all.contains { $0.id == value } }

    /// The theme to paint for a choice; an unknown one behaves as `system`.
    public static func resolve(_ choice: String?, systemDark: Bool) -> AppTheme {
        all.first { $0.id == choice } ?? all.first { $0.id == (systemDark ? "nexuswave" : "nexuswave-light") }!
    }
}
