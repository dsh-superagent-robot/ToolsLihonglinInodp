// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct InvoiceBatchNumberTLISheet: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    let kindTLI: InvoiceTLIKind
    @State private var numbersTLI: [UUID: String] = [:]
    @State private var errorTLIMessage: String?

    private var documentsTLI: [RecordsTLIRecord] {
        workspaceTLI.documentsTLI
            .filter { $0.kind == kindTLI }
            .sorted { $0.issueDate < $1.issueDate }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("编号应为字母后跟数字，例如 \(kindTLI.numberPrefix)0001。修改会同时更新对应单据与计数器。")
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                Section {
                    ForEach(documentsTLI) { document in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(document.client?.displayName ?? "未选择客户")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(TLITheme.text)
                                Text(TLIDateFormat.string(document.issueDate, style: workspaceTLI.activeTLISettings.dateStyle))
                                    .font(.system(size: 10))
                                    .foregroundStyle(TLITheme.secondaryText)
                            }
                            Spacer()
                            TextField(
                                document.number,
                                text: Binding(
                                    get: { numbersTLI[document.id] ?? document.number },
                                    set: { numbersTLI[document.id] = $0 }
                                )
                            )
                            .font(.system(size: 14, weight: .medium))
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .frame(width: 120)
                        }
                        .padding(.vertical, 3)
                    }
                }
                if let errorTLIMessage {
                    Section {
                        Text(errorTLIMessage)
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.danger)
                    }
                }
            }
            .navigationTitle("批量编号")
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
        .presentationDetents([.large])
    }

    private func saveTLI() {
        errorTLIMessage = nil
        var seen: Set<String> = []
        for document in documentsTLI {
            let value = (numbersTLI[document.id] ?? document.number).trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
            guard value.range(of: "^[A-Za-z]+[0-9]+$", options: .regularExpression) != nil else {
                errorTLIMessage = "编号 \(value) 格式不正确，应为字母后跟数字。"
                return
            }
            guard !seen.contains(value) else {
                errorTLIMessage = "编号 \(value) 重复。"
                return
            }
            seen.insert(value)
            numbersTLI[document.id] = value
        }
        Task {
            do {
                _ = try await workspaceTLI.applyTLI(.renameTLIDocuments(numbersTLI))
                workspaceTLI.noticeTLIMessage = "编号已更新"
                dismissTLI()
            } catch {
                errorTLIMessage = error.localizedDescription
            }
        }
    }
}
