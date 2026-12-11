// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import StoreKit
import UIKit

struct SupportTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @State private var expandedTLIIndex: Int?
    @State private var feedbackSentimentTLI: Bool?
    @State private var feedbackTextTLI = ""
    @State private var feedbackThanksTLI = false
    @State private var feedbackErrorTLI: String?

    private let faqsTLI: [(String, String)] = [
        ("如何创建第一张发票？", "在“发票”Tab 点击右下角加号，选择客户、添加行项目并填写日期与付款条款，然后点右上角“保存”。"),
        ("免费版有什么限制？", "免费版每月可创建 4 张发票，可一次性再获得 3 张免费额度。订阅会员后可无限创建发票、估价与客户。"),
        ("如何发送发票？", "在发票编辑页点“发送 / 分享”，可分享 PDF、打印、通过系统邮件或短信发送。邮件与短信由系统应用发出，应用不记录已读状态。"),
        ("数据保存在哪里？", "全部业务数据保存在本机。可在“更多 → 备份与恢复”导出 JSON 备份，并复制到“文件”App。"),
        ("如何恢复购买？", "在“更多 → 会员中心”点“恢复购买”。恢复与购买都不需要应用账号登录。"),
        ("AI 会自动发催款提醒吗？", "不会。AI 只准备提醒草稿，必须由你审核并点击发送，发送动作会打开系统邮件。"),
        ("为什么货币换算不可用？", "货币列表与换算依赖汇率服务。服务不可达时会保留当前货币并显示错误，不会用猜测汇率换算金额。")
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("联系我们", systemImage: "envelope")
                            .font(.system(size: 15, weight: .semibold))
                        Text("遇到问题或有建议，可发送邮件至 \(TLIAppEnvironment.supportEmail)。")
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.secondaryText)
                        if let url = URL(string: "mailto:\(TLIAppEnvironment.supportEmail)?subject=尺界%20支持") {
                            Link("发送邮件", destination: url)
                                .buttonStyle(TLISecondaryButtonStyle())
                        }
                        Button {
                            requestTLIReview()
                        } label: {
                            Label("评价应用", systemImage: "star")
                        }
                        .buttonStyle(TLISecondaryButtonStyle())
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                TLICard {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("常见问题")
                            .font(.system(size: 15, weight: .semibold))
                            .padding(14)
                        ForEach(Array(faqsTLI.enumerated()), id: \.offset) { index, faq in
                            DisclosureGroup(
                                isExpanded: Binding(
                                    get: { expandedTLIIndex == index },
                                    set: { expandedTLIIndex = $0 ? index : nil }
                                )
                            ) {
                                Text(faq.1)
                                    .font(.system(size: 12))
                                    .foregroundStyle(TLITheme.secondaryText)
                                    .padding(.top, 6)
                            } label: {
                                Text(faq.0)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(TLITheme.text)
                            }
                            .padding(14)
                            Divider().padding(.leading, 14)
                        }
                    }
                }

                TLICard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("意见反馈")
                            .font(.system(size: 15, weight: .semibold))
                        Text("请告诉我们你的使用感受。")
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.secondaryText)
                        HStack(spacing: 10) {
                            feedbackButtonTLI(title: "喜欢", value: true)
                            feedbackButtonTLI(title: "不满意", value: false)
                        }
                        TextEditor(text: $feedbackTextTLI)
                            .font(.system(size: 13))
                            .frame(minHeight: 80)
                            .padding(6)
                            .background(TLITheme.softBackground)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Button("提交反馈") {
                            submitTLIFeedback()
                        }
                        .buttonStyle(TLIPrimaryButtonStyle())
                        if let feedbackErrorTLI {
                            Text(feedbackErrorTLI)
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.danger)
                        }
                    }
                    .padding(16)
                }

                if let url = URL(string: "https://dailymaster.net/chijie/privacy.html") {
                    Link("查看隐私政策", destination: url)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(TLITheme.brand)
                }
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle("帮助与支持")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .alert("感谢反馈", isPresented: $feedbackThanksTLI) {
            Button("好的") {}
        } message: {
            Text("你的反馈已保存在本机。")
        }
    }

    private func requestTLIReview() {
        if let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first {
            AppStore.requestReview(in: scene)
        }
    }

    private func feedbackButtonTLI(title: String, value: Bool) -> some View {
        Button {
            feedbackSentimentTLI = value
        } label: {
            HStack(spacing: 6) {
                Image(systemName: value ? "hand.thumbsup" : "hand.thumbsdown")
                Text(title)
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(feedbackSentimentTLI == value ? .white : TLITheme.text)
            .padding(.horizontal, 14)
            .frame(height: 38)
            .background(feedbackSentimentTLI == value ? TLITheme.brand : TLITheme.softBackground)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func submitTLIFeedback() {
        guard feedbackSentimentTLI != nil || !feedbackTextTLI.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            feedbackErrorTLI = "请选择感受或填写反馈内容"
            return
        }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: "tli.feedback.last")
        UserDefaults.standard.set(feedbackTextTLI, forKey: "tli.feedback.text")
        feedbackTextTLI = ""
        feedbackSentimentTLI = nil
        feedbackErrorTLI = nil
        feedbackThanksTLI = true
    }
}

struct AboutTLIScreen: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 18)
                            .fill(TLITheme.brand)
                            .frame(width: 84, height: 84)
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 38, weight: .light))
                            .foregroundStyle(.white)
                    }
                    Text("尺界")
                        .font(.system(size: 22, weight: .bold))
                    Text("版本 1.0.0（构建 1）")
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                .padding(.top, 20)

                TLICard {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("发票与收款管理")
                            .font(.system(size: 15, weight: .semibold))
                        Text("创建发票与估价、管理客户和商品、记录付款与费用、导出 PDF 与 CSV。所有数据保存在本机，无需注册账号。")
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                TLICard {
                    VStack(alignment: .leading, spacing: 10) {
                        aboutTLILink("隐私政策", url: "https://dailymaster.net/chijie/privacy.html")
                        Divider()
                        Link("发送支持邮件", destination: URL(string: "mailto:\(TLIAppEnvironment.supportEmail)")!)
                        Divider()
                        Text("开源组件：AliyunOSSiOS、CryptoSwift。")
                            .font(.system(size: 11))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                    .font(.system(size: 13))
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                Text("本应用不提供账号登录、在线收款或云同步；发票投递依赖系统邮件与短信应用，已读回执不在本版本提供。")
                    .font(.system(size: 10))
                    .foregroundStyle(TLITheme.placeholderText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
    }

    private func aboutTLILink(_ title: String, url: String) -> some View {
        Link(title, destination: URL(string: url)!)
            .foregroundStyle(TLITheme.text)
    }
}
