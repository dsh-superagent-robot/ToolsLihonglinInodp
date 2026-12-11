// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import Charts

struct ReportTLIPeriod: Identifiable {
    let id = UUID()
    let label: String
    let start: Date
    let invoiced: Decimal
    let collected: Decimal
    let expenses: Decimal
}

private enum ReportTLIGranularity: String, CaseIterable {
    case month, year

    var displayName: String {
        switch self {
        case .month: "按月"
        case .year: "按年"
        }
    }
}

struct ReportsTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager
    @Environment(\.dismiss) private var dismissTLI

    @State private var granularityTLI: ReportTLIGranularity = .month
    @State private var showingTLIPaywall = false
    @State private var showingTLIExport = false
    @State private var exportShareItem: ExportShareItem?
    @State private var gateDismissedTLI = false

    private var isMemberTLI: Bool { subscriptionTLI.membershipTLIActive }

    var body: some View {
        Group {
            if !isMemberTLI && !gateDismissedTLI {
                gateTLIView
            } else {
                reportTLIContent
            }
        }
        .background(TLITheme.background)
        .navigationTitle("报表")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingTLIExport = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }
                .disabled(!isMemberTLI)
            }
        }
        .fullScreenCover(isPresented: $showingTLIPaywall) {
            SubscriptionTLIScreen(onCloseTLI: { showingTLIPaywall = false })
                .environmentObject(workspaceTLI)
                .environmentObject(subscriptionTLI)
        }
        .sheet(isPresented: $showingTLIExport) {
            ExportFilterTLIScreen(typeTLI: .invoices) { filter in
                exportTLI(filter)
            }
        }
        .sheet(item: $exportShareItem) { item in
            TLIActivityView(activityTLIItems: [item.urlTLI])
        }
        .task { await subscriptionTLI.refreshTLIMembership() }
    }

    private var gateTLIView: some View {
        VStack(spacing: 16) {
            Spacer()
            ZStack {
                Circle()
                    .fill(TLITheme.brand.opacity(0.10))
                    .frame(width: 120, height: 120)
                Image(systemName: "chart.bar.xaxis")
                    .font(.system(size: 46, weight: .light))
                    .foregroundStyle(TLITheme.brand)
            }
            Text("报表为会员功能")
                .font(.system(size: 22, weight: .bold))
            Text("订阅后可查看每月收入、回款趋势、费用与客户洞察。")
                .font(.system(size: 14))
                .foregroundStyle(TLITheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            Button("解锁订阅") { showingTLIPaywall = true }
                .buttonStyle(TLIPrimaryButtonStyle())
                .padding(.horizontal, 40)
            Button("继续免费") {
                gateDismissedTLI = true
                dismissTLI()
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(TLITheme.secondaryText)
            Spacer()
        }
    }

    private var reportTLIContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("粒度", selection: $granularityTLI) {
                    ForEach(ReportTLIGranularity.allCases, id: \.self) { granularity in
                        Text(granularity.displayName).tag(granularity)
                    }
                }
                .pickerStyle(.segmented)

                summaryTLICards
                revenueTLIChart
                collectionTLIChart
                statusTLIChart
                insightsTLICard
            }
            .padding(16)
            .padding(.bottom, 20)
        }
    }

    private var periodsTLI: [ReportTLIPeriod] {
        let calendar = Calendar.current
        let now = Date()
        let count = granularityTLI == .month ? 6 : 5
        var periods: [ReportTLIPeriod] = []
        for offset in stride(from: count - 1, through: 0, by: -1) {
            let date: Date?
            if granularityTLI == .month {
                date = calendar.date(byAdding: .month, value: -offset, to: now)
            } else {
                date = calendar.date(byAdding: .year, value: -offset, to: now)
            }
            guard let date else { continue }
            let component: Calendar.Component = granularityTLI == .month ? .month : .year
            let interval = calendar.dateInterval(of: component, for: date)
            let start = interval?.start ?? date
            let end = interval?.end ?? date
            let invoices = workspaceTLI.documentsTLI.filter {
                $0.kind == .invoice && $0.issueDate >= start && $0.issueDate < end
            }
            let invoiced = invoices.reduce(Decimal.zero) { $0 + $1.totalsForDisplay.total }
            let collected = invoices.reduce(Decimal.zero) { $0 + $1.paidAmount }
            let expenses = workspaceTLI.expensesTLI
                .filter { $0.date >= start && $0.date < end }
                .reduce(Decimal.zero) { $0 + $1.total }
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_Hans_CN")
            formatter.dateFormat = granularityTLI == .month ? "yyyy年M月" : "yyyy年"
            periods.append(
                ReportTLIPeriod(
                    label: formatter.string(from: date),
                    start: start,
                    invoiced: invoiced,
                    collected: collected,
                    expenses: expenses
                )
            )
        }
        return periods
    }

    private var totalsTLI: (invoiced: Decimal, collected: Decimal, outstanding: Decimal, expenses: Decimal) {
        let invoices = workspaceTLI.documentsTLI.filter { $0.kind == .invoice }
        let invoiced = invoices.reduce(Decimal.zero) { $0 + $1.totalsForDisplay.total }
        let collected = invoices.reduce(Decimal.zero) { $0 + $1.paidAmount }
        let outstanding = invoices.reduce(Decimal.zero) { $0 + $1.totalsForDisplay.balanceDue }
        let expenses = workspaceTLI.expensesTLI.reduce(Decimal.zero) { $0 + $1.total }
        return (invoiced, collected, outstanding, expenses)
    }

    private var summaryTLICards: some View {
        let totals = totalsTLI
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                summaryTLICard(title: "已开票", value: TLIMoney.string(totals.invoiced, code: workspaceTLI.activeTLISettings.currencyCode), color: TLITheme.brand)
                summaryTLICard(title: "已回款", value: TLIMoney.string(totals.collected, code: workspaceTLI.activeTLISettings.currencyCode), color: TLITheme.success)
            }
            HStack(spacing: 10) {
                summaryTLICard(title: "未结清", value: TLIMoney.string(totals.outstanding, code: workspaceTLI.activeTLISettings.currencyCode), color: TLITheme.danger)
                summaryTLICard(title: "费用", value: TLIMoney.string(totals.expenses, code: workspaceTLI.activeTLISettings.currencyCode), color: TLITheme.iconOrange)
            }
        }
    }

    private func summaryTLICard(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(TLITheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var revenueTLIChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("收入与回款")
                .font(.system(size: 14, weight: .semibold))
            if periodsTLI.allSatisfy({ $0.invoiced == 0 && $0.collected == 0 }) {
                TLIEmptyStateView(icon: "chart.bar", title: "暂无收入数据", detail: "创建并保存发票后会生成报表。")
            } else {
                Chart {
                    ForEach(periodsTLI) { period in
                        BarMark(
                            x: .value("期间", period.label),
                            y: .value("金额", period.invoiced.tliDouble)
                        )
                        .foregroundStyle(by: .value("类型", "已开票"))
                        .position(by: .value("类型", "已开票"))
                        BarMark(
                            x: .value("期间", period.label),
                            y: .value("金额", period.collected.tliDouble)
                        )
                        .foregroundStyle(by: .value("类型", "已回款"))
                        .position(by: .value("类型", "已回款"))
                    }
                }
                .chartForegroundStyleScale(["已开票": TLITheme.brand, "已回款": TLITheme.success])
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine().foregroundStyle(Color(hex: 0xD8D8D8))
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(TLIMoney.plain(Decimal(number))).font(.system(size: 9))
                            }
                        }
                    }
                }
                .frame(height: 210)
            }
        }
        .padding(14)
        .background(TLITheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var collectionTLIChart: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("累计回款趋势")
                .font(.system(size: 14, weight: .semibold))
            if periodsTLI.allSatisfy({ $0.collected == 0 }) {
                TLIEmptyStateView(icon: "chart.line.uptrend.xyaxis", title: "暂无回款数据")
            } else {
                let cumulative = cumulativeTLISeries
                Chart {
                    ForEach(cumulative) { point in
                        AreaMark(
                            x: .value("期间", point.label),
                            y: .value("累计", point.value.tliDouble)
                        )
                        .foregroundStyle(TLITheme.brand.opacity(0.15))
                        LineMark(
                            x: .value("期间", point.label),
                            y: .value("累计", point.value.tliDouble)
                        )
                        .foregroundStyle(TLITheme.brand)
                        .interpolationMethod(.monotone)
                        PointMark(
                            x: .value("期间", point.label),
                            y: .value("累计", point.value.tliDouble)
                        )
                        .foregroundStyle(TLITheme.brand)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine().foregroundStyle(Color(hex: 0xD8D8D8))
                        AxisValueLabel {
                            if let number = value.as(Double.self) {
                                Text(TLIMoney.plain(Decimal(number))).font(.system(size: 9))
                            }
                        }
                    }
                }
                .frame(height: 180)
            }
        }
        .padding(14)
        .background(TLITheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var cumulativeTLISeries: [ReportTLICumulativePoint] {
        var running: Decimal = 0
        return periodsTLI.map { period in
            running += period.collected
            return ReportTLICumulativePoint(label: period.label, value: running)
        }
    }

    private var statusTLIChart: some View {
        let paid = workspaceTLI.documentsTLI.filter { $0.kind == .invoice && $0.isPaid }.count
        let overdue = workspaceTLI.currentTLISnapshot?.overdueTLIDocuments.count ?? 0
        let unpaid = workspaceTLI.documentsTLI.filter { $0.kind == .invoice && !$0.isPaid }.count
        return VStack(alignment: .leading, spacing: 8) {
            Text("发票状态")
                .font(.system(size: 14, weight: .semibold))
            HStack(spacing: 14) {
                PieTLIView(
                    slicesTLI: [
                        .init(label: "已付", value: Double(paid), color: TLITheme.success),
                        .init(label: "未付", value: Double(max(0, unpaid - overdue)), color: TLITheme.warning),
                        .init(label: "逾期", value: Double(overdue), color: TLITheme.danger)
                    ]
                )
                .frame(width: 130, height: 130)
                VStack(alignment: .leading, spacing: 8) {
                    legendTLIRow("已付", count: paid, color: TLITheme.success)
                    legendTLIRow("未付", count: max(0, unpaid - overdue), color: TLITheme.warning)
                    legendTLIRow("逾期", count: overdue, color: TLITheme.danger)
                }
                Spacer()
            }
        }
        .padding(14)
        .background(TLITheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func legendTLIRow(_ title: String, count: Int, color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text("\(title) \(count) 张")
                .font(.system(size: 12))
                .foregroundStyle(TLITheme.text)
        }
    }

    private var insightsTLICard: some View {
        let overdue = workspaceTLI.currentTLISnapshot?.overdueTLIDocuments ?? []
        let upcoming = workspaceTLI.documentsTLI.filter {
            $0.kind == .invoice && !$0.isPaid
                && $0.dueDate >= Calendar.current.startOfDay(for: Date())
                && $0.dueDate <= Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        }
        let late = workspaceTLI.documentsTLI.filter { document in
            guard document.kind == .invoice, !document.payments.isEmpty else { return false }
            return document.payments.contains { $0.date > document.dueDate }
        }
        return TLICard {
            VStack(alignment: .leading, spacing: 12) {
                Text("客户洞察")
                    .font(.system(size: 14, weight: .semibold))
                insightTLIRow(icon: "exclamationmark.circle", title: "逾期发票", value: "\(overdue.count) 张", color: TLITheme.danger)
                insightTLIRow(icon: "clock", title: "30 天内到期", value: "\(upcoming.count) 张", color: TLITheme.iconOrange)
                insightTLIRow(icon: "checkmark.circle", title: "存在迟付款的发票", value: "\(late.count) 张", color: TLITheme.secondaryText)
                Divider()
                Text("口径：收入按发票签发日归期，金额含税；已回款为已登记付款合计；逾期按到期日早于今天且未结清统计。")
                    .font(.system(size: 10))
                    .foregroundStyle(TLITheme.placeholderText)
            }
            .padding(14)
        }
    }

    private func insightTLIRow(icon: String, title: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .frame(width: 20)
            Text(title)
                .font(.system(size: 13))
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
        }
    }

    private func exportTLI(_ filter: ExportTLIFilterValue) {
        let data = ExportTLICSVBuilder.invoicesTLICSV(
            documentsTLI: workspaceTLI.documentsTLI.filter {
                $0.issueDate >= filter.fromTLI && $0.issueDate < filter.toTLI
            },
            dateStyleTLI: workspaceTLI.activeTLISettings.dateStyle
        )
        guard let data else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(filter.fileNameTLI).csv")
        try? data.write(to: url, options: .atomic)
        exportShareItem = ExportShareItem(urlTLI: url)
    }
}

