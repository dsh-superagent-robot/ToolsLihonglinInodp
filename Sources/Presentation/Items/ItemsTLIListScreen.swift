// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

struct ItemsTLIListScreen: View {
    let hidesTabBarTLI: Bool

    init(hidesTabBarTLI: Bool = false) {
        self.hidesTabBarTLI = hidesTabBarTLI
    }

    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @State private var queryTLI = ""
    @State private var showingTLINew = false
    @State private var editingTLIItem: ItemTLIRecord?
    @State private var deletingTLIItem: ItemTLIRecord?

    private var filteredTLI: [ItemTLIRecord] {
        let all = workspaceTLI.itemsTLI.sorted { $0.description.localizedCompare($1.description) == .orderedAscending }
        let trimmed = queryTLI.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return all }
        return all.filter { $0.description.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TLITheme.background.ignoresSafeArea()
            if workspaceTLI.itemsTLI.isEmpty {
                ScrollView {
                    TLIEmptyStateView(
                        icon: "square.grid.2x2",
                        title: "管理常用商品与服务",
                        detail: "在这里管理你经常开票的商品或服务项目。"
                    )
                    .padding(.top, 40)
                }
            } else {
                List {
                    ForEach(filteredTLI) { item in
                        Button {
                            editingTLIItem = item
                        } label: {
                            itemTLIRow(item)
                        }
                        .listRowBackground(TLITheme.card)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                deletingTLIItem = item
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .searchable(text: $queryTLI, prompt: "搜索商品或服务")
            }

            Button {
                showingTLINew = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(TLITheme.brand))
                    .shadow(color: TLITheme.brand.opacity(0.35), radius: 8, y: 4)
            }
            .padding(.trailing, 20)
            .padding(.bottom, 20)
            .accessibilityLabel("新建商品")
        }
        .navigationTitle("商品")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(hidesTabBarTLI ? .hidden : .automatic, for: .tabBar)
        .sheet(isPresented: $showingTLINew) {
            NavigationStack {
                ItemEditTLIScreen(itemTLI: nil)
                    .environmentObject(workspaceTLI)
            }
        }
        .sheet(item: $editingTLIItem) { item in
            NavigationStack {
                ItemEditTLIScreen(itemTLI: item)
                    .environmentObject(workspaceTLI)
            }
        }
        .alert("删除商品？", isPresented: Binding(
            get: { deletingTLIItem != nil },
            set: { if !$0 { deletingTLIItem = nil } }
        )) {
            Button("删除", role: .destructive) {
                if let item = deletingTLIItem {
                    Task { _ = await workspaceTLI.applyTLISilently(.deleteTLIItem(item.id)) }
                }
                deletingTLIItem = nil
            }
            Button("取消", role: .cancel) { deletingTLIItem = nil }
        } message: {
            Text("已放入发票的行项目不会受到影响。")
        }
    }

    private func itemTLIRow(_ item: ItemTLIRecord) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(item.description.isEmpty ? "未命名商品" : item.description)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(TLITheme.text)
                HStack(spacing: 6) {
                    if !item.code.isEmpty {
                        Text(item.code)
                    }
                    Text(item.unitType)
                    if item.taxable {
                        Text("应税 \(item.taxRate.tliString)%")
                    }
                }
                .font(.system(size: 11))
                .foregroundStyle(TLITheme.secondaryText)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(TLIMoney.string(item.rate, code: workspaceTLI.activeTLISettings.currencyCode))
                    .font(.system(size: 14, weight: .semibold))
                if item.discountType != .none {
                    Text(item.discountType.displayName)
                        .font(.system(size: 10))
                        .foregroundStyle(TLITheme.secondaryText)
                }
            }
            TLIRowChevron()
        }
        .padding(.vertical, 8)
    }
}
