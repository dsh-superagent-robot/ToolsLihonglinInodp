// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct RecurringTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @State private var tabTLI = 0
    @State private var segmentTLI = 0
    @State private var showingTLICreate = false
    @State private var endingTLISeries: RecurringTLISeries?
    @State private var deletingTLISeries: RecurringTLISeries?

    private var filteredTLI: [RecurringTLISeries] {
        let ended = tabTLI == 1
        return workspaceTLI.recurringTLI
            .filter { $0.isEnded == ended }
            .filter { segmentTLI == 0 ? !$0.isDraft : $0.isDraft }
            .sorted { $0.nextDate < $1.nextDate }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("状态", selection: $tabTLI) {
                Text("进行中").tag(0)
                Text("已结束").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            Picker("类型", selection: $segmentTLI) {
                Text("已排期").tag(0)
                Text("草稿").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(16)

            if filteredTLI.isEmpty {
                ScrollView {
                    TLIEmptyStateView(
                        icon: "arrow.triangle.2.circlepath",
                        title: segmentTLI == 0 ? "没有已排期的周期发票" : "没有周期发票草稿",
                        detail: "创建系列后，应用会在到期日生成发票草稿。"
                    )
                    .padding(.top, 30)
                }
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(filteredTLI) { series in
                            recurringTLICard(series)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
        .background(TLITheme.background)
        .navigationTitle("周期发票")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingTLICreate = true
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                showingTLICreate = true
            } label: {
                Label("新建周期发票", systemImage: "plus.circle")
            }
            .buttonStyle(TLIPrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.white)
        }
        .sheet(isPresented: $showingTLICreate) {
            RecurringCreateTLISheet()
                .environmentObject(workspaceTLI)
        }
        .task {
            _ = await workspaceTLI.applyTLISilently(.generateTLIRecurringDue(now: Date()))
        }
        .alert("结束周期发票系列？", isPresented: Binding(
            get: { endingTLISeries != nil },
            set: { if !$0 { endingTLISeries = nil } }
        )) {
            Button("结束系列", role: .destructive) {
                if let series = endingTLISeries {
                    Task { await endTLISeries(series) }
                }
                endingTLISeries = nil
            }
            Button("取消", role: .cancel) { endingTLISeries = nil }
        } message: {
            Text("结束系列会永久删除由该系列生成且仍未发送的草稿发票。")
        }
        .alert("删除周期发票？", isPresented: Binding(
            get: { deletingTLISeries != nil },
            set: { if !$0 { deletingTLISeries = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let series = deletingTLISeries {
                    Task { _ = await workspaceTLI.applyTLISilently(.deleteTLIRecurring(series.id)) }
                }
                deletingTLISeries = nil
            }
            Button("取消", role: .cancel) { deletingTLISeries = nil }
        } message: {
            Text("已经生成的发票不会被删除。")
        }
    }

    private func recurringTLICard(_ series: RecurringTLISeries) -> some View {
        TLICard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(series.name)
                        .font(.system(size: 15, weight: .semibold))
                    if series.isDraft {
                        TLIBadge(text: "草稿", color: TLITheme.iconOrange)
                    } else if !series.isActive && !series.isEnded {
                        TLIBadge(text: "已暂停", color: TLITheme.secondaryText)
                    } else if series.isEnded {
                        TLIBadge(text: "已结束", color: TLITheme.secondaryText)
                    } else {
                        TLIBadge(text: "进行中", color: TLITheme.success)
                    }
                    Spacer()
                    Menu {
                        if series.isDraft {
                            Button("激活系列") {
                                Task { _ = await workspaceTLI.applyTLISilently(.setTLIRecurringActive(seriesID: series.id, active: true)) }
                            }
                        } else if series.isActive {
                            Button("暂停系列") {
                                Task { _ = await workspaceTLI.applyTLISilently(.setTLIRecurringActive(seriesID: series.id, active: false)) }
                            }
                            Button("结束系列", role: .destructive) { endingTLISeries = series }
                        } else if !series.isEnded {
                            Button("恢复系列") {
                                Task { _ = await workspaceTLI.applyTLISilently(.setTLIRecurringActive(seriesID: series.id, active: true)) }
                            }
                        }
                        Button("删除", role: .destructive) { deletingTLISeries = series }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                }
                Text("模板 \(series.template.number) · \(series.template.client?.displayName ?? "未选择客户")")
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
                HStack(spacing: 12) {
                    Label(series.frequency.displayName, systemImage: "repeat")
                    Label("下次 \(TLIDateFormat.string(series.nextDate, style: workspaceTLI.activeTLISettings.dateStyle))", systemImage: "calendar")
                }
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
                Text("已生成 \(series.generatedCount) 张发票")
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.placeholderText)
            }
            .padding(14)
        }
    }

    private func endTLISeries(_ series: RecurringTLISeries) async {
        var updated = series
        updated.isEnded = true
        updated.isActive = false
        updated.isDraft = false
        _ = await workspaceTLI.applyTLISilently(.saveTLIRecurring(updated))
        for documentID in series.generatedDocumentIDs {
            if let document = workspaceTLI.currentTLISnapshot?.documentTLI(documentID), document.status == .draft, !document.isPaid {
                _ = await workspaceTLI.applyTLISilently(.deleteTLIDocument(documentID))
            }
        }
    }
}

