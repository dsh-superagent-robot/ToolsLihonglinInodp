// Architecture: PortsAndAdapters
// Layer: Presentation
import SwiftUI
import MessageUI

struct MoreTLIScreen: View {
    @EnvironmentObject private var workspaceTLI: WorkspaceTLIStore
    @EnvironmentObject private var subscriptionTLI: SubscriptionTLIManager

    @State private var showingTLIPaywall = false
    @State private var showingTLIDeleteAll = false
    @State private var deleteAllTLIText = ""
    @State private var showingTLIExportChoice = false
    @State private var exportTLIType: ExportTLIType?
    @State private var exportShareURL: URL?
    @State private var exportShareItem: ExportShareItem?
    @State private var errorTLIMessage: String?
    @State private var showingTLIGuide = false

    var body: some View {
        List {
            Section {
                NavigationLink {
                    AssistantTLIScreen()
                } label: {
                    moreTLIRow(icon: "wand.and.stars", color: TLITheme.iconOrange, title: "AI 助理", subtitle: "准备催款提醒，由你确认后发送")
                }
                NavigationLink {
                    ReportsTLIScreen()
                } label: {
                    moreTLIRow(icon: "chart.bar", color: TLITheme.brand, title: "报表", subtitle: "收入、回款与客户洞察")
                }
                NavigationLink {
                    RecurringTLIScreen()
                } label: {
                    moreTLIRow(icon: "arrow.triangle.2.circlepath", color: TLITheme.success, title: "周期发票", subtitle: "按计划自动生成发票草稿")
                }
                NavigationLink {
                    ExpensesTLIScreen()
                } label: {
                    moreTLIRow(icon: "creditcard", color: TLITheme.iconOrange, title: "费用", subtitle: "记录材料、差旅与其他支出")
                }
                Button {
                    showingTLIExportChoice = true
                } label: {
                    moreTLIRow(icon: "square.and.arrow.up", color: TLITheme.brand, title: "导出数据", subtitle: "发票、客户与支出 CSV")
                }
            } header: {
                Text("业务工具")
            }

            Section {
                Button {
                    showingTLIPaywall = true
                } label: {
                    HStack(spacing: 12) {
                        iconTLI("sparkles", color: TLITheme.brand)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("会员中心")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(TLITheme.text)
                            Text(subscriptionTLI.membershipTLIActive ? "会员有效，可无限开票" : "免费版每月 4 张发票，订阅解锁")
                                .font(.system(size: 11))
                                .foregroundStyle(TLITheme.secondaryText)
                        }
                        Spacer()
                        if subscriptionTLI.membershipTLIActive {
                            TLIBadge(text: "已订阅", color: TLITheme.success)
                        } else {
                            TLIRowChevron()
                        }
                    }
                    .padding(.vertical, 6)
                }
                Button {
                    showingTLIGuide = true
                } label: {
                    moreTLIRow(icon: "questionmark.bubble", color: TLITheme.iconOrange, title: "功能导览", subtitle: "查看发票、签名与收款提示")
                }
            } header: {
                Text("订阅与导览")
            }

            Section {
                NavigationLink {
                    BusinessDetailsTLIScreen(settingsTLI: workspaceTLI.activeTLISettings)
                        .environmentObject(workspaceTLI)
                } label: {
                    moreTLIRow(icon: "building.2", color: TLITheme.brand, title: "业务信息", subtitle: "名称、联系方式、标志 与页脚")
                }
                NavigationLink {
                    RegionTLIScreen(settingsTLI: workspaceTLI.activeTLISettings)
                        .environmentObject(workspaceTLI)
                } label: {
                    moreTLIRow(icon: "globe", color: TLITheme.success, title: "区域", subtitle: "语言、货币与日期格式")
                }
                NavigationLink {
                    DesignTLIScreen(settingsTLI: workspaceTLI.activeTLISettings)
                        .environmentObject(workspaceTLI)
                } label: {
                    moreTLIRow(icon: "paintpalette", color: TLITheme.iconOrange, title: "发票设计", subtitle: "模板、配色与字段名称")
                }
                NavigationLink {
                    BackupTLIScreen()
                        .environmentObject(workspaceTLI)
                } label: {
                    moreTLIRow(icon: "externaldrive", color: TLITheme.secondaryText, title: "备份与恢复", subtitle: "本机备份、恢复与删除全部记录")
                }
            } header: {
                Text("设置")
            }

            Section {
                NavigationLink {
                    SupportTLIScreen()
                } label: {
                    moreTLIRow(icon: "lifebuoy", color: TLITheme.brand, title: "帮助与支持", subtitle: "常见问题、联系支持与反馈")
                }
                NavigationLink {
                    AboutTLIScreen()
                } label: {
                    moreTLIRow(icon: "info.circle", color: TLITheme.secondaryText, title: "关于", subtitle: "版本、隐私与服务条款")
                }
                Link(destination: URL(string: "https://dailymaster.net/chijie/privacy.html")!) {
                    moreTLIRow(icon: "hand.raised", color: TLITheme.success, title: "隐私政策", subtitle: "查看数据与隐私说明")
                }
                if let supportURL = supportMailURL {
                    Link(destination: supportURL) {
                        moreTLIRow(icon: "envelope", color: TLITheme.iconOrange, title: "联系支持", subtitle: TLIAppEnvironment.supportEmail)
                    }
                }
            } header: {
                Text("支持")
            }

            Section {
                Button {
                    deleteAllTLIText = ""
                    showingTLIDeleteAll = true
                } label: {
                    moreTLIRow(icon: "trash", color: TLITheme.danger, title: "删除全部记录", subtitle: "只清除本机业务数据")
                }
            } footer: {
                Text("版本 1.0.0 · 数据保存在本机")
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.placeholderText)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(TLITheme.background)
        .navigationTitle("更多")
        .fullScreenCover(isPresented: $showingTLIPaywall) {
            SubscriptionTLIScreen(onCloseTLI: { showingTLIPaywall = false })
                .environmentObject(workspaceTLI)
                .environmentObject(subscriptionTLI)
        }
        .sheet(isPresented: $showingTLIGuide) {
            GuideTLISheet()
        }
        .sheet(item: $exportTLIType) { type in
            ExportFilterTLIScreen(typeTLI: type) { filter in
                exportTLI(filter)
            }
        }
        .sheet(item: $exportShareItem) { item in
            TLIActivityView(activityTLIItems: [item.urlTLI])
        }
        .confirmationDialog("选择导出内容", isPresented: $showingTLIExportChoice, titleVisibility: .visible) {
            Button("发票汇总") { exportTLIType = .invoices }
            Button("客户清单") { exportTLIType = .clients }
            Button("支出汇总") { exportTLIType = .expenses }
            Button("取消", role: .cancel) {}
        }
        .alert("删除全部记录？", isPresented: $showingTLIDeleteAll) {
            TextField("输入“删除全部”确认", text: $deleteAllTLIText)
            Button("删除", role: .destructive) {
                guard deleteAllTLIText == "删除全部" else {
                    errorTLIMessage = "确认文字不正确，未删除任何数据。"
                    return
                }
                Task {
                    _ = await workspaceTLI.applyTLISilently(.deleteAllTLIBusinessData)
                    workspaceTLI.noticeTLIMessage = "已删除全部业务数据"
                    deleteAllTLIText = ""
                }
            }
            Button("取消", role: .cancel) { deleteAllTLIText = "" }
        } message: {
            Text("只清除本机业务数据，保留设置与订阅状态。此操作不可撤销，建议先备份。")
        }
        .alert("操作失败", isPresented: Binding(
            get: { errorTLIMessage != nil },
            set: { if !$0 { errorTLIMessage = nil } }
        )) {
            Button("知道了", role: .cancel) { errorTLIMessage = nil }
        } message: {
            Text(errorTLIMessage ?? "")
        }
    }

