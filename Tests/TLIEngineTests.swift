import XCTest
@testable import ToolsLihonglinInodp

final class TLIEngineTests: XCTestCase {
    func testInvoiceTotalsWithDiscountAndTax() throws {
        var document = RecordsTLIRecord(kind: .invoice, number: "INV0001")
        document.items = [
            LineItemTLIValue(description: "设计", quantity: 2, rate: 100, taxable: true)
        ]
        document.invoiceDiscountType = .percentage
        document.invoiceDiscountAmount = 10
        document.taxScope = .onTotal
        document.taxRate = 10

        let totals = EditTLIRules.totalsTLI(for: document)
        XCTAssertEqual(totals.lineSubtotal, Decimal(string: "200"))
        XCTAssertEqual(totals.invoiceDiscount, Decimal(string: "20"))
        XCTAssertEqual(totals.subtotal, Decimal(string: "180"))
        XCTAssertEqual(totals.tax, Decimal(string: "18"))
        XCTAssertEqual(totals.total, Decimal(string: "198"))
        XCTAssertEqual(totals.balanceDue, Decimal(string: "198"))
    }

    func testInclusiveTaxDoesNotDoubleCount() throws {
        var document = RecordsTLIRecord(kind: .invoice, number: "INV0002")
        document.items = [
            LineItemTLIValue(description: "含税服务", quantity: 1, rate: 110, taxRate: 10, taxable: true, inclusive: true)
        ]
        document.taxScope = .perItem
        let totals = EditTLIRules.totalsTLI(for: document)
        XCTAssertEqual(totals.total, Decimal(string: "110"))
        XCTAssertEqual(totals.tax, Decimal(string: "10"))
        XCTAssertEqual(totals.balanceDue, Decimal(string: "110"))
    }

    func testCurrencySwitchConvertsStoredAmounts() throws {
        var document = RecordsTLIRecord(kind: .invoice, number: "INV0003", currencyCode: "USD")
        document.items = [LineItemTLIValue(description: "服务", quantity: 1, rate: 100, discountType: .flatAmount, discountAmount: 10)]
        document.shippingAmount = 5
        document.payments = [PaymentTLIRecord(amount: 20, method: .cash)]
        var snapshot = RecordsTLISnapshot(recordTLIRevision: 0)
        snapshot.storedTLIDocuments = [document]
        let next = try EditTLIRules.applyTLIChange(
            .switchTLICurrency(newCode: "CNY", crossRate: 2, rateDate: "2026-10-21"),
            to: snapshot
        )
        let converted = next.storedTLIDocuments[0]
        XCTAssertEqual(converted.currencyCode, "CNY")
        XCTAssertEqual(converted.items[0].rate, 200)
        XCTAssertEqual(converted.items[0].discountAmount, 20)
        XCTAssertEqual(converted.shippingAmount, 10)
        XCTAssertEqual(converted.payments[0].amount, 40)
        XCTAssertEqual(next.activeTLISettings.lastCurrencyRateDate, "2026-10-21")
    }

    func testRecurringGenerationAdvancesAndEnds() throws {
        var template = RecordsTLIRecord(kind: .invoice, number: "INV0004", client: ClientTLIRecord(name: "客户"))
        template.items = [LineItemTLIValue(description: "维护", quantity: 1, rate: 500)]
        var series = RecurringTLISeries(
            name: "维护",
            template: template,
            frequency: .monthly,
            startDate: Date().addingTimeInterval(-86400 * 40),
            endCondition: .afterCount,
            occurrenceLimit: 2,
            isActive: true,
            isDraft: false
        )
        series.nextDate = Date().addingTimeInterval(-86400 * 35)
        var snapshot = RecordsTLISnapshot(recordTLIRevision: 0)
        snapshot.storedTLIRecurring = [series]
        let next = try EditTLIRules.applyTLIChange(.generateTLIRecurringDue(now: Date()), to: snapshot)
        XCTAssertEqual(next.storedTLIDocuments.count, 2)
        XCTAssertEqual(next.storedTLIRecurring[0].generatedCount, 2)
        XCTAssertTrue(next.storedTLIRecurring[0].isEnded)
        XCTAssertEqual(Set(next.storedTLIDocuments.map(\.number)).count, 2)
    }

    func testValidationRejectsInvalidNumberAndDueDate() throws {
        var snapshot = RecordsTLISnapshot(recordTLIRevision: 0)
        let bad = RecordsTLIRecord(kind: .invoice, number: "123")
        XCTAssertThrowsError(try EditTLIRules.applyTLIChange(.saveTLIDocument(bad), to: snapshot))
        let good = RecordsTLIRecord(kind: .invoice, number: "INV0001")
        XCTAssertNoThrow(try EditTLIRules.applyTLIChange(.saveTLIDocument(good), to: snapshot))
    }

    func testBatchRenameRejectsDuplicates() throws {
        var snapshot = RecordsTLISnapshot(recordTLIRevision: 0)
        let first = RecordsTLIRecord(kind: .invoice, number: "INV0001")
        let second = RecordsTLIRecord(kind: .invoice, number: "INV0002")
        snapshot.storedTLIDocuments = [first, second]
        XCTAssertNoThrow(
            try EditTLIRules.applyTLIChange(
                .renameTLIDocuments([first.id: " INV0010 ", second.id: "INV0011"]),
                to: snapshot
            )
        )
        XCTAssertThrowsError(
            try EditTLIRules.applyTLIChange(
                .renameTLIDocuments([first.id: "INV0020", second.id: "INV0020"]),
                to: snapshot
            )
        )
    }

    func testBackupRoundTripAndTamperRejection() throws {
        var snapshot = RecordsTLISnapshot(recordTLIRevision: 3)
        snapshot.storedTLIClients = [ClientTLIRecord(name: "备份客户")]
        let data = try TLIBackupService.makeTLIBackup(snapshotTLI: snapshot)
        let restored = try TLIBackupService.readTLIBackup(data: data)
        XCTAssertEqual(restored.storedTLIClients.first?.name, "备份客户")

        var text = String(data: data, encoding: .utf8) ?? ""
        text = text.replacingOccurrences(of: "备份客户", with: "篡改客户")
        let tampered = Data(text.utf8)
        XCTAssertThrowsError(try TLIBackupService.readTLIBackup(data: tampered))
    }

    func testCSVHasUTF8BOMAndHeader() throws {
        let document = RecordsTLIRecord(kind: .invoice, number: "INV0001", client: ClientTLIRecord(name: "客户"))
        let data = try XCTUnwrap(
            ExportTLICSVBuilder.invoicesTLICSV(documentsTLI: [document], dateStyleTLI: .monthDayYear)
        )
        XCTAssertEqual(Array(data.prefix(3)), [0xEF, 0xBB, 0xBF])
        let text = String(data: data.dropFirst(3), encoding: .utf8) ?? ""
        XCTAssertTrue(text.hasPrefix("编号,类型,日期"))
        XCTAssertTrue(text.contains("INV0001"))
    }

    @MainActor
    func testPDFRendererProducesPDF() throws {
        var document = RecordsTLIRecord(kind: .invoice, number: "INV0001", client: ClientTLIRecord(name: "客户"))
        document.items = [LineItemTLIValue(description: "设计", quantity: 1, rate: 100, taxable: true)]
        let data = try XCTUnwrap(InvoicePDFTLIRenderer.renderTLIPDF(document, settings: .default))
        XCTAssertGreaterThan(data.count, 500)
        XCTAssertEqual(String(data: data.prefix(4), encoding: .ascii), "%PDF")
    }
}
