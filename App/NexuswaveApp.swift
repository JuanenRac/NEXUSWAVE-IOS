// =============================================================================
// NEXUSWAVE-IOS - NexuswaveApp.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The application.

import SwiftUI

@main
struct NexuswaveApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(model.account)
                // Only while the application is on screen: nothing is kept open in the background.
                .task(id: phase == .active) {
                    if phase == .active { await model.run() }
                }
        }
    }
}
