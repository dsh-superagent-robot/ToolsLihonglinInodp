// Architecture: PortsAndAdapters
// Layer: Outbound adapter
import Foundation

struct RecordTLIApplication: ApplicationTLIInput {
    let fileTLIStorage: any RecordsTLIRepository

    func listTLIRecords() async throws -> RecordsTLISnapshot {
        try await fileTLIStorage.loadTLISnapshot()
    }

    func submitTLIChange(_ commandTLIChange: RecordsTLIChange) async throws -> RecordsTLISnapshot {
        try await CommitTLIOperation.runTLIOperation(fileTLIStorage, commandTLIChange)
    }
}
