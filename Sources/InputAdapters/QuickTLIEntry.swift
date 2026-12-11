// Architecture: PortsAndAdapters
// Layer: Input adapter
import Foundation

struct QuickTLIEntry: Sendable {
    let applicationTLIInput: any ApplicationTLIInput

    func submitTLIQuickInvoice(
        clientTLIName: String,
        amountTLI: Decimal,
        settingsTLI: SettingsTLIValue
    ) async throws -> RecordsTLISnapshot {
        let name = clientTLIName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw AppTLIError.emptyTLIName }
        guard amountTLI > 0 else { throw AppTLIError.invalidTLIAmount }
        let client = ClientTLIRecord(name: name)
        let item = LineItemTLIValue(
            description: "服务",
            quantity: 1,
            rate: amountTLI,
            taxable: false
        )
        let issue = Date()
        let document = RecordsTLIRecord(
            kind: .invoice,
            number: "",
            client: client,
            issueDate: issue,
            dueDate: Calendar.current.date(byAdding: .day, value: 14, to: issue) ?? issue,
            terms: PaymentTLITerms(kind: .fixed, days: 14),
            currencyCode: settingsTLI.currencyCode,
            items: [item],
            notes: settingsTLI.defaultNotes
        )
        return try await applicationTLIInput.submitTLIChange(.saveTLIDocument(document))
    }
}
