// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import StoreKit

struct OnboardingTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager
    @State private var pageTLI = 0
    @State private var selectedTLIPlan = SubscriptionTLIManager.yearlyProductID

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $pageTLI) {
                welcomeTLIPage.tag(0)
                workflowTLIPage.tag(1)
                subscriptionTLIPage.tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .background(TLITheme.background)

            bottomTLIBar
        }
        .background(TLITheme.background.ignoresSafeArea())
        .task {
            await subscriptionTLI.loadTLIProducts()
            await subscriptionTLI.refreshTLIMembership()
        }
    }

    private var bottomTLIBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 7) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index == pageTLI ? TLITheme.brand : TLITheme.rowSeparator)
                        .frame(width: index == pageTLI ? 20 : 7, height: 7)
                        .animation(.easeInOut(duration: 0.2), value: pageTLI)
                }
            }
            .accessibilityLabel("引导页第 \(pageTLI + 1) 页，共 3 页")

            if pageTLI < 2 {
                Button("下一步") {
                    withAnimation { pageTLI += 1 }
                }
                .buttonStyle(TLIPrimaryButtonStyle())

                Button("跳过") {
                    finishTLIOnboarding()
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(TLITheme.secondaryText)
            } else {
                Button("继续免费使用") {
                    finishTLIOnboarding()
                }
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(TLITheme.secondaryText)
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
        .padding(.bottom, 10)
        .background(TLITheme.background.ignoresSafeArea(edges: .bottom))
    }

    private var welcomeTLIPage: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 20)
            ZStack {
                Circle()
                    .fill(TLITheme.brand.opacity(0.10))
                    .frame(width: 170, height: 170)
                Image(systemName: "doc.text.fill")
                    .font(.system(size: 64, weight: .light))
                    .foregroundStyle(TLITheme.brand)
            }
            Text("轻松管理发票与收款")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(TLITheme.text)
                .multilineTextAlignment(.center)
            Text("创建专业发票与估价，管理客户和商品，追踪回款进度。所有数据保存在本机。")
                .font(.system(size: 14))
                .foregroundStyle(TLITheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 28)

            HStack(spacing: 16) {
                featureTLIBadge(icon: "doc.badge.plus", text: "快速开票")
                featureTLIBadge(icon: "signature", text: "签名与照片")
                featureTLIBadge(icon: "chart.bar", text: "经营报表")
            }
            .padding(.top, 6)

            Spacer(minLength: 10)
            Text("无需注册账号即可使用")
                .font(.system(size: 12))
                .foregroundStyle(TLITheme.placeholderText)
        }
        .padding(.top, 30)
    }

    private var workflowTLIPage: some View {
        VStack(spacing: 18) {
            Spacer(minLength: 20)
            Image(systemName: "wand.and.stars")
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(TLITheme.iconOrange)
                .padding(.bottom, 4)
            Text("从草稿到收款，一步到位")
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(TLITheme.text)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
            VStack(alignment: .leading, spacing: 18) {
                workflowTLIRow(icon: "1.circle.fill", title: "填写发票信息", detail: "选择客户、添加行项目，自动计算折扣、税额与余额。")
                workflowTLIRow(icon: "2.circle.fill", title: "预览并分享 PDF", detail: "生成专业 PDF，支持分享、打印、邮件或短信发送。")
                workflowTLIRow(icon: "3.circle.fill", title: "标记付款并查看报表", detail: "记录付款方式与日期，收入与客户洞察一目了然。")
            }
            .padding(.horizontal, 24)
            .padding(.top, 6)
            Spacer(minLength: 10)
        }
        .padding(.top, 30)
    }

    private var subscriptionTLIPage: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "sparkles")
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(TLITheme.brand)
                    .padding(.top, 20)
                Text("解锁无限开票")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(TLITheme.text)
                Text("免费版每月可创建 4 张发票。订阅后可无限创建发票、估价与客户。")
                    .font(.system(size: 13))
                    .foregroundStyle(TLITheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 22)

                VStack(spacing: 10) {
                    onboardingPlanTLICard(
                        id: SubscriptionTLIManager.weeklyProductID,
                        title: "周会员",
                        fallback: "US$7.99",
                        caption: "每周自动续订"
                    )
                    onboardingPlanTLICard(
                        id: SubscriptionTLIManager.yearlyProductID,
                        title: "年会员",
                        fallback: "US$39.99",
                        caption: "推荐 · 每年节省更多"
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)

                if let error = subscriptionTLI.subscriptionTLIError {
                    Text(error)
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.danger)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                Button {
                    Task { await purchaseTLI() }
                } label: {
                    if subscriptionTLI.purchasingTLIValue {
                        ProgressView().tint(.white)
                    } else {
                        Text("开始 7 天免费试用")
                    }
                }
                .buttonStyle(TLIPrimaryButtonStyle())
                .padding(.horizontal, 24)
                .disabled(subscriptionTLI.purchasingTLIValue)

                Button("恢复购买") {
                    Task {
                        await subscriptionTLI.restoreTLIPurchases()
                        if subscriptionTLI.membershipTLIActive { finishTLIOnboarding() }
                    }
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(TLITheme.secondaryText)

                Text("订阅将自动续订，可在 Apple 账户设置中随时取消。")
                    .font(.system(size: 10))
                    .foregroundStyle(TLITheme.placeholderText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 30)
                    .padding(.bottom, 16)
            }
        }
    }

    private func onboardingPlanTLICard(id: String, title: String, fallback: String, caption: String) -> some View {
        let product = subscriptionTLI.availableTLIProducts.first { $0.id == id }
        let selected = selectedTLIPlan == id
        return Button {
            selectedTLIPlan = id
        } label: {
            HStack(spacing: 10) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(selected ? TLITheme.brand : TLITheme.placeholderText)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(TLITheme.text)
                    Text(caption)
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                Spacer()
                Text(product?.displayPrice ?? fallback)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(TLITheme.text)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(TLITheme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(selected ? TLITheme.brand : TLITheme.rowSeparator, lineWidth: selected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func featureTLIBadge(icon: String, text: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 17))
                .foregroundStyle(TLITheme.brand)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(TLITheme.secondaryText)
        }
    }

    private func workflowTLIRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(TLITheme.brand)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(TLITheme.text)
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
            }
        }
    }

    private func purchaseTLI() async {
        guard let product = subscriptionTLI.availableTLIProducts.first(where: { $0.id == selectedTLIPlan }) else {
            subscriptionTLI.subscriptionTLIError = "内购商品暂不可用，请稍后重试。"
            return
        }
        await subscriptionTLI.purchaseTLI(product)
        if subscriptionTLI.membershipTLIActive {
            finishTLIOnboarding()
        }
    }

    private func finishTLIOnboarding() {
        Task {
            await workspaceTLI.updateTLISettings { settings in
                settings.onboardingCompleted = true
            }
        }
    }
}
