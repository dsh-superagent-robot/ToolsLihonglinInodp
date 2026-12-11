// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct PaymentInfoTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    @Binding var documentTLI: RecordsTLIRecord
    @State private var draftTLI: RecordsTLIRecord
    @State private var errorTLIMessage: String?

    init(documentTLI: Binding<RecordsTLIRecord>) {
        _documentTLI = documentTLI
        _draftTLI = State(initialValue: documentTLI.wrappedValue)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("付款总说明（可选）", text: $draftTLI.paymentInstructions, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("说明")
                } footer: {
                    Text("说明会显示在发票 PDF 的付款信息区域。")
                }

                Section("PayPal") {
                    TextField("PayPal 邮箱", text: $draftTLI.paypalEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                }

                Section("支票") {
                    TextField("支票收款抬头", text: $draftTLI.checkPayableTo)
                }

                Section("银行转账") {
                    TextField("银行账号", text: $draftTLI.bankAccount)
                }

                Section("其他") {
                    TextField("其他付款说明", text: $draftTLI.otherPayment, axis: .vertical)
                        .lineLimit(2...4)
                }

                if let errorTLIMessage {
                    Section {
                        Text(errorTLIMessage)
                            .foregroundStyle(TLITheme.danger)
                    }
                }
            }
            .navigationTitle("付款说明")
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
        }
    }

    private func saveTLI() {
        let paypal = draftTLI.paypalEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        if !paypal.isEmpty, !EditTLIRules.isValidTLIEmail(paypal) {
            errorTLIMessage = "请输入有效的 PayPal 邮箱"
            return
        }
        draftTLI.paypalEmail = paypal
        documentTLI = draftTLI
        dismissTLI()
    }
}

struct MarkPaidTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    let balanceTLI: Decimal
    let currencyTLI: String
    let onSaveTLI: (Decimal, Date, PaymentTLIMethod) -> Void

    @State private var amountTextTLI = ""
    @State private var methodTLI: PaymentTLIMethod = .cash
    @State private var dateTLI = Date()
    @State private var errorTLIMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("付款金额") {
                    HStack {
                        Text(currencyTLI)
                            .foregroundStyle(TLITheme.secondaryText)
                        TextField("0.00", text: $amountTextTLI)
                            .keyboardType(.decimalPad)
                    }
                    Text("应付余额：\(TLIMoney.string(balanceTLI, code: currencyTLI))")
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                Section("付款方式") {
                    Picker("付款方式", selection: $methodTLI) {
                        ForEach(PaymentTLIMethod.allCases, id: \.self) { method in
                            Text(method.displayName).tag(method)
                        }
                    }
                }
                Section("付款日期") {
                    DatePicker("日期", selection: $dateTLI, displayedComponents: .date)
                }
                if let errorTLIMessage {
                    Section {
                        Text(errorTLIMessage).foregroundStyle(TLITheme.danger)
                    }
                }
            }
            .navigationTitle("标记已付")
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
        }
        .presentationDetents([.medium, .large])
        .onAppear {
            amountTextTLI = balanceTLI.tliString
        }
    }

    private func saveTLI() {
        guard let amount = Decimal.tliParse(amountTextTLI), amount > 0 else {
            errorTLIMessage = "请输入有效的付款金额"
            return
        }
        guard amount <= balanceTLI + EditTLIRules.moneyTolerance else {
            errorTLIMessage = "付款金额不能超过应付余额"
            return
        }
        onSaveTLI(amount, dateTLI, methodTLI)
        dismissTLI()
    }
}

struct ItemPickerTLISheet: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI
    @State private var queryTLI = ""
    let onSelectTLI: (ItemTLIRecord) -> Void

    private var filteredTLI: [ItemTLIRecord] {
        let all = workspaceTLI.itemsTLI.sorted { $0.description < $1.description }
        let trimmed = queryTLI.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return all }
        return all.filter { $0.description.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if filteredTLI.isEmpty {
                    TLIEmptyStateView(
                        icon: "square.grid.2x2",
                        title: workspaceTLI.itemsTLI.isEmpty ? "还没有商品或服务" : "没有匹配的商品",
                        detail: workspaceTLI.itemsTLI.isEmpty ? "在商品 Tab 中添加常用项目后，可在这里快速选用。" : nil
                    )
                } else {
                    List(filteredTLI) { item in
                        Button {
                            onSelectTLI(item)
                            dismissTLI()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.description)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(TLITheme.text)
                                    Text(item.code.isEmpty ? item.unitType : "\(item.code) · \(item.unitType)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                                Spacer()
                                Text(TLIMoney.string(item.rate, code: workspaceTLI.activeTLISettings.currencyCode))
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .searchable(text: $queryTLI, prompt: "搜索商品或服务")
            .navigationTitle("选择商品")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismissTLI() }
                }
            }
        }
    }
}
