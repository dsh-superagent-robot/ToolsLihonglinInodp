// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct InvoicesTLIListScreen: View {
    let kindTLI: InvoiceTLIKind
    let hidesTabBarTLI: Bool

    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager

    @State private var segmentTLI = 0
    @State private var draftTLIDocument: RecordsTLIRecord?
    @State private var showingTLINewEditor = false
    @State private var showingTLIPaywall = false
    @State private var deletingTLIDocument: RecordsTLIRecord?
    @State private var showingTLIDeleteConfirm = false
    @State private var showingTLILimitAlert = false
    @State private var showingTLIBatch = false
    @State private var showingTLIExport = false
    @State private var exportShareItem: ExportShareItem?

    init(kindTLI: InvoiceTLIKind, initialSegmentTLI: Int = 0, hidesTabBarTLI: Bool = false) {
        self.kindTLI = kindTLI
        self.hidesTabBarTLI = hidesTabBarTLI
        _segmentTLI = State(initialValue: initialSegmentTLI)
    }

    private var allDocuments: [RecordsTLIRecord] {
        workspaceTLI.documentsTLI.filter { $0.kind == kindTLI }
    }

    private var filteredDocuments: [RecordsTLIRecord] {
        let sorted = allDocuments.sorted { $0.updatedAt > $1.updatedAt }
        if kindTLI == .invoice {
            switch segmentTLI {
            case 0: return sorted.filter { !$0.isPaid && $0.totalsForDisplay.balanceDue > 0.005 }
            case 1: return sorted.filter { $0.isPaid || $0.totalsForDisplay.balanceDue <= 0.005 }
            default: return sorted
            }
        } else {
            return sorted.filter { segmentTLI == 0 ? $0.estimateStatus == .open : $0.estimateStatus == .closed }
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TLITheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                if kindTLI == .invoice && !subscriptionTLI.membershipTLIActive {
                    freeTLILimitBanner
                }
                Picker("筛选", selection: $segmentTLI) {
                    if kindTLI == .invoice {
                        Text("未结清").tag(0)
                        Text("已付款").tag(1)
                        Text("全部").tag(2)
                    } else {
                        Text("进行中").tag(0)
                        Text("已转发票").tag(1)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                if filteredDocuments.isEmpty {
                    ScrollView {
                        TLIEmptyStateView(
                            icon: kindTLI == .invoice ? "doc.text" : "doc.plaintext",
                            title: emptyTLITitle,
                            detail: emptyTLIDetail
                        )
                        .padding(.top, 50)
                    }
                } else {
                    List {
                        ForEach(filteredDocuments) { document in
                            NavigationLink(value: document.id) {
                                invoiceTLIRow(document)
                            }
                            .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
                            .listRowBackground(TLITheme.card)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deletingTLIDocument = document
                                    showingTLIDeleteConfirm = true
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    duplicateTLI(document)
                                } label: {
                                    Label("复制", systemImage: "doc.on.doc")
                                }
                                .tint(TLITheme.brand)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }

            Button {
                handleTLICreate()
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(TLITheme.brand))
                    .shadow(color: TLITheme.brand.opacity(0.35), radius: 8, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
            .accessibilityLabel("新建\(kindTLI.documentTitle)")
        }
        .navigationTitle(kindTLI == .invoice ? "发票" : "估价")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(hidesTabBarTLI ? .hidden : .automatic, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showingTLIBatch = true
                    } label: {
                        Label("批量编号", systemImage: "number")
                    }
                    Button {
                        showingTLIExport = true
                    } label: {
                        Label("导出表格", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("列表选项")
            }
        }
        .navigationDestination(for: UUID.self) { documentID in
            EditorTLIScreen(documentIDTLI: documentID)
        }
        .navigationDestination(isPresented: $showingTLINewEditor) {
            if let draftTLIDocument {
                EditorTLIScreen(documentTLI: draftTLIDocument, isNewTLI: true)
            }
        }
        .sheet(isPresented: $showingTLIBatch) {
            InvoiceBatchNumberTLISheet(kindTLI: kindTLI)
                .environmentObject(workspaceTLI)
        }
        .sheet(isPresented: $showingTLIExport) {
            ExportFilterTLIScreen(typeTLI: .invoices) { filter in
                let data = ExportTLICSVBuilder.invoicesTLICSV(
                    documentsTLI: workspaceTLI.documentsTLI.filter {
                        $0.kind == kindTLI && $0.issueDate >= filter.fromTLI && $0.issueDate < filter.toTLI
                    },
                    dateStyleTLI: workspaceTLI.activeTLISettings.dateStyle
                )
                guard let data else { return }
                let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(filter.fileNameTLI).csv")
                try? data.write(to: url, options: .atomic)
                exportShareItem = ExportShareItem(urlTLI: url)
            }
        }
        .sheet(item: $exportShareItem) { item in
            TLIActivityView(activityTLIItems: [item.urlTLI])
        }
        .fullScreenCover(isPresented: $showingTLIPaywall) {
            SubscriptionTLIScreen(onCloseTLI: { showingTLIPaywall = false })
                .environmentObject(workspaceTLI)
                .environmentObject(subscriptionTLI)
        }
        .alert("删除\(kindTLI.documentTitle)？", isPresented: $showingTLIDeleteConfirm) {
            Button("删除", role: .destructive) {
                if let document = deletingTLIDocument {
                    Task { await deleteTLI(document) }
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作不可撤销。")
        }
        .alert("免费发票额度已用完", isPresented: $showingTLILimitAlert) {
            Button("订阅解锁") { showingTLIPaywall = true }
            Button("再获得 3 张免费发票") {
                Task { await claimTLIBonus() }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("免费版每月可创建 4 张发票。订阅后可无限创建。")
        }
        .task {
            await subscriptionTLI.refreshTLIMembership()
        }
    }

    private var freeTLILimitBanner: some View {
        let settings = workspaceTLI.activeTLISettings
        let limit = 4 + settings.bonusInvoiceCredits
        let used = monthlyTLIInvoiceCount
        let remaining = max(0, limit - used)
        return HStack(spacing: 10) {
            Image(systemName: "info.circle")
                .foregroundStyle(TLITheme.brand)
            VStack(alignment: .leading, spacing: 2) {
                Text("本月免费发票 \(used)/\(limit)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(TLITheme.text)
                Text(remaining > 0 ? "还可创建 \(remaining) 张" : "额度已用完")
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.secondaryText)
            }
            Spacer()
            if remaining == 0 {
                if !settings.bonusClaimed {
                    Button("再得 3 张") {
                        Task { await claimTLIBonus() }
                    }
                    .font(.system(size: 12, weight: .semibold))
                } else {
                    Button("订阅解锁") { showingTLIPaywall = true }
                        .font(.system(size: 12, weight: .semibold))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(TLITheme.warningBackground)
    }

    private var monthlyTLIInvoiceCount: Int {
        let calendar = Calendar.current
        let now = Date()
        return workspaceTLI.documentsTLI.filter {
            $0.kind == .invoice && calendar.isDate($0.createdAt, equalTo: now, toGranularity: .month)
        }.count
    }

    private var emptyTLITitle: String {
        if kindTLI == .invoice {
            switch segmentTLI {
            case 1: return "没有未结清的发票"
            case 2: return "还没有已付款的发票"
            default: return "创建你的第一张发票"
            }
        }
        return segmentTLI == 0 ? "还没有进行中的估价" : "还没有已转为发票的估价"
    }

    private var emptyTLIDetail: String {
        if kindTLI == .invoice {
            switch segmentTLI {
            case 1: return "所有发票都已结清，或还没有创建发票。"
            case 2: return "标记付款后，发票会出现在这里。"
            default: return "你的发票会显示在这里。点击右下角加号创建第一张发票。"
            }
        }
        return segmentTLI == 0
            ? "尚未转为发票的估价会显示在这里。"
            : "已转为发票的估价会显示在这里。"
    }

    private func invoiceTLIRow(_ document: RecordsTLIRecord) -> some View {
        let totals = document.totalsForDisplay
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(document.client?.displayName ?? "未选择客户")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(TLITheme.text)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(document.number)
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.secondaryText)
                    Text("·")
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.placeholderText)
                    Text(TLIDateFormat.string(document.issueDate, style: workspaceTLI.activeTLISettings.dateStyle))
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                Text(dueTLIText(document))
                    .font(.system(size: 11))
                    .foregroundStyle(dueTLIColor(document))
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(TLIMoney.string(totals.total, code: document.currencyCode))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(TLITheme.text)
                statusTLIBadge(document)
            }
            TLIRowChevron()
        }
        .padding(.vertical, 12)
        .frame(minHeight: 68)
    }

    private func statusTLIBadge(_ document: RecordsTLIRecord) -> some View {
        let text = document.displayStatus
        let color: Color
        if document.isEstimate {
            color = document.estimateStatus == .open ? TLITheme.brand : TLITheme.secondaryText
        } else if document.isPaid {
            color = TLITheme.success
        } else if document.totalsForDisplay.balanceDue > 0, document.dueDate < Calendar.current.startOfDay(for: Date()) {
            color = TLITheme.danger
        } else {
            color = TLITheme.warning
        }
        return TLIBadge(text: text, color: color)
    }

    private func dueTLIText(_ document: RecordsTLIRecord) -> String {
        if document.isEstimate {
            return document.estimateStatus == .closed ? "已转为发票" : "尚未转为发票"
        }
        if document.isPaid { return "已结清" }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let due = calendar.startOfDay(for: document.dueDate)
        let days = calendar.dateComponents([.day], from: today, to: due).day ?? 0
        if days < 0 { return "\(abs(days)) 天逾期" }
        if days == 0 { return "今日到期" }
        return "\(days) 天后到期 · \(TLIDateFormat.string(document.dueDate, style: workspaceTLI.activeTLISettings.dateStyle))"
    }

    private func dueTLIColor(_ document: RecordsTLIRecord) -> Color {
        guard !document.isEstimate, !document.isPaid else { return TLITheme.secondaryText }
        let today = Calendar.current.startOfDay(for: Date())
        if document.dueDate < today { return TLITheme.danger }
        return TLITheme.secondaryText
    }

    private func handleTLICreate() {
        if kindTLI == .invoice, !subscriptionTLI.membershipTLIActive {
            let limit = 4 + workspaceTLI.activeTLISettings.bonusInvoiceCredits
            if monthlyTLIInvoiceCount >= limit {
                showingTLILimitAlert = true
                return
            }
        }
        let settings = workspaceTLI.activeTLISettings
        let issue = Date()
        draftTLIDocument = RecordsTLIRecord(
            kind: kindTLI,
            number: workspaceTLI.currentTLISnapshot?.nextTLINumber(kind: kindTLI) ?? "\(kindTLI.numberPrefix)0001",
            issueDate: issue,
            dueDate: Calendar.current.date(byAdding: .day, value: 14, to: issue) ?? issue,
            terms: PaymentTLITerms(kind: .fixed, days: 14),
            currencyCode: settings.currencyCode,
            showQuantityRate: settings.showQuantityRate,
            notes: settings.defaultNotes
        )
        showingTLINewEditor = true
    }

    private func duplicateTLI(_ document: RecordsTLIRecord) {
        Task {
            let copyID = UUID()
            _ = await workspaceTLI.applyTLISilently(
                .duplicateTLIDocument(originalID: document.id, copyID: copyID)
            )
        }
    }

    private func deleteTLI(_ document: RecordsTLIRecord) async {
        _ = await workspaceTLI.applyTLISilently(.deleteTLIDocument(document.id))
    }

    private func claimTLIBonus() async {
        await workspaceTLI.updateTLISettings { settings in
            settings.bonusInvoiceCredits += 3
            settings.bonusClaimed = true
        }
        workspaceTLI.noticeTLIMessage = "已获得 3 张免费发票额度"
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            workspaceTLI.noticeTLIMessage = nil
        }
    }
}
