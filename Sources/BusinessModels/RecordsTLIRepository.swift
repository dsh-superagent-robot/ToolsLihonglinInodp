// Architecture: PortsAndAdapters
// Layer: Domain
import Foundation

protocol RecordsTLIRepository: Sendable {
    func loadTLISnapshot() async throws -> RecordsTLISnapshot
    func commitTLIChange(_ candidateTLISnapshot: RecordsTLISnapshot, expectedTLIRevision: Int) async throws -> RecordsTLISnapshot
}

protocol FeatureTLIAPI: Sendable {
    func loadTLISnapshot() async throws -> RecordsTLISnapshot
    func applyTLIEdit(_ commandTLIChange: RecordsTLIChange) async throws -> RecordsTLISnapshot
}
