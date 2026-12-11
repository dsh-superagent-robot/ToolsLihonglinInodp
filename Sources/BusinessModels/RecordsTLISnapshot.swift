// Architecture: PortsAndAdapters
// Layer: Domain
import Foundation

struct ClientTLIRecord: Codable, Equatable, Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var email: String
    var secondaryEmail: String
    var phone: String
    var mobile: String
    var fax: String
    var website: String
    var contact: String
    var address1: String
    var address2: String
    var address3: String
    var businessNumber: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String = "",
        email: String = "",
        secondaryEmail: String = "",
        phone: String = "",
        mobile: String = "",
        fax: String = "",
        website: String = "",
        contact: String = "",
        address1: String = "",
        address2: String = "",
        address3: String = "",
        businessNumber: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.email = email
        self.secondaryEmail = secondaryEmail
        self.phone = phone
        self.mobile = mobile
        self.fax = fax
        self.website = website
        self.contact = contact
        self.address1 = address1
        self.address2 = address2
        self.address3 = address3
        self.businessNumber = businessNumber
        self.createdAt = createdAt
    }

    var displayName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "未命名客户" : name
    }

    var isIncomplete: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var addressSummary: String {
        [address1, address2, address3].filter { !$0.isEmpty }.joined(separator: ", ")
    }
}

struct ItemTLIRecord: Codable, Equatable, Identifiable, Hashable, Sendable {
    let id: UUID
    var description: String
    var code: String
    var rate: Decimal
    var discountType: DiscountTLIType
    var discountAmount: Decimal
    var taxRate: Decimal
    var taxable: Bool
    var unitType: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        description: String = "",
        code: String = "",
        rate: Decimal = 0,
        discountType: DiscountTLIType = .none,
        discountAmount: Decimal = 0,
        taxRate: Decimal = 0,
        taxable: Bool = false,
        unitType: String = "件",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.description = description
        self.code = code
        self.rate = rate
        self.discountType = discountType
        self.discountAmount = discountAmount
        self.taxRate = taxRate
        self.taxable = taxable
        self.unitType = unitType
        self.createdAt = createdAt
    }
}

enum ExpenseTLICategory: String, Codable, CaseIterable, Sendable {
    case materials, travel, meals, office, services, other

    var displayName: String {
        switch self {
        case .materials: "材料"
        case .travel: "差旅"
        case .meals: "餐饮"
        case .office: "办公"
        case .services: "服务"
        case .other: "其他"
        }
    }
}

struct ExpenseTLIRecord: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var merchant: String
    var description: String
    var category: ExpenseTLICategory
    var taxAmount: Decimal
    var total: Decimal
    var date: Date
    var photoData: Data?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        merchant: String = "",
        description: String = "",
        category: ExpenseTLICategory = .materials,
        taxAmount: Decimal = 0,
        total: Decimal = 0,
        date: Date = Date(),
        photoData: Data? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.merchant = merchant
        self.description = description
        self.category = category
        self.taxAmount = taxAmount
        self.total = total
        self.date = date
        self.photoData = photoData
        self.createdAt = createdAt
    }
}

enum RecurringTLIFrequency: String, Codable, CaseIterable, Sendable {
    case weekly, biWeekly, monthly, quarterly, yearly

    var displayName: String {
        switch self {
        case .weekly: "每周"
        case .biWeekly: "每两周"
        case .monthly: "每月"
        case .quarterly: "每季度"
        case .yearly: "每年"
        }
    }

    var months: Int? {
        switch self {
        case .weekly, .biWeekly: nil
        case .monthly: 1
        case .quarterly: 3
        case .yearly: 12
        }
    }

    var days: Int? {
        switch self {
        case .weekly: 7
        case .biWeekly: 14
        default: nil
        }
    }
}

enum RecurringTLIEndCondition: String, Codable, CaseIterable, Sendable {
    case never, afterCount, endDate

    var displayName: String {
        switch self {
        case .never: "永不结束"
        case .afterCount: "执行次数后结束"
        case .endDate: "指定日期结束"
        }
    }
}

