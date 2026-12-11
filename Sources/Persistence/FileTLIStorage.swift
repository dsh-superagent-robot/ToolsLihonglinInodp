// Architecture: PortsAndAdapters
// Layer: Data
import Foundation

struct DiskTLIEnvelope: Codable, Sendable {
    let schemaTLIVersion: Int
    let currentTLISnapshot: RecordsTLISnapshot

    private enum CodingKeys: String, CodingKey {
        case schemaTLIVersion = "schemaVersion"
        case currentTLISnapshot = "snapshot"
    }
}

actor FileTLIStorage: RecordsTLIRepository {
    private let fileTLIURL: URL
    private var cachedTLIValue: RecordsTLISnapshot?

    init(fileTLIURL: URL) {
        self.fileTLIURL = fileTLIURL
    }

    func loadTLISnapshot() throws -> RecordsTLISnapshot {
        if let cachedTLIValue { return cachedTLIValue }
        guard FileManager.default.fileExists(atPath: fileTLIURL.path) else {
            let emptyTLISnapshot = RecordsTLISnapshot(recordTLIRevision: 0)
            cachedTLIValue = emptyTLISnapshot
            return emptyTLISnapshot
        }
        let dataTLIValue = try Data(contentsOf: fileTLIURL)
        let envelopeTLIValue = try JSONDecoder().decode(DiskTLIEnvelope.self, from: dataTLIValue)
        guard envelopeTLIValue.schemaTLIVersion == 1 else { throw AppTLIError.corruptTLIData }
        try EditTLIRules.validateTLISnapshot(envelopeTLIValue.currentTLISnapshot)
        cachedTLIValue = envelopeTLIValue.currentTLISnapshot
        return envelopeTLIValue.currentTLISnapshot
    }

    func commitTLIChange(_ candidateTLISnapshot: RecordsTLISnapshot, expectedTLIRevision: Int) throws -> RecordsTLISnapshot {
        let savedTLISnapshot = try loadTLISnapshot()
        guard savedTLISnapshot.recordTLIRevision == expectedTLIRevision,
              candidateTLISnapshot.recordTLIRevision == expectedTLIRevision,
              expectedTLIRevision < Int.max else {
            throw AppTLIError.conflictTLIValue
        }
        try EditTLIRules.validateTLISnapshot(candidateTLISnapshot)
        var nextTLISnapshot = candidateTLISnapshot
        nextTLISnapshot.recordTLIRevision += 1
        let payloadTLIValue = try JSONEncoder().encode(
            DiskTLIEnvelope(schemaTLIVersion: 1, currentTLISnapshot: nextTLISnapshot)
        )
        try FileManager.default.createDirectory(
            at: fileTLIURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try payloadTLIValue.write(to: fileTLIURL, options: .atomic)
        cachedTLIValue = nextTLISnapshot
        return nextTLISnapshot
    }

    func exportTLIData() throws -> Data {
        let snapshot = try loadTLISnapshot()
        return try JSONEncoder().encode(DiskTLIEnvelope(schemaTLIVersion: 1, currentTLISnapshot: snapshot))
    }
}
