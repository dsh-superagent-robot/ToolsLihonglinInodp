// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import PDFKit
import MessageUI
import UIKit

struct ClientDetailTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    let clientTLIID: UUID
    @State private var showingTLIEdit = false
    @State private var showingTLIStatement = false
    @State private var editedTLIClient: ClientTLIRecord?

    private var clientTLI: ClientTLIRecord? {
        editedTLIClient ?? workspaceTLI.currentTLISnapshot?.clientTLI(clientTLIID)
    }

    private var documentsTLI: [RecordsTLIRecord] {
        workspaceTLI.documentsTLI
            .filter { $0.client?.id == clientTLIID }
            .sorted { $0.issueDate > $1.issueDate }
    }

    var body: some View {
        Group {
            if clientTLI == nil {
                TLIEmptyStateView(icon: "person.crop.circle.badge.questionmark", title: "客户已不存在")
            } else {
                detailTLIContent
            }
        }
        .navigationTitle("客户详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .sheet(isPresented: $showingTLIStatement) {
            NavigationStack {
                ClientStatementTLIScreen(clientTLIID: clientTLIID)
                    .environmentObject(workspaceTLI)
            }
        }
        .sheet(isPresented: $showingTLIEdit) {
            if let clientTLI {
                NavigationStack {
                    ClientEditTLIScreen(clientTLI: clientTLI, onSavedTLI: { updated in
                        self.editedTLIClient = updated
                    })
                    .environmentObject(workspaceTLI)
                }
            }
        }
    }

    private var detailTLIContent: some View {
        ScrollView {
            VStack(spacing: 14) {
                headerTLICard
                statsTLIRow
                actionsTLIRow
                documentsTLICard
            }
            .padding(16)
        }
        .background(TLITheme.background)
    }

    private var headerTLICard: some View {
        TLICard {
            VStack(alignment: .leading, spacing: 8) {
                if let clientTLI {
                    Text(clientTLI.displayName)
                        .font(.system(size: 21, weight: .bold))
                    if !clientTLI.email.isEmpty {
                        Label(clientTLI.email, systemImage: "envelope")
                    }
                    if !clientTLI.phone.isEmpty {
                        Label(clientTLI.phone, systemImage: "phone")
                    }
                    if !clientTLI.mobile.isEmpty {
                        Label(clientTLI.mobile, systemImage: "iphone")
                    }
                    if !clientTLI.addressSummary.isEmpty {
                        Label(clientTLI.addressSummary, systemImage: "mappin.and.ellipse")
                    }
                    Text("合作始于 \(TLIDateFormat.string(clientTLI.createdAt, style: workspaceTLI.activeTLISettings.dateStyle))")
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.secondaryText)
                }
            }
            .font(.system(size: 13))
            .foregroundStyle(TLITheme.text)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var statsTLIRow: some View {
        HStack(spacing: 12) {
            statTLICard(
                title: "累计开票",
                value: TLIMoney.string(
                    workspaceTLI.currentTLISnapshot?.totalTLIBilled(clientID: clientTLIID) ?? 0,
                    code: workspaceTLI.activeTLISettings.currencyCode
                )
            )
            statTLICard(title: "发票数量", value: "\(documentsTLI.count)")
        }
    }

    private var actionsTLIRow: some View {
        HStack(spacing: 12) {
            Button {
                showingTLIStatement = true
            } label: {
                Label("生成对账单", systemImage: "doc.text.magnifyingglass")
            }
            .buttonStyle(TLISecondaryButtonStyle())

            Button {
                showingTLIEdit = true
            } label: {
                Label("编辑", systemImage: "pencil")
            }
            .buttonStyle(TLISecondaryButtonStyle())
            Spacer()
        }
    }

    private var documentsTLICard: some View {
        TLICard {
            VStack(spacing: 0) {
                HStack {
                    Text("发票与估价")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    Spacer()
                }
                .padding(14)
                if documentsTLI.isEmpty {
                    TLIEmptyStateView(icon: "doc.text", title: "还没有相关单据", detail: "为该客户创建发票后会显示在这里。")
                } else {
                    ForEach(documentsTLI) { document in
                        NavigationLink {
                            EditorTLIScreen(documentIDTLI: document.id)
                        } label: {
                            documentTLIRow(document)
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 14)
                    }
                }
            }
        }
    }

    private func documentTLIRow(_ document: RecordsTLIRecord) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("\(document.number) · \(document.kind.documentTitle)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(TLITheme.text)
                Text(TLIDateFormat.string(document.issueDate, style: workspaceTLI.activeTLISettings.dateStyle))
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.secondaryText)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(TLIMoney.string(document.totalsForDisplay.total, code: document.currencyCode))
                    .font(.system(size: 13, weight: .semibold))
                Text(document.displayStatus)
                    .font(.system(size: 10))
                    .foregroundStyle(document.isPaid ? TLITheme.success : TLITheme.secondaryText)
            }
            TLIRowChevron()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func statTLICard(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(TLITheme.text)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TLITheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

enum StatementTLIFilter: String, CaseIterable {
    case all, outstanding, paid

    var displayName: String {
        switch self {
        case .all: "全部发票"
        case .outstanding: "未结清"
        case .paid: "已付款"
        }
    }
}

struct ClientStatementTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI
    let clientTLIID: UUID

    @State private var filterTLI: StatementTLIFilter = .all
    @State private var useDateRangeTLI = false
    @State private var fromTLI = Calendar.current.date(byAdding: .month, value: -1, to: Date()) ?? Date()
    @State private var toTLI = Date()
    @State private var showingTLIShare = false
    @State private var sharingTLIURL: URL?
    @State private var showingTLIMail = false
    @State private var errorTLIMessage: String?
    @State private var pdfTLIData: Data?

    private var clientTLI: ClientTLIRecord? {
        workspaceTLI.currentTLISnapshot?.clientTLI(clientTLIID)
    }

    private var owingTotalTLI: Decimal {
        documentsTLI.reduce(Decimal.zero) { $0 + $1.totalsForDisplay.balanceDue }
    }

    private var documentsTLI: [RecordsTLIRecord] {
        var list = workspaceTLI.documentsTLI.filter { $0.client?.id == clientTLIID && $0.kind == .invoice }
        switch filterTLI {
        case .all:
            break
        case .outstanding:
            list = list.filter { $0.totalsForDisplay.balanceDue > 0.005 }
        case .paid:
            list = list.filter { $0.totalsForDisplay.balanceDue <= 0.005 }
        }
        if useDateRangeTLI {
            let calendar = Calendar.current
            let start = calendar.startOfDay(for: fromTLI)
            let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: toTLI)) ?? toTLI
            list = list.filter { $0.issueDate >= start && $0.issueDate < end }
        }
        return list.sorted { $0.issueDate < $1.issueDate }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    ForEach(StatementTLIFilter.allCases, id: \.self) { filter in
                        Button {
                            filterTLI = filter
                        } label: {
                            Text(filter.displayName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(filterTLI == filter ? .white : TLITheme.text)
                                .padding(.horizontal, 12)
                                .frame(height: 32)
                                .background(filterTLI == filter ? TLITheme.brand : TLITheme.card)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                }

                Button {
                    useDateRangeTLI.toggle()
                } label: {
                    HStack {
                        Image(systemName: useDateRangeTLI ? "checkmark.square.fill" : "square")
                            .foregroundStyle(useDateRangeTLI ? TLITheme.brand : TLITheme.placeholderText)
                        Text("按日期范围筛选")
                            .font(.system(size: 13))
                            .foregroundStyle(TLITheme.text)
                        Spacer()
                    }
                    .padding(.horizontal, 4)
                }
                .buttonStyle(.plain)
                if useDateRangeTLI {
                    HStack {
                        DatePicker("起始", selection: $fromTLI, displayedComponents: .date)
                            .labelsHidden()
                        Text("至")
                            .foregroundStyle(TLITheme.secondaryText)
                        DatePicker("结束", selection: $toTLI, displayedComponents: .date)
                            .labelsHidden()
                        Spacer()
                    }
                    .padding(12)
                    .background(TLITheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                TLICard {
                    VStack(spacing: 0) {
                        HStack {
                            Text("发票").font(.system(size: 12, weight: .semibold))
                            Spacer()
                            Text("尚欠").font(.system(size: 12, weight: .semibold))
                        }
                        .padding(14)
                        .background(TLITheme.softBackground)
                        if documentsTLI.isEmpty {
                            TLIEmptyStateView(icon: "doc.text", title: "没有符合条件的发票")
                        } else {
                            ForEach(documentsTLI) { document in
                                let totals = document.totalsForDisplay
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(document.number) · \(TLIDateFormat.string(document.issueDate, style: workspaceTLI.activeTLISettings.dateStyle))")
                                            .font(.system(size: 12, weight: .medium))
                                        Text(TLIMoney.string(totals.total, code: document.currencyCode))
                                            .font(.system(size: 11))
                                            .foregroundStyle(TLITheme.secondaryText)
                                    }
                                    Spacer()
                                    Text(TLIMoney.string(totals.balanceDue, code: document.currencyCode))
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(totals.balanceDue > 0 ? TLITheme.danger : TLITheme.success)
                                }
                                .padding(14)
                                Divider().padding(.leading, 14)
                            }
                        }
                        HStack {
                            Text("合计尚欠")
                                .font(.system(size: 13, weight: .semibold))
                            Spacer()
                            Text(TLIMoney.string(owingTotalTLI, code: workspaceTLI.activeTLISettings.currencyCode))
                                .font(.system(size: 15, weight: .bold))
                        }
                        .padding(14)
                    }
                }

                HStack(spacing: 12) {
                    Button("分享 PDF") { generateTLI(share: true) }
                        .buttonStyle(TLISecondaryButtonStyle())
                    Button("打印") { generateTLI(print: true) }
                        .buttonStyle(TLISecondaryButtonStyle())
                    Button("邮件发送") { generateTLI(mail: true) }
                        .buttonStyle(TLISecondaryButtonStyle())
                }

                if let errorTLIMessage {
                    TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                }
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle("客户对账单")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("关闭") { dismissTLI() }
            }
        }
        .sheet(isPresented: $showingTLIShare) {
            if let sharingTLIURL {
                TLIActivityView(activityTLIItems: [sharingTLIURL])
            }
        }
        .sheet(isPresented: $showingTLIMail) {
            if let pdfTLIData {
                TLIMailComposeView(
                    recipientsTLI: [clientTLI?.email ?? ""].filter { !$0.isEmpty },
                    subjectTLI: "对账单 \(clientTLI?.displayName ?? "")",
                    bodyTLI: "您好，\n\n随附是您的对账单，请查收。\n\n谢谢！",
                    attachmentTLI: pdfTLIData,
                    filenameTLI: "statement-\(clientTLIID.uuidString.prefix(8)).pdf"
                )
            }
        }
    }

    private func generateTLI(share: Bool = false, print printTLI: Bool = false, mail: Bool = false) {
        guard let clientTLI else {
            errorTLIMessage = "客户已不存在"
            return
        }
        guard let data = StatementTLIPDFRenderer.renderTLI(
            clientTLI: clientTLI,
            documentsTLI: documentsTLI,
            settingsTLI: workspaceTLI.activeTLISettings,
            filterTLI: filterTLI
        ) else {
            errorTLIMessage = "生成对账单失败"
            return
        }
        pdfTLIData = data
        if printTLI {
            TLIPrintController.printTLI(data: data, jobName: "Statement-\(clientTLI.displayName).pdf")
        } else if mail {
            guard !(clientTLI.email.isEmpty) else {
                errorTLIMessage = "客户没有邮箱，无法发送对账单。"
                return
            }
            guard MFMailComposeViewController.canSendMail() else {
                errorTLIMessage = "设备未配置系统邮件账户，请使用分享或打印。"
                return
            }
            showingTLIMail = true
        } else if share {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("对账单-\(clientTLI.displayName).pdf")
            do {
                try data.write(to: url, options: .atomic)
                sharingTLIURL = url
                showingTLIShare = true
            } catch {
                errorTLIMessage = "生成对账单失败"
            }
        }
    }
}

