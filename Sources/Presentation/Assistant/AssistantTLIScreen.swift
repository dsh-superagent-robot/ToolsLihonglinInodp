// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct AssistantSuggestionTLI: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let destination: Int
}

struct AssistantTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @StateObject private var limiterTLI = AssistantTLIRateLimiter.shared

    @State private var showingTLIVoice = false
    @State private var voiceTLIText = ""
    @State private var showingTLIFeedback = false

    private let suggestionsTLI: [AssistantSuggestionTLI] = [
        .init(title: "上月已收收入", icon: "dollarsign.circle", destination: 0),
        .init(title: "上月收入", icon: "chart.line.uptrend.xyaxis", destination: 1),
        .init(title: "头部客户", icon: "person.2", destination: 2),
        .init(title: "未付余额", icon: "banknote", destination: 3),
        .init(title: "未发送发票", icon: "paperplane", destination: 4),
        .init(title: "未发送估价", icon: "doc.plaintext", destination: 5),
        .init(title: "查找估价", icon: "magnifyingglass", destination: 6),
        .init(title: "查找客户", icon: "person.crop.circle", destination: 7),
        .init(title: "改善毛利率", icon: "chart.pie", destination: 8),
        .init(title: "商品定价", icon: "tag", destination: 9),
        .init(title: "逾期发票", icon: "exclamationmark.circle", destination: 10),
        .init(title: "费用汇总", icon: "creditcard", destination: 11),
        .init(title: "客户对账单", icon: "doc.text.magnifyingglass", destination: 12),
        .init(title: "周期发票", icon: "arrow.triangle.2.circlepath", destination: 13)
    ]

    private var overdueTLI: [RecordsTLIRecord] {
        workspaceTLI.currentTLISnapshot?.overdueTLIDocuments ?? []
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    headerTLI
                    conversationTLI
                    suggestionTLISection
                    actionTLISection
                    Spacer(minLength: 90)
                }
                .padding(16)
            }

            inputTLIBar
        }
        .background(TLITheme.background)
        .navigationTitle("AI 助理")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingTLIFeedback = true
                } label: {
                    Image(systemName: "hand.thumbsup")
                }
                .accessibilityLabel("AI 反馈")
            }
        }
        .sheet(isPresented: $showingTLIVoice) {
            VoiceInputTLISheet { text in
                voiceTLIText = text
            }
        }
        .sheet(isPresented: $showingTLIFeedback) {
            AssistantFeedbackTLISheet()
        }
    }

    private var headerTLI: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("今天需要关注")
                .font(.system(size: 22, weight: .bold))
            Text("AI 只准备提醒草稿，绝不会自动发送。所有发送动作都需要你确认。")
                .font(.system(size: 12))
                .foregroundStyle(TLITheme.secondaryText)
            HStack(spacing: 6) {
                Image(systemName: "clock")
                Text("今日 AI 生成剩余 \(limiterTLI.remainingTLI) 条")
            }
            .font(.system(size: 11))
            .foregroundStyle(TLITheme.placeholderText)
        }
    }

    private var conversationTLI: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Circle().fill(TLITheme.brand))
            VStack(alignment: .leading, spacing: 4) {
                Text(overdueTLI.isEmpty
                     ? "目前没有逾期发票。你可以查看未付余额或未发送发票。"
                     : "我整理了 \(overdueTLI.count) 张逾期发票，可以为你准备催款提醒。每条提醒都要你审核后手动发送。")
                    .font(.system(size: 13))
                    .foregroundStyle(TLITheme.text)
                HStack(spacing: 6) {
                    TLIBadge(text: "草稿", color: TLITheme.iconOrange)
                    TLIBadge(text: "需人工发送", color: TLITheme.brand)
                }
            }
            .padding(12)
            .background(TLITheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            Spacer(minLength: 30)
        }
    }

    private var suggestionTLISection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("业务建议")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(suggestionsTLI) { suggestion in
                    NavigationLink {
                        suggestionDestinationTLI(suggestion.destination)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: suggestion.icon)
                                .font(.system(size: 14))
                                .foregroundStyle(TLITheme.brand)
                                .frame(width: 22)
                            Text(suggestion.title)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(TLITheme.text)
                                .lineLimit(1)
                            Spacer(minLength: 0)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(TLITheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func suggestionDestinationTLI(_ index: Int) -> some View {
        switch index {
        case 0, 1, 8:
            ReportsTLIScreen()
        case 2, 7, 12:
            ClientsTLIListScreen(hidesTabBarTLI: true)
        case 3, 10:
            InvoicesTLIListScreen(kindTLI: .invoice, initialSegmentTLI: 0, hidesTabBarTLI: true)
        case 4:
            InvoicesTLIListScreen(kindTLI: .invoice, initialSegmentTLI: 2, hidesTabBarTLI: true)
        case 5, 6:
            InvoicesTLIListScreen(kindTLI: .estimate, hidesTabBarTLI: true)
        case 9:
            ItemsTLIListScreen(hidesTabBarTLI: true)
        case 11:
            ExpensesTLIScreen()
        default:
            RecurringTLIScreen()
        }
    }

    private var actionTLISection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("待办提醒")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(TLITheme.secondaryText)
                Spacer()
                Text("逾期发票")
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.placeholderText)
            }
            if overdueTLI.isEmpty {
                TLIEmptyStateView(icon: "checkmark.circle", title: "没有逾期发票", detail: "所有发票都在到期日前或已结清。")
                    .background(TLITheme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                ForEach(overdueTLI) { document in
                    NavigationLink {
                        AssistantReminderReviewTLIScreen(
                            documentIDTLI: document.id,
                            voiceInstructionTLI: voiceTLIText
                        )
                    } label: {
                        actionTLICard(document)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func actionTLICard(_ document: RecordsTLIRecord) -> some View {
        let totals = document.totalsForDisplay
        let days = Calendar.current.dateComponents(
            [.day],
            from: document.dueDate,
            to: Calendar.current.startOfDay(for: Date())
        ).day ?? 0
        return HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text(document.client?.displayName ?? "客户")
                    .font(.system(size: 14, weight: .semibold))
                Text("\(document.number) · \(TLIMoney.string(totals.balanceDue, code: document.currencyCode))")
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
                Text("逾期 \(max(0, days)) 天")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(TLITheme.danger)
                if !(document.client?.email.isEmpty == false) {
                    Text("客户邮箱缺失，发送前需补充")
                        .font(.system(size: 10))
                        .foregroundStyle(TLITheme.iconOrange)
                }
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 6) {
                Text("准备提醒")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(TLITheme.brand)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(TLITheme.placeholderText)
            }
        }
        .padding(12)
        .background(TLITheme.card)
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private var inputTLIBar: some View {
        VStack(spacing: 6) {
            if !voiceTLIText.isEmpty {
                HStack {
                    Image(systemName: "waveform")
                        .foregroundStyle(TLITheme.brand)
                    Text("语音补充：\(voiceTLIText)")
                        .font(.system(size: 11))
                        .lineLimit(1)
                        .foregroundStyle(TLITheme.secondaryText)
                    Spacer()
                    Button {
                        voiceTLIText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(TLITheme.placeholderText)
                    }
                }
                .padding(.horizontal, 14)
            }
            HStack(spacing: 10) {
                Button {
                    showingTLIVoice = true
                } label: {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(TLITheme.brand)
                        .frame(width: 40, height: 40)
                        .background(Circle().fill(TLITheme.brand.opacity(0.10)))
                }
                .accessibilityLabel("语音输入补充说明")
                Text(voiceTLIText.isEmpty ? "可语音补充提醒要求，或在下方选择逾期发票" : voiceTLIText)
                    .font(.system(size: 13))
                    .foregroundStyle(voiceTLIText.isEmpty ? TLITheme.placeholderText : TLITheme.text)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 40)
                    .background(TLITheme.softBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                Image(systemName: "lock.shield")
                    .font(.system(size: 16))
                    .foregroundStyle(TLITheme.placeholderText)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(TLITheme.card)
        }
        .background(TLITheme.card.ignoresSafeArea(edges: .bottom))
    }
}
