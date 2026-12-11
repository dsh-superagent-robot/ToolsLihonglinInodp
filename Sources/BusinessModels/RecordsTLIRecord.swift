// Architecture: PortsAndAdapters
// Layer: Domain
import Foundation

enum InvoiceTLIKind: String, Codable, CaseIterable, Sendable {
    case invoice
    case estimate

    var displayName: String {
        switch self {
        case .invoice: "发票"
        case .estimate: "估价"
        }
    }

    var numberPrefix: String {
        switch self {
        case .invoice: "INV"
        case .estimate: "EST"
        }
    }

    var documentTitle: String {
        switch self {
        case .invoice: "发票"
        case .estimate: "估价单"
        }
    }
}

enum InvoiceTLIStatus: String, Codable, CaseIterable, Sendable {
    case draft, sending, sent, delivered, opened, viewed, reminded, dropped, failedToSend
    case signed, versionSaved, versionRestored, emailLimitReached

    var displayName: String? {
        switch self {
        case .draft: "草稿"
        case .sending: "发送中"
        case .sent: "已发送"
        case .delivered: "已送达"
        case .opened: "已打开"
        case .viewed: "已查看"
        case .reminded: "已提醒"
        case .dropped: "投递失败"
        case .failedToSend: "发送失败"
        case .signed, .versionSaved, .versionRestored, .emailLimitReached: nil
        }
    }
}

enum EstimateTLIStatus: String, Codable, Sendable {
    case open, closed

    var displayName: String {
        switch self {
        case .open: "进行中"
        case .closed: "已转发票"
        }
    }
}

enum PaymentTLIMethod: String, Codable, CaseIterable, Sendable {
    case cash, cheque, bank, creditCard, paypal, other

    var displayName: String {
        switch self {
        case .cash: "现金"
        case .cheque: "支票"
        case .bank: "银行转账"
        case .creditCard: "信用卡"
        case .paypal: "PayPal"
        case .other: "其他"
        }
    }
}

enum PaymentTLITermsKind: String, Codable, Sendable {
    case onReceipt, dueToday, nextDay, fixed, custom
}

struct PaymentTLITerms: Codable, Equatable, Hashable, Sendable {
    var kind: PaymentTLITermsKind
    var days: Int

    static let onReceipt = PaymentTLITerms(kind: .onReceipt, days: 0)
    static let dueToday = PaymentTLITerms(kind: .dueToday, days: 0)
    static let nextDay = PaymentTLITerms(kind: .nextDay, days: 1)

    static let fixedDayOptions: [Int] = [1, 2, 3, 4, 5, 6, 7, 10, 14, 21, 30, 45, 60, 90, 120, 180, 365]

    var label: String {
        switch kind {
        case .onReceipt: "收到即付"
        case .dueToday: "今日到期"
        case .nextDay: "次日到期"
        case .fixed: "\(days) 天"
        case .custom: days > 0 ? "自定义（\(days) 天）" : "自定义"
        }
    }

    var effectiveDays: Int {
        switch kind {
        case .onReceipt, .dueToday: 0
        case .nextDay: 1
        case .fixed, .custom: days
        }
    }
}

enum DiscountTLIType: String, Codable, CaseIterable, Sendable {
    case none, perItem, percentage, flatAmount

    var displayName: String {
        switch self {
        case .none: "无折扣"
        case .perItem: "单项折扣"
        case .percentage: "百分比"
        case .flatAmount: "固定金额"
        }
    }
}

enum TaxTLIScope: String, Codable, CaseIterable, Sendable {
    case none, perItem, onTotal, deducted

    var displayName: String {
        switch self {
        case .none: "不计税"
        case .perItem: "按行项目"
        case .onTotal: "按总额"
        case .deducted: "从总额扣除"
        }
    }
}

struct LineItemTLIValue: Codable, Equatable, Identifiable, Hashable, Sendable {
    let id: UUID
    var code: String
    var description: String
    var additionalDetails: String
    var quantity: Decimal
    var rate: Decimal
    var discountType: DiscountTLIType
    var discountAmount: Decimal
    var taxRate: Decimal
    var taxable: Bool
    var inclusive: Bool
    var unitType: String
    var total: Decimal