enum StatementTLIPDFRenderer {
    @MainActor
    static func renderTLI(
        clientTLI: ClientTLIRecord,
        documentsTLI: [RecordsTLIRecord],
        settingsTLI: SettingsTLIValue,
        filterTLI: StatementTLIFilter
    ) -> Data? {
        let pageSize = CGSize(width: 595.2, height: 841.8)
        let margin: CGFloat = 40
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: "对账单 \(clientTLI.displayName)"]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize), format: format)
        return renderer.pdfData { context in
            context.beginPage()
            var y = margin
            let business = settingsTLI.businessName.isEmpty ? "你的业务名称" : settingsTLI.businessName
            (business as NSString).draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 16, weight: .bold),
                    .foregroundColor: UIColor(white: 0.15, alpha: 1)
                ]
            )
            ("客户对账单" as NSString).draw(
                at: CGPoint(x: pageSize.width - margin - 110, y: y),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 18, weight: .bold),
                    .foregroundColor: UIColor(tliHex: settingsTLI.accentColorHex)
                ]
            )
            y += 30
            ("客户：\(clientTLI.displayName)" as NSString).draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 10), .foregroundColor: UIColor(white: 0.3, alpha: 1)]
            )
            ("生成日期：\(TLIDateFormat.string(Date(), style: settingsTLI.dateStyle))" as NSString).draw(
                at: CGPoint(x: pageSize.width - margin - 150, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor(white: 0.4, alpha: 1)]
            )
            y += 24
            ("筛选：\(filterTLI.displayName)" as NSString).draw(
                at: CGPoint(x: margin, y: y),
                withAttributes: [.font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor(white: 0.45, alpha: 1)]
            )
            y += 22

            let headerRect = CGRect(x: margin, y: y, width: pageSize.width - margin * 2, height: 22)
            UIColor(tliHex: settingsTLI.accentColorHex).withAlphaComponent(0.10).setFill()
            UIRectFill(headerRect)
            ("发票" as NSString).draw(at: CGPoint(x: margin + 8, y: y + 7), withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .semibold)])
            ("日期" as NSString).draw(at: CGPoint(x: 220, y: y + 7), withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .semibold)])
            ("到期日" as NSString).draw(at: CGPoint(x: 320, y: y + 7), withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .semibold)])
            ("已开票" as NSString).draw(at: CGPoint(x: 410, y: y + 7), withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .semibold)])
            ("尚欠" as NSString).draw(at: CGPoint(x: pageSize.width - margin - 55, y: y + 7), withAttributes: [.font: UIFont.systemFont(ofSize: 9, weight: .semibold)])
            y += 30

            var owingTotal: Decimal = 0
            for document in documentsTLI {
                if y > pageSize.height - 120 { break }
                let totals = EditTLIRules.totalsTLI(for: document)
                owingTotal += totals.balanceDue
                (document.number as NSString).draw(at: CGPoint(x: margin + 8, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 9)])
                (TLIDateFormat.string(document.issueDate, style: settingsTLI.dateStyle) as NSString).draw(at: CGPoint(x: 220, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 9)])
                (TLIDateFormat.string(document.dueDate, style: settingsTLI.dateStyle) as NSString).draw(at: CGPoint(x: 320, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 9)])
                (TLIMoney.string(totals.total, code: document.currencyCode) as NSString).draw(at: CGPoint(x: 410, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 9)])
                let owing = TLIMoney.string(totals.balanceDue, code: document.currencyCode) as NSString
                let owingSize = owing.size(withAttributes: [.font: UIFont.systemFont(ofSize: 9)])
                owing.draw(at: CGPoint(x: pageSize.width - margin - owingSize.width, y: y), withAttributes: [.font: UIFont.systemFont(ofSize: 9)])
                y += 20
                UIColor(white: 0.9, alpha: 1).setFill()
                UIRectFill(CGRect(x: margin, y: y - 5, width: pageSize.width - margin * 2, height: 0.5))
            }

            y += 8
            ("合计尚欠：\(TLIMoney.string(owingTotal, code: settingsTLI.currencyCode))" as NSString).draw(
                at: CGPoint(x: pageSize.width - margin - 180, y: y),
                withAttributes: [
                    .font: UIFont.systemFont(ofSize: 12, weight: .bold),
                    .foregroundColor: UIColor(white: 0.15, alpha: 1)
                ]
            )

            let footer = "第 1 页 / 共 1 页" as NSString
            let footerAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 8),
                .foregroundColor: UIColor(white: 0.55, alpha: 1)
            ]
            let size = footer.size(withAttributes: footerAttributes)
            footer.draw(at: CGPoint(x: pageSize.width - margin - size.width, y: pageSize.height - margin), withAttributes: footerAttributes)
        }
    }
}
