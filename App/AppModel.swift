// =============================================================================
// NEXUSWAVE-IOS - AppModel.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// What lasts for one run of the application: the saved servers, the theme, the account and the question to the server.

import SwiftUI
import NexuswaveCore

/// Seconds of a clock that also counts while the phone sleeps.
func monotonicSeconds() -> TimeInterval { TimeInterval(clock_gettime_nsec_np(CLOCK_MONOTONIC)) / 1_000_000_000 }

private let probePeriod: UInt64 = 3

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var book: ProfileBook
    @Published private(set) var themeSetting: String
    /// The token typed for reading, in this run of the application. It is kept in memory only.
    @Published var token = ""
    @Published private(set) var now: TimeInterval = monotonicSeconds()
    @Published private var tracker = LinkTracker()

    let strings = Strings(languageCode(Locale.preferredLanguages))
    let account: AccountController
    private let http = Http()
    private let defaults = UserDefaults.standard

    init() {
        account = AccountController(api: NexuswaveApi(Http()), vault: CredentialVault(KeychainStore()))
        book = UserDefaults.standard.string(forKey: "book").flatMap(ProfileBook.decode) ?? ProfileBook()
        let saved = UserDefaults.standard.string(forKey: "theme")
        themeSetting = Themes.isChoice(saved) ? saved ?? Themes.system : Themes.system
    }

    var target: Target? { targetOf(book.current.values["address"] ?? "", book.current.values["fingerprint"] ?? "") }

    var view: LinkView { tracker.view(configured: target != nil, now: now) }

    func choose(theme: String) {
        guard Themes.isChoice(theme) else { return }
        themeSetting = theme
        defaults.set(theme, forKey: "theme")
    }

    func change(_ changed: ProfileBook) {
        defaults.set(changed.encode(), forKey: "book")
        // In this order, so no attempt with the old settings is taken for one with the new ones.
        book = changed
        tracker.reset()
        if let session = account.session, session.target != target { account.drop() }
    }

    /// The clock of the screen and the questions to the server, until the task is cancelled.
    func run() async {
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await self.tick() }
            group.addTask { await self.ask() }
        }
    }

    private func tick() async {
        while !Task.isCancelled {
            now = monotonicSeconds()
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }
    }

    private func ask() async {
        while !Task.isCancelled {
            await attempt()
            try? await Task.sleep(nanoseconds: probePeriod * 1_000_000_000)
        }
    }

    private func attempt() async {
        let ticket = tracker.begin()
        guard let target else { return }
        // The session goes only to the server that gave it.
        let session = account.session.flatMap { $0.target == target ? $0 : nil }
        let result = await probe(http, target, bearer: session?.token ?? token)
        if Task.isCancelled { return }
        if case .ok(let answer) = result, answer.locked, session != nil, account.session == session { account.drop() }
        now = monotonicSeconds()
        tracker.finished(ticket, result, now: now)
    }
}
