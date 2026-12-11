// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import UniformTypeIdentifiers
import CryptoKit
import MessageUI

struct TLIBackupEnvelope: Codable {
    let magicTLI: String
    let schemaTLIVersion: Int
    let createdAtTLI: Date
    let snapshotTLI: RecordsTLISnapshot
    let checksumTLI: String
}

enum TLIBackupService {
    static let magic = "TLIBACKUP1"
    static let schemaVersion = 1

    static func makeTLIBackup(snapshotTLI: RecordsTLISnapshot) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let snapshotData = try encoder.encode(snapshotTLI)
        let checksum = SHA256.hash(data: snapshotData).map { String(format: "%02x", $0) }.joined()
        let envelope = TLIBackupEnvelope(
            magicTLI: magic,
            schemaTLIVersion: schemaVersion,
            createdAtTLI: Date(),
            snapshotTLI: snapshotTLI,
            checksumTLI: checksum
        )
        let envelopeEncoder = JSONEncoder()
        envelopeEncoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        envelopeEncoder.dateEncodingStrategy = .iso8601
        return try envelopeEncoder.encode(envelope)
    }

    static func readTLIBackup(data: Data) throws -> RecordsTLISnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let envelope = try decoder.decode(TLIBackupEnvelope.self, from: data)
        guard envelope.magicTLI == magic, envelope.schemaTLIVersion == schemaVersion else {
            throw AppTLIError.corruptTLIData
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let snapshotData = try encoder.encode(envelope.snapshotTLI)
        let checksum = SHA256.hash(data: snapshotData).map { String(format: "%02x", $0) }.joined()
        guard checksum == envelope.checksumTLI else { throw AppTLIError.corruptTLIData }
        try EditTLIRules.validateTLISnapshot(envelope.snapshotTLI)
        return envelope.snapshotTLI
    }

    static var backupDirectoryTLI: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let folder = documents.appendingPathComponent("尺界备份", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    static func listTLIBackups() -> [URL] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: backupDirectoryTLI,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        return files
            .filter { $0.pathExtension.lowercased() == "json" }
            .sorted { lhs, rhs in
                let l = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let r = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return l > r
            }
    }

    static func pruneTLIBackups(keeping: Int = 3) {
        let files = listTLIBackups()
        for file in files.dropFirst(keeping) {
            try? FileManager.default.removeItem(at: file)
        }
    }
}

