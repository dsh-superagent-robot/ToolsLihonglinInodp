// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI

enum ClientTLISort: String, CaseIterable {
    case name, amountDescending, amountAscending, recent

    var displayName: String {
        switch self {
        case .name: "名称升序"
        case .amountDescending: "金额从高到低"
        case .amountAscending: "金额从低到高"
        case .recent: "最近活动"
        }
    }
}

struct ClientsTLIListScreen: View {
    let hidesTabBarTLI: Bool

    init(hidesTabBarTLI: Bool = false) {
        self.hidesTabBarTLI = hidesTabBarTLI
    }

    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @State private var queryTLI = ""
    @State private var sortTLI: ClientTLISort = .name
    @State private var showingTLINewClient = false
    @State private var showingTLIImportConfirm = false
    @State private var importTLIError: String?
    @State private var importingTLI = false

    private var filteredTLI: [ClientTLIRecord] {
        let trimmed = queryTLI.trimmingCharacters(in: .whitespacesAndNewlines)
        var list = workspaceTLI.clientsTLI
        if !trimmed.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
        }
        switch sortTLI {
        case .name:
            return list.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .amountDescending:
            return list.sorted { totalTLI($0) > totalTLI($1) }
        case .amountAscending:
            return list.sorted { totalTLI($0) < totalTLI($1) }
        case .recent:
            return list.sorted { $0.createdAt > $1.createdAt }
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            TLITheme.background.ignoresSafeArea()
            if workspaceTLI.clientsTLI.isEmpty {
                ScrollView {
                    TLIEmptyStateView(
                        icon: "person.2",
                        title: "你的客户会显示在这里",
                        detail: "点击右下角加号创建客户，或从通讯录导入。"
                    )
                    .padding(.top, 40)
                }
            } else {
                List {
                    ForEach(filteredTLI) { client in
                        NavigationLink {
                            ClientDetailTLIScreen(clientTLIID: client.id)
                        } label: {
                            clientTLIRow(client)
                        }
                        .listRowBackground(TLITheme.card)
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            Button(role: .destructive) {
                                Task { _ = await workspaceTLI.applyTLISilently(.deleteTLIClient(client.id)) }
                            } label: {
                                Label("删除", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .searchable(text: $queryTLI, prompt: "客户名称")
            }

            Button {
                showingTLINewClient = true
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
            .accessibilityLabel("新建客户")
        }
        .navigationTitle("客户")
        .navigationBarTitleDisplayMode(.large)
        .toolbar(hidesTabBarTLI ? .hidden : .automatic, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("排序", selection: $sortTLI) {
                        ForEach(ClientTLISort.allCases, id: \.self) { sort in
                            Text(sort.displayName).tag(sort)
                        }
                    }
                    Divider()
                    Button {
                        showingTLIImportConfirm = true
                    } label: {
                        Label("从通讯录导入", systemImage: "person.crop.rectangle.badge.plus")
                    }
                    .disabled(importingTLI)
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
                .accessibilityLabel("客户选项")
            }
        }
        .sheet(isPresented: $showingTLINewClient) {
            NavigationStack {
                ClientEditTLIScreen(clientTLI: nil, onSavedTLI: { _ in })
                    .environmentObject(workspaceTLI)
            }
        }
        .alert("从通讯录导入客户？", isPresented: $showingTLIImportConfirm) {
            Button("导入") { Task { await importTLIContacts() } }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将读取联系人姓名、电话、邮箱和地址，仅保存在本机，不会上传服务器。")
        }
        .alert("导入失败", isPresented: Binding(
            get: { importTLIError != nil },
            set: { if !$0 { importTLIError = nil } }
        )) {
            Button("知道了", role: .cancel) { importTLIError = nil }
        } message: {
            Text(importTLIError ?? "")
        }
    }

    private func clientTLIRow(_ client: ClientTLIRecord) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(client.displayName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(TLITheme.text)
                    if client.isIncomplete {
                        TLIBadge(text: "不完整", color: TLITheme.iconOrange)
                    }
                }
                Text("\(workspaceTLI.currentTLISnapshot?.invoiceTLICount(clientID: client.id) ?? 0) 张发票")
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.secondaryText)
                Text("合作始于 \(TLIDateFormat.string(client.createdAt, style: workspaceTLI.activeTLISettings.dateStyle))")
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.secondaryText)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text("累计开票")
                    .font(.system(size: 10))
                    .foregroundStyle(TLITheme.placeholderText)
                Text(TLIMoney.string(totalTLI(client), code: workspaceTLI.activeTLISettings.currencyCode))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(TLITheme.text)
            }
            TLIRowChevron()
        }
        .padding(.vertical, 10)
    }

    private func totalTLI(_ client: ClientTLIRecord) -> Decimal {
        workspaceTLI.currentTLISnapshot?.totalTLIBilled(clientID: client.id) ?? 0
    }

    private func importTLIContacts() async {
        importingTLI = true
        defer { importingTLI = false }
        do {
            let clients = try await ContactsTLIImporter.importTLIClients()
            guard !clients.isEmpty else {
                importTLIError = "没有找到可导入的联系人。"
                return
            }
            try await workspaceTLI.applyTLI(.importTLIClients(clients))
            workspaceTLI.noticeTLIMessage = "已导入 \(clients.count) 位客户"
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            workspaceTLI.noticeTLIMessage = nil
        } catch ContactsTLIError.denied {
            importTLIError = "请在系统设置中允许访问通讯录后再导入客户。"
        } catch {
            importTLIError = error.localizedDescription
        }
    }
}

struct ClientPickerTLISheet: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @Environment(\.dismiss) private var dismissTLI
    @State private var queryTLI = ""
    @State private var showingTLINewClient = false
    let selectedTLIID: UUID?
    let onSelectTLI: (ClientTLIRecord) -> Void

    private var filteredTLI: [ClientTLIRecord] {
        let trimmed = queryTLI.trimmingCharacters(in: .whitespacesAndNewlines)
        let list = workspaceTLI.clientsTLI.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
        guard !trimmed.isEmpty else { return list }
        return list.filter { $0.name.localizedCaseInsensitiveContains(trimmed) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if workspaceTLI.clientsTLI.isEmpty {
                    TLIEmptyStateView(icon: "person.2", title: "还没有客户", detail: "先新建一位客户，即可回填发票抬头。")
                } else {
                    List(filteredTLI) { client in
                        Button {
                            onSelectTLI(client)
                            dismissTLI()
                        } label: {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(client.displayName)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundStyle(TLITheme.text)
                                    if !client.email.isEmpty {
                                        Text(client.email)
                                            .font(.system(size: 11))
                                            .foregroundStyle(TLITheme.secondaryText)
                                    }
                                }
                                Spacer()
                                if selectedTLIID == client.id {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(TLITheme.brand)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .searchable(text: $queryTLI, prompt: "搜索客户")
            .navigationTitle("选择客户")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismissTLI() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingTLINewClient = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("新建客户")
                }
            }
            .sheet(isPresented: $showingTLINewClient) {
                NavigationStack {
                    ClientEditTLIScreen(clientTLI: nil, onSavedTLI: { client in
                        onSelectTLI(client)
                        dismissTLI()
                    })
                    .environmentObject(workspaceTLI)
                }
            }
        }
    }
}
