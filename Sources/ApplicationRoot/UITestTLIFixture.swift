// Architecture: PortsAndAdapters
// Layer: Application root (debug fixture only)
import Foundation

#if DEBUG
enum UITestTLIFixture {
    static func prepareTLI(storeURLTLI: URL) {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-TLI_UI_TEST_RESET") {
            try? FileManager.default.removeItem(at: storeURLTLI)
            UserDefaults.standard.removeObject(forKey: "tli.anonymous.identifier")
            return
        }
        guard arguments.contains("-TLI_UI_TEST_SEED") else { return }
        let snapshot = makeTLISnapshot()
        do {
            let data = try JSONEncoder().encode(DiskTLIEnvelope(schemaTLIVersion: 1, currentTLISnapshot: snapshot))
            try data.write(to: storeURLTLI, options: .atomic)
        } catch {
            // Fixture failure should not block manual use of the app.
        }
    }

    private static func makeTLISnapshot() -> RecordsTLISnapshot {
        let now = Date()
        let calendar = Calendar.current

        var settings = SettingsTLIValue.default
        settings.onboardingCompleted = true
        settings.businessName = "青禾设计工作室"
        settings.businessNumber = "QH-2026"
        settings.businessEmail = "hello@qinghe.example"
        settings.businessPhone = "021-5555-0136"
        settings.businessWebsite = "qinghe.example"
        settings.address1 = "上海市静安区愚园路 88 号"
        settings.address2 = "创意园 3 号楼 502"
        settings.defaultFooter = "感谢您的合作，期待继续为您服务。"
        settings.invoiceCounter = 3
        settings.estimateCounter = 2
        settings.currencyCode = "USD"
        settings.dateStyle = .monthDayYear

        let client1 = ClientTLIRecord(
            name: "林向晨",
            email: "lin@example.com",
            phone: "138-0000-1234",
            contact: "林向晨",
            address1: "杭州市西湖区文三路 21 号",
            createdAt: calendar.date(byAdding: .month, value: -8, to: now) ?? now
        )
        let client2 = ClientTLIRecord(
            name: "远山咖啡",
            email: "cafe@example.com",
            phone: "139-0000-5566",
            contact: "周远",
            address1: "上海市徐汇区永嘉路 120 号",
            createdAt: calendar.date(byAdding: .month, value: -4, to: now) ?? now
        )
        let client3 = ClientTLIRecord(
            name: "魏如舟",
            email: "wei@example.com",
            mobile: "137-0000-9988",
            address1: "苏州市姑苏区平江路 9 号",
            createdAt: calendar.date(byAdding: .month, value: -2, to: now) ?? now
        )

        let item1 = ItemTLIRecord(
            description: "品牌视觉设计",
            code: "BRAND-01",
            rate: 4800,
            taxRate: 8,
            taxable: true,
            unitType: "项"
        )
        let item2 = ItemTLIRecord(
            description: "网站维护",
            code: "WEB-02",
            rate: 1200,
            taxRate: 6,
            taxable: true,
            unitType: "小时"
        )

        let invoice1 = RecordsTLIRecord(
            kind: .invoice,
            number: "INV0001",
            client: client1,
            issueDate: calendar.date(byAdding: .day, value: -40, to: now) ?? now,
            dueDate: calendar.date(byAdding: .day, value: -10, to: now) ?? now,
            terms: PaymentTLITerms(kind: .fixed, days: 30),
            poNumber: "PO-2026-018",
            currencyCode: "USD",
            items: [
                LineItemTLIValue(description: "品牌视觉设计", additionalDetails: "含标志与基础规范", quantity: 1, rate: 4800, taxRate: 8, taxable: true, unitType: "项"),
                LineItemTLIValue(description: "名片印刷", quantity: 200, rate: 1.2, taxRate: 8, taxable: true, unitType: "张")
            ],
            taxScope: .onTotal,
            taxRate: 8,
            payments: [PaymentTLIRecord(amount: 1000, date: calendar.date(byAdding: .day, value: -15, to: now) ?? now, method: .bank)],
            notes: "感谢您的信任，设计文件已交付。",
            paypalEmail: "hello@qinghe.example",
            status: .sent,
            events: [
                DocumentTLIEvent(kind: .created, date: calendar.date(byAdding: .day, value: -40, to: now) ?? now, detail: "INV0001"),
                DocumentTLIEvent(kind: .sent, date: calendar.date(byAdding: .day, value: -39, to: now) ?? now, detail: "系统投递"),
                DocumentTLIEvent(kind: .paid, date: calendar.date(byAdding: .day, value: -15, to: now) ?? now, detail: "1000.00")
            ],
            createdAt: calendar.date(byAdding: .day, value: -40, to: now) ?? now,
            updatedAt: calendar.date(byAdding: .day, value: -15, to: now) ?? now
        )

        let invoice2 = RecordsTLIRecord(
            kind: .invoice,
            number: "INV0002",
            client: client2,
            issueDate: calendar.date(byAdding: .day, value: -20, to: now) ?? now,
            dueDate: calendar.date(byAdding: .day, value: -6, to: now) ?? now,
            terms: PaymentTLITerms(kind: .fixed, days: 14),
            currencyCode: "USD",
            items: [LineItemTLIValue(description: "咖啡菜单排版", quantity: 1, rate: 1200, taxable: false, unitType: "项")],
            payments: [PaymentTLIRecord(amount: 1200, date: calendar.date(byAdding: .day, value: -8, to: now) ?? now, method: .creditCard)],
            notes: "菜单已更新，谢谢。",
            status: .sent,
            events: [
                DocumentTLIEvent(kind: .created, date: calendar.date(byAdding: .day, value: -20, to: now) ?? now),
                DocumentTLIEvent(kind: .paid, date: calendar.date(byAdding: .day, value: -8, to: now) ?? now, detail: "1200.00")
            ],
            createdAt: calendar.date(byAdding: .day, value: -20, to: now) ?? now,
            updatedAt: calendar.date(byAdding: .day, value: -8, to: now) ?? now
        )

        let invoice3 = RecordsTLIRecord(
            kind: .invoice,
            number: "INV0003",
            client: client3,
            issueDate: calendar.date(byAdding: .day, value: -50, to: now) ?? now,
            dueDate: calendar.date(byAdding: .day, value: -20, to: now) ?? now,
            terms: PaymentTLITerms(kind: .fixed, days: 30),
            currencyCode: "USD",
            items: [
                LineItemTLIValue(description: "包装设计", quantity: 3, rate: 900, taxRate: 6, taxable: true, unitType: "项"),
                LineItemTLIValue(description: "打样费", quantity: 1, rate: 260, taxRate: 6, taxable: true, unitType: "次")
            ],
            taxScope: .perItem,
            notes: "打样完成后进入量产。",
            status: .sent,
            events: [
                DocumentTLIEvent(kind: .created, date: calendar.date(byAdding: .day, value: -50, to: now) ?? now),
                DocumentTLIEvent(kind: .sent, date: calendar.date(byAdding: .day, value: -49, to: now) ?? now, detail: "系统投递")
            ],
            createdAt: calendar.date(byAdding: .day, value: -50, to: now) ?? now,
            updatedAt: calendar.date(byAdding: .day, value: -49, to: now) ?? now
        )

        let estimate1 = RecordsTLIRecord(
            kind: .estimate,
            number: "EST0001",
            client: client2,
            issueDate: calendar.date(byAdding: .day, value: -6, to: now) ?? now,
            dueDate: calendar.date(byAdding: .day, value: 14, to: now) ?? now,
            terms: PaymentTLITerms(kind: .fixed, days: 14),
            currencyCode: "USD",
            items: [LineItemTLIValue(description: "门店导视方案", quantity: 1, rate: 3600, taxable: false, unitType: "项")],
            notes: "报价有效期 14 天。",
            estimateStatus: .open,
            events: [DocumentTLIEvent(kind: .created, date: calendar.date(byAdding: .day, value: -6, to: now) ?? now)],
            createdAt: calendar.date(byAdding: .day, value: -6, to: now) ?? now,
            updatedAt: calendar.date(byAdding: .day, value: -6, to: now) ?? now
        )

        let estimate2 = RecordsTLIRecord(
            kind: .estimate,
            number: "EST0002",
            client: client3,
            issueDate: calendar.date(byAdding: .day, value: -35, to: now) ?? now,
            dueDate: calendar.date(byAdding: .day, value: -20, to: now) ?? now,
            terms: PaymentTLITerms(kind: .fixed, days: 14),
            currencyCode: "USD",
            items: [LineItemTLIValue(description: "礼盒结构设计", quantity: 1, rate: 2200, taxable: false, unitType: "项")],
            notes: "已转为发票。",
            estimateStatus: .closed,
            events: [DocumentTLIEvent(kind: .converted, date: calendar.date(byAdding: .day, value: -28, to: now) ?? now, detail: "INV0003")],
            createdAt: calendar.date(byAdding: .day, value: -35, to: now) ?? now,
            updatedAt: calendar.date(byAdding: .day, value: -28, to: now) ?? now
        )

        let expense1 = ExpenseTLIRecord(
            merchant: "纸品供应商",
            description: "名片纸样采购",
            category: .materials,
            taxAmount: 12,
            total: 212,
            date: calendar.date(byAdding: .day, value: -12, to: now) ?? now
        )
        let expense2 = ExpenseTLIRecord(
            merchant: "城市交通",
            description: "客户现场沟通",
            category: .travel,
            taxAmount: 0,
            total: 86,
            date: calendar.date(byAdding: .day, value: -4, to: now) ?? now
        )

        var recurring = RecurringTLISeries(
            name: "远山咖啡 · 月度维护",
            template: invoice2,
            frequency: .monthly,
            intervalCount: 1,
            startDate: calendar.date(byAdding: .day, value: 7, to: now) ?? now,
            endCondition: .afterCount,
            occurrenceLimit: 12,
            isActive: true,
            isEnded: false,
            isDraft: false,
            note: "每月网站维护"
        )
        recurring.nextDate = calendar.date(byAdding: .day, value: 7, to: now) ?? now

        return RecordsTLISnapshot(
            recordTLIRevision: 1,
            storedTLIDocuments: [invoice1, invoice2, invoice3, estimate1, estimate2],
            storedTLIClients: [client1, client2, client3],
            storedTLIItems: [item1, item2],
            storedTLIExpenses: [expense1, expense2],
            storedTLIRecurring: [recurring],
            activeTLISettings: settings
        )
    }
}
#endif