struct RecurringTLISeries: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var name: String
    var template: RecordsTLIRecord
    var frequency: RecurringTLIFrequency
    var intervalCount: Int
    var startDate: Date
    var nextDate: Date
    var endCondition: RecurringTLIEndCondition
    var occurrenceLimit: Int
    var endDate: Date?
    var generatedCount: Int
    var generatedDocumentIDs: [UUID]
    var isActive: Bool
    var isEnded: Bool
    var isDraft: Bool
    var createdAt: Date
    var lastGeneratedAt: Date?
    var note: String

    init(
        id: UUID = UUID(),
        name: String,
        template: RecordsTLIRecord,
        frequency: RecurringTLIFrequency = .monthly,
        intervalCount: Int = 1,
        startDate: Date = Date().addingTimeInterval(86400),
        endCondition: RecurringTLIEndCondition = .never,
        occurrenceLimit: Int = 12,
        endDate: Date? = nil,
        generatedCount: Int = 0,
        generatedDocumentIDs: [UUID] = [],
        isActive: Bool = true,
        isEnded: Bool = false,
        isDraft: Bool = true,
        note: String = ""
    ) {
        self.id = id
        self.name = name
        self.template = template
        self.frequency = frequency
        self.intervalCount = max(1, intervalCount)
        self.startDate = startDate
        self.nextDate = startDate
        self.endCondition = endCondition
        self.occurrenceLimit = max(2, occurrenceLimit)
        self.endDate = endDate
        self.generatedCount = generatedCount
        self.generatedDocumentIDs = generatedDocumentIDs
        self.isActive = isActive
        self.isEnded = isEnded
        self.isDraft = isDraft
        self.createdAt = Date()
        self.lastGeneratedAt = nil
        self.note = note
    }
}

enum InvoiceTLITemplate: String, Codable, CaseIterable, Sendable {
    case classic, modern, minimal

    var displayName: String {
        switch self {
        case .classic: "经典"
        case .modern: "现代"
        case .minimal: "极简"
        }
    }
}

enum DateTLIStyle: String, Codable, CaseIterable, Sendable {
    case monthDayYear, dayMonthYear

    var displayName: String {
        switch self {
        case .monthDayYear: "1月 1, 2015"
        case .dayMonthYear: "1 1月 2015"
        }
    }

    var formatPattern: String {
        switch self {
        case .monthDayYear: "MMM d, yyyy"
        case .dayMonthYear: "d MMM yyyy"
        }
    }
}

struct SettingsTLIValue: Codable, Equatable, Sendable {
    var businessName: String = ""
    var businessNumber: String = ""
    var businessEmail: String = ""
    var businessWebsite: String = ""
    var businessPhone: String = ""
    var address1: String = ""
    var address2: String = ""
    var address3: String = ""
    var annualRevenue: String = ""
    var businessSize: String = ""
    var businessType: String = ""
    var logoData: Data?
    var defaultFooter: String = ""
    var defaultNotes: String = ""
    var defaultEmailMessage: String = "您好，\n\n随附是您的发票，感谢您的及时付款。\n\n感谢您的合作。"
    var currencyCode: String = "USD"
    var dateStyle: DateTLIStyle = .monthDayYear
    var showQuantityRate: Bool = true
    var invoiceTemplate: InvoiceTLITemplate = .classic
    var accentColorHex: String = "#445EDE"
    var fieldLabels: [String: String] = SettingsTLIValue.defaultFieldLabels
    var invoiceCounter: Int = 0
    var estimateCounter: Int = 0
    var onboardingCompleted: Bool = false
    var guideCompleted: Bool = false
    var ratingPrompted: Bool = false
    var lastBackupAt: Date?
    var bonusInvoiceCredits: Int = 0
    var bonusClaimed: Bool = false
    var lastCurrencyConversionDate: Date?
    var lastCurrencyConversionRate: Decimal?
    var lastCurrencyRateDate: String?

    static let defaultFieldLabels: [String: String] = [
        "subtotal": "小计",
        "tax": "税额",
        "discount": "折扣",
        "total": "总额",
        "balance": "应付余额",
        "qty": "数量",
        "rate": "单价",
        "amount": "金额"
    ]

    static let `default` = SettingsTLIValue()

    func label(_ key: String) -> String {
        let value = fieldLabels[key]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if value.isEmpty { return SettingsTLIValue.defaultFieldLabels[key] ?? key }
        return value
    }
}

struct RecordsTLISnapshot: Codable, Equatable, Sendable {
    var recordTLIRevision: Int
    var storedTLIDocuments: [RecordsTLIRecord]
    var storedTLIClients: [ClientTLIRecord]
    var storedTLIItems: [ItemTLIRecord]
    var storedTLIExpenses: [ExpenseTLIRecord]
    var storedTLIRecurring: [RecurringTLISeries]
    var activeTLISettings: SettingsTLIValue

