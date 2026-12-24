// =============================================================================
// NEXUSWAVE-IOS - AccountView.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Signing in, and the account that is signed in.

import SwiftUI
import NexuswaveCore

struct AccountView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @Environment(\.appTheme) private var theme

    private var strings: Strings { model.strings }

    var body: some View {
        Page(title: strings["account"]) {
            NoticeLine()
            if let session = account.session {
                Block {
                    Text(strings("signed_in_as", session.name, strings[roleKey(session.role)]))
                    Text(session.target.base)
                    Text(strings[session.twoFactor ? "two_factor_on" : "two_factor_off"])
                    if let left = session.recoveryLeft { Text(strings("recovery_codes_left", String(left))) }
                }
                Button(strings["sign_out"]) { Task { await account.signOut() } }.buttonStyle(.bordered)
            } else if let target = model.target {
                SignInForm(target: target).id(target.base)
            } else {
                Text(strings["sign_in_needs_server"])
            }
        }
        .onDisappear { account.clearNotice() }
    }
}

private struct SignInForm: View {
    let target: Target
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @State private var user = ""
    @State private var password = ""
    @State private var code = ""
    @State private var keep = false

    private var strings: Strings { model.strings }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(target.base)
            Field(label: strings["user_name"], text: $user)
            SecretField(label: strings["password"], text: $password, strings: strings)
            Field(label: strings["one_time_code"], text: $code)
            Toggle(strings["remember_me"], isOn: $keep)
                .onChange(of: keep) { on in
                    if !on { account.forget(target) }
                }
            if keep { Text(strings["remember_note"]).font(.footnote) }
            Button(strings["sign_in"]) {
                let typed = (user.trimmingCharacters(in: .whitespaces), password, code.trimmingCharacters(in: .whitespaces), keep)
                code = ""
                Task { await account.signIn(target, user: typed.0, password: typed.1, code: typed.2, remember: typed.3) }
            }
            .buttonStyle(.bordered)
            .disabled(account.busy || user.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty)
        }
        .onAppear {
            if let kept = account.remembered(target) {
                user = kept.username
                password = kept.password
                keep = true
            }
        }
    }
}
