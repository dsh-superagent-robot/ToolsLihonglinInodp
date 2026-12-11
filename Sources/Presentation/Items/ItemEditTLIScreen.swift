// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct ItemEditTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI

    let originalTLIItem: ItemTLIRecord?
    @State private var draftTLI: ItemTLIRecord
    @State private var errorTLIMessage: String?
    @State private var showingTLIDelete = false

    init(itemTLI: ItemTLIRecord?) {
        originalTLIItem = itemTLI
        _draftTLI = State(initialValue: itemTLI ?? ItemTLIRecord())
    }

    private var isNewTLI: Bool { originalTLIItem == nil }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                TLICard {
                    VStack(spacing: 0) {
                        TLIFormRow(title: "描述") {
                            TextField("商品或服务描述", text: $draftTLI.description)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "编码") {
                            TextField("可选", text: $draftTLI.code)
                                .multilineTextAlignment(.trailing)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "单位") {
                            Picker("单位", selection: $draftTLI.unitType) {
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
                        TLIFormRow(title: "单价") {
                            TLIAmountField(placeholder: "0.00", amount: $draftTLI.rate)
                                .frame(width: 110)
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "折扣") {
                            Picker("折扣", selection: $draftTLI.discountType) {
                                ForEach(DiscountTLIType.allCases, id: \.self) { type in
                                    Text(type.displayName).tag(type)
                                }
                            }
                            .labelsHidden()
                            .tint(TLITheme.secondaryText)
                        }
                        if draftTLI.discountType != .none {
                            Divider().padding(.leading, 14)
                            TLIFormRow(title: "折扣金额") {
                                TLIAmountField(placeholder: "0", amount: $draftTLI.discountAmount)
                                    .frame(width: 110)
                            }
                        }
                        Divider().padding(.leading, 14)
                        TLIFormRow(title: "税率 (%)") {
                            TLIAmountField(placeholder: "0", amount: $draftTLI.taxRate)
                                .frame(width: 110)
                        }
                        Divider().padding(.leading, 14)
                        Toggle(isOn: $draftTLI.taxable) {
                            Text("应税")
                                .font(.system(size: 14))
                        }
                        .tint(TLITheme.brand)
                        .padding(.horizontal, 14)
                        .frame(minHeight: TLITheme.rowHeight)
                    }
                }

                if let errorTLIMessage {
                    TLIBanner(kindTLI: .error, textTLI: errorTLIMessage)
                }

                if !isNewTLI {
                    Button("删除商品", role: .destructive) {
                        showingTLIDelete = true
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(TLITheme.danger)
                }
            }
            .padding(16)
        }
        .background(TLITheme.background)
        .navigationTitle(isNewTLI ? "新建商品" : "编辑商品")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("保存") { saveTLI() }
                    .fontWeight(.semibold)
            }
        }
        .alert("删除商品？", isPresented: $showingTLIDelete) {
            Button("删除", role: .destructive) {
                Task {
                    _ = await workspaceTLI.applyTLISilently(.deleteTLIItem(draftTLI.id))
                    dismissTLI()
                }
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("此操作不可撤销。")
        }
    }

    private func saveTLI() {
        let description = draftTLI.description.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !description.isEmpty else {
            errorTLIMessage = "请填写商品或服务描述"
            return
        }
        guard draftTLI.rate >= 0, draftTLI.taxRate >= 0, draftTLI.discountAmount >= 0 else {
            errorTLIMessage = "金额必须是非负数字"
            return
        }
        draftTLI.description = description
        Task {
            do {
                _ = try await workspaceTLI.applyTLI(.saveTLIItem(draftTLI))
                dismissTLI()
            } catch {
                errorTLIMessage = error.localizedDescription
            }
        }
    }
}
