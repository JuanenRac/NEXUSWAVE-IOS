// =============================================================================
// NEXUSWAVE-IOS - Components.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The colours of the chosen theme and the pieces every page is made of.

import SwiftUI
import NexuswaveCore

extension Color {
    init(rgb: UInt32) {
        self.init(.sRGB, red: Double((rgb >> 16) & 0xFF) / 255, green: Double((rgb >> 8) & 0xFF) / 255, blue: Double(rgb & 0xFF) / 255)
    }
}

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = Themes.resolve(Themes.system, systemDark: true)
}

extension EnvironmentValues {
    var appTheme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

/// A scrolling page on the ground of the theme.
struct Page<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.appTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) { content() }
                .frame(maxWidth: 700, alignment: .leading)
                .frame(maxWidth: .infinity)
                .padding(16)
        }
        .background(Color(rgb: theme.bg).ignoresSafeArea())
        .foregroundStyle(Color(rgb: theme.text))
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// A block of related lines on a panel.
struct Block<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) { content() }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color(rgb: theme.panel), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(rgb: theme.line), lineWidth: 1))
    }
}

struct Field: View {
    let label: String
    @Binding var text: String
    var error: String?
    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(Color(rgb: theme.muted))
            TextField(label, text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
            if let error { Text(error).font(.footnote).foregroundStyle(Color(rgb: theme.error)) }
        }
    }
}

/// A field that hides what is typed, with an eye to show it and hide it again.
struct SecretField: View {
    let label: String
    @Binding var text: String
    var hint: String?
    var isError = false
    let strings: Strings
    @State private var visible = false
    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(Color(rgb: theme.muted))
            HStack {
                Group {
                    if visible { TextField(label, text: $text) } else { SecureField(label, text: $text) }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
                Button { visible.toggle() } label: { Image(systemName: visible ? "eye.slash" : "eye") }
                    .accessibilityLabel(strings[visible ? "hide_secret" : "show_secret"])
            }
            if let hint { Text(hint).font(.footnote).foregroundStyle(Color(rgb: isError ? theme.error : theme.muted)) }
        }
    }
}

struct NoticeLine: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @Environment(\.appTheme) private var theme

    var body: some View {
        if let notice = account.notice {
            Text(model.strings(notice.rawValue, account.detail)).foregroundStyle(Color(rgb: theme.accent))
        }
        if account.busy { Text(model.strings["working"]) }
    }
}
