// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import PhotosUI
import MessageUI
import UIKit

enum EditorTLIMode: String, CaseIterable {
    case edit, preview, history
}

struct LineItemTLIContext: Identifiable {
    let id = UUID()
    let itemTLI: LineItemTLIValue
    let indexTLI: Int?
}

struct EditorTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager
    @Environment(\.dismiss) private var dismissTLI

    private let lookupTLIID: UUID?
    @State private var documentTLI: RecordsTLIRecord
    @State private var baselineTLI: RecordsTLIRecord
    @State private var isNewTLI: Bool
    @State private var loadedTLI: Bool

    @State private var modeTLI: EditorTLIMode = .edit
    @State private var savingTLI = false
    @State private var showingTLIDiscard = false
    @State private var showingTLIDelete = false
    @State private var showingTLILineItem: LineItemTLIContext?
    @State private var showingTLIClientPicker = false
    @State private var showingTLIItemPicker = false
    @State private var showingTLISignature = false
    @State private var showingTLIPhotoSource = false
    @State private var showingTLIPhotoLibrary = false
    @State private var showingTLICamera = false
    @State private var photoPickerTLIItem: PhotosPickerItem?
    @State private var showingTLIPaymentInfo = false
    @State private var showingTLIMarkPaid = false
    @State private var showingTLIUnpaid = false
    @State private var showingTLIPaywall = false
    @State private var showingTLIShare = false
    @State private var showingTLIMail = false
    @State private var showingTLIMessage = false
    @State private var sharingTLIURL: URL?
    @State private var showingTLINumberEditor = false
    @State private var numberTLIText = ""
    @State private var showingTLICustomTerms = false
    @State private var customTermsTLIText = ""
    @State private var showingTLISendOptions = false
    @State private var showingTLIExport = false
    @State private var showingTLIPhotoDescription: PhotoTLIAttachment?
    @State private var localTLIError: String?
    @State private var uploadingTLIPhotoIDs: Set<UUID> = []

    init(documentTLI: RecordsTLIRecord, isNewTLI: Bool) {
        self.lookupTLIID = nil
        _documentTLI = State(initialValue: documentTLI)
        _baselineTLI = State(initialValue: documentTLI)
        _isNewTLI = State(initialValue: isNewTLI)
        _loadedTLI = State(initialValue: true)
    }

    init(documentIDTLI: UUID) {
        let placeholder = RecordsTLIRecord(kind: .invoice, number: "INV0000")
        self.lookupTLIID = documentIDTLI
        _documentTLI = State(initialValue: placeholder)
        _baselineTLI = State(initialValue: placeholder)
        _isNewTLI = State(initialValue: false)
        _loadedTLI = State(initialValue: false)
    }

    private var totalsTLI: InvoiceTLITotals {
        EditTLIRules.totalsTLI(for: documentTLI)
    }

    private var isDirtyTLI: Bool {
        documentTLI != baselineTLI
    }

    private var canSendTLI: Bool {
        totalsTLI.total > 0 && !documentTLI.items.isEmpty
    }

    private var coreTLIView: some View {
        VStack(spacing: 0) {
            Picker("查看模式", selection: $modeTLI) {
                Text("编辑").tag(EditorTLIMode.edit)
                Text("预览").tag(EditorTLIMode.preview)
                Text("历史").tag(EditorTLIMode.history)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(TLITheme.background)

            switch modeTLI {
            case .edit:
                editTLIContent
            case .preview:
                previewTLIContent
            case .history:
                historyTLIContent
            }
        }
        .background(TLITheme.background.ignoresSafeArea())
        .navigationTitle(documentTLI.kind == .invoice ? "编辑发票" : "编辑估价")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    attemptTLIBack()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                }
                .accessibilityLabel("返回")
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        Task { await saveTLI() }
                    } label: {
                        if savingTLI {
                            ProgressView()
                        } else {
                            Text("保存").fontWeight(.semibold)
                        }
                    }
                    .disabled(savingTLI)
                    Menu {
                        documentTLIMenu
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
        .task {
            guard !loadedTLI else { return }
            if let lookupTLIID, let found = workspaceTLI.currentTLISnapshot?.documentTLI(lookupTLIID) {
                documentTLI = found
                baselineTLI = found
                numberTLIText = found.number
            } else {
                localTLIError = "记录已不存在"
            }
            loadedTLI = true
        }
    }

    var body: some View {
        bodyTLIPhotos
    }

    private var bodyTLIPhotos: some View {
        bodyTLICameraSheets
        .photosPicker(isPresented: $showingTLIPhotoLibrary, selection: $photoPickerTLIItem, matching: .images)
        .onChange(of: photoPickerTLIItem) { newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    addTLIPhoto(image)
                }
                photoPickerTLIItem = nil
            }
        }
        .sheet(item: $showingTLILineItem) { context in
            LineItemTLIEditorSheet(itemTLI: context.itemTLI, isNewTLI: context.indexTLI == nil) { updated in
                if let index = context.indexTLI, documentTLI.items.indices.contains(index) {
                    documentTLI.items[index] = updated
                } else {
                    documentTLI.items.append(updated)
                }
            }
            .environmentObject(workspaceTLI)
        }
        .sheet(isPresented: $showingTLIClientPicker) {
            ClientPickerTLISheet(selectedTLIID: documentTLI.client?.id) { client in
                documentTLI.client = client
            }
            .environmentObject(workspaceTLI)
        }
        .sheet(isPresented: $showingTLIItemPicker) {
            ItemPickerTLISheet { item in
                let line = LineItemTLIValue(
                    code: item.code,
                    description: item.description,
                    quantity: 1,
                    rate: item.rate,
                    discountType: item.discountType,
                    discountAmount: item.discountAmount,
                    taxRate: item.taxRate,
                    taxable: item.taxable,
                    unitType: item.unitType
                )
                documentTLI.items.append(line)
            }
            .environmentObject(workspaceTLI)
        }
        .sheet(isPresented: $showingTLISignature) {
            SignatureTLISheet { data in
                documentTLI.signaturePNG = data
                documentTLI.signedDate = Date()
            }
        }
    }

    private var bodyTLICameraSheets: some View {
        bodyTLISheets
        .sheet(isPresented: $showingTLICamera) {
            CameraTLIPicker { image in
                addTLIPhoto(image)
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showingTLIPaymentInfo) {
            PaymentInfoTLISheet(documentTLI: $documentTLI)
        }
        .sheet(isPresented: $showingTLIMarkPaid) {
            MarkPaidTLISheet(
                balanceTLI: totalsTLI.balanceDue,
                currencyTLI: documentTLI.currencyCode
            ) { amount, date, method in
                Task {
                    _ = await workspaceTLI.applyTLISilently(
                        .markTLIDocumentPaid(documentID: documentTLI.id, amount: amount, date: date, method: method)
                    )
                    if let updated = workspaceTLI.currentTLISnapshot?.documentTLI(documentTLI.id) {
                        documentTLI = updated
                        baselineTLI = updated
                    }
                }
            }
        }
        .sheet(isPresented: $showingTLIShare) {
            if let sharingTLIURL {
                TLIActivityView(activityTLIItems: [sharingTLIURL])
            }
        }
        .sheet(isPresented: $showingTLIMail) {
            TLIMailComposeView(
                recipientsTLI: [documentTLI.client?.email ?? ""].filter { !$0.isEmpty },
                subjectTLI: mailTLISubject,
                bodyTLI: documentTLI.notes.isEmpty ? workspaceTLI.activeTLISettings.defaultEmailMessage : documentTLI.notes,
                attachmentTLI: InvoicePDFTLIRenderer.renderTLIPDF(documentTLI, settings: workspaceTLI.activeTLISettings),
                filenameTLI: "\(documentTLI.number).pdf"
            )
        }
        .sheet(isPresented: $showingTLIMessage) {
            TLIMessageComposeView(
                recipientsTLI: [documentTLI.client?.mobile, documentTLI.client?.phone].compactMap { $0 }.filter { !$0.isEmpty },
                bodyTLI: "您好，\(workspaceTLI.activeTLISettings.businessName.isEmpty ? "我们" : workspaceTLI.activeTLISettings.businessName) 已为您准备\(documentTLI.kind.documentTitle) \(documentTLI.number)，金额 \(TLIMoney.string(totalsTLI.total, code: documentTLI.currencyCode))，到期日 \(TLIDateFormat.string(documentTLI.dueDate, style: workspaceTLI.activeTLISettings.dateStyle))。"
            )
        }
    }

    private var bodyTLISheets: some View {
        bodyTLIAlerts
        .sheet(isPresented: $showingTLIExport) {
            ExportFilterTLIScreen(typeTLI: .invoices) { filter in
                exportTLI(filter)
            }
        }
        .sheet(item: $showingTLIPhotoDescription) { photo in
            PhotoDescriptionTLISheet(photoTLI: photo) { updated in
                if let index = documentTLI.photos.firstIndex(where: { $0.id == updated.id }) {
                    documentTLI.photos[index] = updated
                }
            }
        }
        .fullScreenCover(isPresented: $showingTLIPaywall) {
            SubscriptionTLIScreen(onCloseTLI: { showingTLIPaywall = false })
                .environmentObject(workspaceTLI)
                .environmentObject(subscriptionTLI)
        }
    }

    private var bodyTLIAlerts: some View {
        coreTLIView
        .confirmationDialog("发送或分享", isPresented: $showingTLISendOptions, titleVisibility: .visible) {
            Button("分享 PDF") { preflightTLI { shareTLIPDF() } }
            Button("打印") { preflightTLI { printTLIPDF() } }
            Button("邮件发送") { preflightTLI { sendTLIEmail() } }
            Button("短信发送") { preflightTLI { sendTLIMessage() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("请选择投递方式。系统邮件与短信将交由系统应用发送。")
        }
        .confirmationDialog("添加照片", isPresented: $showingTLIPhotoSource, titleVisibility: .visible) {
            Button("拍照") { showingTLICamera = true }
            Button("从相册选择") { showingTLIPhotoLibrary = true }
            Button("取消", role: .cancel) {}
        }
        .alert("放弃更改？", isPresented: $showingTLIDiscard) {
            Button("保存并返回") { Task { await saveTLI(dismissAfter: true) } }
            Button("放弃更改", role: .destructive) { dismissTLI() }
            Button("继续编辑", role: .cancel) {}
        } message: {
            Text("当前页面有未保存的更改。")
        }
        .alert("删除\(documentTLI.kind.documentTitle)？", isPresented: $showingTLIDelete) {
            Button("删除", role: .destructive) {
                Task {
                    _ = await workspaceTLI.applyTLISilently(.deleteTLIDocument(documentTLI.id))
                    dismissTLI()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作不可撤销。")
        }
        .alert("撤销已付款？", isPresented: $showingTLIUnpaid) {
            Button("撤销", role: .destructive) {
                Task {
                    _ = await workspaceTLI.applyTLISilently(.markTLIDocumentUnpaid(documentID: documentTLI.id))
                    if let updated = workspaceTLI.currentTLISnapshot?.documentTLI(documentTLI.id) {
                        documentTLI = updated
                        baselineTLI = updated
                    }
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将撤销最近登记的一笔付款。")
        }
        .alert("编号", isPresented: $showingTLINumberEditor) {
            TextField("INV0001", text: $numberTLIText)
            Button("保存") {
                documentTLI.number = numberTLIText.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("发票编号应为字母后跟数字，例如 INV0001。")
        }
        .alert("自定义付款条款", isPresented: $showingTLICustomTerms) {
            TextField("天数", text: $customTermsTLIText)
                .keyboardType(.numberPad)
            Button("确定") {
                if let days = Int(customTermsTLIText), days >= 0 {
                    applyTLITerms(PaymentTLITerms(kind: .custom, days: days))
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("输入到期天数。")
        }
        .alert("操作失败", isPresented: Binding(
            get: { localTLIError != nil },
            set: { if !$0 { localTLIError = nil } }
        )) {
            Button("知道了", role: .cancel) { localTLIError = nil }
        } message: {
            Text(localTLIError ?? "")
        }
        .onAppear {
            numberTLIText = documentTLI.number
        }
        .onReceive(NotificationCenter.default.publisher(for: .tliDeliveryCompleted)) { notification in
            if notification.userInfo?["sent"] as? Bool == true {
                markTLISent()
            }
        }
    }

    @ViewBuilder
    private var documentTLIMenu: some View {
        Button {
            duplicateTLI()
        } label: {
            Label("复制", systemImage: "doc.on.doc")
        }
        if documentTLI.kind == .estimate, documentTLI.estimateStatus == .open {
            Button {
                convertTLIEstimate()
            } label: {
                Label("转为发票", systemImage: "arrow.right.doc.on.clipboard")
            }
        }
        Button {
            showingTLIExport = true
        } label: {
            Label("导出表格", systemImage: "square.and.arrow.up")
        }
        Button {
            showingTLIPaywall = true
        } label: {
            Label("查看订阅", systemImage: "sparkles")
        }
        Divider()
        Button(role: .destructive) {
            showingTLIDelete = true
        } label: {
            Label("删除", systemImage: "trash")
        }
    }

    private var editTLIContent: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let localTLIError {
                    TLIBanner(kindTLI: .error, textTLI: localTLIError)
                }
                if documentTLI.dueDate < documentTLI.issueDate {
                    TLIBanner(kindTLI: .warning, textTLI: "到期日必须晚于发票日")
                }
                infoTLICard
                clientTLICard
                itemsTLICard
                shippingTLICard
                paymentTLICard
                notesTLICard
                photosTLICard
                signatureTLICard
                summaryTLICard
                metaTLICard
            }
            .padding(16)
            .padding(.bottom, 24)
        }
    }

    private var previewTLIContent: some View {
        VStack(spacing: 0) {
            InvoicePDFTLIView(documentTLI: documentTLI, settingsTLI: workspaceTLI.activeTLISettings)
            HStack(spacing: 12) {
                Button("分享") { preflightTLI { shareTLIPDF() } }
                    .buttonStyle(TLISecondaryButtonStyle())
                Button("打印") { preflightTLI { printTLIPDF() } }
                    .buttonStyle(TLISecondaryButtonStyle())
                Button("邮件") { preflightTLI { sendTLIEmail() } }
                    .buttonStyle(TLISecondaryButtonStyle())
            }
            .padding(10)
            .background(TLITheme.card)
        }
    }

    private var historyTLIContent: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("当前状态")
                                .font(.system(size: 14, weight: .semibold))
                            Spacer()
                            TLIBadge(
                                text: documentTLI.displayStatus,
                                color: documentTLI.isPaid ? TLITheme.success : TLITheme.brand
                            )
                        }
                        if documentTLI.isPaid {
                            Text("已付 \(TLIMoney.string(totalsTLI.paid, code: documentTLI.currencyCode))")
                                .font(.system(size: 12))
                                .foregroundStyle(TLITheme.secondaryText)
                        }
                        Text("本机操作历史会显示在这里。发送状态与已读回执依赖外部邮件服务，当前仅记录本地投递动作。")
                            .font(.system(size: 11))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                    .padding(14)
                }
                if documentTLI.events.isEmpty {
                    TLIEmptyStateView(icon: "clock", title: "暂无历史记录", detail: "保存、发送或标记付款后会在这里留下记录。")
                } else {
                    TLICard {
                        VStack(spacing: 0) {
                            ForEach(documentTLI.events.sorted { $0.date > $1.date }) { event in
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "circle.fill")
                                        .font(.system(size: 6))
                                        .foregroundStyle(TLITheme.brand)
                                        .padding(.top, 6)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(event.kind.displayName)
                                            .font(.system(size: 14, weight: .medium))
                                        Text(TLIDateFormat.short(event.date))
                                            .font(.system(size: 11))
                                            .foregroundStyle(TLITheme.secondaryText)
                                        if !event.detail.isEmpty {
                                            Text(event.detail)
                                                .font(.system(size: 11))
                                                .foregroundStyle(TLITheme.secondaryText)
                                        }
                                    }
                                    Spacer()
                                }
                                .padding(.vertical, 10)
                                .padding(.horizontal, 14)
                                if event.id != documentTLI.events.sorted { $0.date > $1.date }.last?.id {
                                    Divider().padding(.leading, 32)
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    private var infoTLICard: some View {
        TLICard {
            VStack(spacing: 0) {
                Button {
                    numberTLIText = documentTLI.number
                    showingTLINumberEditor = true
                } label: {
                    TLIValueRow(title: "编号", value: documentTLI.number, showsChevron: true, valueColor: TLITheme.brand)
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 14)
                HStack {
                    Text("发票日期")
                        .font(.system(size: 14))
                    Spacer()
                    DatePicker("", selection: $documentTLI.issueDate, displayedComponents: .date)
                        .labelsHidden()
                        .onChange(of: documentTLI.issueDate) { newValue in
                            if documentTLI.terms.kind == .fixed || documentTLI.terms.kind == .custom || documentTLI.terms.kind == .nextDay {
                                documentTLI.dueDate = Calendar.current.date(
                                    byAdding: .day,
                                    value: max(1, documentTLI.terms.effectiveDays),
                                    to: newValue
                                ) ?? newValue
                            }
                        }
                }
                .padding(.horizontal, 14)
                .frame(minHeight: TLITheme.rowHeight)
                Divider().padding(.leading, 14)
                Menu {
                    Button("收到即付") { applyTLITerms(.onReceipt) }
                    Button("今日到期") { applyTLITerms(.dueToday) }
                    Button("次日到期") { applyTLITerms(.nextDay) }
                    Divider()
                    ForEach(PaymentTLITerms.fixedDayOptions, id: \.self) { days in
                        Button("\(days) 天") { applyTLITerms(PaymentTLITerms(kind: .fixed, days: days)) }
                    }
                    Divider()
                    Button("自定义…") {
                        customTermsTLIText = "\(documentTLI.terms.days)"
                        showingTLICustomTerms = true
                    }
                } label: {
                    TLIValueRow(title: "付款条款", value: documentTLI.terms.label)
                }
                Divider().padding(.leading, 14)
                HStack {
                    Text("到期日")
                        .font(.system(size: 14))
                    Spacer()
                    DatePicker("", selection: $documentTLI.dueDate, displayedComponents: .date)
                        .labelsHidden()
                }
                .padding(.horizontal, 14)
                .frame(minHeight: TLITheme.rowHeight)
                Divider().padding(.leading, 14)
                TLIFormRow(title: "PO 号") {
                    TextField("可选", text: $documentTLI.poNumber)
                        .multilineTextAlignment(.trailing)
                }
                Divider().padding(.leading, 14)
                TLIValueRow(
                    title: "业务方",
                    value: workspaceTLI.activeTLISettings.businessName.isEmpty ? "未设置业务信息" : workspaceTLI.activeTLISettings.businessName,
                    showsChevron: false
                )
            }
        }
    }

    private var clientTLICard: some View {
        VStack(alignment: .leading, spacing: 6) {
            TLISectionTitle(title: "客户", actionTitle: documentTLI.client == nil ? "选择客户" : "更换") {
                showingTLIClientPicker = true
            }
            TLICard {
                if let client = documentTLI.client {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(client.displayName)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(TLITheme.text)
                                if !client.email.isEmpty {
                                    Text(client.email)
                                        .font(.system(size: 12))
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                                if !client.phone.isEmpty || !client.mobile.isEmpty {
                                    Text([client.phone, client.mobile].filter { !$0.isEmpty }.joined(separator: " · "))
                                        .font(.system(size: 12))
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                                if !client.addressSummary.isEmpty {
                                    Text(client.addressSummary)
                                        .font(.system(size: 12))
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                            }
                            Spacer()
                            Button {
                                showingTLIClientPicker = true
                            } label: {
                                Image(systemName: "chevron.right")
                                    .foregroundStyle(TLITheme.placeholderText)
                            }
                        }
                        if client.email.isEmpty {
                            Text("发送前需提供客户邮箱")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.iconOrange)
                        }
                    }
                    .padding(14)
                } else {
                    Button {
                        showingTLIClientPicker = true
                    } label: {
                        HStack {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .foregroundStyle(TLITheme.brand)
                            Text("选择客户")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(TLITheme.brand)
                            Spacer()
                            TLIRowChevron()
                        }
                        .padding(14)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var itemsTLICard: some View {
        VStack(alignment: .leading, spacing: 6) {
            TLISectionTitle(title: "行项目") {
                showingTLIItemPicker = true
            }
            TLICard {
                VStack(spacing: 0) {
                    if documentTLI.items.isEmpty {
                        TLIEmptyStateView(icon: "list.bullet.rectangle", title: "请添加行项目", detail: "至少添加一个行项目后才能发送。")
                    } else {
                        ForEach(Array(documentTLI.items.enumerated()), id: \.element.id) { index, item in
                            Button {
                                showingTLILineItem = LineItemTLIContext(itemTLI: item, indexTLI: index)
                            } label: {
                                HStack(alignment: .top, spacing: 8) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(item.description.isEmpty ? "未命名行项目" : item.description)
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(TLITheme.text)
                                            .multilineTextAlignment(.leading)
                                        Text("\(item.quantity.tliString) × \(TLIMoney.string(item.rate, code: documentTLI.currencyCode))")
                                            .font(.system(size: 11))
                                            .foregroundStyle(TLITheme.secondaryText)
                                    }
                                    Spacer()
                                    Text(TLIMoney.string(item.totalAmount, code: documentTLI.currencyCode))
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(TLITheme.text)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(TLITheme.placeholderText)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("编辑") {
                                    showingTLILineItem = LineItemTLIContext(itemTLI: item, indexTLI: index)
                                }
                                Button("删除", role: .destructive) {
                                    documentTLI.items.remove(at: index)
                                }
                            }
                            Divider().padding(.leading, 14)
                        }
                    }

                    HStack(spacing: 14) {
                        Button {
                            showingTLILineItem = LineItemTLIContext(itemTLI: LineItemTLIValue(), indexTLI: nil)
                        } label: {
                            Label("添加行项目", systemImage: "plus.circle")
                                .font(.system(size: 13, weight: .medium))
                        }
                        Button {
                            showingTLIItemPicker = true
                        } label: {
                            Label("从商品目录", systemImage: "square.grid.2x2")
                                .font(.system(size: 13, weight: .medium))
                        }
                    }
                    .foregroundStyle(TLITheme.brand)
                    .padding(14)

                    Divider()
                    TLIFormRow(title: "发票折扣") {
                        HStack(spacing: 8) {
                            Picker("折扣类型", selection: $documentTLI.invoiceDiscountType) {
                                ForEach(DiscountTLIType.allCases, id: \.self) { type in
                                    Text(type.displayName).tag(type)
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                            if documentTLI.invoiceDiscountType != .none {
                                TLIAmountField(placeholder: "0", amount: $documentTLI.invoiceDiscountAmount)
                                    .frame(width: 80)
                            }
                        }
                    }
                    Divider().padding(.leading, 14)
                    TLIFormRow(title: "税率 (%)", subtitle: "税额作用范围") {
                        HStack(spacing: 8) {
                            Picker("税范围", selection: $documentTLI.taxScope) {
                                ForEach(TaxTLIScope.allCases, id: \.self) { scope in
                                    Text(scope.displayName).tag(scope)
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                            if documentTLI.taxScope == .onTotal || documentTLI.taxScope == .deducted {
                                TLIAmountField(placeholder: "0", amount: $documentTLI.taxRate)
                                    .frame(width: 70)
                            }
                        }
                    }
                    Divider().padding(.leading, 14)
                    Toggle(isOn: $documentTLI.showQuantityRate) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("显示数量与单价列")
                                .font(.system(size: 14))
                            Text("控制本张发票 PDF 上的数量、单价与金额列")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                        }
                    }
                    .tint(TLITheme.brand)
                    .padding(.horizontal, 14)
                    .frame(minHeight: TLITheme.rowHeight)
                    if documentTLI.taxScope != .none {
                        Divider().padding(.leading, 14)
                        Toggle(isOn: $documentTLI.taxInclusive) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("含税单价")
                                    .font(.system(size: 14))
                                Text("开启表示单价已含税")
                                    .font(.system(size: 11))
                                    .foregroundStyle(TLITheme.secondaryText)
                            }
                        }
                        .tint(TLITheme.brand)
                        .padding(.horizontal, 14)
                        .frame(minHeight: TLITheme.rowHeight)
                    }
                    Divider()
                    VStack(spacing: 4) {
                        TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("subtotal"), value: TLIMoney.string(totalsTLI.subtotal, code: documentTLI.currencyCode))
                        if totalsTLI.invoiceDiscount > 0 {
                            TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("discount"), value: "-" + TLIMoney.string(totalsTLI.invoiceDiscount, code: documentTLI.currencyCode), color: TLITheme.danger)
                        }
                        if totalsTLI.tax != 0 {
                            TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("tax"), value: TLIMoney.string(totalsTLI.tax, code: documentTLI.currencyCode))
                        }
                        TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("total"), value: TLIMoney.string(totalsTLI.total, code: documentTLI.currencyCode), emphasis: true)
                    }
                    .padding(14)
                }
            }
        }
    }

    private var shippingTLICard: some View {
        TLICard {
            VStack(spacing: 0) {
                TLIFormRow(title: "运费") {
                    TLIAmountField(placeholder: "0.00", amount: $documentTLI.shippingAmount)
                        .frame(width: 110)
                }
                Divider().padding(.leading, 14)
                Toggle(isOn: Binding(
                    get: { documentTLI.shippingDate != nil },
                    set: { documentTLI.shippingDate = $0 ? Date() : nil }
                )) {
                    Text("记录发货日期")
                        .font(.system(size: 14))
                }
                .tint(TLITheme.brand)
                .padding(.horizontal, 14)
                .frame(minHeight: TLITheme.rowHeight)
                if let shippingDate = documentTLI.shippingDate {
                    Divider().padding(.leading, 14)
                    HStack {
                        Text("发货日期").font(.system(size: 14))
                        Spacer()
                        DatePicker("", selection: Binding(
                            get: { shippingDate },
                            set: { documentTLI.shippingDate = $0 }
                        ), displayedComponents: .date)
                        .labelsHidden()
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: TLITheme.rowHeight)
                }
                Divider().padding(.leading, 14)
                TLIFormRow(title: "运输方式") {
                    TextField("可选", text: $documentTLI.carrier)
                        .multilineTextAlignment(.trailing)
                }
                Divider().padding(.leading, 14)
                TLIFormRow(title: "运单号") {
                    TextField("可选", text: $documentTLI.trackingNumber)
                        .multilineTextAlignment(.trailing)
                }
                Divider().padding(.leading, 14)
                TLIFormRow(title: "FOB") {
                    TextField("可选", text: $documentTLI.fob)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
    }

    private var paymentTLICard: some View {
        TLICard {
            VStack(spacing: 0) {
                Button {
                    showingTLIPaymentInfo = true
                } label: {
                    TLIValueRow(
                        title: "付款说明",
                        value: paymentTLISummary,
                        showsChevron: true,
                        valueColor: paymentTLISummary == "未设置" ? TLITheme.secondaryText : TLITheme.brand
                    )
                }
                .buttonStyle(.plain)
                Divider().padding(.leading, 14)
                TLIFormRow(title: "押金", subtitle: "从应付余额中扣除") {
                    TLIAmountField(placeholder: "0.00", amount: $documentTLI.depositAmount)
                        .frame(width: 110)
                }
            }
        }
    }

    private var notesTLICard: some View {
        VStack(alignment: .leading, spacing: 6) {
            TLISectionTitle(title: "备注", actionTitle: "插入默认备注") {
                documentTLI.notes = workspaceTLI.activeTLISettings.defaultNotes
            }
            TLICard {
                VStack(alignment: .leading, spacing: 0) {
                    TLIFormRow(title: "主题") {
                        TextField("邮件主题", text: $documentTLI.subject)
                            .multilineTextAlignment(.trailing)
                    }
                    Divider().padding(.leading, 14)
                    ZStack(alignment: .topLeading) {
                        if documentTLI.notes.isEmpty {
                            Text("给客户的备注")
                                .font(.system(size: 14))
                                .foregroundStyle(TLITheme.placeholderText)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                        }
                        TextEditor(text: $documentTLI.notes)
                            .font(.system(size: 14))
                            .frame(minHeight: 96)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .scrollContentBackground(.hidden)
                    }
                }
            }
        }
    }

    private var photosTLICard: some View {
        VStack(alignment: .leading, spacing: 6) {
            TLISectionTitle(title: "照片", actionTitle: "添加照片") {
                showingTLIPhotoSource = true
            }
            TLICard {
                VStack(spacing: 0) {
                    if documentTLI.photos.isEmpty {
                        TLIEmptyStateView(icon: "photo", title: "还没有照片", detail: "可添加发票相关照片，最多建议 8 张。")
                    } else {
                        ForEach(Array(documentTLI.photos.enumerated()), id: \.element.id) { index, photo in
                            HStack(spacing: 10) {
                                if let image = UIImage(data: photo.imageData) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 54, height: 54)
                                        .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(photo.description.isEmpty ? "未填写说明" : photo.description)
                                        .font(.system(size: 13, weight: .medium))
                                        .lineLimit(1)
                                    Text(photo.uploadState.displayName)
                                        .font(.system(size: 11))
                                        .foregroundStyle(photo.uploadState == .failed ? TLITheme.danger : TLITheme.secondaryText)
                                }
                                Spacer()
                                Button {
                                    showingTLIPhotoDescription = photo
                                } label: {
                                    Image(systemName: "pencil")
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                                Button(role: .destructive) {
                                    documentTLI.photos.remove(at: index)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(TLITheme.danger)
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            Divider().padding(.leading, 14)
                        }
                    }
                }
            }
        }
    }

    private var signatureTLICard: some View {
        VStack(alignment: .leading, spacing: 6) {
            TLISectionTitle(title: "签名", actionTitle: documentTLI.signaturePNG == nil ? "添加签名" : "重新签名") {
                showingTLISignature = true
            }
            TLICard {
                VStack(spacing: 0) {
                    if let data = documentTLI.signaturePNG, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 90)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                        if let signedDate = documentTLI.signedDate {
                            Text("签署于 \(TLIDateFormat.string(signedDate, style: workspaceTLI.activeTLISettings.dateStyle))")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 14)
                                .padding(.bottom, 12)
                        }
                        Button("移除签名", role: .destructive) {
                            documentTLI.signaturePNG = nil
                            documentTLI.signedDate = nil
                        }
                        .font(.system(size: 12))
                        .padding(.bottom, 12)
                    } else {
                        TLIEmptyStateView(icon: "signature", title: "未签名", detail: "可在客户端手写签名，签名会显示在 PDF 上。")
                    }
                }
            }
        }
    }

    private var summaryTLICard: some View {
        TLICard {
            VStack(spacing: 10) {
                TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("subtotal"), value: TLIMoney.string(totalsTLI.subtotal, code: documentTLI.currencyCode))
                if totalsTLI.invoiceDiscount > 0 {
                    TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("discount"), value: "-" + TLIMoney.string(totalsTLI.invoiceDiscount, code: documentTLI.currencyCode), color: TLITheme.danger)
                }
                if totalsTLI.shipping > 0 {
                    TLIReadOnlySummaryRow(label: "运费", value: TLIMoney.string(totalsTLI.shipping, code: documentTLI.currencyCode))
                }
                if totalsTLI.tax != 0 {
                    TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("tax"), value: TLIMoney.string(totalsTLI.tax, code: documentTLI.currencyCode))
                }
                Divider()
                TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("total"), value: TLIMoney.string(totalsTLI.total, code: documentTLI.currencyCode), emphasis: true)
                if totalsTLI.paid > 0 {
                    TLIReadOnlySummaryRow(label: "已付", value: TLIMoney.string(totalsTLI.paid, code: documentTLI.currencyCode), color: TLITheme.success)
                }
                if totalsTLI.deposit > 0 {
                    TLIReadOnlySummaryRow(label: "押金", value: TLIMoney.string(totalsTLI.deposit, code: documentTLI.currencyCode))
                }
                TLIReadOnlySummaryRow(label: workspaceTLI.activeTLISettings.label("balance"), value: TLIMoney.string(totalsTLI.balanceDue, code: documentTLI.currencyCode), emphasis: true, color: totalsTLI.balanceDue > 0 ? TLITheme.danger : TLITheme.success)

                if documentTLI.kind == .invoice {
                    HStack(spacing: 10) {
                        Button {
                            showingTLIMarkPaid = true
                        } label: {
                            Label(documentTLI.isPaid ? "新增付款" : "标记已付", systemImage: "checkmark.circle")
                        }
                        .buttonStyle(TLISecondaryButtonStyle())
                        .disabled(totalsTLI.balanceDue <= 0)

                        if !documentTLI.payments.isEmpty {
                            Button("撤销已付") {
                                showingTLIUnpaid = true
                            }
                            .buttonStyle(TLISecondaryButtonStyle())
                        }
                        Spacer()
                    }
                    .padding(.top, 4)
                }

                HStack(spacing: 10) {
                    Button {
                        showingTLISendOptions = true
                    } label: {
                        Label("发送 / 分享", systemImage: "paperplane")
                    }
                    .buttonStyle(TLIPrimaryButtonStyle())
                    .disabled(!canSendTLI)
                }
                if documentTLI.isPaid {
                    Label("已付款", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(TLITheme.success)
                }
            }
            .padding(16)
        }
    }

    private var metaTLICard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("创建于 \(TLIDateFormat.short(documentTLI.createdAt))")
            Text("最近更新 \(TLIDateFormat.short(documentTLI.updatedAt))")
            Text("货币：\(documentTLI.currencyCode)")
        }
        .font(.system(size: 10))
        .foregroundStyle(TLITheme.placeholderText)
        .padding(.horizontal, 4)
    }

    private var paymentTLISummary: String {
        var parts: [String] = []
        if !documentTLI.paymentInstructions.isEmpty { parts.append("说明") }
        if !documentTLI.paypalEmail.isEmpty { parts.append("PayPal") }
        if !documentTLI.checkPayableTo.isEmpty { parts.append("支票") }
        if !documentTLI.bankAccount.isEmpty { parts.append("银行转账") }
        if !documentTLI.otherPayment.isEmpty { parts.append("其他") }
        return parts.isEmpty ? "未设置" : parts.joined(separator: " · ")
    }

    private var mailTLISubject: String {
        if !documentTLI.subject.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return documentTLI.subject
        }
        let business = workspaceTLI.activeTLISettings.businessName
        return "新\(documentTLI.kind == .invoice ? "发票" : "估价") \(documentTLI.number)\(business.isEmpty ? "" : " - \(business)")"
    }

    private func applyTLITerms(_ terms: PaymentTLITerms) {
        documentTLI.terms = terms
        let days = max(0, terms.effectiveDays)
        documentTLI.dueDate = Calendar.current.date(byAdding: .day, value: days, to: documentTLI.issueDate) ?? documentTLI.issueDate
    }

    private func preflightTLI(_ action: () -> Void) {
        if !subscriptionTLI.membershipTLIActive {
            showingTLIPaywall = true
            return
        }
        guard canSendTLI else {
            localTLIError = totalsTLI.total <= 0 ? "发票总额必须大于 0 才能发送。" : "请先添加至少一个行项目。"
            return
        }
        guard let client = documentTLI.client,
              !client.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            localTLIError = "请先选择客户并填写客户名称。"
            return
        }
        action()
    }

    private func shareTLIPDF() {
        guard let url = writeTLITempPDF() else {
            localTLIError = "PDF 生成失败"
            return
        }
        sharingTLIURL = url
        showingTLIShare = true
    }

    private func printTLIPDF() {
        guard let data = InvoicePDFTLIRenderer.renderTLIPDF(documentTLI, settings: workspaceTLI.activeTLISettings) else {
            localTLIError = "PDF 生成失败"
            return
        }
        TLIPrintController.printTLI(data: data, jobName: "\(documentTLI.number).pdf")
        markTLISent()
    }

    private func sendTLIEmail() {
        let email = documentTLI.client?.email.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !email.isEmpty else {
            localTLIError = "请先为客户填写邮箱。"
            return
        }
        guard EditTLIRules.isValidTLIEmail(email) else {
            localTLIError = "客户邮箱格式不正确。"
            return
        }
        guard MFMailComposeViewController.canSendMail() else {
            localTLIError = "设备未配置系统邮件账户，请使用分享或打印。"
            return
        }
        showingTLIMail = true
    }

    private func sendTLIMessage() {
        let phone = documentTLI.client?.mobile.isEmpty == false ? documentTLI.client?.mobile : documentTLI.client?.phone
        guard let phone, !phone.isEmpty else {
            localTLIError = "客户没有可用手机号。"
            return
        }
        guard MFMessageComposeViewController.canSendText() else {
            localTLIError = "设备无法发送短信。"
            return
        }
        showingTLIMessage = true
    }

    private func writeTLITempPDF() -> URL? {
        guard let data = InvoicePDFTLIRenderer.renderTLIPDF(documentTLI, settings: workspaceTLI.activeTLISettings) else {
            return nil
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(documentTLI.number).pdf")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private func markTLISent() {
        documentTLI.status = .sent
        documentTLI.events.append(DocumentTLIEvent(kind: .sent, detail: "系统投递"))
        Task {
            _ = await workspaceTLI.applyTLISilently(.saveTLIDocument(documentTLI))
            if let updated = workspaceTLI.currentTLISnapshot?.documentTLI(documentTLI.id) {
                documentTLI = updated
                baselineTLI = updated
            }
            workspaceTLI.noticeTLIMessage = "已记录发送"
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            workspaceTLI.noticeTLIMessage = nil
        }
    }

    private func duplicateTLI() {
        let copy = RecordsTLIRecord(
            kind: documentTLI.kind,
            number: workspaceTLI.currentTLISnapshot?.nextTLINumber(kind: documentTLI.kind) ?? documentTLI.number,
            client: documentTLI.client,
            issueDate: Date(),
            dueDate: Calendar.current.date(byAdding: .day, value: max(1, documentTLI.terms.effectiveDays), to: Date()) ?? Date(),
            terms: documentTLI.terms,
            currencyCode: documentTLI.currencyCode,
            items: documentTLI.items,
            invoiceDiscountType: documentTLI.invoiceDiscountType,
            invoiceDiscountAmount: documentTLI.invoiceDiscountAmount,
            taxScope: documentTLI.taxScope,
            taxRate: documentTLI.taxRate,
            taxInclusive: documentTLI.taxInclusive,
            notes: documentTLI.notes,
            paymentInstructions: documentTLI.paymentInstructions,
            paypalEmail: documentTLI.paypalEmail,
            checkPayableTo: documentTLI.checkPayableTo,
            bankAccount: documentTLI.bankAccount,
            otherPayment: documentTLI.otherPayment
        )
        Task {
            _ = await workspaceTLI.applyTLISilently(.saveTLIDocument(copy))
            workspaceTLI.noticeTLIMessage = "已创建副本 \(copy.number)"
        }
    }

    private func convertTLIEstimate() {
        Task {
            let invoiceID = UUID()
            _ = await workspaceTLI.applyTLISilently(
                .convertTLIEstimate(estimateID: documentTLI.id, invoiceID: invoiceID)
            )
            if let updated = workspaceTLI.currentTLISnapshot?.documentTLI(documentTLI.id) {
                documentTLI = updated
                baselineTLI = updated
            }
        }
    }

    private func exportTLI(_ filter: ExportTLIFilterValue) {
        guard let data = ExportTLICSVBuilder.invoicesTLICSV(
            documentsTLI: [documentTLI],
            dateStyleTLI: workspaceTLI.activeTLISettings.dateStyle
        ) else {
            localTLIError = "导出失败"
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(filter.fileNameTLI).csv")
        do {
            try data.write(to: url, options: .atomic)
            sharingTLIURL = url
            showingTLIShare = true
        } catch {
            localTLIError = "导出失败"
        }
    }

    private func addTLIPhoto(_ image: UIImage) {
        guard let data = TLIImageCompressor.compressedTLIData(image) else { return }
        var photo = PhotoTLIAttachment(imageData: data, uploadState: .localOnly)
        documentTLI.photos.append(photo)
        guard ObjectStorageTLIClient(anonymousIDTLI: AnonymousTLIIdentity.identifier).isConfiguredTLI else {
            return
        }
        let photoID = photo.id
        uploadingTLIPhotoIDs.insert(photoID)
        photo.uploadState = .uploading
        if let index = documentTLI.photos.firstIndex(where: { $0.id == photoID }) {
            documentTLI.photos[index] = photo
        }
        Task {
            do {
                let client = ObjectStorageTLIClient(anonymousIDTLI: AnonymousTLIIdentity.identifier)
                let key = "invoices/photos/\(documentTLI.id.uuidString)-\(photoID.uuidString).jpg"
                let url = try await client.uploadTLI(data: data, objectKey: key)
                if let index = documentTLI.photos.firstIndex(where: { $0.id == photoID }) {
                    documentTLI.photos[index].remoteURL = url
                    documentTLI.photos[index].uploadState = .uploaded
                }
            } catch {
                if let index = documentTLI.photos.firstIndex(where: { $0.id == photoID }) {
                    documentTLI.photos[index].uploadState = .failed
                }
            }
            uploadingTLIPhotoIDs.remove(photoID)
        }
    }

    private func attemptTLIBack() {
        if isDirtyTLI {
            showingTLIDiscard = true
        } else {
            dismissTLI()
        }
    }

    private func saveTLI(dismissAfter: Bool = false) async {
        guard !savingTLI else { return }
        savingTLI = true
        defer { savingTLI = false }
        guard documentTLI.number.range(of: "^[A-Za-z]+[0-9]+$", options: .regularExpression) != nil else {
            localTLIError = "发票编号应为字母后跟数字，例如 INV0001。"
            return
        }
        guard documentTLI.dueDate >= documentTLI.issueDate else {
            localTLIError = "到期日必须晚于发票日。"
            return
        }
        if documentTLI.kind == .invoice, !subscriptionTLI.membershipTLIActive {
            let limit = 4 + workspaceTLI.activeTLISettings.bonusInvoiceCredits
            let calendar = Calendar.current
            let count = workspaceTLI.documentsTLI.filter {
                $0.kind == .invoice && calendar.isDate($0.createdAt, equalTo: Date(), toGranularity: .month)
            }.count
            if isNewTLI, count >= limit {
                showingTLIPaywall = true
                return
            }
        }
        do {
            let saved = try await workspaceTLI.applyTLI(.saveTLIDocument(documentTLI))
            if let updated = saved.documentTLI(documentTLI.id) {
                documentTLI = updated
                baselineTLI = updated
                isNewTLI = false
            }
            if dismissAfter {
                dismissTLI()
            }
        } catch {
            localTLIError = error.localizedDescription
        }
    }
}

private struct PhotoDescriptionTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    let photoTLI: PhotoTLIAttachment
    let onSaveTLI: (PhotoTLIAttachment) -> Void

    @State private var descriptionTLI: String
    @State private var detailsTLI: String

    init(photoTLI: PhotoTLIAttachment, onSaveTLI: @escaping (PhotoTLIAttachment) -> Void) {
        self.photoTLI = photoTLI
        self.onSaveTLI = onSaveTLI
        _descriptionTLI = State(initialValue: photoTLI.description)
        _detailsTLI = State(initialValue: photoTLI.additionalDetails)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("照片说明") {
                    TextField("说明", text: $descriptionTLI)
                    TextField("附加详情", text: $detailsTLI)
                }
            }
            .navigationTitle("照片信息")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismissTLI() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        var updated = photoTLI
                        updated.description = descriptionTLI
                        updated.additionalDetails = detailsTLI
                        onSaveTLI(updated)
                        dismissTLI()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
