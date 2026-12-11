// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct BusinessDetailsTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    @State private var draftTLI: SettingsTLIValue
    @State private var segmentTLI = 0
    @State private var showingTLILogoPicker = false
    @State private var showingTLILogoFiles = false
    @State private var showingTLIRemoveLogo = false
    @State private var logoPickerTLIItem: PhotosPickerItem?
    @State private var errorTLIMessage: String?
    @State private var showingTLIDiscard = false

    init(settingsTLI: SettingsTLIValue) {
        _draftTLI = State(initialValue: settingsTLI)
    }

    private var originalTLI: SettingsTLIValue { workspaceTLI.activeTLISettings }
    private var isDirtyTLI: Bool {
        draftTLI.businessName != originalTLI.businessName
            || draftTLI.businessNumber != originalTLI.businessNumber
            || draftTLI.businessEmail != originalTLI.businessEmail
            || draftTLI.businessPhone != originalTLI.businessPhone
            || draftTLI.businessWebsite != originalTLI.businessWebsite
            || draftTLI.address1 != originalTLI.address1
            || draftTLI.address2 != originalTLI.address2
            || draftTLI.address3 != originalTLI.address3
            || draftTLI.annualRevenue != originalTLI.annualRevenue
            || draftTLI.businessSize != originalTLI.businessSize
            || draftTLI.businessType != originalTLI.businessType
            || draftTLI.logoData != originalTLI.logoData
            || draftTLI.defaultFooter != originalTLI.defaultFooter
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("分段", selection: $segmentTLI) {
                Text("常规").tag(0)
                Text("联系").tag(1)
                Text("标志").tag(2)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(TLITheme.background)

            ScrollView {
                VStack(spacing: 14) {
                    if segmentTLI == 0 { generalTLICard }
                    if segmentTLI == 1 { contactTLICard }
                    if segmentTLI == 2 { logoTLICard }
                    if let errorTLIMessage {
                        TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                    }
                }
                .padding(16)
            }
        }
        .background(TLITheme.background)
        .navigationTitle("业务信息")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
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
            Text("业务信息有未保存的更改。")
        }
        .alert("移除 标志？", isPresented: $showingTLIRemoveLogo) {
            Button("移除", role: .destructive) { draftTLI.logoData = nil }
            Button("取消", role: .cancel) {}
        } message: {
            Text("确定要移除业务 标志 吗？")
        }
        .photosPicker(isPresented: $showingTLILogoPicker, selection: $logoPickerTLIItem, matching: .images)
        .onChange(of: logoPickerTLIItem) { newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self) {
                    draftTLI.logoData = data
                }
                logoPickerTLIItem = nil
            }
        }
        .fileImporter(
            isPresented: $showingTLILogoFiles,
            allowedContentTypes: [.image],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                guard let url = urls.first else { return }
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                if let data = try? Data(contentsOf: url) {
                    draftTLI.logoData = data
                }
            case .failure:
                errorTLIMessage = "加载 标志 失败，请选择 JPG、PNG、GIF 或 BMP 图片。"
            }
        }
    }

    private var generalTLICard: some View {
        TLICard {
            VStack(spacing: 0) {
                TLIFormRow(title: "业务名称") {
                    TextField("名称", text: $draftTLI.businessName)
                        .multilineTextAlignment(.trailing)
                }
                Divider().padding(.leading, 14)
                TLIFormRow(title: "业务编号") {
                    TextField("可选", text: $draftTLI.businessNumber)
                        .multilineTextAlignment(.trailing)
                }
                Divider().padding(.leading, 14)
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
                Divider().padding(.leading, 14)
                TLIFormRow(title: "年营收") {
                    TextField("可选", text: $draftTLI.annualRevenue)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                }
                Divider().padding(.leading, 14)
                TLIFormRow(title: "企业规模") {
                    Picker("企业规模", selection: $draftTLI.businessSize) {
                        Text("未设置").tag("")
                        ForEach(["仅我一人", "2-10 人", "11-50 人", "51-200 人", "200 人以上"], id: \.self) { size in
                            Text(size).tag(size)
                        }
                    }
                    .labelsHidden()
                    .tint(TLITheme.secondaryText)
                }
                Divider().padding(.leading, 14)
                TLIFormRow(title: "企业类型") {
                    Picker("企业类型", selection: $draftTLI.businessType) {
                        Text("未设置").tag("")
                        ForEach(["个体经营", "有限责任公司", "合伙经营", "自由职业", "非营利组织", "其他"], id: \.self) { type in
                            Text(type).tag(type)
                        }
                    }
                    .labelsHidden()
                    .tint(TLITheme.secondaryText)
                }
            }
        }
    }

    private var contactTLICard: some View {
        VStack(spacing: 10) {
            TLIBanner(kindTLI: .info, textTLI: "联系信息可以留空，填写后会显示在发票页头。")
            TLICard {
                VStack(spacing: 0) {
                    TLIFormRow(title: "邮箱") {
                        TextField("邮箱", text: $draftTLI.businessEmail)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .multilineTextAlignment(.trailing)
                    }
                    Divider().padding(.leading, 14)
                    TLIFormRow(title: "电话") {
                        TextField("电话", text: $draftTLI.businessPhone)
                            .keyboardType(.phonePad)
                            .multilineTextAlignment(.trailing)
                    }
                    Divider().padding(.leading, 14)
                    TLIFormRow(title: "网站") {
                        TextField("网站", text: $draftTLI.businessWebsite)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
        }
    }

    private var logoTLICard: some View {
        VStack(spacing: 14) {
            TLICard {
                VStack(spacing: 12) {
                    if let data = draftTLI.logoData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 120)
                            .padding(.top, 8)
                    } else {
                        TLIEmptyStateView(icon: "photo", title: "未设置 标志", detail: "标志 会显示在所有发票上，可随时编辑。")
                    }
                    HStack(spacing: 10) {
                        Button(draftTLI.logoData == nil ? "选择 标志" : "更换 标志") {
                            showingTLILogoPicker = true
                        }
                        .buttonStyle(TLISecondaryButtonStyle())
                        Button("从文件选择") {
                            showingTLILogoFiles = true
                        }
                        .buttonStyle(TLISecondaryButtonStyle())
                        if draftTLI.logoData != nil {
                            Button("删除 标志", role: .destructive) {
                                showingTLIRemoveLogo = true
                            }
                            .buttonStyle(TLISecondaryButtonStyle())
                        }
                    }
                    .padding(.bottom, 8)
                }
            }

            TLICard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("默认页脚")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    TextEditor(text: $draftTLI.defaultFooter)
                        .font(.system(size: 14))
                        .frame(minHeight: 80)
                }
                .padding(14)
            }

            Text("支持 JPG、PNG、GIF、BMP。标志 与页脚均由本机保存。")
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func saveTLI() {
        errorTLIMessage = nil
        let email = draftTLI.businessEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !email.isEmpty, !EditTLIRules.isValidTLIEmail(email) {
            errorTLIMessage = "业务邮箱格式不正确"
            return
        }
        draftTLI.businessEmail = email
        Task {
            await workspaceTLI.updateTLISettings { settings in
                settings.businessName = draftTLI.businessName
                settings.businessNumber = draftTLI.businessNumber
                settings.businessEmail = draftTLI.businessEmail
                settings.businessPhone = draftTLI.businessPhone
                settings.businessWebsite = draftTLI.businessWebsite
                settings.address1 = draftTLI.address1
                settings.address2 = draftTLI.address2
                settings.address3 = draftTLI.address3
                settings.annualRevenue = draftTLI.annualRevenue
                settings.businessSize = draftTLI.businessSize
                settings.businessType = draftTLI.businessType
                settings.logoData = draftTLI.logoData
                settings.defaultFooter = draftTLI.defaultFooter
            }
            workspaceTLI.noticeTLIMessage = "业务信息已保存"
            dismissTLI()
        }
    }
}
