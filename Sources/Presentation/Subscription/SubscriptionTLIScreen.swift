// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import StoreKit

struct SubscriptionTLIScreen: View {
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    let onCloseTLI: () -> Void

    @State private var selectedTLIPlan = SubscriptionTLIManager.yearlyProductID
    @State private var showingTLITerms = false

    private var weeklyFallback: String { "US$7.99" }
    private var yearlyFallback: String { "US$39.99" }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerTLI
                    benefitTLIList
                    planTLIList
                    purchaseTLIArea
                    guaranteeTLIFooter
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .background(TLITheme.background)
            .navigationTitle("订阅")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        onCloseTLI()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                    .accessibilityLabel("关闭订阅页")
                }
            }
        }
        .task {
            await subscriptionTLI.loadTLIProducts()
            await subscriptionTLI.refreshTLIMembership()
        }
        .onAppear {
            selectedTLIPlan = subscriptionTLI.weeklyTLIProduct == nil
                ? SubscriptionTLIManager.weeklyProductID
                : SubscriptionTLIManager.yearlyProductID
        }
        .sheet(isPresented: $showingTLITerms) {
            SubscriptionTLITermsView()
        }
    }

    private var headerTLI: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(TLITheme.brand)
                .padding(.top, 8)
            Text("继续高效地制作与发送发票")
                .font(.system(size: 15))
                .foregroundStyle(TLITheme.secondaryText)
                .multilineTextAlignment(.center)
            if subscriptionTLI.membershipTLIActive {
                Label("当前已是会员", systemImage: "checkmark.seal.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(TLITheme.success)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var benefitTLIList: some View {
        TLICard {
            VStack(alignment: .leading, spacing: 14) {
                Text("会员权益")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(TLITheme.text)
                benefitTLIRow(icon: "doc.text", title: "无限发票与估价", detail: "不再受每月 4 张的免费额度限制")
                benefitTLIRow(icon: "person.2", title: "无限客户与商品", detail: "客户、商品项目录不设上限")
                benefitTLIRow(icon: "chart.bar", title: "经营报表与导出", detail: "收入、回款与客户洞察随时查看")
                benefitTLIRow(icon: "wand.and.stars", title: "AI 催款草稿", detail: "生成后由你确认并手动发送")
            }
            .padding(16)
        }
    }

    private func benefitTLIRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(TLITheme.brand)
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(TLITheme.text)
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.secondaryText)
            }
        }
    }

    private var planTLIList: some View {
        VStack(spacing: 12) {
            planTLICard(
                productID: SubscriptionTLIManager.weeklyProductID,
                title: "周会员",
                fallbackPrice: weeklyFallback,
                caption: "每周自动续订，可随时取消",
                badge: nil
            )
            planTLICard(
                productID: SubscriptionTLIManager.yearlyProductID,
                title: "年会员",
                fallbackPrice: yearlyFallback,
                caption: "推荐，折合每月更划算",
                badge: "推荐"
            )
        }
    }

    private func planTLICard(
        productID: String,
        title: String,
        fallbackPrice: String,
        caption: String,
        badge: String?
    ) -> some View {
        let product = subscriptionTLI.availableTLIProducts.first { $0.id == productID }
        let selected = selectedTLIPlan == productID
        return Button {
            selectedTLIPlan = productID
        } label: {
            HStack(alignment: .center, spacing: 12) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(selected ? TLITheme.brand : TLITheme.placeholderText)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(TLITheme.text)
                        if let badge {
                            TLIBadge(text: badge, color: TLITheme.success)
                        }
                    }
                    Text(caption)
                        .font(.system(size: 12))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(product?.displayPrice ?? fallbackPrice)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(TLITheme.text)
                    if product?.subscription?.introductoryOffer != nil {
                        Text("含 7 天免费试用")
                            .font(.system(size: 10))
                            .foregroundStyle(TLITheme.success)
                    }
                }
            }
            .padding(14)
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

    private var purchaseTLIArea: some View {
        VStack(spacing: 10) {
            if let error = subscriptionTLI.subscriptionTLIError {
                Text(error)
                    .font(.system(size: 12))
                    .foregroundStyle(TLITheme.danger)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }

            if subscriptionTLI.membershipTLIActive {
                Button("已订阅，管理订阅") {
                    openTLIManageSubscriptions()
                }
                .buttonStyle(TLIPrimaryButtonStyle())
            } else {
                Button {
                    Task { await purchaseTLI() }
                } label: {
                    if subscriptionTLI.purchasingTLIValue {
                        ProgressView().tint(.white)
                    } else {
                        Text(purchaseTLIButtonTitle)
                    }
                }
                .buttonStyle(TLIPrimaryButtonStyle())
                .disabled(subscriptionTLI.purchasingTLIValue)
            }

            Button("恢复购买") {
                Task { await subscriptionTLI.restoreTLIPurchases() }
            }
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(TLITheme.secondaryText)

            if !workspaceTLI.activeTLISettings.onboardingCompleted {
                Button("继续免费使用") {
                    onCloseTLI()
                }
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(TLITheme.secondaryText)
            }

            HStack(spacing: 12) {
                Button("使用条款") { showingTLITerms = true }
                Button("隐私政策") {
                    if let url = URL(string: "https://dailymaster.net/chijie/privacy.html") {
                        openTLIURL(url)
                    }
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(TLITheme.secondaryText)
        }
    }

    private var purchaseTLIButtonTitle: String {
        if let product = subscriptionTLI.availableTLIProducts.first(where: { $0.id == selectedTLIPlan }),
           product.subscription?.introductoryOffer != nil {
            return "开始 7 天免费试用"
        }
        return "立即订阅"
    }

    private var guaranteeTLIFooter: some View {
        VStack(spacing: 6) {
            Text("14 天退款保证")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(TLITheme.text)
            Text("安全支付 · 随时取消")
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
            Text("订阅将自动续订，除非在当前周期结束前至少 24 小时关闭自动续订。购买后将向你的 Apple 账户收费。")
                .font(.system(size: 10))
                .foregroundStyle(TLITheme.placeholderText)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 6)
    }

    private func purchaseTLI() async {
        guard let product = subscriptionTLI.availableTLIProducts.first(where: { $0.id == selectedTLIPlan }) else {
            subscriptionTLI.subscriptionTLIError = "内购商品暂不可用，请稍后重试。"
            return
        }
        await subscriptionTLI.purchaseTLI(product)
        if subscriptionTLI.membershipTLIActive {
            onCloseTLI()
        }
    }

    private func openTLIManageSubscriptions() {
        if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
            openTLIURL(url)
        }
    }

    private func openTLIURL(_ url: URL) {
        UIApplication.shared.open(url)
    }
}

private struct SubscriptionTLITermsView: View {
    @Environment(\.dismiss) private var dismissTLI

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("订阅说明")
                        .font(.system(size: 20, weight: .bold))
                    Text("付款将在确认购买时计入你的 Apple 账户。订阅会自动续订，除非在当前周期结束前至少 24 小时关闭自动续订。账户将在当前周期结束前 24 小时内按所选方案收费。你可以在 Apple 账户设置中管理订阅并关闭自动续订。如提供免费试用，未使用的试用部分会在购买订阅时作废。")
                        .font(.system(size: 14))
                    Text("本应用不提供账号登录；订阅与恢复购买无需应用账号。")
                        .font(.system(size: 14))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                .foregroundStyle(TLITheme.text)
                .padding(20)
            }
            .background(TLITheme.background)
            .navigationTitle("条款")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismissTLI() }
                }
            }
        }
    }
}
