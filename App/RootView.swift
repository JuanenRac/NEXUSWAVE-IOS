// =============================================================================
// NEXUSWAVE-IOS - RootView.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The theme and the navigation.

import SwiftUI
import NexuswaveCore

enum Route: Hashable { case alarms, audio, redundancy, orders, account, updates, backup, help, about }

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var system

    var body: some View {
        let theme = Themes.resolve(model.themeSetting, systemDark: system == .dark)
        NavigationStack {
            ServerView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .alarms: AlarmsView()
                    case .audio: AudioView()
                    case .redundancy: RedundancyView()
                    case .orders: OrdersView()
                    case .account: AccountView()
                    case .updates: UpdatesView()
                    case .backup: BackupView()
                    case .help: HelpView()
                    case .about: AboutView()
                    }
                }
        }
        .environment(\.appTheme, theme)
        .tint(Color(rgb: theme.accent))
        .preferredColorScheme(model.themeSetting == Themes.system ? nil : theme.dark ? .dark : .light)
    }
}