    private enum CodingKeys: String, CodingKey {
        case recordTLIRevision = "revision"
        case storedTLIDocuments = "documents"
        case storedTLIClients = "clients"
        case storedTLIItems = "items"
        case storedTLIExpenses = "expenses"
        case storedTLIRecurring = "recurring"
        case activeTLISettings = "settings"
    }

    init(
        recordTLIRevision: Int = 0,
        storedTLIDocuments: [RecordsTLIRecord] = [],
        storedTLIClients: [ClientTLIRecord] = [],
        storedTLIItems: [ItemTLIRecord] = [],
        storedTLIExpenses: [ExpenseTLIRecord] = [],
        storedTLIRecurring: [RecurringTLISeries] = [],
        activeTLISettings: SettingsTLIValue = .default
    ) {
        self.recordTLIRevision = recordTLIRevision
        self.storedTLIDocuments = storedTLIDocuments
        self.storedTLIClients = storedTLIClients
        self.storedTLIItems = storedTLIItems
        self.storedTLIExpenses = storedTLIExpenses
        self.storedTLIRecurring = storedTLIRecurring
        self.activeTLISettings = activeTLISettings
    }

    func documentTLI(_ id: UUID) -> RecordsTLIRecord? {
        storedTLIDocuments.first { $0.id == id }
    }

    func clientTLI(_ id: UUID) -> ClientTLIRecord? {
        storedTLIClients.first { $0.id == id }
    }

    func totalTLIBilled(clientID: UUID) -> Decimal {
        storedTLIDocuments
            .filter { $0.client?.id == clientID }
            .reduce(Decimal.zero) { $0 + $1.totalsForDisplay.total }
            .tliRounded()
    }

    func invoiceTLICount(clientID: UUID) -> Int {
        storedTLIDocuments.filter { $0.client?.id == clientID }.count
    }

    func nextTLINumber(kind: InvoiceTLIKind) -> String {
        let docs = storedTLIDocuments.filter { $0.kind == kind }
        let maxSuffix = docs.compactMap { doc -> Int? in
            guard let range = doc.number.range(of: "[0-9]+$", options: .regularExpression) else { return nil }
            return Int(doc.number[range])
        }.max() ?? 0
        let stored = kind == .invoice ? activeTLISettings.invoiceCounter : activeTLISettings.estimateCounter
        let next = max(maxSuffix, stored) + 1
        return String(format: "%@%04d", kind.numberPrefix, next)
    }

    var overdueTLIDocuments: [RecordsTLIRecord] {
        let today = Calendar.current.startOfDay(for: Date())
        return storedTLIDocuments.filter {
            $0.kind == .invoice && !$0.isPaid && $0.totalsForDisplay.balanceDue > 0 && $0.dueDate < today
        }
    }

    var outstandingTLIDocuments: [RecordsTLIRecord] {
        storedTLIDocuments.filter { $0.kind == .invoice && $0.totalsForDisplay.balanceDue > 0.005 }
    }
}

struct InvoiceTLITotals: Equatable, Sendable {
    var lineSubtotal: Decimal
    var invoiceDiscount: Decimal
    var subtotal: Decimal
    var tax: Decimal
    var taxableBase: Decimal
    var shipping: Decimal
    var total: Decimal
    var paid: Decimal
    var deposit: Decimal
    var balanceDue: Decimal

    static let zero = InvoiceTLITotals(
        lineSubtotal: 0, invoiceDiscount: 0, subtotal: 0, tax: 0, taxableBase: 0,
        shipping: 0, total: 0, paid: 0, deposit: 0, balanceDue: 0
    )
}

extension Decimal {
    func tliRounded(_ scale: Int = 2) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, .plain)
        return result
    }

    var tliDouble: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }

    var tliFormattedAmount: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        return formatter.string(from: NSDecimalNumber(decimal: self)) ?? "0.00"
    }

    var tliString: String {
        NSDecimalNumber(decimal: self).stringValue
    }

    static func tliParse(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: " ", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.generatesDecimalNumbers = true
        guard let number = formatter.number(from: cleaned) as? NSDecimalNumber else { return nil }
        return number.decimalValue
    }
}
