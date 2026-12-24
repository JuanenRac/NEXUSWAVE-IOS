// =============================================================================
// NEXUSWAVE-IOS - HelpViews.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Help and about.

import SwiftUI
import NexuswaveCore

struct HelpView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Page(title: model.strings["help"]) {
            ForEach(["help_connect", "help_sign_in", "help_roles", "help_updates", "help_backup", "help_rf"], id: \.self) { key in
                Block { Text(model.strings[key]) }
            }
        }
    }
}

struct AboutView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Page(title: model.strings["about"]) {
            Text(model.strings["app_name"]).font(.title2.bold())
            Text(model.strings("version_line", Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""))
            Text("JuanenRac (Electro Hobby 3D)")
            Text("GPL-3.0-or-later")
            Text(model.strings["about_text"])
        }
    }
}
