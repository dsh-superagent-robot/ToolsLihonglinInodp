// Architecture: PortsAndAdapters
// Layer: Domain
import Foundation

enum EditTLIRules {
    static let moneyTolerance = Decimal(string: "0.005") ?? Decimal(0)

    static func totalsTLI(for document: RecordsTLIRecord) -> InvoiceTLITotals {
        let lineSubtotal = document.items.reduce(Decimal.zero) { $0 + $1.netAmount }.tliRounded()
        let discount: Decimal
        switch document.invoiceDiscountType {
        case .none:
            discount = 0
        case .percentage:
            discount = (lineSubtotal * document.invoiceDiscountAmount / 100).tliRounded()
        case .flatAmount, .perItem:
            discount = min(lineSubtotal, max(0, document.invoiceDiscountAmount)).tliRounded()
        }
        let subtotal = max(0, lineSubtotal - discount).tliRounded()
        let shipping = max(0, document.shippingAmount).tliRounded()

        var tax: Decimal = 0
        var taxableBase: Decimal = 0
        var total: Decimal = 0

        switch document.taxScope {
        case .none:
            total = (subtotal + shipping).tliRounded()
        case .perItem:
            var lineTotal: Decimal = 0
            for var item in document.items {
                if document.taxInclusive { item.inclusive = true }
                lineTotal += item.totalAmount
                if item.taxable { taxableBase += item.netAmount }
                tax += item.taxAmount
            }
            total = (lineTotal - discount + shipping).tliRounded()
        case .onTotal:
            taxableBase = subtotal
            if document.taxInclusive {
                let divisor = 1 + document.taxRate / 100
                tax = divisor > 0 ? (subtotal - (subtotal / divisor).tliRounded()).tliRounded() : 0
                total = (subtotal + shipping).tliRounded()
            } else {
                tax = (subtotal * document.taxRate / 100).tliRounded()
                total = (subtotal + shipping + tax).tliRounded()
            }
        case .deducted:
            taxableBase = subtotal
            tax = (subtotal * document.taxRate / 100).tliRounded()
            total = max(0, subtotal + shipping - tax).tliRounded()
        }

        let paid = document.payments.reduce(Decimal.zero) { $0 + $1.amount }.tliRounded()
        let deposit = max(0, document.depositAmount).tliRounded()
        let balance = max(0, total - paid - deposit).tliRounded()

        return InvoiceTLITotals(
            lineSubtotal: lineSubtotal,
            invoiceDiscount: discount,
            subtotal: subtotal,
            tax: tax.tliRounded(),
            taxableBase: taxableBase.tliRounded(),
            shipping: shipping,
            total: total,
            paid: paid,
            deposit: deposit,
            balanceDue: balance
        )
    }

