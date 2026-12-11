// Architecture: PortsAndAdapters
// Layer: Application support
import Foundation
import SwiftUI

@MainActor
final class AssistantTLIRateLimiter: ObservableObject {
    static let shared = AssistantTLIRateLimiter()

    @Published private(set) var usedTLI = 0
    let limitTLI = 20

    private let dateKeyTLI = "tli.assistant.limit.date"
    private let countKeyTLI = "tli.assistant.limit.count"

    init() {
        resetIfNeededTLI()
    }

    var remainingTLI: Int {
        max(0, limitTLI - usedTLI)
    }

    func canGenerateTLI() -> Bool {
        resetIfNeededTLI()
        return usedTLI < limitTLI
    }

    func recordTLI() {
        resetIfNeededTLI()
        usedTLI += 1
        UserDefaults.standard.set(usedTLI, forKey: countKeyTLI)
    }

    private func resetIfNeededTLI() {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let today = formatter.string(from: Date())
        let storedDate = UserDefaults.standard.string(forKey: dateKeyTLI)
        if storedDate != today {
            UserDefaults.standard.set(today, forKey: dateKeyTLI)
            UserDefaults.standard.set(0, forKey: countKeyTLI)
            usedTLI = 0
        } else {
            usedTLI = UserDefaults.standard.integer(forKey: countKeyTLI)
        }
    }
}

enum AssistantTLIReminderTemplates {
    static func makeTLI(
        documentTLI: RecordsTLIRecord,
        settingsTLI: SettingsTLIValue,
        toneTLI: AssistantTLITone
    ) -> String {
        let totals = EditTLIRules.totalsTLI(for: documentTLI)
        let business = settingsTLI.businessName.isEmpty ? "我的业务" : settingsTLI.businessName
        let client = documentTLI.client?.displayName ?? "客户"
        let amount = TLIMoney.string(totals.balanceDue, code: documentTLI.currencyCode)
        let due = TLIDateFormat.string(documentTLI.dueDate, style: settingsTLI.dateStyle)
        let today = Calendar.current.startOfDay(for: Date())
        let dueDay = Calendar.current.startOfDay(for: documentTLI.dueDate)
        let days = Calendar.current.dateComponents([.day], from: today, to: dueDay).day ?? 0

        let base: String
        if days < 0 {
            base = "\(client)您好！发票 \(documentTLI.number) 的应付金额 \(amount) 已于 \(due) 到期，目前逾期 \(-days) 天。请尽快安排付款。如有疑问，欢迎直接回复本邮件。感谢您对\(business)的支持。"
        } else if days == 0 {
            base = "\(client)您好！发票 \(documentTLI.number) 的应付金额 \(amount) 于今天（\(due)）到期。请抽空安排付款。如有疑问，欢迎直接回复本邮件。感谢您对\(business)的支持。"
        } else {
            base = "\(client)您好！发票 \(documentTLI.number) 的应付金额 \(amount) 将于 \(due) 到期（还有 \(days) 天）。请提前安排付款。如有疑问，欢迎直接回复本邮件。感谢您对\(business)的支持。"
        }

        switch toneTLI {
        case .urgent:
            return "【付款提醒】" + base
        case .friendly:
            return "您好，这是一条友好的付款提醒。" + base
        case .professional:
            return base
        }
    }
}

enum AssistantTLIFeedbackKind: String, CaseIterable {
    case positive, negative

    var displayName: String {
        switch self {
        case .positive: "有帮助"
        case .negative: "需要改进"
        }
    }
}

enum AssistantTLIFeedbackTag: String, CaseIterable, Identifiable {
    case accurate, comprehensive, fast, specific
    case generic, inaccurate, incompleteClient, notAsked, slow

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .accurate: "准确"
        case .comprehensive: "全面"
        case .fast: "快"
        case .specific: "具体"
        case .generic: "泛泛"
        case .inaccurate: "不准确"
        case .incompleteClient: "客户信息不全"
        case .notAsked: "没问就答"
        case .slow: "太慢"
        }
    }

    var isPositive: Bool {
        switch self {
        case .accurate, .comprehensive, .fast, .specific: true
        default: false
        }
    }
}

struct AssistantFeedbackTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    @State private var selectedTLITags: Set<AssistantTLIFeedbackTag> = []
    @State private var noteTLI = ""
    @State private var submittedTLI = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("这条 AI 提醒对你有帮助吗？")
                        .font(.system(size: 16, weight: .semibold))
                    Text("正面")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    chipTLIGrid(tags: AssistantTLIFeedbackTag.allCases.filter(\.isPositive))
                    Text("负面")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    chipTLIGrid(tags: AssistantTLIFeedbackTag.allCases.filter { !$0.isPositive })
                    Text("补充说明（可选）")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    TextEditor(text: $noteTLI)
                        .font(.system(size: 14))
                        .frame(minHeight: 90)
                        .padding(6)
                        .background(TLITheme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Button("提交反馈") {
                        UserDefaults.standard.set(
                            Date().timeIntervalSince1970,
                            forKey: "tli.assistant.feedback.last"
                        )
                        UserDefaults.standard.set(
                            selectedTLITags.map(\.rawValue).joined(separator: ","),
                            forKey: "tli.assistant.feedback.tags"
                        )
                        submittedTLI = true
                        dismissTLI()
                    }
                    .buttonStyle(TLIPrimaryButtonStyle())
                }
                .padding(16)
            }
            .background(TLITheme.background)
            .navigationTitle("AI 反馈")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismissTLI() }
                }
            }
            .alert("感谢反馈", isPresented: $submittedTLI) {
                Button("好的") { }
            } message: {
                Text("你的反馈已记录在本机。")
            }
        }
        .presentationDetents([.large])
    }

    private func chipTLIGrid(tags: [AssistantTLIFeedbackTag]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 8)], spacing: 8) {
            ForEach(tags) { tag in
                Button {
                    if selectedTLITags.contains(tag) {
                        selectedTLITags.remove(tag)
                    } else {
                        selectedTLITags.insert(tag)
                    }
                } label: {
                    Text(tag.displayName)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(selectedTLITags.contains(tag) ? .white : TLITheme.text)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .frame(maxWidth: .infinity)
                        .background(selectedTLITags.contains(tag) ? TLITheme.brand : TLITheme.card)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
