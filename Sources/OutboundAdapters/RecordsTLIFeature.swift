// Architecture: PortsAndAdapters
// Layer: Outbound adapter
import Foundation

struct RecordsTLIFeature: FeatureTLIAPI {
    let applicationTLIInput: any ApplicationTLIInput

    func loadTLISnapshot() async throws -> RecordsTLISnapshot {
        try await applicationTLIInput.listTLIRecords()
    }

    func applyTLIEdit(_ commandTLIChange: RecordsTLIChange) async throws -> RecordsTLISnapshot {
        try await applicationTLIInput.submitTLIChange(commandTLIChange)
    }
}
