// Architecture: PortsAndAdapters
// Layer: Presentation
import Foundation
import SwiftUI

@MainActor
final class WorkspaceTLIStore: ObservableObject {
    @Published private(set) var currentTLISnapshot: RecordsTLISnapshot?
    @Published private(set) var operationTLIBusy = false
    @Published var noticeTLIMessage: String?
    @Published var errorTLIMessage: String?

    let featureTLIValue: RecordsTLIFeature
    let fileTLIURL: URL

    init(featureTLIValue: RecordsTLIFeature, fileTLIURL: URL) {
        self.featureTLIValue = featureTLIValue
        self.fileTLIURL = fileTLIURL
    }

    var activeTLISettings: SettingsTLIValue {
        currentTLISnapshot?.activeTLISettings ?? .default
    }

    var documentsTLI: [RecordsTLIRecord] {
        currentTLISnapshot?.storedTLIDocuments ?? []
    }

    var clientsTLI: [ClientTLIRecord] {
        currentTLISnapshot?.storedTLIClients ?? []
    }

    var itemsTLI: [ItemTLIRecord] {
        currentTLISnapshot?.storedTLIItems ?? []
    }

    var expensesTLI: [ExpenseTLIRecord] {
        currentTLISnapshot?.storedTLIExpenses ?? []
    }

    var recurringTLI: [RecurringTLISeries] {
        currentTLISnapshot?.storedTLIRecurring ?? []
    }

    func loadTLI() async throws {
        guard !operationTLIBusy else { return }
        operationTLIBusy = true
        defer { operationTLIBusy = false }
        do {
            currentTLISnapshot = try await featureTLIValue.loadTLISnapshot()
            errorTLIMessage = nil
        } catch {
            errorTLIMessage = error.localizedDescription
            throw error
        }
    }

    func refreshTLI() async {
        guard !operationTLIBusy else { return }
        operationTLIBusy = true
        defer { operationTLIBusy = false }
        do {
            currentTLISnapshot = try await featureTLIValue.loadTLISnapshot()
            errorTLIMessage = nil
        } catch {
            errorTLIMessage = error.localizedDescription
        }
    }

    @discardableResult
    func applyTLI(_ change: RecordsTLIChange) async throws -> RecordsTLISnapshot {
        guard !operationTLIBusy else { throw AppTLIError.operationTLIBusy }
        operationTLIBusy = true
        noticeTLIMessage = nil
        defer { operationTLIBusy = false }
        do {
            let next = try await featureTLIValue.applyTLIEdit(change)
            currentTLISnapshot = next
            errorTLIMessage = nil
            return next
        } catch {
            errorTLIMessage = error.localizedDescription
            throw error
        }
    }

    func applyTLISilently(_ change: RecordsTLIChange) async -> Bool {
        do {
            _ = try await applyTLI(change)
            return true
        } catch {
            return false
        }
    }

    func updateTLISettings(_ transform: (inout SettingsTLIValue) -> Void) async {
        var settings = activeTLISettings
        transform(&settings)
        await applyTLISilently(.updateTLISettings(settings))
    }

    func clearTLIError() {
        errorTLIMessage = nil
    }
}

@MainActor
final class BootstrapTLIModel: ObservableObject {
    @Published var activeTLIStore: WorkspaceTLIStore?
    @Published var bootstrapTLIError: String?

    func startTLI() async {
        guard activeTLIStore == nil else { return }
        do {
            let urls = try RecordsTLIAssembly.makeTLISupportURLs()
            #if DEBUG
            UITestTLIFixture.prepareTLI(storeURLTLI: urls.recordFileURL)
            #endif
            let feature = try RecordsTLIAssembly.makeTLIFeature(fileTLIURL: urls.recordFileURL)
            let store = WorkspaceTLIStore(featureTLIValue: feature, fileTLIURL: urls.recordFileURL)
            try await store.loadTLI()
            activeTLIStore = store
            bootstrapTLIError = nil
            #if DEBUG
            DiagnosticsTLI.runIfRequestedTLI()
            #endif
        } catch {
            bootstrapTLIError = error.localizedDescription
        }
    }
}
