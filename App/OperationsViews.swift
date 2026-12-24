// =============================================================================
// NEXUSWAVE-IOS - OperationsViews.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Alarms, audio and RDS, main and backup chains and orders. Every order asks to be confirmed.

import SwiftUI
import NexuswaveCore

/// A question before an order goes out.
struct Question: Identifiable {
    let id = UUID()
    let text: String
    let yes: () async -> Void
}

extension View {
    func confirming(_ question: Binding<Question?>, strings: Strings) -> some View {
        alert(question.wrappedValue?.text ?? "", isPresented: Binding(
            get: { question.wrappedValue != nil }, set: { if !$0 { question.wrappedValue = nil } }), presenting: question.wrappedValue
        ) { asked in
            Button(strings["confirm"]) { Task { await asked.yes() } }
            Button(strings["cancel"], role: .cancel) {}
        }
    }
}

/// Old or missing data is said, and nothing is offered about it.
struct Current<Data, Content: View>: View {
    let data: (NexuswaveCore.Answer) -> Data?
    var missing = "not_offered"
    @ViewBuilder let content: (Data) -> Content
    @EnvironmentObject private var model: AppModel
    @Environment(\.appTheme) private var theme

    var body: some View {
        let view = model.view
        if view.answer?.locked == true {
            Text(model.strings["data_locked"])
        } else if view.connection != .connected {
            Text(model.strings["no_data"]).foregroundStyle(Color(rgb: theme.muted))
        } else if let answer = view.answer, let found = data(answer) {
            content(found)
        } else {
            Text(model.strings[missing])
        }
    }
}

struct AlarmsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @Environment(\.appTheme) private var theme
    @State private var question: Question?

    private var strings: Strings { model.strings }

    private func kindKey(_ kind: String) -> String {
        kind == "raised" ? "kind_raised" : kind == "acknowledged" ? "kind_acknowledged" : "kind_cleared"
    }

    /// Date and time as the phone writes them.
    private func timeText(_ ms: Int) -> String {
        Date(timeIntervalSince1970: Double(ms) / 1000).formatted(date: .numeric, time: .standard)
    }

    private func details(_ change: AlarmChange, lasted: Int?) -> String {
        var told: [String] = []
        if change.atMs > 0 { told.append(timeText(change.atMs)) }
        if !change.actor.isEmpty { told.append(strings("acknowledged_by", change.actor)) }
        if let lasted { told.append(strings("alarm_lasted", durationText(lasted))) }
        return told.joined(separator: " \u{00b7} ")
    }

    var body: some View {
        Page(title: strings["alarms"]) {
            NoticeLine()
            Current(data: { $0.alarms }) { alarms in
                if alarms.active.isEmpty { Text(strings["no_alarms"]) }
                ForEach(Array(alarms.active.enumerated()), id: \.offset) { _, alarm in
                    row(alarm)
                }
                if !alarms.history.isEmpty { Text(strings["history"]).font(.headline) }
                ForEach(Array(alarms.history.prefix(10).enumerated()), id: \.offset) { index, change in
                    Text(strings("alarm_line", strings[kindKey(change.kind)], change.node,
                                 AlarmCatalogue.text(change.code, strings.language).title)).font(.footnote)
                    let told = details(change, lasted: lastedMs(alarms.history, index))
                    if !told.isEmpty { Text(told).font(.footnote) }
                }
            }
        }
        .confirming($question, strings: strings)
        .onChange(of: account.session) { _ in question = nil }
        .onDisappear { account.clearNotice() }
    }

    private func row(_ alarm: Alarm) -> some View {
        let words = AlarmCatalogue.text(alarm.code, strings.language)
        return Block {
            Text(strings("alarm_line", strings["severity_" + alarm.severity.rawValue], alarm.node, words.title))
                .foregroundStyle(Color(rgb: alarm.severity == .critical ? theme.error : theme.text))
            if !words.action.isEmpty { Text(words.action).font(.footnote) }
            let reading = readingOf(alarm.message)
            if !reading.text.isEmpty { Text(strings("alarm_reading", reading.text)).font(.footnote) }
            if reading.simulated { Text(strings["simulated_data"]).font(.footnote) }
            if alarm.sinceMs > 0 { Text(strings("alarm_since", timeText(alarm.sinceMs))).font(.footnote) }
            if alarm.acknowledged {
                Text(strings("acknowledged_by", alarm.acknowledgedBy.isEmpty ? "-" : alarm.acknowledgedBy))
            } else if account.rights.contains(.acknowledge) {
                Button(strings["acknowledge"]) {
                    question = Question(text: strings("acknowledge_confirm", words.title, alarm.node)) { await account.acknowledge(alarm) }
                }
                .buttonStyle(.bordered)
                .disabled(account.busy)
            }
        }
    }
}

struct AudioView: View {
    @EnvironmentObject private var model: AppModel

    private var strings: Strings { model.strings }

    var body: some View {
        Page(title: strings["audio_rds"]) {
            Current(data: { $0.audio }) { chain in
                if chain.simulated { Text(strings["simulated_data"]) }
                if chain.nodes.isEmpty { Text(strings["no_audio"]) }
                ForEach(Array(chain.nodes.enumerated()), id: \.offset) { _, node in
                    Block {
                        Text(node.node).font(.headline)
                        Text(strings("audio_level", String(format: "%.1f", node.levelDbfs), String(format: "%.1f", node.driftPpm)))
                        Text(strings("audio_rtp", String(node.received), String(node.lost), String(node.reordered)))
                        Text(strings[!node.limiterEnabled ? "limiter_off" : node.limiterActive ? "limiter_active" : "limiter_idle"])
                        Text(strings("rds_line", node.pi, node.ps))
                    }
                }
            }
        }
    }
}

