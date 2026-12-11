// Architecture: PortsAndAdapters
// Layer: Presentation
import UIKit

@MainActor
enum InvoicePDFTLIRenderer {
    static let pageSize = CGSize(width: 595.2, height: 841.8)
    static let margin: CGFloat = 40

    static func renderTLIPDF(_ document: RecordsTLIRecord, settings: SettingsTLIValue) -> Data? {
        let totals = EditTLIRules.totalsTLI(for: document)
        let itemsPerPage = 14
        let chunks = stride(from: 0, to: max(document.items.count, 1), by: itemsPerPage).map { start in
            Array(document.items.dropFirst(start).prefix(itemsPerPage))
        }
        let finalChunkCount = chunks.last?.count ?? 0
        let needsDetailsPage = finalChunkCount > 6
        let pageCount = chunks.count + (needsDetailsPage ? 1 : 0)

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "\(document.kind.documentTitle) \(document.number)",
            kCGPDFContextAuthor as String: settings.businessName.isEmpty ? "尺界" : settings.businessName,
            kCGPDFContextCreator as String: "尺界"
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize), format: format)

        return renderer.pdfData { context in
            for (index, chunk) in chunks.enumerated() {
                context.beginPage()
                var y = drawTLIHeader(
                    document: document,
                    settings: settings,
                    pageIndex: index,
                    pageCount: pageCount
                )
                y = drawTLITableHeader(document: document, settings: settings, startY: y)
                y = drawTLIItems(chunk, document: document, settings: settings, startY: y)
                if index == chunks.count - 1, !needsDetailsPage {
                    _ = drawTLIDetails(
                        document: document,
                        settings: settings,
                        totals: totals,
                        startY: y,
                        pageIndex: pageCount - 1,
                        pageCount: pageCount
                    )
                } else {
                    drawTLIPageFooter(pageIndex: index, pageCount: pageCount, document: document)
                }
            }
            if needsDetailsPage {
                context.beginPage()
                let y = drawTLIHeader(
                    document: document,
                    settings: settings,
                    pageIndex: pageCount - 1,
                    pageCount: pageCount
                )
                _ = drawTLIDetails(
                    document: document,
                    settings: settings,
                    totals: totals,
                    startY: y,
                    pageIndex: pageCount - 1,
                    pageCount: pageCount
                )
            }
        }
    }

    private static func drawTLIHeader(
        document: RecordsTLIRecord,
        settings: SettingsTLIValue,
        pageIndex: Int,
        pageCount: Int
    ) -> CGFloat {
        let brand = UIColor(tliHex: settings.accentColorHex)
        var y = margin

        if let logoData = settings.logoData, let logo = UIImage(data: logoData) {
            let logoRect = CGRect(x: margin, y: y, width: 46, height: 46)
            logo.draw(in: logoRect)
            y += 52
        }

        let businessName = settings.businessName.isEmpty ? "你的业务名称" : settings.businessName
        (businessName as NSString).draw(
            in: CGRect(x: margin, y: y, width: 330, height: 24),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 17, weight: .bold),
                .foregroundColor: UIColor(white: 0.15, alpha: 1)
            ]
        )
        y += 22

        let contactLines = [
            settings.businessEmail,
            settings.businessPhone,
            settings.businessWebsite,
            settings.address1,
            settings.address2,
            settings.address3
        ].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        if !contactLines.isEmpty {
            let contact = contactLines.joined(separator: "  ·  ") as NSString
            contact.draw(
                in: CGRect(x: margin, y: y, width: 330, height: 30),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.5),
                    .foregroundColor: UIColor(white: 0.42, alpha: 1)
                ]
            )
            y += 18
        }

        let title = document.kind == .invoice ? "发票" : "估价单"
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 26, weight: .heavy),
            .foregroundColor: settings.invoiceTemplate == .minimal ? UIColor.black : brand
        ]
        let titleSize = (title as NSString).size(withAttributes: titleAttributes)
        (title as NSString).draw(
            at: CGPoint(x: pageSize.width - margin - titleSize.width, y: margin),
            withAttributes: titleAttributes
        )

        let numberText = document.number as NSString
        let numberAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11, weight: .medium),
            .foregroundColor: UIColor(white: 0.3, alpha: 1)
        ]
        let numberSize = numberText.size(withAttributes: numberAttributes)
        numberText.draw(
            at: CGPoint(x: pageSize.width - margin - numberSize.width, y: margin + 32),
            withAttributes: numberAttributes
        )

        let dateStyle = settings.dateStyle
        let infoX = pageSize.width - margin - 180
        var infoY = margin + 56
        let infoLines: [(String, String)] = [
            ("发票日期", TLIDateFormat.string(document.issueDate, style: dateStyle)),
            ("到期日", TLIDateFormat.string(document.dueDate, style: dateStyle)),
            ("付款条款", document.terms.label)
        ] + (document.poNumber.isEmpty ? [] : [("PO 号", document.poNumber)])

        for (label, value) in infoLines {
            let line = "\(label)  \(value)" as NSString
            line.draw(
                in: CGRect(x: infoX, y: infoY, width: 180, height: 14),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.5),
                    .foregroundColor: UIColor(white: 0.35, alpha: 1)
                ]
            )
            infoY += 13
        }

        y = max(y + 12, margin + 86)
        brand.setFill()
        let lineHeight: CGFloat = settings.invoiceTemplate == .modern ? 3 : 1.2
        UIRectFill(CGRect(x: margin, y: y, width: pageSize.width - margin * 2, height: lineHeight))
        y += 16

        let clientHeader = "账单寄送至" as NSString
        clientHeader.draw(
            in: CGRect(x: margin, y: y, width: 250, height: 14),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 8, weight: .semibold),
                .foregroundColor: UIColor(white: 0.45, alpha: 1)
            ]
        )
        y += 13

        let clientName = (document.client?.displayName ?? "未选择客户") as NSString
        clientName.draw(
            in: CGRect(x: margin, y: y, width: 260, height: 20),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 12, weight: .semibold),
                .foregroundColor: UIColor(white: 0.15, alpha: 1)
            ]
        )
        y += 16

        let clientLines = [
            document.client?.contact,
            document.client?.email,
            document.client?.phone,
            document.client?.address1,
            document.client?.address2,
            document.client?.address3
        ].compactMap { $0 }.filter { !$0.isEmpty }

        if !clientLines.isEmpty {
            (clientLines.joined(separator: "  ·  ") as NSString).draw(
                in: CGRect(x: margin, y: y, width: 330, height: 24),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.5),
                    .foregroundColor: UIColor(white: 0.4, alpha: 1)
                ]
            )
            y += 16
        }
        y += 8
        return y
    }

    private static func drawTLITableHeader(
        document: RecordsTLIRecord,
        settings: SettingsTLIValue,
        startY: CGFloat
    ) -> CGFloat {
        let brand = UIColor(tliHex: settings.accentColorHex)
        let rowRect = CGRect(x: margin, y: startY, width: pageSize.width - margin * 2, height: 22)
        brand.withAlphaComponent(0.10).setFill()
        UIRectFill(rowRect)

        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 8, weight: .semibold),
            .foregroundColor: UIColor(white: 0.25, alpha: 1)
        ]
        ("描述" as NSString).draw(at: CGPoint(x: margin + 8, y: startY + 7), withAttributes: attributes)
        if document.showQuantityRate {
            ("数量" as NSString).draw(at: CGPoint(x: 318, y: startY + 7), withAttributes: attributes)
            (settings.label("rate") as NSString).draw(at: CGPoint(x: 375, y: startY + 7), withAttributes: attributes)
        }
        (settings.label("amount") as NSString).draw(at: CGPoint(x: pageSize.width - margin - 70, y: startY + 7), withAttributes: attributes)
        return startY + 28
    }

    private static func drawTLIItems(
        _ items: [LineItemTLIValue],
        document: RecordsTLIRecord,
        settings: SettingsTLIValue,
        startY: CGFloat
    ) -> CGFloat {
        var y = startY
        let rowAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9),
            .foregroundColor: UIColor(white: 0.2, alpha: 1)
        ]
        let secondaryAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 8),
            .foregroundColor: UIColor(white: 0.45, alpha: 1)
        ]
        for item in items {
            if y > pageSize.height - 150 { break }
            let description = item.description + (item.taxable ? "" : " *")
            (description as NSString).draw(
                in: CGRect(x: margin + 8, y: y + 3, width: document.showQuantityRate ? 260 : 380, height: 14),
                withAttributes: rowAttributes
            )
            if !item.code.isEmpty {
                (item.code as NSString).draw(
                    in: CGRect(x: margin + 8, y: y + 16, width: 220, height: 11),
                    withAttributes: secondaryAttributes
                )
            }
            if document.showQuantityRate {
                (item.quantity.tliString as NSString).draw(
                    in: CGRect(x: 318, y: y + 3, width: 45, height: 14),
                    withAttributes: rowAttributes
                )
                (TLIMoney.string(item.rate, code: document.currencyCode) as NSString).draw(
                    in: CGRect(x: 370, y: y + 3, width: 80, height: 14),
                    withAttributes: rowAttributes
                )
            }
            (TLIMoney.string(item.totalAmount, code: document.currencyCode) as NSString).draw(
                in: CGRect(x: pageSize.width - margin - 100, y: y + 3, width: 92, height: 14),
                withAttributes: rowAttributes
            )
            y += item.code.isEmpty ? 24 : 34
            UIColor(white: 0.9, alpha: 1).setFill()
            UIRectFill(CGRect(x: margin, y: y - 2, width: pageSize.width - margin * 2, height: 0.5))
        }
        return y + 6
    }

    private static func drawTLIDetails(
        document: RecordsTLIRecord,
        settings: SettingsTLIValue,
        totals: InvoiceTLITotals,
        startY: CGFloat,
        pageIndex: Int,
        pageCount: Int
    ) -> CGFloat {
        var y = startY + 4
        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9),
            .foregroundColor: UIColor(white: 0.35, alpha: 1)
        ]
        let valueAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 9, weight: .medium),
            .foregroundColor: UIColor(white: 0.15, alpha: 1)
        ]
        let totalAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 13, weight: .bold),
            .foregroundColor: UIColor(tliHex: settings.accentColorHex)
        ]

        let x = pageSize.width - margin - 240
        let rows: [(String, Decimal, Bool)] = [
            (settings.label("subtotal"), totals.subtotal, false),
            (settings.label("discount"), totals.invoiceDiscount, totals.invoiceDiscount > 0),
            (settings.label("tax"), totals.tax, totals.tax > 0),
            ("运费", totals.shipping, totals.shipping > 0),
            (settings.label("total"), totals.total, true)
        ].filter { !$2 || true }

        for (label, value, isTotal) in rows {
            if isTotal {
                y += 4
                UIColor(tliHex: settings.accentColorHex).withAlphaComponent(0.06).setFill()
                UIRectFill(CGRect(x: x, y: y - 2, width: 240, height: 22))
            }
            (label as NSString).draw(
                at: CGPoint(x: x, y: y + 3),
                withAttributes: isTotal ? totalAttributes : labelAttributes
            )
            let valueText = TLIMoney.string(value, code: document.currencyCode) as NSString
            let valueSize = valueText.size(withAttributes: isTotal ? totalAttributes : valueAttributes)
            valueText.draw(
                at: CGPoint(x: pageSize.width - margin - valueSize.width, y: y + 3),
                withAttributes: isTotal ? totalAttributes : valueAttributes
            )
            y += isTotal ? 24 : 16
        }

        if totals.paid > 0 {
            ("已付  \(TLIMoney.string(totals.paid, code: document.currencyCode))" as NSString).draw(
                at: CGPoint(x: x, y: y + 2),
                withAttributes: labelAttributes
            )
            y += 15
        }
        if totals.deposit > 0 {
            ("押金  \(TLIMoney.string(totals.deposit, code: document.currencyCode))" as NSString).draw(
                at: CGPoint(x: x, y: y + 2),
                withAttributes: labelAttributes
            )
            y += 15
        }
        ("\(settings.label("balance"))  \(TLIMoney.string(totals.balanceDue, code: document.currencyCode))" as NSString).draw(
            at: CGPoint(x: x, y: y + 2),
            withAttributes: [
                .font: UIFont.systemFont(ofSize: 10, weight: .semibold),
                .foregroundColor: UIColor(white: 0.2, alpha: 1)
            ]
        )
        y += 22

        let detailX = margin
        let detailWidth = pageSize.width - margin * 2

        if !document.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            ("备注" as NSString).draw(
                at: CGPoint(x: detailX, y: y),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8, weight: .semibold),
                    .foregroundColor: UIColor(white: 0.45, alpha: 1)
                ]
            )
            y += 12
            (document.notes as NSString).draw(
                in: CGRect(x: detailX, y: y, width: detailWidth, height: 60),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8.5),
                    .foregroundColor: UIColor(white: 0.3, alpha: 1)
                ]
            )
            y += 44
        }

        let paymentLines = paymentTLILines(document)
        if !paymentLines.isEmpty {
            ("付款信息" as NSString).draw(
                at: CGPoint(x: detailX, y: y),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8, weight: .semibold),
                    .foregroundColor: UIColor(white: 0.45, alpha: 1)
                ]
            )
            y += 12
            for line in paymentLines {
                (line as NSString).draw(
                    in: CGRect(x: detailX, y: y, width: detailWidth, height: 12),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 8),
                        .foregroundColor: UIColor(white: 0.35, alpha: 1)
                    ]
                )
                y += 11
            }
            y += 4
        }

        if let signatureData = document.signaturePNG, let signature = UIImage(data: signatureData) {
            let signatureWidth: CGFloat = 140
            let ratio = signature.size.height / max(signature.size.width, 1)
            signature.draw(in: CGRect(x: detailX, y: y, width: signatureWidth, height: signatureWidth * ratio))
            y += signatureWidth * ratio + 4
            let signedText = document.signedDate.map { "签署于 \(TLIDateFormat.string($0, style: settings.dateStyle))" } ?? "已签名"
            (signedText as NSString).draw(
                at: CGPoint(x: detailX, y: y),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 8),
                    .foregroundColor: UIColor(white: 0.45, alpha: 1)
                ]
            )
            y += 14
        }

        let photos = document.photos.prefix(3)
        if !photos.isEmpty {
            var photoX = detailX
            for photo in photos {
                if let image = UIImage(data: photo.imageData) {
                    image.draw(in: CGRect(x: photoX, y: y, width: 48, height: 48))
                    photoX += 56
                }
            }
            y += 52
        }

        if document.items.contains(where: { !$0.taxable }) {
            ("* 表示非应税行项目" as NSString).draw(
                at: CGPoint(x: detailX, y: pageSize.height - margin - 18),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 7.5),
                    .foregroundColor: UIColor(white: 0.5, alpha: 1)
                ]
            )
        }

        drawTLIPageFooter(pageIndex: pageIndex, pageCount: pageCount, document: document)
        return y
    }

    private static func paymentTLILines(_ document: RecordsTLIRecord) -> [String] {
        var lines: [String] = []
        if !document.paymentInstructions.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            lines.append(document.paymentInstructions)
        }
        if !document.paypalEmail.isEmpty { lines.append("PayPal：\(document.paypalEmail)") }
        if !document.checkPayableTo.isEmpty { lines.append("支票抬头：\(document.checkPayableTo)") }
        if !document.bankAccount.isEmpty { lines.append("银行账号：\(document.bankAccount)") }
        if !document.otherPayment.isEmpty { lines.append("其他：\(document.otherPayment)") }
        return lines
    }

    private static func drawTLIPageFooter(pageIndex: Int, pageCount: Int, document: RecordsTLIRecord) {
        let y = pageSize.height - margin + 12
        let footer = "第 \(pageIndex + 1) 页 / 共 \(pageCount) 页" as NSString
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 8),
            .foregroundColor: UIColor(white: 0.55, alpha: 1)
        ]
        let size = footer.size(withAttributes: attributes)
        footer.draw(
            at: CGPoint(x: pageSize.width - margin - size.width, y: y),
            withAttributes: attributes
        )
        let documentLabel = "\(document.kind.documentTitle) \(document.number)" as NSString
        documentLabel.draw(
            at: CGPoint(x: margin, y: y),
            withAttributes: attributes
        )
    }
}
