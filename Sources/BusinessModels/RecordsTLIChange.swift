// Architecture: PortsAndAdapters
// Layer: Domain
import Foundation

enum RecordsTLIChange: Equatable, Sendable {
    case saveTLIDocument(RecordsTLIRecord)
    case renameTLIDocuments([UUID: String])
    case deleteTLIDocument(UUID)
    case duplicateTLIDocument(originalID: UUID, copyID: UUID)
    case convertTLIEstimate(estimateID: UUID, invoiceID: UUID)
    case markTLIDocumentPaid(documentID: UUID, amount: Decimal, date: Date, method: PaymentTLIMethod)
    case markTLIDocumentUnpaid(documentID: UUID)
    case saveTLIClient(ClientTLIRecord)
    case importTLIClients([ClientTLIRecord])
    case deleteTLIClient(UUID)
    case saveTLIItem(ItemTLIRecord)
    case deleteTLIItem(UUID)
    case saveTLIExpense(ExpenseTLIRecord)
    case deleteTLIExpense(UUID)
    case saveTLIRecurring(RecurringTLISeries)
    case deleteTLIRecurring(UUID)
    case setTLIRecurringActive(seriesID: UUID, active: Bool)
    case generateTLIRecurringDue(now: Date)
    case updateTLISettings(SettingsTLIValue)
    case switchTLICurrency(newCode: String, crossRate: Decimal, rateDate: String)
    case replaceTLISnapshot(RecordsTLISnapshot)
    case deleteAllTLIBusinessData
}
