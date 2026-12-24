// =============================================================================
// NEXUSWAVE-IOS - MaintenanceViews.swift
// Copyright (C) 2026 JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
// GPL-3.0-or-later - see LICENSE
// =============================================================================
// Updates and the encrypted backup, as the role allows. Installing and going back ask to be confirmed.

import SwiftUI
import UniformTypeIdentifiers
import NexuswaveCore

struct UpdatesView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @State private var question: Question?

    private var strings: Strings { model.strings }

    var body: some View {
        Page(title: strings["updates"]) {
            NoticeLine()
            Button(strings["refresh"]) { Task { await account.refreshUpdates() } }.buttonStyle(.bordered).disabled(account.busy)
            if let status = account.updates { content(status) }
        }
        .confirming($question, strings: strings)
        .task(id: account.session?.token) {
            question = nil
            await account.refreshUpdates()
        }
        .onDisappear { account.clearNotice() }
    }

    @ViewBuilder private func content(_ status: UpdateStatus) -> some View {
        let mayInstall = account.rights.contains(.installUpdates)
        let free = !account.busy && !status.busy
        if !status.enabled || (!status.github && !status.upload) { Text(strings["updates_off"]) }
        if status.busy { Text(strings["updates_busy"]) }
        ForEach(status.programs, id: \.id) { program in
            Block {
                Text(strings("program_version", program.id, program.installed ?? "-"))
                if status.github && account.rights.contains(.checkUpdates) {
                    Button(strings["check_github"]) { Task { await account.check(program.id) } }.buttonStyle(.bordered).disabled(!free)
                }
                if mayInstall && program.canRestore {
                    Button(strings["roll_back"]) {
                        question = Question(text: strings("roll_back_confirm", program.id)) { await account.rollback(program.id) }
                    }
                    .buttonStyle(.bordered)
                    .disabled(!free)
                }
            }
        }
        if let plan = status.plan {
            Text(strings("plan", plan.component, plan.current ?? "-", plan.version))
            if mayInstall && plan.installable {
                Button(strings["install"]) {
                    question = Question(text: strings("install_confirm", plan.component, plan.version)) { await account.install() }
                }
                .buttonStyle(.bordered)
                .disabled(!free)
            }
            if !plan.installable { Text(strings["not_installable"]) }
        }
        if let report = status.report { Text(strings("last_update", report)) }
        if mayInstall && status.upload { PackageUpload(free: free) }
    }
}

/// The package and its signature, chosen from the files of the phone.
private struct PackageUpload: View {
    let free: Bool
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @State private var chosen: URL?
    @State private var signature = ""
    @State private var choosingSignature = false
    @State private var choosing = false

    private var strings: Strings { model.strings }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(strings["choose_package"]) {
                choosingSignature = false
                choosing = true
            }
            .buttonStyle(.bordered)
            Button(strings["choose_signature"]) {
                choosingSignature = true
                choosing = true
            }
            .buttonStyle(.bordered)
            if let chosen {
                Text(chosen.lastPathComponent)
                if let component = componentOfPackage(chosen.lastPathComponent), size(of: chosen) <= packageMaxBytes {
                    Button(strings["upload_package"]) {
                        Task { await account.upload(Upload(component: component, signature: signature, file: chosen)) }
                    }
                    .buttonStyle(.bordered)
                    .disabled(!free || signature.isEmpty)
                } else {
                    Text(strings["wrong_package"])
                }
            }
        }
        // One importer: two on the same view would hide one another.
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.item]) { result in
            guard case .success(let url) = result else { return }
            if choosingSignature { signature = readSignature(url) } else { chosen = copy(url) }
        }
    }

    private func size(of url: URL) -> Int {
        (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? Int.max
    }

    /// A copy the application may read later, in the temporary folder that the system empties.
    private func copy(_ url: URL) -> URL? {
        let open = url.startAccessingSecurityScopedResource()
        defer { if open { url.stopAccessingSecurityScopedResource() } }
        guard size(of: url) <= packageMaxBytes else { return url }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("package", isDirectory: true)
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appendingPathComponent(url.lastPathComponent)
        do { try FileManager.default.copyItem(at: url, to: target) } catch { return nil }
        return target
    }

    private func readSignature(_ url: URL) -> String {
        let open = url.startAccessingSecurityScopedResource()
        defer { if open { url.stopAccessingSecurityScopedResource() } }
        guard size(of: url) <= signatureMaxBytes, let text = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

struct BackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let text: String

    init(text: String) { self.text = text }

    init(configuration: ReadConfiguration) throws {
        text = String(decoding: configuration.file.regularFileContents ?? Data(), as: UTF8.self)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

struct BackupView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var account: AccountController
    @State private var passphrase = ""
    @State private var again = ""
    @State private var saving = false
    @State private var saved: Bool?

    private var strings: Strings { model.strings }

    var body: some View {
        Page(title: strings["backup"]) {
            NoticeLine()
            Text(strings["backup_note"])
            SecretField(label: strings["passphrase"], text: $passphrase, hint: strings("passphrase_hint", String(passphraseMin)),
                        strings: strings)
            SecretField(label: strings["passphrase_again"], text: $again, isError: !again.isEmpty && again != passphrase, strings: strings)
            Button(strings["make_backup"]) {
                let typed = passphrase
                passphrase = ""
                again = ""
                saved = nil
                Task { await account.makeBackup(typed) }
            }
            .buttonStyle(.bordered)
            .disabled(account.busy || passphrase.utf16.count < passphraseMin || passphrase != again)
            if account.backup != nil {
                Button(strings["save_backup"]) { saving = true }.buttonStyle(.bordered)
            }
            if let saved { Text(strings[saved ? "backup_saved" : "backup_not_saved"]) }
        }
        .fileExporter(isPresented: $saving, document: BackupFile(text: account.backup ?? ""), contentType: .json,
                      defaultFilename: "nexuswave-backup.json") { result in
            if case .success = result {
                saved = true
                account.backupSaved()
            } else {
                saved = false
            }
        }
        .onDisappear { account.clearNotice() }
    }
}
