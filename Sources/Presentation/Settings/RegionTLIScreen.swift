// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct RegionTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @StateObject private var ratesTLI = RatesTLIStore()
    @Environment(\.dismiss) private var dismissTLI

    @State private var selectedTLICurrency: String
    @State private var dateStyleTLI: DateTLIStyle
    @State private var showingTLICurrencyPicker = false
    @State private var pendingTLICurrency: String?
    @State private var showingTLISwitchConfirm = false
    @State private var switchingTLI = false
    @State private var resultTLIMessage: String?

    init(settingsTLI: SettingsTLIValue) {
        _selectedTLICurrency = State(initialValue: settingsTLI.currencyCode)
        _dateStyleTLI = State(initialValue: settingsTLI.dateStyle)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    VStack(spacing: 0) {
                        Button {
                            showingTLICurrencyPicker = true
                        } label: {
                            TLIValueRow(
                                title: "货币",
                                value: selectedTLICurrency,
                                showsChevron: true,
                                valueColor: TLITheme.brand
                            )
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "日期格式") {
                            Picker("日期格式", selection: $dateStyleTLI) {
                                ForEach(DateTLIStyle.allCases, id: \.self) { style in
                                    Text(TLIDateFormat.string(Date(), style: style)).tag(style)
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                        }
                        Divider().padding(.leading, 14)
                        TLIValueRow(title: "界面语言", value: "简体中文", showsChevron: false)
                    }
                }

                if let error = ratesTLI.ratesTLIError {
                    TLIBanner(kindTLI: .warning, textTLI: "\(error) 货币换算暂不可用，当前货币保持不变。")
                    Button("重新加载汇率") {
                        Task { await ratesTLI.loadTLIRates() }
                    }
                    .buttonStyle(TLISecondaryButtonStyle())
                } else if ratesTLI.loadingTLIValue {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("正在加载汇率…")
                            .font(.system(size: 12))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                } else {
                    Text("可用货币 \(ratesTLI.availableTLICodes.count) 种，列表按接口返回的有效汇率动态生成。")
                        .font(.system(size: 11))
                        .foregroundStyle(TLITheme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let date = workspaceTLI.activeTLISettings.lastCurrencyConversionDate,
                   let rate = workspaceTLI.activeTLISettings.lastCurrencyConversionRate {
                    TLICard {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("上次货币换算")
                                .font(.system(size: 12, weight: .semibold))
                            Text("\(TLIDateFormat.short(date)) · 汇率 \(rate.tliString) · 汇率日期 \(workspaceTLI.activeTLISettings.lastCurrencyRateDate ?? "未知")")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                            Text("换算不可逆。在线收款未启用，本次切换不会联动支付账户。")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if let resultTLIMessage {
                    TLIBanner(kindTLI: .success, textTLI: resultTLIMessage)
                }

                TLIBanner(
                    kindTLI: .info,
                    textTLI: "切换货币会按固定汇率快照换算全部发票、估价、商品与费用金额。请确认后再操作。"
                )
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle("区域设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { saveTLI() }
                    .fontWeight(.semibold)
            }
        }
        .task { await ratesTLI.loadTLIRates() }
        .sheet(isPresented: $showingTLICurrencyPicker) {
            CurrencyPickerTLISheet(
                codesTLI: ratesTLI.availableTLICodes,
                selectedTLI: selectedTLICurrency,
                displayTLI: { ratesTLI.displayTLIName($0) }
            ) { code in
                if code != selectedTLICurrency {
                    pendingTLICurrency = code
                    showingTLISwitchConfirm = true
                }
                showingTLICurrencyPicker = false
            }
        }
        .alert("切换货币？", isPresented: $showingTLISwitchConfirm) {
            Button("切换", role: .destructive) {
                Task { await switchTLICurrency() }
            }
            Button("取消", role: .cancel) { pendingTLICurrency = nil }
        } message: {
            Text("全部发票和估价将按当前汇率换算为 \(pendingTLICurrency ?? "")，此操作不可逆。")
        }
    }

    private func saveTLI() {
        Task {
            await workspaceTLI.updateTLISettings { settings in
                settings.dateStyle = dateStyleTLI
            }
            workspaceTLI.noticeTLIMessage = "区域设置已保存"
            dismissTLI()
        }
    }

    private func switchTLICurrency() async {
        guard let target = pendingTLICurrency else { return }
        let source = workspaceTLI.activeTLISettings.currencyCode
        guard let cross = ratesTLI.crossTLIRate(fromTLI: source, toTLI: target) else {
            ratesTLI.ratesTLIError = "暂无可用汇率，无法切换货币。"
            pendingTLICurrency = nil
            return
        }
        switchingTLI = true
        defer { switchingTLI = false }
        do {
            _ = try await workspaceTLI.applyTLI(
                .switchTLICurrency(newCode: target, crossRate: cross.rate, rateDate: cross.date)
            )
            selectedTLICurrency = target
            resultTLIMessage = "货币已更新为 \(target)，金额按汇率 \(cross.rate.tliString) 换算。"
            pendingTLICurrency = nil
        } catch {
            ratesTLI.ratesTLIError = error.localizedDescription
            pendingTLICurrency = nil
        }
    }
}

private struct CurrencyPickerTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    let codesTLI: [String]
    let selectedTLI: String
    let displayTLI: (String) -> String
    let onSelectTLI: (String) -> Void
    @State private var queryTLI = ""

    private var filteredTLI: [String] {
        let trimmed = queryTLI.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return codesTLI }
        return codesTLI.filter {
            $0.localizedCaseInsensitiveContains(trimmed) || displayTLI($0).localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        NavigationStack {
            List(filteredTLI, id: \.self) { code in
                Button {
                    onSelectTLI(code)
                } label: {
                    HStack {
                        Text(displayTLI(code))
                            .foregroundStyle(TLITheme.text)
                        Spacer()
                        if selectedTLI == code {
                            Image(systemName: "checkmark")
                                .foregroundStyle(TLITheme.brand)
                        }
                    }
                }
            }
            .searchable(text: $queryTLI, prompt: "搜索货币代码")
            .navigationTitle("选择货币")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismissTLI() }
                }
            }
            .overlay {
                if filteredTLI.isEmpty {
                    TLIEmptyStateView(icon: "magnifyingglass", title: "没有匹配的货币", detail: "货币列表来自当前可用汇率。")
                }
            }
        }
    }
}