    init(
        id: UUID = UUID(),
        code: String = "",
        description: String = "",
        additionalDetails: String = "",
        quantity: Decimal = 1,
        rate: Decimal = 0,
        discountType: DiscountTLIType = .none,
        discountAmount: Decimal = 0,
        taxRate: Decimal = 0,
        taxable: Bool = false,
        inclusive: Bool = false,
        unitType: String = "件",
        total: Decimal = 0
    ) {
        self.id = id
        self.code = code
        self.description = description
        self.additionalDetails = additionalDetails
        self.quantity = quantity
        self.rate = rate
        self.discountType = discountType
        self.discountAmount = discountAmount
        self.taxRate = taxRate
        self.taxable = taxable
        self.inclusive = inclusive
        self.unitType = unitType
        self.total = total
    }

    var grossAmount: Decimal {
        (quantity * rate).tliRounded()
    }

    var discountAmountValue: Decimal {
        let raw: Decimal
        switch discountType {
        case .none:
            raw = 0
        case .perItem, .flatAmount:
            raw = discountAmount
        case .percentage:
            raw = grossAmount * discountAmount / 100
        }
        return max(0, min(grossAmount, raw.tliRounded()))
    }

    var netAmount: Decimal {
        max(0, grossAmount - discountAmountValue)
    }

    var taxAmount: Decimal {
        guard taxable, taxRate > 0 else { return 0 }
        if inclusive {
            let divisor = 1 + taxRate / 100
            return (netAmount - (netAmount / divisor).tliRounded()).tliRounded()
        }
        return (netAmount * taxRate / 100).tliRounded()
    }

    var totalAmount: Decimal {
        inclusive ? netAmount : (netAmount + taxAmount).tliRounded()
    }
}

struct PaymentTLIRecord: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var amount: Decimal
    var date: Date
    var method: PaymentTLIMethod

    init(id: UUID = UUID(), amount: Decimal, date: Date = Date(), method: PaymentTLIMethod = .cash) {
        self.id = id
        self.amount = amount
        self.date = date
        self.method = method
    }
}

enum PhotoTLIUploadState: String, Codable, Sendable {
    case localOnly, uploading, uploaded, failed

    var displayName: String {
        switch self {
        case .localOnly: "仅本机"
        case .uploading: "上传中"
        case .uploaded: "已上传"
        case .failed: "上传失败"
        }
    }
}

struct PhotoTLIAttachment: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var imageData: Data
    var remoteURL: String?
    var description: String
    var additionalDetails: String
    var uploadState: PhotoTLIUploadState
    var createdAt: Date

    init(
        id: UUID = UUID(),
        imageData: Data,
        remoteURL: String? = nil,
        description: String = "",
        additionalDetails: String = "",
        uploadState: PhotoTLIUploadState = .localOnly,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.imageData = imageData
        self.remoteURL = remoteURL
        self.description = description
        self.additionalDetails = additionalDetails
        self.uploadState = uploadState
        self.createdAt = createdAt
    }
}

enum DocumentTLIEventKind: String, Codable, Sendable {
    case created, updated, sent, paid, unpaid, duplicated, converted, pdfGenerated, reminderPrepared

    var displayName: String {
        switch self {
        case .created: "创建"
        case .updated: "更新"
        case .sent: "发送"
        case .paid: "标记已付"
        case .unpaid: "撤销已付"
        case .duplicated: "复制"
        case .converted: "转为发票"
        case .pdfGenerated: "生成 PDF"
        case .reminderPrepared: "准备催款提醒"
        }
    }
}

struct DocumentTLIEvent: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var kind: DocumentTLIEventKind
    var date: Date
    var detail: String

    init(id: UUID = UUID(), kind: DocumentTLIEventKind, date: Date = Date(), detail: String = "") {
        self.id = id
        self.kind = kind
        self.date = date
        self.detail = detail
    }
}

