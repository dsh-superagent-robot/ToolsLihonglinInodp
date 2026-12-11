// Architecture: PortsAndAdapters
// Layer: Application root (debug diagnostics only)
import Foundation

#if DEBUG
enum DiagnosticsTLI {
    static func runIfRequestedTLI() {
        guard ProcessInfo.processInfo.arguments.contains("-TLI_AI_SELFTEST") else { return }
        Task {
            var result: [String: Any] = ["startedAt": ISO8601DateFormatter().string(from: Date())]
            let started = Date()

            let client = ClientTLIRecord(name: "诊断客户", email: "diagnostic@example.com")
            let document = RecordsTLIRecord(
                kind: .invoice,
                number: "INV9999",
                client: client,
                issueDate: Date().addingTimeInterval(-86400 * 20),
                dueDate: Date().addingTimeInterval(-86400 * 5),
                currencyCode: "USD",
                items: [LineItemTLIValue(description: "诊断服务", quantity: 1, rate: 100, taxable: false)],
                notes: "诊断"
            )
            var settings = SettingsTLIValue.default
            settings.businessName = "诊断业务"

            do {
                let text = try await AssistantTLIClient(
                    guidTLI: "tli-diagnostic-\(UUID().uuidString)",
                    bidTLI: TLIAppEnvironment.aiBid
                ).generateTLIReminder(
                    documentTLI: document,
                    settingsTLI: settings,
                    toneTLI: .professional
                )
                result["aiStatus"] = "success"
                result["aiCharacters"] = text.count
                result["aiPreview"] = String(text.prefix(40))
            } catch {
                result["aiStatus"] = "failure"
                result["aiError"] = error.localizedDescription
            }

            do {
                let rates = try await RatesTLIClient().fetchTLIRates()
                result["ratesStatus"] = "success"
                result["ratesCount"] = rates.count
                result["ratesDate"] = rates.first?.date ?? ""
            } catch {
                result["ratesStatus"] = "failure"
                result["ratesError"] = error.localizedDescription
            }

            result["elapsedSeconds"] = String(format: "%.2f", Date().timeIntervalSince(started))
            let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("tli-ai-selftest.json")
            if let data = try? JSONSerialization.data(withJSONObject: result, options: [.prettyPrinted, .sortedKeys]) {
                try? data.write(to: url, options: .atomic)
            }
        }
    }
}
#endif
