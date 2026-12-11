// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct LineItemTLIEditorSheet: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    let originalTLIItem: LineItemTLIValue
    let isNewTLI: Bool
    let onSaveTLI: (LineItemTLIValue) -> Void

    @State private var itemTLI: LineItemTLIValue
    @State private var saveAsDefaultTLI = false
    @State private var errorTLIMessage: String?
    @State private var savingTLI = false

    init(itemTLI: LineItemTLIValue, isNewTLI: Bool, onSaveTLI: @escaping (LineItemTLIValue) -> Void) {
        self.originalTLIItem = itemTLI
        self.isNewTLI = isNewTLI
        self.onSaveTLI = onSaveTLI
        _itemTLI = State(initialValue: itemTLI)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    TLICard {
                        VStack(spacing: 0) {
                            TLIFormRow(title: "描述") {
                                TextField("项目或服务描述", text: $itemTLI.description, axis: .vertical)
                                    .multilineTextAlignment(.trailing)
                                    .lineLimit(1...3)
                            }
                            Divider().padding(.leading, 14)
                            TLIFormRow(title: "附加详情") {
                                TextField("附加详情（可选）", text: $itemTLI.additionalDetails)
                                    .multilineTextAlignment(.trailing)
                            }
                            Divider().padding(.leading, 14)
                            TLIFormRow(title: "编码") {
                                TextField("可选", text: $itemTLI.code)
                                    .multilineTextAlignment(.trailing)
                            }
                        }
                    }

                    TLICard {
                        VStack(spacing: 0) {
                            TLIFormRow(title: "数量") {
                                TLIAmountField(placeholder: "0", amount: $itemTLI.quantity)
                                    .frame(width: 110)
                            }
                            Divider().padding(.leading, 14)
                            TLIFormRow(title: "单价") {
                                TLIAmountField(placeholder: "0.00", amount: $itemTLI.rate)
                                    .frame(width: 110)
                            }
                            Divider().padding(.leading, 14)
                            TLIFormRow(title: "单位") {
                                Picker("单位", selection: $itemTLI.unitType) {
                                    ForEach(["件", "小时", "天", "千克", "米", "次"], id: \.self) { unit in
                                        Text(unit).tag(unit)
                                    }
                                }
                                .labelsHidden()
                                .tint(TLITheme.secondaryText)
                            }
                        }
                    }

                    TLICard {
                        VStack(spacing: 0) {
                            TLIFormRow(title: "折扣") {
                                Picker("折扣", selection: $itemTLI.discountType) {
                                    ForEach(DiscountTLIType.allCases, id: \.self) { type in
                                        Text(type.displayName).tag(type)
                                    }
                                }
                                .labelsHidden()
                                .tint(TLITheme.secondaryText)
                            }
                            if itemTLI.discountType != .none {
                                Divider().padding(.leading, 14)
                                TLIFormRow(
                                    title: itemTLI.discountType == .percentage ? "折扣百分比" : "折扣金额",
                                    subtitle: itemTLI.discountType == .percentage ? "按行金额的百分比扣减" : "直接从行金额中扣减"
                                ) {
                                    TLIAmountField(placeholder: "0", amount: $itemTLI.discountAmount)
                                        .frame(width: 110)
                                }
                            }
                        }
                    }

                    TLICard {
                        VStack(spacing: 0) {
                            TLIFormRow(title: "税率 (%)") {
                                TLIAmountField(placeholder: "0", amount: $itemTLI.taxRate)
                                    .frame(width: 110)
                            }
                            Divider().padding(.leading, 14)
                            Toggle(isOn: $itemTLI.taxable) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("应税")
                                        .font(.system(size: 14))
                                    Text("关闭后 PDF 上以 * 标注为非应税行项目")
                                        .font(.system(size: 11))
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                            }
                            .tint(TLITheme.brand)
                            .padding(.horizontal, 14)
                            .frame(minHeight: TLITheme.rowHeight)
                            Divider().padding(.leading, 14)
                            Toggle(isOn: $itemTLI.inclusive) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("含税单价")
                                        .font(.system(size: 14))
                                    Text("开启表示单价已包含税额")
                                        .font(.system(size: 11))
                                        .foregroundStyle(TLITheme.secondaryText)
                                }
                            }
                            .tint(TLITheme.brand)
                            .padding(.horizontal, 14)
                            .frame(minHeight: TLITheme.rowHeight)
                        }
                    }

                    TLICard {
                        VStack(alignment: .leading, spacing: 8) {
                            TLIReadOnlySummaryRow(label: "行金额", value: TLIMoney.plain(itemTLI.totalAmount))
                            TLIReadOnlySummaryRow(label: "其中税额", value: TLIMoney.plain(itemTLI.taxAmount))
                            if itemTLI.discountType != .none {
                                TLIReadOnlySummaryRow(label: "折扣", value: "-" + TLIMoney.plain(itemTLI.discountAmountValue))
                            }
                        }
                        .padding(14)
                    }

                    Toggle(isOn: $saveAsDefaultTLI) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("保存到“我的商品”")
                                .font(.system(size: 14))
                            Text("下次开票可直接选用")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                        }
                    }
                    .tint(TLITheme.brand)
                    .padding(.horizontal, 4)

                    if let errorTLIMessage {
                        TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                    }
                }
                .padding(16)
            }
            .background(TLITheme.background)
            .navigationTitle(isNewTLI ? "新增行项目" : "编辑行项目")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismissTLI() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button {
                    saveTLI()
                } label: {
                    if savingTLI {
                        ProgressView().tint(.white)
                    } else {
                        Text("保存行项目")
                    }
                }
                .buttonStyle(TLIPrimaryButtonStyle())
                .disabled(savingTLI)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.white)
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private func saveTLI() {
        errorTLIMessage = nil
        let trimmed = itemTLI.description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorTLIMessage = "请填写行项目描述"
            return
        }
        guard itemTLI.quantity >= 0, itemTLI.rate >= 0, itemTLI.taxRate >= 0, itemTLI.discountAmount >= 0 else {
            errorTLIMessage = "数量、单价、折扣和税率必须是非负数字"
            return
        }
        if itemTLI.discountType == .flatAmount, itemTLI.discountAmount > itemTLI.grossAmount {
            errorTLIMessage = "固定折扣不能超过行金额"
            return
        }
        if itemTLI.discountType == .percentage, itemTLI.discountAmount > 100 {
            errorTLIMessage = "折扣百分比不能超过 100%"
            return
        }
        itemTLI.description = trimmed
        itemTLI.total = itemTLI.totalAmount
        savingTLI = true
        if saveAsDefaultTLI {
            let catalogItem = ItemTLIRecord(
                description: itemTLI.description,
                code: itemTLI.code,
                rate: itemTLI.rate,
                discountType: itemTLI.discountType,
                discountAmount: itemTLI.discountAmount,
                taxRate: itemTLI.taxRate,
                taxable: itemTLI.taxable,
                unitType: itemTLI.unitType
            )
            Task {
                _ = await workspaceTLI.applyTLISilently(.saveTLIItem(catalogItem))
                savingTLI = false
                onSaveTLI(itemTLI)
                dismissTLI()
            }
        } else {
            savingTLI = false
            onSaveTLI(itemTLI)
            dismissTLI()
        }
    }
}
