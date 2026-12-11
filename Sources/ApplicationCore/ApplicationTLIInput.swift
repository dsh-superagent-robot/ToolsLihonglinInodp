// Architecture: PortsAndAdapters
// Layer: Application
import Foundation

protocol ApplicationTLIInput: Sendable {
    func listTLIRecords() async throws -> RecordsTLISnapshot
    func submitTLIChange(_ commandTLIChange: RecordsTLIChange) async throws -> RecordsTLISnapshot
}