struct ReportTLICumulativePoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Decimal
}

struct PieTLISlice: Identifiable {
    let id = UUID()
    let label: String
    let value: Double
    let color: Color
}

struct PieTLIView: View {
    let slicesTLI: [PieTLISlice]

    var body: some View {
        Canvas { context, size in
            let total = slicesTLI.reduce(0) { $0 + max(0, $1.value) }
            guard total > 0 else {
                context.stroke(
                    Path(ellipseIn: CGRect(origin: .zero, size: size).insetBy(dx: 6, dy: 6)),
                    with: .color(TLITheme.rowSeparator),
                    lineWidth: 1
                )
                return
            }
            var startAngle = Angle.degrees(-90)
            let radius = min(size.width, size.height) / 2 - 6
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            for slice in slicesTLI where slice.value > 0 {
                let fraction = slice.value / total
                let endAngle = startAngle + .degrees(fraction * 360)
                var path = Path()
                path.move(to: center)
                path.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false)
                path.closeSubpath()
                context.fill(path, with: .color(slice.color))
                startAngle = endAngle
            }
            var ring = Path()
            ring.addEllipse(in: CGRect(origin: .zero, size: size).insetBy(dx: 6, dy: 6))
            context.stroke(ring, with: .color(.white), lineWidth: 1)
        }
        .padding(6)
    }
}
