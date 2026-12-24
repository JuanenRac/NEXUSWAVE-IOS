// =============================================================================
// NEXUSWAVE-IOS - ServerView.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// The first screen: the state of the server, the ways into the other pages and where the server is.

import SwiftUI
import NexuswaveCore

struct ServerView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @Environment(\.appTheme) private var theme

    @State private var address = ""
    @State private var fingerprint = ""
    @State private var name = ""
    @State private var token = ""
    @State private var deleting = false

    private var strings: Strings { model.strings }

    var body: some View {
        Page(title: strings["app_name"]) {
            status
            menu
            settings
            appearance
        }
        .onAppear(perform: load)
        .onChange(of: model.book) { _ in load() }
    }

    private func load() {
        address = model.book.current.values["address"] ?? ""
        fingerprint = model.book.current.values["fingerprint"] ?? ""
        name = model.book.current.name
        token = model.token
    }

    private func stateKey(_ connection: Connection) -> String {
        switch connection {
        case .notConfigured: return "not_configured"
        case .connecting: return "connecting"
        case .connected: return "connected"
        case .stale: return "stale"
        case .notConnected: return "not_connected"
        }
    }

    private func failureKey(_ failure: NexuswaveCore.Failure) -> String {
        switch failure {
        case .unreachable: return "notice_unreachable"
        case .certificate: return "notice_certificate"
        case .notNexuswave: return "failure_not_nexuswave"
        }
    }

    @ViewBuilder private var status: some View {
        let view = model.view
        Block {
            Text(strings[stateKey(view.connection)]).font(.title3.bold())
            if let failure = view.failure {
                Text(strings[failureKey(failure)])
                if failure == .unreachable { Text(strings["local_network_note"]).font(.footnote) }
            }
            if let version = view.answer?.version, let age = view.age {
                Text(strings("last_answer", String(Int(age)), version))
            }
            if view.answer?.locked == true {
                Text(strings["data_locked"])
            } else if view.connection != .connected || view.answer?.nodes == nil {
                // Old nodes are not shown as the state of now.
                Text(strings["no_data"]).foregroundStyle(Color(rgb: theme.muted))
            } else if let nodes = view.answer?.nodes {
                if nodes.isEmpty { Text(strings["no_nodes"]) }
                ForEach(Array(nodes.enumerated()), id: \.offset) { _, node in
                    Text(strings(node.online ? "node_online" : "node_offline", node.id, node.lastMessage))
                }
            }
        }
    }

    @ViewBuilder private var menu: some View {
        let view = model.view
        let pending = view.answer?.alarms?.active.filter { !$0.acknowledged }.count ?? 0
        if view.connection == .connected && pending > 0 {
            Text(strings("alarms_pending", String(pending))).foregroundStyle(Color(rgb: theme.error))
        }
        NavigationLink(strings["alarms"], value: Route.alarms)
        NavigationLink(strings["audio_rds"], value: Route.audio)
        NavigationLink(strings["redundancy"], value: Route.redundancy)
        if account.rights.contains(.order) { NavigationLink(strings["orders"], value: Route.orders) }
        if let session = account.session {
            Text(strings("signed_in_as", session.name, strings[roleKey(session.role)]))
        }
        NavigationLink(strings[account.session == nil ? "sign_in" : "account"], value: Route.account)
        if account.rights.contains(.seeUpdates) { NavigationLink(strings["updates"], value: Route.updates) }
        if account.rights.contains(.backup) { NavigationLink(strings["backup"], value: Route.backup) }
        HStack(spacing: 16) {
            NavigationLink(strings["help"], value: Route.help)
            NavigationLink(strings["about"], value: Route.about)
        }
    }

    private var addressWrong: Bool { !address.trimmingCharacters(in: .whitespaces).isEmpty && baseOf(address) == nil }
    private var fingerprintWrong: Bool { !fingerprint.trimmingCharacters(in: .whitespaces).isEmpty && parseFingerprint(fingerprint) == nil }
    private var tokenWrong: Bool {
        let typed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        return !typed.isEmpty && !isToken(typed)
    }

    @ViewBuilder private var settings: some View {
        Field(label: strings["server_address"], text: $address, error: addressWrong ? strings["address_wrong"] : nil)
        Field(label: strings["fingerprint"], text: $fingerprint, error: fingerprintWrong ? strings["fingerprint_wrong"] : nil)
        SecretField(label: strings["token"], text: $token, hint: strings[tokenWrong ? "token_wrong" : "token_hint"], isError: tokenWrong,
                    strings: strings)
        Field(label: strings["profile_name"], text: $name)
        Button(strings["save"]) {
            model.token = token.trimmingCharacters(in: .whitespacesAndNewlines)
            model.change(model.book.update(Profile(name, [
                "address": address.trimmingCharacters(in: .whitespacesAndNewlines),
                "fingerprint": fingerprint.trimmingCharacters(in: .whitespacesAndNewlines),
            ])))
        }
        .buttonStyle(.borderedProminent)
        .foregroundStyle(Color(rgb: theme.onAccent))
        .disabled(addressWrong || fingerprintWrong || tokenWrong)
        profiles
    }

    private func profileLabel(_ index: Int) -> String {
        let name = model.book.profiles[index].name
        return name.isEmpty ? "\(strings["profile_unnamed"]) \(index + 1)" : name
    }

    @ViewBuilder private var profiles: some View {
        Menu("\(strings["profile"]): \(profileLabel(model.book.active))") {
            ForEach(model.book.profiles.indices, id: \.self) { index in
                Button((index == model.book.active ? "\u{2713} " : "") + profileLabel(index)) { model.change(model.book.select(index)) }
            }
        }
        HStack(spacing: 16) {
            Button(strings["profile_new"]) { model.change(model.book.add()) }.disabled(model.book.profiles.count >= profilesMax)
            Button(strings["profile_delete"], role: .destructive) { deleting = true }
        }
        .alert(strings("profile_delete_confirm", profileLabel(model.book.active)), isPresented: $deleting) {
            Button(strings["confirm"], role: .destructive) { model.change(model.book.remove()) }
            Button(strings["cancel"], role: .cancel) {}
        }
    }

    /// "NEXUSWAVE - Dark", "High contrast - Light". Dark and light are told in words, not only by the colours.
    private func themeLabel(_ item: AppTheme) -> String {
        let family: String
        if item.highContrast {
            family = strings["theme_contrast"]
        } else if item.family == "nexuswave" {
            family = strings["app_name"]
        } else {
            family = strings["theme_" + item.family]
        }
        return family + " - " + strings[item.dark ? "theme_dark" : "theme_light"]
    }

    @ViewBuilder private var appearance: some View {
        let chosen = Themes.all.first { $0.id == model.themeSetting }
        Menu("\(strings["theme"]): \(chosen.map(themeLabel) ?? strings["theme_system"])") {
            Button((chosen == nil ? "\u{2713} " : "") + strings["theme_system"]) { model.choose(theme: Themes.system) }
            ForEach(Themes.all, id: \.id) { item in
                Button((item.id == model.themeSetting ? "\u{2713} " : "") + themeLabel(item)) { model.choose(theme: item.id) }
            }
        }
    }
}