    static func validateTLISnapshot(_ snapshot: RecordsTLISnapshot) throws {
        guard snapshot.recordTLIRevision >= 0 else { throw AppTLIError.corruptTLIData }
        guard Set(snapshot.storedTLIDocuments.map(\.id)).count == snapshot.storedTLIDocuments.count else {
            throw AppTLIError.duplicateTLIID
        }
        guard Set(snapshot.storedTLIClients.map(\.id)).count == snapshot.storedTLIClients.count else {
            throw AppTLIError.duplicateTLIID
        }
        guard Set(snapshot.storedTLIItems.map(\.id)).count == snapshot.storedTLIItems.count else {
            throw AppTLIError.duplicateTLIID
        }
        guard Set(snapshot.storedTLIExpenses.map(\.id)).count == snapshot.storedTLIExpenses.count else {
            throw AppTLIError.duplicateTLIID
        }
        guard Set(snapshot.storedTLIRecurring.map(\.id)).count == snapshot.storedTLIRecurring.count else {
            throw AppTLIError.duplicateTLIID
        }
        for doc in snapshot.storedTLIDocuments {
            guard !doc.number.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AppTLIError.invalidTLINumber
            }
            guard doc.number.range(of: "^[A-Za-z]+[0-9]+$", options: .regularExpression) != nil else {
                throw AppTLIError.invalidTLINumber
            }
            for item in doc.items {
                guard item.quantity >= 0, item.rate >= 0, item.taxRate >= 0, item.discountAmount >= 0 else {
                    throw AppTLIError.invalidTLIAmount
                }
            }
            guard doc.payments.allSatisfy({ $0.amount > 0 }) else { throw AppTLIError.invalidTLIAmount }
        }
        for client in snapshot.storedTLIClients where client.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw AppTLIError.emptyTLIName
        }
        for item in snapshot.storedTLIItems where item.rate < 0 || item.taxRate < 0 || item.discountAmount < 0 {
            throw AppTLIError.invalidTLIAmount
        }
        for expense in snapshot.storedTLIExpenses where expense.total < 0 || expense.taxAmount < 0 {
            throw AppTLIError.invalidTLIAmount
        }
        guard snapshot.activeTLISettings.invoiceCounter >= 0, snapshot.activeTLISettings.estimateCounter >= 0 else {
            throw AppTLIError.invalidTLIAmount
        }
    }

    static func applyTLIChange(_ change: RecordsTLIChange, to snapshot: RecordsTLISnapshot) throws -> RecordsTLISnapshot {
        try validateTLISnapshot(snapshot)
        var next = snapshot

        switch change {
        case .saveTLIDocument(var document):
            let number = document.number.trimmingCharacters(in: .whitespacesAndNewlines)
            if number.isEmpty {
                document.number = next.nextTLINumber(kind: document.kind)
            } else {
                guard number.range(of: "^[A-Za-z]+[0-9]+$", options: .regularExpression) != nil else {
                    throw AppTLIError.invalidTLINumber
                }
                document.number = number.uppercased()
            }
            if next.storedTLIDocuments.contains(where: {
                $0.id != document.id && $0.kind == document.kind && $0.number.caseInsensitiveCompare(document.number) == .orderedSame
            }) {
                throw AppTLIError.invalidTLINumber
            }
            for index in document.items.indices {
                document.items[index].description = document.items[index].description.trimmingCharacters(in: .whitespacesAndNewlines)
                document.items[index].quantity = max(0, document.items[index].quantity)
                document.items[index].rate = max(0, document.items[index].rate)
                document.items[index].taxRate = max(0, document.items[index].taxRate)
                document.items[index].total = document.items[index].totalAmount
            }
            document.updatedAt = Date()
            let isNew = !next.storedTLIDocuments.contains(where: { $0.id == document.id })
            if isNew {
                document.events.append(DocumentTLIEvent(kind: .created, detail: document.number))
            } else {
                document.events.append(DocumentTLIEvent(kind: .updated, detail: document.number))
            }
            if let index = next.storedTLIDocuments.firstIndex(where: { $0.id == document.id }) {
                next.storedTLIDocuments[index] = document
            } else {
                next.storedTLIDocuments.append(document)
            }
            if let suffix = suffixTLI(of: document.number) {
                if document.kind == .invoice {
                    next.activeTLISettings.invoiceCounter = max(next.activeTLISettings.invoiceCounter, suffix)
                } else {
                    next.activeTLISettings.estimateCounter = max(next.activeTLISettings.estimateCounter, suffix)
                }
            }

        case .renameTLIDocuments(let mapping):
            var seen: Set<String> = []
            for document in next.storedTLIDocuments {
                seen.insert("\(document.kind.rawValue):\(document.number.uppercased())")
            }
            for (documentID, rawNumber) in mapping {
                guard var document = next.storedTLIDocuments.first(where: { $0.id == documentID }) else {
                    throw AppTLIError.notTLIFound
                }
                let number = rawNumber.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
                guard number.range(of: "^[A-Za-z]+[0-9]+$", options: .regularExpression) != nil else {
                    throw AppTLIError.invalidTLINumber
                }
                let key = "\(document.kind.rawValue):\(number)"
                guard !seen.contains(key) else { throw AppTLIError.invalidTLINumber }
                seen.remove("\(document.kind.rawValue):\(document.number.uppercased())")
                seen.insert(key)
                document.number = number
                document.updatedAt = Date()
                document.events.append(DocumentTLIEvent(kind: .updated, detail: number))
                if let index = next.storedTLIDocuments.firstIndex(where: { $0.id == documentID }) {
                    next.storedTLIDocuments[index] = document
                }
                if let suffix = suffixTLI(of: number) {
                    if document.kind == .invoice {
                        next.activeTLISettings.invoiceCounter = max(next.activeTLISettings.invoiceCounter, suffix)
                    } else {
                        next.activeTLISettings.estimateCounter = max(next.activeTLISettings.estimateCounter, suffix)
                    }
                }
            }

        case .deleteTLIDocument(let id):
            guard next.storedTLIDocuments.contains(where: { $0.id == id }) else { throw AppTLIError.notTLIFound }
            next.storedTLIDocuments.removeAll { $0.id == id }

        case .duplicateTLIDocument(let originalID, let copyID):
            guard var original = next.storedTLIDocuments.first(where: { $0.id == originalID }) else {
                throw AppTLIError.notTLIFound
            }
            original.id = copyID
            original.number = next.nextTLINumber(kind: original.kind)
            original.status = .draft
            original.estimateStatus = .open
            original.payments = []
            original.photos = []
            original.signaturePNG = nil
            original.signedDate = nil
            original.convertedDocumentID = nil
            original.createdAt = Date()
            original.updatedAt = Date()
            original.events = [DocumentTLIEvent(kind: .duplicated, detail: original.number)]
            next.storedTLIDocuments.append(original)
            if let suffix = suffixTLI(of: original.number) {
                if original.kind == .invoice {
                    next.activeTLISettings.invoiceCounter = max(next.activeTLISettings.invoiceCounter, suffix)
                } else {
                    next.activeTLISettings.estimateCounter = max(next.activeTLISettings.estimateCounter, suffix)
                }
            }

        case .convertTLIEstimate(let estimateID, let invoiceID):
            guard var estimate = next.storedTLIDocuments.first(where: { $0.id == estimateID }), estimate.kind == .estimate else {
                throw AppTLIError.notTLIFound
            }
            guard estimate.estimateStatus == .open else { throw AppTLIError.conflictTLIValue }
            var invoice = estimate
            invoice.id = invoiceID
            invoice.kind = .invoice
            invoice.number = next.nextTLINumber(kind: .invoice)
            invoice.issueDate = Date()
            invoice.dueDate = Calendar.current.date(byAdding: .day, value: max(1, estimate.terms.effectiveDays), to: Date()) ?? Date()
            invoice.status = .draft
            invoice.convertedDocumentID = estimate.id
            invoice.payments = []
            invoice.photos = []
            invoice.signaturePNG = nil
            invoice.signedDate = nil
            invoice.createdAt = Date()
            invoice.updatedAt = Date()
            invoice.events = [DocumentTLIEvent(kind: .converted, detail: estimate.number)]
            estimate.estimateStatus = .closed
            estimate.convertedDocumentID = invoice.id
            estimate.updatedAt = Date()
            estimate.events.append(DocumentTLIEvent(kind: .converted, detail: invoice.number))
            next.storedTLIDocuments.append(invoice)
            if let index = next.storedTLIDocuments.firstIndex(where: { $0.id == estimate.id }) {
                next.storedTLIDocuments[index] = estimate
            }
            if let suffix = suffixTLI(of: invoice.number) {
                next.activeTLISettings.invoiceCounter = max(next.activeTLISettings.invoiceCounter, suffix)
            }
            if let estimateIndex = next.storedTLIDocuments.firstIndex(where: { $0.id == estimate.id }) {
                next.storedTLIDocuments[estimateIndex] = estimate
            }

        case .markTLIDocumentPaid(let documentID, let amount, let date, let method):
            guard var document = next.storedTLIDocuments.first(where: { $0.id == documentID }) else {
                throw AppTLIError.notTLIFound
            }
            let total = totalsTLI(for: document)
            guard amount > 0 else { throw AppTLIError.invalidTLIAmount }
            guard amount <= total.balanceDue + moneyTolerance else { throw AppTLIError.paymentTLITooLarge }
            document.payments.append(PaymentTLIRecord(amount: amount, date: date, method: method))
            document.updatedAt = Date()
            if document.status == .draft { document.status = .sent }
            document.events.append(DocumentTLIEvent(kind: .paid, detail: amount.tliFormattedAmount))
            if let index = next.storedTLIDocuments.firstIndex(where: { $0.id == documentID }) {
                next.storedTLIDocuments[index] = document
            }

        case .markTLIDocumentUnpaid(let documentID):
            guard var document = next.storedTLIDocuments.first(where: { $0.id == documentID }) else {
                throw AppTLIError.notTLIFound
            }
            guard !document.payments.isEmpty else { throw AppTLIError.notTLIFound }
            document.payments.removeLast()
            document.updatedAt = Date()
            document.events.append(DocumentTLIEvent(kind: .unpaid))
            if let index = next.storedTLIDocuments.firstIndex(where: { $0.id == documentID }) {
                next.storedTLIDocuments[index] = document
            }

        case .saveTLIClient(var client):
            client.name = client.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !client.name.isEmpty else { throw AppTLIError.emptyTLIName }
            client.email = client.email.trimmingCharacters(in: .whitespacesAndNewlines)
            if !client.email.isEmpty, !isValidTLIEmail(client.email) {
                throw AppTLIError.invalidTLIEmail
            }
            if let index = next.storedTLIClients.firstIndex(where: { $0.id == client.id }) {
                next.storedTLIClients[index] = client
            } else {
                next.storedTLIClients.append(client)
            }

        case .importTLIClients(let clients):
            var knownEmails = Set(next.storedTLIClients.map { $0.email.lowercased() }.filter { !$0.isEmpty })
            var knownNames = Set(next.storedTLIClients.map { $0.name.lowercased() })
            for var client in clients {
                client.name = client.name.trimmingCharacters(in: .whitespacesAndNewlines)
                client.email = client.email.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !client.name.isEmpty else { continue }
                let emailKey = client.email.lowercased()
                if !emailKey.isEmpty, knownEmails.contains(emailKey) { continue }
                if emailKey.isEmpty, knownNames.contains(client.name.lowercased()) { continue }
                if !client.email.isEmpty, !isValidTLIEmail(client.email) {
                    client.email = ""
                }
                next.storedTLIClients.append(client)
                if !emailKey.isEmpty { knownEmails.insert(emailKey) }
                knownNames.insert(client.name.lowercased())
            }

        case .deleteTLIClient(let id):
            guard next.storedTLIClients.contains(where: { $0.id == id }) else { throw AppTLIError.notTLIFound }
            next.storedTLIClients.removeAll { $0.id == id }

        case .saveTLIItem(var item):
            item.description = item.description.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !item.description.isEmpty else { throw AppTLIError.emptyTLIName }
            guard item.rate >= 0, item.taxRate >= 0, item.discountAmount >= 0 else { throw AppTLIError.invalidTLIAmount }
            if let index = next.storedTLIItems.firstIndex(where: { $0.id == item.id }) {
                next.storedTLIItems[index] = item
            } else {
                next.storedTLIItems.append(item)
            }

        case .deleteTLIItem(let id):
            guard next.storedTLIItems.contains(where: { $0.id == id }) else { throw AppTLIError.notTLIFound }
            next.storedTLIItems.removeAll { $0.id == id }

        case .saveTLIExpense(var expense):
            expense.merchant = expense.merchant.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !expense.merchant.isEmpty else { throw AppTLIError.emptyTLIName }
            guard expense.total >= 0, expense.taxAmount >= 0 else { throw AppTLIError.invalidTLIAmount }
            if let index = next.storedTLIExpenses.firstIndex(where: { $0.id == expense.id }) {
                next.storedTLIExpenses[index] = expense
            } else {
                next.storedTLIExpenses.append(expense)
            }

        case .deleteTLIExpense(let id):
            guard next.storedTLIExpenses.contains(where: { $0.id == id }) else { throw AppTLIError.notTLIFound }
            next.storedTLIExpenses.removeAll { $0.id == id }

        case .saveTLIRecurring(var series):
            series.name = series.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !series.name.isEmpty else { throw AppTLIError.emptyTLIName }
            if let index = next.storedTLIRecurring.firstIndex(where: { $0.id == series.id }) {
                next.storedTLIRecurring[index] = series
            } else {
                next.storedTLIRecurring.append(series)
            }

        case .deleteTLIRecurring(let id):
            guard next.storedTLIRecurring.contains(where: { $0.id == id }) else { throw AppTLIError.notTLIFound }
            next.storedTLIRecurring.removeAll { $0.id == id }

        case .setTLIRecurringActive(let seriesID, let active):
            guard var series = next.storedTLIRecurring.first(where: { $0.id == seriesID }) else {
                throw AppTLIError.notTLIFound
            }
            series.isActive = active
            if active {
                series.isEnded = false
                series.isDraft = false
                if series.nextDate < Date() { series.nextDate = Date() }
            }
            if let index = next.storedTLIRecurring.firstIndex(where: { $0.id == seriesID }) {
                next.storedTLIRecurring[index] = series
            }

        case .generateTLIRecurringDue(let now):
            for seriesIndex in next.storedTLIRecurring.indices {
                guard next.storedTLIRecurring[seriesIndex].isActive,
                      !next.storedTLIRecurring[seriesIndex].isEnded,
                      !next.storedTLIRecurring[seriesIndex].isDraft else { continue }
                var iterations = 0
                while next.storedTLIRecurring[seriesIndex].nextDate <= now,
                      !next.storedTLIRecurring[seriesIndex].isEnded,
                      iterations < 60 {
                    iterations += 1
                    var series = next.storedTLIRecurring[seriesIndex]
                    if series.endCondition == .afterCount, series.generatedCount >= series.occurrenceLimit {
                        series.isEnded = true
                        series.isActive = false
                        next.storedTLIRecurring[seriesIndex] = series
                        break
                    }
                    if series.endCondition == .endDate, let endDate = series.endDate, series.nextDate > endDate {
                        series.isEnded = true
                        series.isActive = false
                        next.storedTLIRecurring[seriesIndex] = series
                        break
                    }
                    var invoice = series.template
                    invoice.id = UUID()
                    invoice.kind = .invoice
                    invoice.number = next.nextTLINumber(kind: .invoice)
                    invoice.issueDate = series.nextDate
                    invoice.dueDate = Calendar.current.date(
                        byAdding: .day, value: max(1, invoice.terms.effectiveDays), to: series.nextDate
                    ) ?? series.nextDate
                    invoice.status = .draft
                    invoice.payments = []
                    invoice.photos = []
                    invoice.signaturePNG = nil
                    invoice.signedDate = nil
                    invoice.createdAt = Date()
                    invoice.updatedAt = Date()
                    invoice.events = [DocumentTLIEvent(kind: .created, detail: "周期发票 \(series.name)")]
                    next.storedTLIDocuments.append(invoice)
                    if let suffix = suffixTLI(of: invoice.number) {
                        next.activeTLISettings.invoiceCounter = max(next.activeTLISettings.invoiceCounter, suffix)
                    }
                    series.generatedCount += 1
                    series.generatedDocumentIDs.append(invoice.id)
                    series.lastGeneratedAt = now
                    series.nextDate = advanceTLI(series.nextDate, frequency: series.frequency, count: series.intervalCount)
                    if series.endCondition == .afterCount, series.generatedCount >= series.occurrenceLimit {
                        series.isEnded = true
                        series.isActive = false
                    }
                    if series.endCondition == .endDate, let endDate = series.endDate, series.nextDate > endDate {
                        series.isEnded = true
                        series.isActive = false
                    }
                    next.storedTLIRecurring[seriesIndex] = series
                }
            }

        case .updateTLISettings(let settings):
            next.activeTLISettings = settings

        case .switchTLICurrency(let newCode, let crossRate, let rateDate):
            guard crossRate > 0, !newCode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AppTLIError.invalidTLIAmount
            }
            let code = newCode.uppercased()
            for index in next.storedTLIDocuments.indices {
                var document = next.storedTLIDocuments[index]
                document.currencyCode = code
                for itemIndex in document.items.indices {
                    document.items[itemIndex].rate = (document.items[itemIndex].rate * crossRate).tliRounded()
                    if document.items[itemIndex].discountType != .percentage {
                        document.items[itemIndex].discountAmount = (document.items[itemIndex].discountAmount * crossRate).tliRounded()
                    }
                    document.items[itemIndex].total = document.items[itemIndex].totalAmount
                }
                if document.invoiceDiscountType != .percentage {
                    document.invoiceDiscountAmount = (document.invoiceDiscountAmount * crossRate).tliRounded()
                }
                document.shippingAmount = (document.shippingAmount * crossRate).tliRounded()
                document.depositAmount = (document.depositAmount * crossRate).tliRounded()
                for paymentIndex in document.payments.indices {
                    document.payments[paymentIndex].amount = (document.payments[paymentIndex].amount * crossRate).tliRounded()
                }
                document.updatedAt = Date()
                next.storedTLIDocuments[index] = document
            }
            for index in next.storedTLIItems.indices {
                next.storedTLIItems[index].rate = (next.storedTLIItems[index].rate * crossRate).tliRounded()
                if next.storedTLIItems[index].discountType != .percentage {
                    next.storedTLIItems[index].discountAmount = (next.storedTLIItems[index].discountAmount * crossRate).tliRounded()
                }
            }
            for index in next.storedTLIExpenses.indices {
                next.storedTLIExpenses[index].total = (next.storedTLIExpenses[index].total * crossRate).tliRounded()
                next.storedTLIExpenses[index].taxAmount = (next.storedTLIExpenses[index].taxAmount * crossRate).tliRounded()
            }
            for index in next.storedTLIRecurring.indices {
                next.storedTLIRecurring[index].template.currencyCode = code
                for itemIndex in next.storedTLIRecurring[index].template.items.indices {
                    next.storedTLIRecurring[index].template.items[itemIndex].rate = (next.storedTLIRecurring[index].template.items[itemIndex].rate * crossRate).tliRounded()
                    if next.storedTLIRecurring[index].template.items[itemIndex].discountType != .percentage {
                        next.storedTLIRecurring[index].template.items[itemIndex].discountAmount = (next.storedTLIRecurring[index].template.items[itemIndex].discountAmount * crossRate).tliRounded()
                    }
                }
            }
            next.activeTLISettings.currencyCode = code
            next.activeTLISettings.lastCurrencyConversionDate = Date()
            next.activeTLISettings.lastCurrencyConversionRate = crossRate
            next.activeTLISettings.lastCurrencyRateDate = rateDate

        case .replaceTLISnapshot(let replacement):
            var restored = replacement
            restored.recordTLIRevision = max(next.recordTLIRevision, replacement.recordTLIRevision)
            try validateTLISnapshot(restored)
            next = restored

        case .deleteAllTLIBusinessData:
            next.storedTLIDocuments = []
            next.storedTLIClients = []
            next.storedTLIItems = []
            next.storedTLIExpenses = []
            next.storedTLIRecurring = []
        }

        try validateTLISnapshot(next)
        return next
    }

    static func isValidTLIEmail(_ value: String) -> Bool {
        let pattern = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        return value.range(of: pattern, options: .regularExpression) != nil
    }

    static func advanceTLI(_ date: Date, frequency: RecurringTLIFrequency, count: Int) -> Date {
        let calendar = Calendar.current
        let amount = max(1, count)
        if let days = frequency.days {
            return calendar.date(byAdding: .day, value: days * amount, to: date) ?? date
        }
        if let months = frequency.months {
            return calendar.date(byAdding: .month, value: months * amount, to: date) ?? date
        }
        return date
    }

    private static func suffixTLI(of number: String) -> Int? {
        guard let range = number.range(of: "[0-9]+$", options: .regularExpression) else { return nil }
        return Int(number[range])
    }
}
