// Architecture: PortsAndAdapters
// Layer: Application root
import Foundation

enum RecordsTLIAssembly {
    static func makeTLIStorage(fileTLIURL: URL) -> FileTLIStorage {
        FileTLIStorage(fileTLIURL: fileTLIURL)
    }

    static func makeTLIFeature(fileTLIURL: URL) throws -> RecordsTLIFeature {
        try makeTLIFeature(dataTLIRepository: FileTLIStorage(fileTLIURL: fileTLIURL))
    }

    static func makeTLIFeature(dataTLIRepository: any RecordsTLIRepository) throws -> RecordsTLIFeature {
        RecordsTLIFeature(applicationTLIInput: RecordTLIApplication(fileTLIStorage: dataTLIRepository))
    }

    static func makeTLISupportURLs() throws -> (recordFileURL: URL, folderURL: URL) {
        let supportTLIValue = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let identityTLIValue = Bundle.main.bundleIdentifier ?? "ToolsLihonglinInodp"
        let folderTLIValue = supportTLIValue.appendingPathComponent(identityTLIValue, isDirectory: true)
        try FileManager.default.createDirectory(at: folderTLIValue, withIntermediateDirectories: true)
        return (folderTLIValue.appendingPathComponent("plan-j-records.json"), folderTLIValue)
    }
}
