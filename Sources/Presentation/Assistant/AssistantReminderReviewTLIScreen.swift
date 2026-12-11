// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import MessageUI

enum ReminderTLIStatus {
    case loading, ready, sendingError, generatingError, success, notSent, invalidEmail

    var title: String {
        switch self {
        case .loading: "正在生成"
        case .ready: "可发送"
        case .sendingError: "发送出错"
        case .generatingError: "生成出错"
        case .success: "已发送"
        case .notSent: "未发送"
        case .invalidEmail: "邮箱无效"
        }
    }

    var color: Color {
        switch self {
        case .loading: TLITheme.secondaryText
        case .ready: TLITheme.brand
        case .sendingError, .generatingError, .invalidEmail: TLITheme.danger
        case .success: TLITheme.success
        case .notSent: TLITheme.iconOrange
        }
    }
}

struct AssistantReminderReviewTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager
    @Environment(\.dismiss) private var dismissTLI

    let documentIDTLI: UUID
    let voiceInstructionTLI: String

    @State private var documentTLI: RecordsTLIRecord?
    @State private var subjectTLI = ""
    @State private var bodyTLI = ""
    @State private var toneTLI: AssistantTLITone = .professional
    @State private var statusTLI: ReminderTLIStatus = .loading
    @State private var errorTLIMessage: String?
    @State private var infoTLIMessage: String?
    @State private var generatingTLI = false
    @State private var editedTLI = false
    @State private var suppressTLIEditFlag = false
    @State private var showingTLIMail = false
    @State private var showingTLIVoice = false
    @State private var showingTLIMarkPaid = false
    @State private var showingTLIDiscard = false
    @State private var hasLoadedTLI = false

    private var clientEmailTLI: String {
        documentTLI?.client?.email.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    private var emailValidTLI: Bool {
        EditTLIRules.isValidTLIEmail(clientEmailTLI)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let documentTLI {
                    documentTLIHeader(documentTLI)
                    statusTLIBanner
                    toneTLISection
                    subjectTLISection
                    bodyTLISection
                    if let errorTLIMessage {
                        TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                    }
                    if let infoTLIMessage {
                        TLIBanner(kindTLI: .warning, textTLI: infoTLIMessage)
                    }
                    actionsTLISection(documentTLI)
                } else {
                    TLIEmptyStateView(icon: "doc.text", title: "发票已不存在")
                }
            }
            .padding(16)
            .padding(.bottom, 20)
        }
        .background(TLITheme.background)
        .navigationTitle("审核催款提醒")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    if editedTLI { showingTLIDiscard = true } else { dismissTLI() }
                } label: {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel("返回")
            }
        }
        .safeAreaInset(edge: .bottom) {
            if documentTLI != nil {
                HStack(spacing: 10) {
                    Button("稍后提醒") {
                        statusTLI = .notSent
                    }
                    .buttonStyle(TLISecondaryButtonStyle())
                    Button {
                        sendTLI()
                    } label: {
                        Label("发送提醒", systemImage: "paperplane.fill")
                    }
                    .buttonStyle(TLIPrimaryButtonStyle())
                    .disabled(generatingTLI || !emailValidTLI)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.white)
            }
        }
        .task {
            guard !hasLoadedTLI else { return }
            hasLoadedTLI = true
            documentTLI = workspaceTLI.currentTLISnapshot?.documentTLI(documentIDTLI)
            guard let documentTLI else { return }
            subjectTLI = "付款提醒 - \(documentTLI.number)"
            if !emailValidTLI { statusTLI = .invalidEmail }
            await generateTLI()
        }
        .sheet(isPresented: $showingTLIMail) {
            if let documentTLI {
                TLIMailComposeView(
                    recipientsTLI: [clientEmailTLI],
                    subjectTLI: subjectTLI,
                    bodyTLI: bodyTLI,
                    attachmentTLI: nil,
                    filenameTLI: "\(documentTLI.number).pdf"
                )
            }
        }
        .sheet(isPresented: $showingTLIVoice) {
            VoiceInputTLISheet { text in
                bodyTLI = bodyTLI.isEmpty ? text : bodyTLI + "\n" + text
                editedTLI = true
            }
        }
        .alert("标记为已付？", isPresented: $showingTLIMarkPaid) {
            Button("标记已付") { markTLIPaid() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将按当前应付余额登记全额付款。")
        }
        .onReceive(NotificationCenter.default.publisher(for: .tliDeliveryCompleted)) { notification in
            if notification.userInfo?["sent"] as? Bool == true {
                statusTLI = .success
                appendTLIEvent(kind: .reminderPrepared, detail: "已通过系统邮件发送")
            } else {
                statusTLI = .sendingError
                errorTLIMessage = "邮件未发送。"
            }
        }
        .alert("放弃编辑？", isPresented: $showingTLIDiscard) {
            Button("放弃", role: .destructive) { dismissTLI() }
            Button("继续编辑", role: .cancel) {}
        } message: {
            Text("当前提醒正文有未保存的修改。")
        }
    }

    private func documentTLIHeader(_ document: RecordsTLIRecord) -> some View {
        TLICard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(document.client?.displayName ?? "客户")
                        .font(.system(size: 16, weight: .semibold))
                    Spacer()
                    TLIBadge(text: statusTLI.title, color: statusTLI.color)
                }
                Text("\(document.number) · \(TLIMoney.string(document.totalsForDisplay.balanceDue, code: document.currencyCode))")
                    .font(.system(size: 13))
                    .foregroundStyle(TLITheme.secondaryText)
                Text("到期日 \(TLIDateFormat.string(document.dueDate, style: workspaceTLI.activeTLISettings.dateStyle))")
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
                if !emailValidTLI {
                    Text("客户邮箱缺失或格式无效，发送前请先在客户资料中补充。")
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.danger)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var statusTLIBanner: some View {
        Group {
            switch statusTLI {
            case .loading:
                HStack(spacing: 8) {
                    ProgressView()
                    Text("正在生成提醒草稿…")
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.secondaryText)
                }
            case .generatingError:
                TLIBanner(kindTLI: .error, textTLI: "提醒生成失败，你可以重试或使用固定模板。")
            case .sendingError:
                TLIBanner(kindTLI: .error, textTLI: "发送提醒时出错。")
            case .success:
                TLIBanner(kindTLI: .success, textTLI: "提醒已发送。")
            case .notSent:
                TLIBanner(kindTLI: .warning, textTLI: "提醒尚未发送。AI 不会自动发送任何内容。")
            case .invalidEmail:
                TLIBanner(kindTLI: .error, textTLI: "客户邮箱无效，无法发送提醒。")
            case .ready:
                EmptyView()
            }
        }
    }

    private var toneTLISection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("语气")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(TLITheme.secondaryText)
                Spacer()
                Button("重置语气") {
                    toneTLI = .professional
                    applyTLITemplate()
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(TLITheme.brand)
            }
            Picker("语气", selection: $toneTLI) {
                ForEach(AssistantTLITone.allCases, id: \.self) { tone in
                    Text(tone.displayName).tag(tone)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: toneTLI) { _ in
                Task { await generateTLI() }
            }
            HStack(spacing: 6) {
                TLIBadge(text: toneTLI.displayName, color: TLITheme.brand)
                if editedTLI { TLIBadge(text: "已编辑", color: TLITheme.iconOrange) }
                Spacer()
                Button {
                    Task { await generateTLI() }
                } label: {
                    Label("重新生成", systemImage: "arrow.clockwise")
                        .font(.system(size: 12, weight: .medium))
                }
                .disabled(generatingTLI)
            }
        }
    }

    private var subjectTLISection: some View {
        TLICard {
            VStack(alignment: .leading, spacing: 4) {
                Text("主题")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(TLITheme.secondaryText)
                TextField("邮件主题", text: $subjectTLI)
                    .font(.system(size: 14))
            }
            .padding(14)
        }
    }

    private var bodyTLISection: some View {
        TLICard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("正文")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    Spacer()
                    Button {
                        showingTLIVoice = true
                    } label: {
                        Label("语音补充", systemImage: "mic")
                            .font(.system(size: 11, weight: .medium))
                    }
                }
                TextEditor(text: $bodyTLI)
                    .font(.system(size: 14))
                    .frame(minHeight: 190)
                    .scrollContentBackground(.hidden)
                    .onChange(of: bodyTLI) { _ in
                        if suppressTLIEditFlag {
                            suppressTLIEditFlag = false
                        } else {
                            editedTLI = true
                        }
                    }
                Text("\(bodyTLI.count) 字 · 纯文本 · 不会自动发送")
                    .font(.system(size: 10))
                    .foregroundStyle(TLITheme.placeholderText)
            }
            .padding(14)
        }
    }

    private func actionsTLISection(_ document: RecordsTLIRecord) -> some View {
        VStack(spacing: 10) {
            Button {
                markTLIPaid()
            } label: {
                Label("标记发票为已付", systemImage: "checkmark.circle")
            }
            .buttonStyle(TLISecondaryButtonStyle())
            .disabled(document.totalsForDisplay.balanceDue <= 0)

            Text("AI 仅生成草稿。发送按钮会打开系统邮件，由你确认后发出；应用不会自动发送。")
                .font(.system(size: 10))
                .foregroundStyle(TLITheme.placeholderText)
                .multilineTextAlignment(.center)
        }
    }

    private func generateTLI() async {
        guard let documentTLI else { return }
        guard !generatingTLI else { return }
        generatingTLI = true
        statusTLI = .loading
        errorTLIMessage = nil
        infoTLIMessage = nil
        defer { generatingTLI = false }

        if !emailValidTLI {
            statusTLI = .invalidEmail
        }

        if AssistantTLIRateLimiter.shared.canGenerateTLI() {
            do {
                let text = try await AssistantTLIClient().generateTLIReminder(
                    documentTLI: documentTLI,
                    settingsTLI: workspaceTLI.activeTLISettings,
                    toneTLI: toneTLI,
                    extraInstructionTLI: voiceInstructionTLI
                )
                AssistantTLIRateLimiter.shared.recordTLI()
                suppressTLIEditFlag = true
                bodyTLI = text
                editedTLI = false
                if emailValidTLI { statusTLI = .ready }
                return
            } catch {
                infoTLIMessage = "AI 暂不可用，已使用固定模板：\(error.localizedDescription)"
            }
        } else {
            infoTLIMessage = "今日 AI 生成次数已达上限，已使用固定模板。"
        }
        applyTLITemplate()
    }

    private func applyTLITemplate() {
        guard let documentTLI else { return }
        suppressTLIEditFlag = true
        bodyTLI = AssistantTLIReminderTemplates.makeTLI(
            documentTLI: documentTLI,
            settingsTLI: workspaceTLI.activeTLISettings,
            toneTLI: toneTLI
        )
        editedTLI = false
        statusTLI = emailValidTLI ? .ready : .invalidEmail
    }

    private func sendTLI() {
        guard let documentTLI else { return }
        guard emailValidTLI else {
            statusTLI = .invalidEmail
            errorTLIMessage = "客户邮箱无效，无法发送。"
            return
        }
        guard !bodyTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorTLIMessage = "提醒正文不能为空。"
            return
        }
        guard MFMailComposeViewController.canSendMail() else {
            statusTLI = .sendingError
            errorTLIMessage = "设备未配置系统邮件账户，无法发送提醒。"
            return
        }
        showingTLIMail = true
        _ = documentTLI
    }

    private func markTLIPaid() {
        guard let documentTLI else { return }
        let balance = documentTLI.totalsForDisplay.balanceDue
        guard balance > 0 else { return }
        Task {
            do {
                _ = try await workspaceTLI.applyTLI(
                    .markTLIDocumentPaid(
                        documentID: documentTLI.id,
                        amount: balance,
                        date: Date(),
                        method: .bank
                    )
                )
                self.documentTLI = workspaceTLI.currentTLISnapshot?.documentTLI(documentTLI.id)
                statusTLI = .success
                infoTLIMessage = "已标记发票为已付。"
            } catch {
                errorTLIMessage = error.localizedDescription
            }
        }
    }

    private func appendTLIEvent(kind: DocumentTLIEventKind, detail: String) {
        guard var document = workspaceTLI.currentTLISnapshot?.documentTLI(documentIDTLI) else { return }
        document.events.append(DocumentTLIEvent(kind: kind, detail: detail))
        Task {
            _ = await workspaceTLI.applyTLISilently(.saveTLIDocument(document))
            self.documentTLI = workspaceTLI.currentTLISnapshot?.documentTLI(documentIDTLI)
        }
    }
}