struct BackupTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @State private var backupsTLI: [URL] = []
    @State private var sharingTLIURL: URL?
    @State private var showingTLIImporter = false
    @State private var pendingTLIRestore: RecordsTLISnapshot?
    @State private var showingTLIRestoreConfirm = false
    @State private var showingTLIDeleteAll = false
    @State private var deleteAllTLIText = ""
    @State private var showingTLIMail = false
    @State private var mailTLIData: Data?
    @State private var messageTLI: String?
    @State private var errorTLIMessage: String?
    @State private var workingTLI = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("备份与恢复", systemImage: "externaldrive")
                            .font(.system(size: 15, weight: .semibold))
                        Text("备份包含发票、估价、客户、商品、费用、周期发票与全部设置。备份文件为 JSON，可保存到本机或“文件”App。")
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.secondaryText)
                        if let last = workspaceTLI.activeTLISettings.lastBackupAt {
                            Text("上次备份：\(TLIDateFormat.short(last))")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                        }
                        HStack(spacing: 10) {
                            Button {
                                createTLIBackup()
                            } label: {
                                Label("立即备份", systemImage: "arrow.down.doc")
                            }
                            .buttonStyle(TLIPrimaryButtonStyle())
                            .disabled(workingTLI)
                            Button {
                                showingTLIImporter = true
                            } label: {
                                Label("从文件恢复", systemImage: "arrow.up.doc")
                            }
                            .buttonStyle(TLISecondaryButtonStyle())
                            .disabled(workingTLI)
                        }
                        Button {
                            emailTLIBackup()
                        } label: {
                            Label("邮件备份", systemImage: "envelope")
                        }
                        .buttonStyle(TLISecondaryButtonStyle())
                    }
                    .padding(16)
                }

                TLICard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("本机备份")
                            .font(.system(size: 13, weight: .semibold))
                        if backupsTLI.isEmpty {
                            Text("暂无备份")
                                .font(.system(size: 12))
                                .foregroundStyle(TLITheme.secondaryText)
                        } else {
                            ForEach(backupsTLI, id: \.self) { url in
                                HStack(spacing: 10) {
                                    Image(systemName: "doc.text")
                                        .foregroundStyle(TLITheme.brand)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(url.lastPathComponent)
                                            .font(.system(size: 12, weight: .medium))
                                            .lineLimit(1)
                                        if let date = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate {
                                            Text(TLIDateFormat.short(date))
                                                .font(.system(size: 10))
                                                .foregroundStyle(TLITheme.secondaryText)
                                        }
                                    }
                                    Spacer()
                                    Button("恢复") { restoreTLI(from: url) }
                                        .font(.system(size: 12, weight: .semibold))
                                    Button {
                                        sharingTLIURL = url
                                    } label: {
                                        Image(systemName: "square.and.arrow.up")
                                    }
                                }
                                .padding(.vertical, 6)
                                Divider()
                            }
                        }
                        Text("最多保留 3 份本机备份。")
                            .font(.system(size: 10))
                            .foregroundStyle(TLITheme.placeholderText)
                    }
                    .padding(14)
                }

                TLICard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("自动备份")
                            .font(.system(size: 13, weight: .semibold))
                        Text("自动备份由操作系统管理，应用只读取状态，不承诺固定备份周期。上次手动备份时间会显示在上方。")
                            .font(.system(size: 11))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                    .padding(14)
                }

                Button {
                    showTLIDeleteAll()
                } label: {
                    Label("删除全部记录", systemImage: "trash")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(TLITheme.danger)
                }
                .padding(.top, 6)

                if let messageTLI {
                    TLIBanner(kindTLI: .success, textTLI: messageTLI)
                }
                if let errorTLIMessage {
                    TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                }
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle("备份与恢复")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .onAppear { backupsTLI = TLIBackupService.listTLIBackups() }
        .sheet(item: Binding(
            get: { sharingTLIURL.map { BackupShareItem(urlTLI: $0) } },
            set: { if $0 == nil { sharingTLIURL = nil } }
        )) { item in
            TLIActivityView(activityTLIItems: [item.urlTLI])
        }
        .sheet(isPresented: $showingTLIMail) {
            if let mailTLIData {
                TLIMailComposeView(
                    recipientsTLI: [],
                    subjectTLI: "\(workspaceTLI.activeTLISettings.businessName.isEmpty ? "尺界" : workspaceTLI.activeTLISettings.businessName) - Database",
                    bodyTLI: "随附是本应用的数据库备份，请妥善保管。",
                    attachmentTLI: mailTLIData,
                    filenameTLI: "chijie-backup.json"
                )
            }
        }
        .fileImporter(
            isPresented: $showingTLIImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                readTLIBackupFile(url)
            case .failure:
                errorTLIMessage = "无法读取所选文件。"
            }
        }
        .alert("恢复备份？", isPresented: $showingTLIRestoreConfirm) {
            Button("恢复", role: .destructive) {
                Task { await performTLIRestore() }
            }
            Button("取消", role: .cancel) { pendingTLIRestore = nil }
        } message: {
            Text("请确认备份文件是最新版本，否则可能丢失设备上新保存的数据。恢复会覆盖当前全部业务数据。")
        }
        .alert("删除全部记录？", isPresented: $showingTLIDeleteAll) {
            TextField("输入“删除全部”确认", text: $deleteAllTLIText)
            Button("删除", role: .destructive) {
                guard deleteAllTLIText == "删除全部" else {
                    errorTLIMessage = "确认文字不正确，未删除任何数据。"
                    return
                }
                Task {
                    _ = await workspaceTLI.applyTLISilently(.deleteAllTLIBusinessData)
                    messageTLI = "已删除全部业务数据，设置与订阅状态保留。"
                    deleteAllTLIText = ""
                }
            }
            Button("取消", role: .cancel) { deleteAllTLIText = "" }
        } message: {
            Text("只清除本机业务数据，不涉及订阅状态。此操作不可撤销，建议先备份。")
        }
    }

    private func createTLIBackup() {
        guard let snapshot = workspaceTLI.currentTLISnapshot else { return }
        workingTLI = true
        defer { workingTLI = false }
        do {
            let data = try TLIBackupService.makeTLIBackup(snapshotTLI: snapshot)
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyyMMdd-HHmmss"
            let file = TLIBackupService.backupDirectoryTLI
                .appendingPathComponent("尺界备份-\(formatter.string(from: Date())).json")
            try data.write(to: file, options: .atomic)
            TLIBackupService.pruneTLIBackups()
            backupsTLI = TLIBackupService.listTLIBackups()
            Task { await workspaceTLI.updateTLISettings { $0.lastBackupAt = Date() } }
            messageTLI = "备份已保存：\(file.lastPathComponent)"
            errorTLIMessage = nil
            sharingTLIURL = file
        } catch {
            errorTLIMessage = "备份失败：\(error.localizedDescription)"
        }
    }

    private func emailTLIBackup() {
        guard let snapshot = workspaceTLI.currentTLISnapshot else { return }
        guard MFMailComposeViewController.canSendMail() else {
            errorTLIMessage = "设备未配置系统邮件账户，无法邮件备份。"
            return
        }
        do {
            mailTLIData = try TLIBackupService.makeTLIBackup(snapshotTLI: snapshot)
            showingTLIMail = true
        } catch {
            errorTLIMessage = "备份失败：\(error.localizedDescription)"
        }
    }

    private func restoreTLI(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let snapshot = try TLIBackupService.readTLIBackup(data: data)
            pendingTLIRestore = snapshot
            showingTLIRestoreConfirm = true
        } catch {
            errorTLIMessage = "这不是有效的尺界数据库备份，或文件已损坏。"
        }
    }

    private func readTLIBackupFile(_ url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            let snapshot = try TLIBackupService.readTLIBackup(data: data)
            pendingTLIRestore = snapshot
            showingTLIRestoreConfirm = true
        } catch {
            errorTLIMessage = "这不是有效的尺界数据库备份，或文件已损坏。"
        }
    }

    private func performTLIRestore() async {
        guard let snapshot = pendingTLIRestore else { return }
        do {
            _ = try await workspaceTLI.applyTLI(.replaceTLISnapshot(snapshot))
            messageTLI = "备份已成功恢复。"
            errorTLIMessage = nil
            backupTLIAfterRestore()
        } catch {
            errorTLIMessage = "恢复失败：\(error.localizedDescription)"
        }
        pendingTLIRestore = nil
    }

    private func backupTLIAfterRestore() {
        guard let snapshot = workspaceTLI.currentTLISnapshot,
              let data = try? TLIBackupService.makeTLIBackup(snapshotTLI: snapshot) else { return }
        let file = TLIBackupService.backupDirectoryTLI
            .appendingPathComponent("恢复前快照-\(Int(Date().timeIntervalSince1970)).json")
        try? data.write(to: file, options: .atomic)
        backupsTLI = TLIBackupService.listTLIBackups()
    }

    private func showTLIDeleteAll() {
        deleteAllTLIText = ""
        showingTLIDeleteAll = true
    }
}

private struct BackupShareItem: Identifiable {
    let id = UUID()
    let urlTLI: URL
}