    private var supportMailURL: URL? {
        URL(string: "mailto:\(TLIAppEnvironment.supportEmail)")
    }

    private func moreTLIRow(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            iconTLI(icon, color: color)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(TLITheme.text)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(TLITheme.secondaryText)
            }
            Spacer()
        }
        .padding(.vertical, 5)
    }

    private func iconTLI(_ name: String, color: Color) -> some View {
        Image(systemName: name)
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(color)
            .frame(width: 32, height: 32)
            .background(color.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func exportTLI(_ filter: ExportTLIFilterValue) {
        let settings = workspaceTLI.activeTLISettings
        let data: Data?
        switch filter.typeTLI {
        case .invoices:
            data = ExportTLICSVBuilder.invoicesTLICSV(
                documentsTLI: workspaceTLI.documentsTLI.filter {
                    $0.issueDate >= filter.fromTLI && $0.issueDate < filter.toTLI
                },
                dateStyleTLI: settings.dateStyle
            )
        case .clients:
            data = ExportTLICSVBuilder.clientsTLICSV(
                clientsTLI: workspaceTLI.clientsTLI,
                snapshotTLI: workspaceTLI.currentTLISnapshot ?? RecordsTLISnapshot(),
                dateStyleTLI: settings.dateStyle
            )
        case .expenses:
            data = ExportTLICSVBuilder.expensesTLICSV(
                expensesTLI: workspaceTLI.expensesTLI.filter {
                    $0.date >= filter.fromTLI && $0.date < filter.toTLI
                },
                currencyTLI: settings.currencyCode,
                dateStyleTLI: settings.dateStyle
            )
        }
        guard let data else {
            errorTLIMessage = "导出失败"
            return
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(filter.fileNameTLI).csv")
        do {
            try data.write(to: url, options: .atomic)
            exportShareItem = ExportShareItem(urlTLI: url)
        } catch {
            errorTLIMessage = "导出失败"
        }
    }
}

struct ExportShareItem: Identifiable {
    let id = UUID()
    let urlTLI: URL
}

struct GuideTLISheet: View {
    @Environment(\.dismiss) private var dismissTLI
    @State private var pageTLI = 0

    private let stepsTLI: [(String, String, String)] = [
        ("doc.badge.plus", "创建发票", "在发票 Tab 点击右下角加号。填写客户、行项目与付款条款。"),
        ("person.text.rectangle", "选择客户", "客户可从客户 Tab 创建，也可从通讯录导入。"),
        ("signature", "签名与照片", "编辑页支持手写签名、拍照和相册照片。"),
        ("doc.richtext", "预览 PDF", "切换到“预览”查看 PDF，支持分享、打印、邮件与短信。"),
        ("checkmark.circle", "标记付款", "在摘要区标记已付或撤销付款，余额会实时更新。"),
        ("chart.bar", "查看报表", "会员可在“更多 → 报表”查看收入与客户洞察。")
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                TabView(selection: $pageTLI) {
                    ForEach(Array(stepsTLI.enumerated()), id: \.offset) { index, step in
                        VStack(spacing: 14) {
                            Spacer()
                            Image(systemName: step.0)
                                .font(.system(size: 52, weight: .light))
                                .foregroundStyle(TLITheme.brand)
                            Text(step.1)
                                .font(.system(size: 22, weight: .bold))
                            Text(step.2)
                                .font(.system(size: 14))
                                .foregroundStyle(TLITheme.secondaryText)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 30)
                            Spacer()
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                HStack {
                    Button("上一步") {
                        if pageTLI > 0 { pageTLI -= 1 }
                    }
                    .disabled(pageTLI == 0)
                    Spacer()
                    Button(pageTLI == stepsTLI.count - 1 ? "完成" : "下一步") {
                        if pageTLI == stepsTLI.count - 1 {
                            dismissTLI()
                        } else {
                            pageTLI += 1
                        }
                    }
                    .fontWeight(.semibold)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 10)
            }
            .navigationTitle("功能导览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismissTLI() }
                }
            }
        }
        .presentationDetents([.large])
    }
}