struct RedundancyView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @Environment(\.appTheme) private var theme
    @State private var question: Question?

    private var strings: Strings { model.strings }

    private func legName(_ leg: Leg) -> String { strings[leg == .main ? "leg_main" : "leg_backup"] }

    private func healthName(_ health: String) -> String {
        strings[["ok", "degraded", "failed"].contains(health) ? "health_" + health : "health_unknown"]
    }

    var body: some View {
        Page(title: strings["redundancy"]) {
            NoticeLine()
            Current(data: { $0.redundancy }) { redundancy in
                if redundancy.simulated { Text(strings["simulated_data"]) }
                if redundancy.chains.isEmpty { Text(strings["no_chains"]) }
                ForEach(redundancy.chains, id: \.id) { chain in
                    row(chain)
                }
                if !redundancy.chains.isEmpty { Text(strings["chain_note"]).font(.footnote) }
            }
        }
        .confirming($question, strings: strings)
        .onChange(of: account.session) { _ in question = nil }
        .onDisappear { account.clearNotice() }
    }

    private func row(_ chain: Chain) -> some View {
        Block {
            Text(chain.id).font(.headline)
            Text(strings("chain_active", legName(chain.active), strings[chain.manual ? "mode_manual" : "mode_automatic"]))
            if !chain.locks.isEmpty {
                Text(strings("chain_locked", chain.locks.joined(separator: ", "))).foregroundStyle(Color(rgb: theme.error))
            }
            ForEach(Array(chain.legs.enumerated()), id: \.offset) { _, leg in
                let line = strings("leg_line", legName(leg.leg), healthName(leg.health))
                Text(leg.reasons.isEmpty ? line : "\(line) (\(leg.reasons.joined(separator: ", ")))")
            }
            ForEach(Array(chain.events.enumerated()), id: \.offset) { _, event in
                Text("#\(event.sequence) \(event.kind) \(event.leg?.rawValue ?? "") \(event.reason) \(event.by)").font(.footnote)
            }
            if account.rights.contains(.order) {
                let other: Leg = chain.active == .main ? .backup : .main
                order(chain.id, .select(other), strings("select_leg", legName(other)), strings("select_confirm", legName(other), chain.id))
                if chain.manual {
                    order(chain.id, .release, strings["release_override"], strings("release_confirm", chain.id))
                }
                if !chain.locks.isEmpty {
                    order(chain.id, .unlock, strings["unlock"], strings("unlock_confirm", chain.id))
                }
            }
        }
    }

    private func order(_ chain: String, _ order: ChainOrder, _ label: String, _ text: String) -> some View {
        Button(label) {
            question = Question(text: text) { await account.orderChain(chain, order) }
        }
        .buttonStyle(.bordered)
        .disabled(account.busy)
    }
}

struct OrdersView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @Environment(\.scenePhase) private var phase
    /// Not kept anywhere: every visit starts with starting a transmission switched off.
    @State private var allowStart = false
    @State private var question: Question?

    private var strings: Strings { model.strings }

    private func orderName(_ kind: OrderKind) -> String {
        switch kind {
        case .identify: return strings["order_identify"]
        case .restart: return strings["order_restart"]
        case .start: return strings["order_start"]
        case .stop: return strings["order_stop"]
        }
    }

    private func statusName(_ status: String) -> String {
        let known = ["sent", "acknowledged", "done", "rejected", "failed", "timed_out"]
        return strings[known.contains(status) ? "status_" + status : "health_unknown"]
    }

    var body: some View {
        Page(title: strings["orders"]) {
            NoticeLine()
            if let session = account.session, account.rights.contains(.order) {
                Toggle(strings["allow_start"], isOn: $allowStart)
                Current(data: { $0.nodes }, missing: "data_locked") { nodes in
                    if nodes.isEmpty { Text(strings["no_nodes"]) }
                    ForEach(Array(nodes.enumerated()), id: \.offset) { _, node in
                        row(node, kinds: ordersFor(session.role).filter { !$0.startsRf || allowStart })
                    }
                }
                Button(strings["refresh"]) { Task { await account.refreshOrders() } }
                    .buttonStyle(.bordered)
                    .disabled(account.busy)
                if let orders = account.orders {
                    Text(strings["recent_orders"]).font(.headline)
                    ForEach(Array(orders.enumerated()), id: \.offset) { _, sent in
                        let name = OrderKind(rawValue: sent.name).map(orderName) ?? sent.name
                        Text("\(sent.node): \(name) - \(statusName(sent.status)) \(sent.reason)").font(.footnote)
                    }
                }
            } else {
                Text(strings["notice_forbidden"])
            }
        }
        .confirming($question, strings: strings)
        .task(id: account.session?.token) {
            allowStart = false
            question = nil
            await account.refreshOrders()
        }
        .onChange(of: phase) { now in
            if now != .active {
                allowStart = false
                question = nil
            }
        }
        .onDisappear {
            allowStart = false
            account.clearNotice()
        }
    }

    private func row(_ node: Node, kinds: [OrderKind]) -> some View {
        Block {
            Text(strings(node.online ? "node_online" : "node_offline", node.id, node.lastMessage))
            ForEach(kinds, id: \.self) { kind in
                Button(orderName(kind)) {
                    let text = strings(kind.startsRf ? "start_confirm" : "order_confirm", orderName(kind), node.id)
                    question = Question(text: text) { await account.order(node.id, kind, allowStart: allowStart) }
                }
                .buttonStyle(.bordered)
                .disabled(account.busy)
            }
        }
    }
}
