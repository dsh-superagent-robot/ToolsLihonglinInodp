// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct ClientEditTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    let originalTLIClient: ClientTLIRecord?
    let onSavedTLI: (ClientTLIRecord) -> Void
    var onDeletedTLI: (() -> Void)?

    @State private var draftTLI: ClientTLIRecord
    @State private var isNewTLI: Bool
    @State private var showingTLIDelete = false
    @State private var showingTLIDiscard = false
    @State private var errorTLIMessage: String?

    init(clientTLI: ClientTLIRecord?, onSavedTLI: @escaping (ClientTLIRecord) -> Void) {
        self.originalTLIClient = clientTLI
        self.onSavedTLI = onSavedTLI
        _draftTLI = State(initialValue: clientTLI ?? ClientTLIRecord())
        _isNewTLI = State(initialValue: clientTLI == nil)
    }

    private var isDirtyTLI: Bool {
        guard let originalTLIClient else {
            return !draftTLI.name.isEmpty || !draftTLI.email.isEmpty || !draftTLI.phone.isEmpty
        }
        return draftTLI != originalTLIClient
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    VStack(spacing: 0) {
                        TLIFormRow(title: "姓名") {
                            TextField("客户名称", text: $draftTLI.name)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "邮箱") {
                            TextField("邮箱", text: $draftTLI.email)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "备用邮箱") {
                            TextField("可选", text: $draftTLI.secondaryEmail)
                                .keyboardType(.emailAddress)
                                .textInputAutocapitalization(.never)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "电话") {
                            TextField("电话号码", text: $draftTLI.phone)
                                .keyboardType(.phonePad)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "手机") {
                            TextField("手机号码", text: $draftTLI.mobile)
                                .keyboardType(.phonePad)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "传真") {
                            TextField("传真号码", text: $draftTLI.fax)
                                .keyboardType(.phonePad)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "网站") {
                            TextField("网站", text: $draftTLI.website)
                                .keyboardType(.URL)
                                .textInputAutocapitalization(.never)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "联系人") {
                            TextField("联系人", text: $draftTLI.contact)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "业务编号") {
                            TextField("业务编号", text: $draftTLI.businessNumber)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }

                TLICard {
                    VStack(spacing: 0) {
                        TLIFormRow(title: "地址第 1 行") {
                            TextField("地址第 1 行", text: $draftTLI.address1)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "地址第 2 行") {
                            TextField("地址第 2 行", text: $draftTLI.address2)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "地址第 3 行") {
                            TextField("地址第 3 行", text: $draftTLI.address3)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                }

                if let errorTLIMessage {
                    TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                }

                if !isNewTLI {
                    Button("删除客户", role: .destructive) {
                        showingTLIDelete = true
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(TLITheme.danger)
                    .padding(.top, 6)
                }
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle(isNewTLI ? "新建客户" : "编辑客户")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    if isDirtyTLI { showingTLIDiscard = true } else { dismissTLI() }
                } label: {
                    Image(systemName: "chevron.left")
                }
                .accessibilityLabel("返回")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { saveTLI() }
                    .fontWeight(.semibold)
            }
        }
        .alert("放弃更改？", isPresented: $showingTLIDiscard) {
            Button("放弃", role: .destructive) { dismissTLI() }
            Button("继续编辑", role: .cancel) {}
        } message: {
            Text("当前客户有未保存的更改。")
        }
        .alert("删除客户？", isPresented: $showingTLIDelete) {
            Button("删除", role: .destructive) {
                Task {
                    _ = await workspaceTLI.applyTLISilently(.deleteTLIClient(draftTLI.id))
                    onDeletedTLI?()
                    dismissTLI()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("已创建发票中的客户信息会保留快照。")
        }
    }

    private func saveTLI() {
        errorTLIMessage = nil
        let name = draftTLI.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            errorTLIMessage = "请填写客户姓名"
            return
        }
        let email = draftTLI.email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !email.isEmpty, !EditTLIRules.isValidTLIEmail(email) {
            errorTLIMessage = "邮箱格式不正确"
            return
        }
        draftTLI.name = name
        draftTLI.email = email
        if isNewTLI { draftTLI.createdAt = Date() }
        Task {
            do {
                _ = try await workspaceTLI.applyTLI(.saveTLIClient(draftTLI))
                isNewTLI = false
                onSavedTLI(draftTLI)
                dismissTLI()
            } catch {
                errorTLIMessage = error.localizedDescription
            }
        }
    }
}