struct RecurringCreateTLISheet: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    @State private var stepTLI = 0
    @State private var selectedTLITemplateID: UUID?
    @State private var nameTLI = ""
    @State private var frequencyTLI: RecurringTLIFrequency = .monthly
    @State private var intervalTLI = 1
    @State private var startDateTLI = Date().addingTimeInterval(86400)
    @State private var endConditionTLI: RecurringTLIEndCondition = .never
    @State private var occurrenceLimitTLI = 12
    @State private var endDateTLI = Calendar.current.date(byAdding: .year, value: 1, to: Date()) ?? Date()
    @State private var noteTLI = ""
    @State private var errorTLIMessage: String?

    private var invoicesTLI: [RecordsTLIRecord] {
        workspaceTLI.documentsTLI.filter { $0.kind == .invoice }.sorted { $0.updatedAt > $1.updatedAt }
    }

    private var templateTLI: RecordsTLIRecord? {
        guard let selectedTLITemplateID else { return invoicesTLI.first }
        return invoicesTLI.first { $0.id == selectedTLITemplateID }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if stepTLI == 0 {
                        scheduleTLIForm
                    } else {
                        reviewTLIView
                    }
                    if let errorTLIMessage {
                        TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                    }
                }
                .padding(16)
            }
            .background(TLITheme.background)
            .navigationTitle(stepTLI == 0 ? "排期" : "审阅")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if stepTLI == 0 {
                        Button("取消") { dismissTLI() }
                    } else {
                        Button("上一步") { stepTLI = 0 }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    if stepTLI == 0 {
                        Button("下一步") { nextTLI() }
                            .fontWeight(.semibold)
                    } else {
                        Menu {
                            Button("保存为草稿") { saveTLI(activate: false) }
                            Button("确认并排期") { saveTLI(activate: true) }
                        } label: {
                            Text("保存")
                                .fontWeight(.semibold)
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if stepTLI == 1 {
                    HStack(spacing: 12) {
                        Button("保存为草稿") { saveTLI(activate: false) }
                            .buttonStyle(TLISecondaryButtonStyle())
                        Button("确认并排期") { saveTLI(activate: true) }
                            .buttonStyle(TLIPrimaryButtonStyle())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.white)
                }
            }
        }
        .presentationDetents([.large])
        .onAppear {
            if selectedTLITemplateID == nil {
                selectedTLITemplateID = invoicesTLI.first?.id
            }
            if nameTLI.isEmpty, let templateTLI {
                nameTLI = "\(templateTLI.client?.displayName ?? "客户") 周期发票"
            }
        }
    }

    private var scheduleTLIForm: some View {
        VStack(spacing: 14) {
            if invoicesTLI.isEmpty {
                TLIEmptyStateView(icon: "doc.text", title: "需要先有一张发票", detail: "周期发票以现有发票为模板生成，请先创建并保存一张发票。")
            } else {
                TLICard {
                    VStack(spacing: 0) {
                        TLIFormRow(title: "系列名称") {
                            TextField("例如：月度服务费", text: $nameTLI)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "模板发票") {
                            Picker("模板", selection: $selectedTLITemplateID) {
                                ForEach(invoicesTLI) { invoice in
                                    Text("\(invoice.number) · \(invoice.client?.displayName ?? "未指定")").tag(Optional(invoice.id))
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "频率") {
                            Picker("频率", selection: $frequencyTLI) {
                                ForEach(RecurringTLIFrequency.allCases, id: \.self) { frequency in
                                    Text(frequency.displayName).tag(frequency)
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "间隔") {
                            Stepper("每 \(intervalTLI) 个周期", value: $intervalTLI, in: 1...12)
                                .labelsHidden()
                        }
                        Divider().padding(.leading, 14)
                        HStack {
                            Text("首次生成")
                                .font(.system(size: 14))
                            Spacer()
                            DatePicker("", selection: $startDateTLI, displayedComponents: .date)
                                .labelsHidden()
                        }
                        .padding(.horizontal, 14)
                        .frame(minHeight: TLITheme.rowHeight)
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "结束条件") {
                            Picker("结束条件", selection: $endConditionTLI) {
                                ForEach(RecurringTLIEndCondition.allCases, id: \.self) { condition in
                                    Text(condition.displayName).tag(condition)
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                        }
                        if endConditionTLI == .afterCount {
                            Divider().padding(.leading, 14)
                            TLIFormRow(title: "执行次数") {
                                Stepper("\(occurrenceLimitTLI) 次", value: $occurrenceLimitTLI, in: 2...100)
                                    .labelsHidden()
                            }
                        }
                        if endConditionTLI == .endDate {
                            Divider().padding(.leading, 14)
                            HStack {
                                Text("结束日期")
                                    .font(.system(size: 14))
                                Spacer()
                                DatePicker("", selection: $endDateTLI, displayedComponents: .date)
                                    .labelsHidden()
                            }
                            .padding(.horizontal, 14)
                            .frame(minHeight: TLITheme.rowHeight)
                        }
                    }
                }
                TLICard {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("说明")
                            .font(.system(size: 13, weight: .semibold))
                        Text("系列会按排期生成发票草稿，不会自动发送。你可以在发票列表中查看并编辑草稿。")
                            .font(.system(size: 11))
                            .foregroundStyle(TLITheme.secondaryText)
                        TextEditor(text: $noteTLI)
                            .font(.system(size: 13))
                            .frame(minHeight: 60)
                    }
                    .padding(14)
                }
            }
        }
    }

    private var reviewTLIView: some View {
        VStack(spacing: 14) {
            if let templateTLI {
                TLICard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("模板发票")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(TLITheme.secondaryText)
                        Text("\(templateTLI.number) · \(templateTLI.client?.displayName ?? "未选择客户")")
                            .font(.system(size: 15, weight: .medium))
                        Text("\(templateTLI.items.count) 个行项目 · \(TLIMoney.string(templateTLI.totalsForDisplay.total, code: templateTLI.currencyCode))")
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            TLICard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("排期摘要")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    reviewTLIRow("系列名称", nameTLI)
                    reviewTLIRow("频率", "\(frequencyTLI.displayName)，每 \(intervalTLI) 个周期")
                    reviewTLIRow("首次生成", TLIDateFormat.string(startDateTLI, style: workspaceTLI.activeTLISettings.dateStyle))
                    reviewTLIRow("结束条件", endConditionTLI == .afterCount ? "\(occurrenceLimitTLI) 次后" : (endConditionTLI == .endDate ? TLIDateFormat.string(endDateTLI, style: workspaceTLI.activeTLISettings.dateStyle) : "永不结束"))
                    reviewTLIRow("预计首张", "\(templateTLI?.number ?? "") 的副本，编号自动递增")
                }
                .padding(14)
            }
            TLIBanner(kindTLI: .info, textTLI: "生成的是可编辑草稿，不会自动发送。结束系列时，由该系列生成且未发送的草稿会被永久删除。")
        }
    }

    private func reviewTLIRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(TLITheme.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium))
                .multilineTextAlignment(.trailing)
        }
    }

    private func nextTLI() {
        errorTLIMessage = nil
        guard !nameTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorTLIMessage = "请填写系列名称"
            return
        }
        guard templateTLI != nil else {
            errorTLIMessage = "请选择模板发票"
            return
        }
        guard startDateTLI > Date() else {
            errorTLIMessage = "首次生成日期必须在未来"
            return
        }
        if endConditionTLI == .endDate, endDateTLI <= Date() {
            errorTLIMessage = "结束日期必须在未来"
            return
        }
        stepTLI = 1
    }

    private func saveTLI(activate: Bool) {
        guard let templateTLI else { return }
        var series = RecurringTLISeries(
            name: nameTLI.trimmingCharacters(in: .whitespacesAndNewlines),
            template: templateTLI,
            frequency: frequencyTLI,
            intervalCount: intervalTLI,
            startDate: startDateTLI,
            endCondition: endConditionTLI,
            occurrenceLimit: occurrenceLimitTLI,
            endDate: endConditionTLI == .endDate ? endDateTLI : nil,
            isActive: activate,
            isEnded: false,
            isDraft: !activate,
            note: noteTLI
        )
        series.nextDate = startDateTLI
        Task {
            do {
                _ = try await workspaceTLI.applyTLI(.saveTLIRecurring(series))
                workspaceTLI.noticeTLIMessage = activate ? "周期发票已排期" : "周期发票已保存为草稿"
                dismissTLI()
            } catch {
                errorTLIMessage = error.localizedDescription
            }
        }
    }
}