struct RecordsTLIRecord: Codable, Equatable, Identifiable, Sendable {
    var id: UUID
    var kind: InvoiceTLIKind
    var number: String
    var client: ClientTLIRecord?
    var issueDate: Date
    var dueDate: Date
    var terms: PaymentTLITerms
    var poNumber: String
    var currencyCode: String
    var items: [LineItemTLIValue]
    var invoiceDiscountType: DiscountTLIType
    var invoiceDiscountAmount: Decimal
    var taxScope: TaxTLIScope
    var taxRate: Decimal
    var taxInclusive: Bool
    var showQuantityRate: Bool
    var shippingAmount: Decimal
    var shippingDate: Date?
    var carrier: String
    var trackingNumber: String
    var fob: String
    var depositAmount: Decimal
    var payments: [PaymentTLIRecord]
    var notes: String
    var paymentInstructions: String
    var paypalEmail: String
    var checkPayableTo: String
    var bankAccount: String
    var otherPayment: String
    var photos: [PhotoTLIAttachment]
    var signaturePNG: Data?
    var signedDate: Date?
    var status: InvoiceTLIStatus
    var estimateStatus: EstimateTLIStatus
    var convertedDocumentID: UUID?
    var events: [DocumentTLIEvent]
    var subject: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        kind: InvoiceTLIKind,
        number: String,
        client: ClientTLIRecord? = nil,
        issueDate: Date = Date(),
        dueDate: Date = Date().addingTimeInterval(86400 * 14),
        terms: PaymentTLITerms = PaymentTLITerms(kind: .fixed, days: 14),
        poNumber: String = "",
        currencyCode: String = "USD",
        items: [LineItemTLIValue] = [],
        invoiceDiscountType: DiscountTLIType = .none,
        invoiceDiscountAmount: Decimal = 0,
        taxScope: TaxTLIScope = .none,
        taxRate: Decimal = 0,
        taxInclusive: Bool = false,
        showQuantityRate: Bool = true,
        shippingAmount: Decimal = 0,
        shippingDate: Date? = nil,
        carrier: String = "",
        trackingNumber: String = "",
        fob: String = "",
        depositAmount: Decimal = 0,
        payments: [PaymentTLIRecord] = [],
        notes: String = "",
        paymentInstructions: String = "",
        paypalEmail: String = "",
        checkPayableTo: String = "",
        bankAccount: String = "",
        otherPayment: String = "",
        photos: [PhotoTLIAttachment] = [],
        signaturePNG: Data? = nil,
        signedDate: Date? = nil,
        status: InvoiceTLIStatus = .draft,
        estimateStatus: EstimateTLIStatus = .open,
        convertedDocumentID: UUID? = nil,
        events: [DocumentTLIEvent] = [],
        subject: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.kind = kind
        self.number = number
        self.client = client
        self.issueDate = issueDate
        self.dueDate = dueDate
        self.terms = terms
        self.poNumber = poNumber
        self.currencyCode = currencyCode
        self.items = items
        self.invoiceDiscountType = invoiceDiscountType
        self.invoiceDiscountAmount = invoiceDiscountAmount
        self.taxScope = taxScope
        self.taxRate = taxRate
        self.taxInclusive = taxInclusive
        self.showQuantityRate = showQuantityRate
        self.shippingAmount = shippingAmount
        self.shippingDate = shippingDate
        self.carrier = carrier
        self.trackingNumber = trackingNumber
        self.fob = fob
        self.depositAmount = depositAmount
        self.payments = payments
        self.notes = notes
        self.paymentInstructions = paymentInstructions
        self.paypalEmail = paypalEmail
        self.checkPayableTo = checkPayableTo
        self.bankAccount = bankAccount
        self.otherPayment = otherPayment
        self.photos = photos
        self.signaturePNG = signaturePNG
        self.signedDate = signedDate
        self.status = status
        self.estimateStatus = estimateStatus
        self.convertedDocumentID = convertedDocumentID
        self.events = events
        self.subject = subject
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var isEstimate: Bool { kind == .estimate }

    var paidAmount: Decimal {
        payments.reduce(Decimal.zero) { $0 + $1.amount }.tliRounded()
    }

    var isPaid: Bool {
        let totals = EditTLIRules.totalsTLI(for: self)
        return totals.total > 0 && totals.balanceDue <= 0.005
    }

    var displayStatus: String {
        if kind == .estimate { return estimateStatus.displayName }
        if isPaid { return "已付" }
        if totalsForDisplay.balanceDue > 0, dueDate < Calendar.current.startOfDay(for: Date()) { return "逾期" }
        return status.displayName ?? "草稿"
    }

    var totalsForDisplay: InvoiceTLITotals {
        EditTLIRules.totalsTLI(for: self)
    }
}
