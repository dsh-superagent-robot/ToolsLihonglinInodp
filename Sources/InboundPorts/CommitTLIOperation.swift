// Architecture: PortsAndAdapters
// Layer: Application
import Foundation

enum CommitTLIOperation {
    static func runTLIOperation(
        _ dataTLIRepository: any RecordsTLIRepository,
        _ applyTLIChange: RecordsTLIChange
    ) async throws -> RecordsTLISnapshot {
        let sourceTLISnapshot = try await dataTLIRepository.loadTLISnapshot()
        let candidateTLISnapshot = try EditTLIRules.applyTLIChange(applyTLIChange, to: sourceTLISnapshot)
        return try await dataTLIRepository.commitTLIChange(
            candidateTLISnapshot,
            expectedTLIRevision: sourceTLISnapshot.recordTLIRevision
        )
    }
}
