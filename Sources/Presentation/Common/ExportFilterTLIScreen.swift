// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

enum ExportTLIType: String, CaseIterable, Identifiable {
    case invoices, clients, expenses

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .invoices: "发票汇总"
        case .clients: "客户清单"
        case .expenses: "支出汇总"
        }
    }

    var defaultFileName: String {
        switch self {
        case .invoices: "发票汇总"
        case .clients: "客户清单"
        case .expenses: "支出汇总"
        }
    }
}

struct ExportTLIFilterValue: Equatable {
    var typeTLI: ExportTLIType
    var fromTLI: Date
    var toTLI: Date
    var includeImagesTLI: Bool
    var fileNameTLI: String
}

struct ExportFilterTLIScreen: View {
    @Environment(\.dismiss) private var dismissTLI
    let typeTLI: ExportTLIType
    let onExportTLI: (ExportTLIFilterValue) -> Void

    @State private var fromTLI = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? Date()
    @State private var toTLI = Date()
    @State private var includeImagesTLI = false
    @State private var fileNameTLI = ""
    @State private var errorTLIMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("日期范围") {
                    DatePicker("起始日期", selection: $fromTLI, displayedComponents: .date)
                    DatePicker("结束日期", selection: $toTLI, displayedComponents: .date)
                }
                Section("导出选项") {
                    Toggle("包含图片", isOn: $includeImagesTLI)
                        .disabled(true)
                    Text("CSV 表格不包含图片；图片会保留在本地发票中。")
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.secondaryText)
                    Picker("文件格式", selection: .constant("CSV")) {
                        Text("CSV").tag("CSV")
                    }
                    TextField("文件名", text: $fileNameTLI)
                }
                if let errorTLIMessage {
                    Section {
                        Text(errorTLIMessage).foregroundStyle(TLITheme.danger)
                    }
                }
            }
            .navigationTitle(typeTLI.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismissTLI() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("导出") { exportTLI() }
                        .fontWeight(.semibold)
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack(spacing: 12) {
                    Button("取消") { dismissTLI() }
                        .buttonStyle(TLISecondaryButtonStyle())
                    Button("导出") { exportTLI() }
                        .buttonStyle(TLIPrimaryButtonStyle())
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.white)
            }
        }
        .onAppear {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyyMMdd"
            fileNameTLI = "\(typeTLI.defaultFileName)-\(formatter.string(from: Date()))"
        }
    }

    private func exportTLI() {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: fromTLI)
        let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: toTLI)) ?? toTLI
        guard start <= end else {
            errorTLIMessage = "日期范围无效"
            return
        }
        let trimmedName = fileNameTLI.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            errorTLIMessage = "请填写文件名"
            return
        }
        onExportTLI(
            ExportTLIFilterValue(
                typeTLI: typeTLI,
                fromTLI: start,
                toTLI: end,
                includeImagesTLI: false,
                fileNameTLI: trimmedName
            )
        )
        dismissTLI()
    }
}

enum ExportTLICSVBuilder {
    static func invoicesTLICSV(
        documentsTLI: [RecordsTLIRecord],
        dateStyleTLI: DateTLIStyle
    ) -> Data? {
        var rows: [[String]] = [["编号", "类型", "日期", "到期日", "客户", "小计", "税额", "总额", "已付", "余额", "状态"]]
        for document in documentsTLI.sorted(by: { $0.issueDate < $1.issueDate }) {
            let totals = EditTLIRules.totalsTLI(for: document)
            rows.append([
                document.number,
                document.kind.documentTitle,
                TLIDateFormat.string(document.issueDate, style: dateStyleTLI),
                TLIDateFormat.string(document.dueDate, style: dateStyleTLI),
                document.client?.displayName ?? "",
                document.currencyCode + " " + totals.subtotal.tliString,
                document.currencyCode + " " + totals.tax.tliString,
                document.currencyCode + " " + totals.total.tliString,
                document.currencyCode + " " + totals.paid.tliString,
                document.currencyCode + " " + totals.balanceDue.tliString,
                document.displayStatus
            ])
        }
        return csvTLI(rows)
    }

    static func clientsTLICSV(
        clientsTLI: [ClientTLIRecord],
        snapshotTLI: RecordsTLISnapshot,
        dateStyleTLI: DateTLIStyle
    ) -> Data? {
        var rows: [[String]] = [["名称", "邮箱", "电话", "手机", "公司", "地址", "发票数量", "累计开票"]]
        for client in clientsTLI.sorted(by: { $0.name < $1.name }) {
            rows.append([
                client.name,
                client.email,
                client.phone,
                client.mobile,
                client.contact,
                client.addressSummary,
                String(snapshotTLI.invoiceTLICount(clientID: client.id)),
                snapshotTLI.activeTLISettings.currencyCode + " " + snapshotTLI.totalTLIBilled(clientID: client.id).tliString
            ])
        }
        return csvTLI(rows)
    }

    static func expensesTLICSV(
        expensesTLI: [ExpenseTLIRecord],
        currencyTLI: String,
        dateStyleTLI: DateTLIStyle
    ) -> Data? {
        var rows: [[String]] = [["日期", "商户", "类别", "描述", "税额", "合计"]]
        for expense in expensesTLI.sorted(by: { $0.date < $1.date }) {
            rows.append([
                TLIDateFormat.string(expense.date, style: dateStyleTLI),
                expense.merchant,
                expense.category.displayName,
                expense.description,
                currencyTLI + " " + expense.taxAmount.tliString,
                currencyTLI + " " + expense.total.tliString
            ])
        }
        return csvTLI(rows)
    }

    private static func csvTLI(_ rows: [[String]]) -> Data? {
        let content = rows.map { row in
            row.map { value -> String in
                let escaped = value.replacingOccurrences(of: "\"", with: "\"\"")
                if escaped.contains(",") || escaped.contains("\"") || escaped.contains("\n") {
                    return "\"\(escaped)\""
                }
                return escaped
            }.joined(separator: ",")
        }.joined(separator: "\r\n")
        var data = Data([0xEF, 0xBB, 0xBF])
        data.append(content.data(using: .utf8) ?? Data())
        return data
    }
}
