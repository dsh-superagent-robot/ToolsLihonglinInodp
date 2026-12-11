// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct DesignTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    @State private var draftTLI: SettingsTLIValue
    @State private var errorTLIMessage: String?

    private let accentColorsTLI = ["#445EDE", "#0A84FF", "#15803D", "#B45309", "#7C3AED", "#111827"]

    init(settingsTLI: SettingsTLIValue) {
        _draftTLI = State(initialValue: settingsTLI)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                designTLIPreview
                templateTLIPicker
                accentTLIPicker
                optionsTLICard
                labelsTLICard
                if let errorTLIMessage {
                    TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                }
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle("发票设计")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { saveTLI() }
                    .fontWeight(.semibold)
            }
        }
    }

    private var designTLIPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("预览")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(draftTLI.businessName.isEmpty ? "你的业务名称" : draftTLI.businessName)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(TLITheme.text)
                    Spacer()
                    Text("发票")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Color(tliHex: draftTLI.accentColorHex))
                }
                Rectangle()
                    .fill(Color(tliHex: draftTLI.accentColorHex))
                    .frame(height: draftTLI.invoiceTemplate == .modern ? 3 : 1)
                HStack {
                    Text("客户")
                        .font(.system(size: 9))
                        .foregroundStyle(TLITheme.secondaryText)
                    Spacer()
                    Text("INV0001")
                        .font(.system(size: 9))
                        .foregroundStyle(TLITheme.secondaryText)
                }
                HStack {
                    Text("服务项目")
                        .font(.system(size: 10))
                    Spacer()
                    Text(draftTLI.label("amount"))
                        .font(.system(size: 10))
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(Color(tliHex: draftTLI.accentColorHex).opacity(0.08))
                HStack {
                    Text(draftTLI.label("total"))
                        .font(.system(size: 10, weight: .semibold))
                    Spacer()
                    Text(TLIMoney.string(1280, code: draftTLI.currencyCode))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color(tliHex: draftTLI.accentColorHex))
                }
                if draftTLI.showQuantityRate {
                    Text("显示数量、单价与金额列")
                        .font(.system(size: 8))
                        .foregroundStyle(TLITheme.secondaryText)
                }
            }
            .padding(14)
            .background(TLITheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private var templateTLIPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("样式")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            HStack(spacing: 10) {
                ForEach(InvoiceTLITemplate.allCases, id: \.self) { template in
                    Button {
                        draftTLI.invoiceTemplate = template
                    } label: {
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(TLITheme.card)
                                .frame(height: 64)
                                .overlay(alignment: .topLeading) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(Color(tliHex: draftTLI.accentColorHex))
                                            .frame(width: 34, height: template == .modern ? 4 : 2)
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(TLITheme.rowSeparator)
                                            .frame(width: 50, height: 2)
                                        RoundedRectangle(cornerRadius: 2)
                                            .fill(TLITheme.rowSeparator)
                                            .frame(width: 40, height: 2)
                                    }
                                    .padding(8)
                                }
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(
                                            draftTLI.invoiceTemplate == template ? Color(tliHex: draftTLI.accentColorHex) : TLITheme.rowSeparator,
                                            lineWidth: draftTLI.invoiceTemplate == template ? 2 : 1
                                        )
                                )
                            Text(template.displayName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(TLITheme.text)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var accentTLIPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("主题配色")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            HStack(spacing: 12) {
                ForEach(accentColorsTLI, id: \.self) { hex in
                    Button {
                        draftTLI.accentColorHex = hex
                    } label: {
                        Circle()
                            .fill(Color(tliHex: hex))
                            .frame(width: 30, height: 30)
                            .overlay(
                                Circle()
                                    .stroke(.white, lineWidth: 2)
                                    .padding(2)
                                    .opacity(draftTLI.accentColorHex.uppercased() == hex.uppercased() ? 1 : 0)
                            )
                            .overlay(
                                Circle()
                                    .stroke(Color(tliHex: hex), lineWidth: 2)
                                    .opacity(draftTLI.accentColorHex.uppercased() == hex.uppercased() ? 1 : 0)
                            )
                    }
                    .accessibilityLabel("主题色 \(hex)")
                }
                Spacer()
            }
        }
    }

    private var optionsTLICard: some View {
        TLICard {
            VStack(spacing: 0) {
                Toggle(isOn: $draftTLI.showQuantityRate) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("数量与单价列")
                            .font(.system(size: 14))
                        Text("在发票与 PDF 上显示数量、单价和金额列。")
                            .font(.system(size: 11))
                            .foregroundStyle(TLITheme.secondaryText)
                    }
                }
                .tint(TLITheme.brand)
                .padding(.horizontal, 14)
                .frame(minHeight: TLITheme.rowHeight)
                Divider().padding(.leading, 14)
                VStack(alignment: .leading, spacing: 6) {
                    Text("默认页脚")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(TLITheme.secondaryText)
                    TextEditor(text: $draftTLI.defaultFooter)
                        .font(.system(size: 13))
                        .frame(minHeight: 70)
                }
                .padding(14)
            }
        }
    }

    private var labelsTLICard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("字段名称")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(TLITheme.secondaryText)
            TLICard {
                VStack(spacing: 0) {
                    ForEach(["subtotal", "tax", "discount", "total", "balance", "qty", "rate", "amount"], id: \.self) { key in
                        TLIFormRow(title: SettingsTLIValue.defaultFieldLabels[key] ?? key) {
                            TextField(
                                SettingsTLIValue.defaultFieldLabels[key] ?? key,
                                text: Binding(
                                    get: { draftTLI.fieldLabels[key] ?? "" },
                                    set: { draftTLI.fieldLabels[key] = $0 }
                                )
                            )
                            .multilineTextAlignment(.trailing)
                        }
                        if key != "amount" {
                            Divider().padding(.leading, 14)
                        }
                    }
                }
            }
            Text("留空会恢复默认名称。")
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
        }
    }

    private func saveTLI() {
        for (key, value) in draftTLI.fieldLabels where value.count > 24 {
            errorTLIMessage = "字段名称不能超过 24 个字符"
            return
        }
        Task {
            await workspaceTLI.updateTLISettings { settings in
                settings.invoiceTemplate = draftTLI.invoiceTemplate
                settings.accentColorHex = draftTLI.accentColorHex
                settings.showQuantityRate = draftTLI.showQuantityRate
                settings.defaultFooter = draftTLI.defaultFooter
                settings.fieldLabels = draftTLI.fieldLabels
            }
            workspaceTLI.noticeTLIMessage = "发票设计已保存"
            dismissTLI()
        }
    }
}
