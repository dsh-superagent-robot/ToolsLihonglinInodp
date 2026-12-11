// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import PhotosUI
import UIKit

struct ExpensesTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @State private var showingTLINew = false
    @State private var editingTLIExpense: ExpenseTLIRecord?
    @State private var deletingTLIExpense: ExpenseTLIRecord?
    @State private var showingTLIExport = false
    @State private var exportShareItem: ExportShareItem?

    private var totalTLI: Decimal {
        workspaceTLI.expensesTLI.reduce(Decimal.zero) { $0 + $1.total }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("支出合计")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                            Text(TLIMoney.string(totalTLI, code: workspaceTLI.activeTLISettings.currencyCode))
                                .font(.system(size: 20, weight: .bold))
                        }
                        Spacer()
                        Image(systemName: "creditcard")
                            .font(.system(size: 24))
                            .foregroundStyle(TLITheme.iconOrange)
                    }
                    .padding(16)
                }

                if workspaceTLI.expensesTLI.isEmpty {
                    TLIEmptyStateView(icon: "creditcard", title: "还没有费用记录", detail: "记录材料、差旅、餐饮等支出，便于汇总与导出。")
                } else {
                    TLICard {
                        VStack(spacing: 0) {
                            ForEach(workspaceTLI.expensesTLI.sorted { $0.date > $1.date }) { expense in
                                Button {
                                    editingTLIExpense = expense
                                } label: {
                                    HStack(spacing: 10) {
                                        if let data = expense.photoData, let image = UIImage(data: data) {
                                            Image(uiImage: image)
                                                .resizable()
                                                .scaledToFill()
                                                .frame(width: 42, height: 42)
                                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                        } else {
                                            Image(systemName: "doc.text")
                                                .foregroundStyle(TLITheme.placeholderText)
                                                .frame(width: 42, height: 42)
                                                .background(TLITheme.softBackground)
                                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                        }
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(expense.merchant)
                                                .font(.system(size: 14, weight: .medium))
                                                .foregroundStyle(TLITheme.text)
                                            Text("\(expense.category.displayName) · \(TLIDateFormat.string(expense.date, style: workspaceTLI.activeTLISettings.dateStyle))")
                                                .font(.system(size: 11))
                                                .foregroundStyle(TLITheme.secondaryText)
                                        }
                                        Spacer()
                                        Text(TLIMoney.string(expense.total, code: workspaceTLI.activeTLISettings.currencyCode))
                                            .font(.system(size: 14, weight: .semibold))
                                        TLIRowChevron()
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                }
                                .buttonStyle(.plain)
                                .contextMenu {
                                    Button("编辑") { editingTLIExpense = expense }
                                    Button("删除", role: .destructive) { deletingTLIExpense = expense }
                                }
                                Divider().padding(.leading, 14)
                            }
                        }
                    }
                }
            }
            .padding(16)
            .padding(.bottom, 60)
        }
        .background(TLITheme.background)
        .navigationTitle("费用")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        showingTLIExport = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Button {
                        showingTLINew = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                showingTLINew = true
            } label: {
                Label("记录费用", systemImage: "plus.circle")
            }
            .buttonStyle(TLIPrimaryButtonStyle())
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(.white)
        }
        .sheet(isPresented: $showingTLINew) {
            NavigationStack {
                ExpenseEditTLISheet(expenseTLI: nil)
                    .environmentObject(workspaceTLI)
            }
        }
        .sheet(item: $editingTLIExpense) { expense in
            NavigationStack {
                ExpenseEditTLISheet(expenseTLI: expense)
                    .environmentObject(workspaceTLI)
            }
        }
        .sheet(isPresented: $showingTLIExport) {
            ExportFilterTLIScreen(typeTLI: .expenses) { filter in
                let data = ExportTLICSVBuilder.expensesTLICSV(
                    expensesTLI: workspaceTLI.expensesTLI.filter {
                        $0.date >= filter.fromTLI && $0.date < filter.toTLI
                    },
                    currencyTLI: workspaceTLI.activeTLISettings.currencyCode,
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
        .alert("删除费用？", isPresented: Binding(
            get: { deletingTLIExpense != nil },
            set: { if !$0 { deletingTLIExpense = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let expense = deletingTLIExpense {
                    Task { _ = await workspaceTLI.applyTLISilently(.deleteTLIExpense(expense.id)) }
                }
                deletingTLIExpense = nil
            }
            Button("取消", role: .cancel) { deletingTLIExpense = nil }
        } message: {
            Text("此操作不可撤销。")
        }
    }
}

struct ExpenseEditTLISheet: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    let originalTLIExpense: ExpenseTLIRecord?
    @State private var draftTLI: ExpenseTLIRecord
    @State private var showingTLIPhotoSource = false
    @State private var showingTLIPhotoLibrary = false
    @State private var showingTLICamera = false
    @State private var photoPickerTLIItem: PhotosPickerItem?
    @State private var errorTLIMessage: String?

    init(expenseTLI: ExpenseTLIRecord?) {
        originalTLIExpense = expenseTLI
        _draftTLI = State(initialValue: expenseTLI ?? ExpenseTLIRecord())
    }

    var body: some View {
        Form {
            Section("商户与分类") {
                TextField("商户名称", text: $draftTLI.merchant)
                Picker("类别", selection: $draftTLI.category) {
                    ForEach(ExpenseTLICategory.allCases, id: \.self) { category in
                        Text(category.displayName).tag(category)
                    }
                }
                TextField("描述", text: $draftTLI.description, axis: .vertical)
                    .lineLimit(1...3)
            }
            Section("金额") {
                HStack {
                    Text("税额")
                    Spacer()
                    TLIAmountField(placeholder: "0.00", amount: $draftTLI.taxAmount)
                        .frame(width: 120)
                }
                HStack {
                    Text("合计")
                    Spacer()
                    TLIAmountField(placeholder: "0.00", amount: $draftTLI.total)
                        .frame(width: 120)
                }
                DatePicker("日期", selection: $draftTLI.date, displayedComponents: .date)
            }
            Section("票据照片") {
                if let data = draftTLI.photoData, let image = UIImage(data: data) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 140)
                    Button("删除照片", role: .destructive) { draftTLI.photoData = nil }
                }
                Button("添加照片") { showingTLIPhotoSource = true }
            }
            if let errorTLIMessage {
                Section {
                    Text(errorTLIMessage).foregroundStyle(TLITheme.danger)
                }
            }
        }
        .navigationTitle(originalTLIExpense == nil ? "记录费用" : "编辑费用")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("取消") { dismissTLI() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { saveTLI() }
                    .fontWeight(.semibold)
            }
        }
        .confirmationDialog("添加票据照片", isPresented: $showingTLIPhotoSource, titleVisibility: .visible) {
            Button("拍照") { showingTLICamera = true }
            Button("从相册选择") { showingTLIPhotoLibrary = true }
            Button("取消", role: .cancel) {}
        }
        .photosPicker(isPresented: $showingTLIPhotoLibrary, selection: $photoPickerTLIItem, matching: .images)
        .onChange(of: photoPickerTLIItem) { newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    draftTLI.photoData = TLIImageCompressor.compressedTLIData(image)
                }
                photoPickerTLIItem = nil
            }
        }
        .sheet(isPresented: $showingTLICamera) {
            CameraTLIPicker { image in
                draftTLI.photoData = TLIImageCompressor.compressedTLIData(image)
            }
            .ignoresSafeArea()
        }
    }

    private func saveTLI() {
        let merchant = draftTLI.merchant.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !merchant.isEmpty else {
            errorTLIMessage = "请填写商户名称"
            return
        }
        guard draftTLI.total >= 0, draftTLI.taxAmount >= 0 else {
            errorTLIMessage = "金额必须是非负数字"
            return
        }
        draftTLI.merchant = merchant
        Task {
            do {
                _ = try await workspaceTLI.applyTLI(.saveTLIExpense(draftTLI))
                dismissTLI()
            } catch {
                errorTLIMessage = error.localizedDescription
            }
        }
    }
}
