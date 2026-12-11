import XCTest

final class ToolsLihonglinInodpUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testOnboardingFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-TLI_UI_TEST_RESET", "1"]
        app.launch()

        let nextButton = app.buttons["下一步"]
        XCTAssertTrue(nextButton.waitForExistence(timeout: 10), "引导页未出现")
        attachScreenshot(app, name: "01-onboarding-welcome")

        nextButton.tap()
        XCTAssertTrue(app.staticTexts["从草稿到收款，一步到位"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "02-onboarding-workflow")

        app.buttons["下一步"].tap()
        XCTAssertTrue(app.staticTexts["解锁无限开票"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "03-onboarding-subscription")

        app.buttons["继续免费使用"].tap()
        XCTAssertTrue(app.tabBars.buttons["发票"].waitForExistence(timeout: 10), "引导完成后未进入主界面")
        attachScreenshot(app, name: "04-main-invoice-empty")
    }

    func testClientStatementNavigation() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-TLI_UI_TEST_SEED", "1"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["客户"].waitForExistence(timeout: 15))
        app.tabBars.buttons["客户"].tap()
        XCTAssertTrue(app.staticTexts["林向晨"].waitForExistence(timeout: 5))
        app.staticTexts["林向晨"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["客户详情"].waitForExistence(timeout: 5))
        app.buttons["生成对账单"].tap()
        XCTAssertTrue(app.navigationBars["客户对账单"].waitForExistence(timeout: 8), "未进入客户对账单")
        attachScreenshot(app, name: "09b-client-statement")
    }

    func testSeededNavigationAndScreens() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-TLI_UI_TEST_SEED", "1"]
        app.launch()

        let invoiceTab = app.tabBars.buttons["发票"]
        XCTAssertTrue(invoiceTab.waitForExistence(timeout: 15), "主界面未加载")
        XCTAssertTrue(app.staticTexts["林向晨"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "05-invoice-list")

        app.staticTexts["林向晨"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["编辑发票"].waitForExistence(timeout: 8), "未进入发票编辑页")
        XCTAssertEqual(
            app.buttons.matching(NSPredicate(format: "label == %@", "返回")).count,
            1,
            "编辑页应只有一个可见返回入口"
        )
        XCTAssertFalse(app.tabBars.firstMatch.isHittable, "二级页面不应显示底部 TabBar")
        attachScreenshot(app, name: "06-invoice-editor")

        app.buttons["预览"].tap()
        XCTAssertTrue(app.buttons["分享"].waitForExistence(timeout: 10))
        attachScreenshot(app, name: "07-invoice-pdf-preview")

        app.buttons["编辑"].tap()
        app.buttons["返回"].tap()
        XCTAssertTrue(app.tabBars.buttons["发票"].waitForExistence(timeout: 5))

        app.tabBars.buttons["客户"].tap()
        XCTAssertTrue(app.staticTexts["林向晨"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "08-client-list")
        app.staticTexts["林向晨"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["客户详情"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "09-client-detail")
        app.buttons["生成对账单"].tap()
        XCTAssertTrue(app.navigationBars["客户对账单"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "09b-client-statement")
        app.navigationBars["客户对账单"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["客户详情"].waitForExistence(timeout: 5))
        app.navigationBars["客户详情"].buttons.firstMatch.tap()

        app.tabBars.buttons["商品"].tap()
        XCTAssertTrue(app.staticTexts["品牌视觉设计"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "10-items-list")

        app.tabBars.buttons["估价"].tap()
        XCTAssertTrue(app.staticTexts["远山咖啡"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "11-estimate-list")

        app.tabBars.buttons["更多"].tap()
        XCTAssertTrue(app.staticTexts["业务工具"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "12-more")

        app.staticTexts["会员中心"].tap()
        XCTAssertTrue(app.buttons["关闭订阅页"].waitForExistence(timeout: 8), "订阅页未全屏展示")
        XCTAssertFalse(app.tabBars.firstMatch.isHittable, "订阅页应覆盖整个应用")
        attachScreenshot(app, name: "13-subscription")
        app.buttons["关闭订阅页"].tap()

        app.staticTexts["报表"].tap()
        XCTAssertTrue(app.staticTexts["报表为会员功能"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "14-reports-gate")
        app.buttons["继续免费"].tap()
        XCTAssertTrue(app.staticTexts["业务工具"].waitForExistence(timeout: 5))

        tapMoreRow(app, label: "费用")
        XCTAssertTrue(app.navigationBars["费用"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "17-expenses")
        app.navigationBars["费用"].buttons.firstMatch.tap()

        tapMoreRow(app, label: "周期发票")
        XCTAssertTrue(app.navigationBars["周期发票"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "18-recurring")
        app.navigationBars["周期发票"].buttons.firstMatch.tap()

        tapMoreRow(app, label: "业务信息")
        XCTAssertTrue(app.navigationBars["业务信息"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "19-business-details")
        app.buttons["返回"].tap()

        tapMoreRow(app, label: "区域")
        XCTAssertTrue(app.navigationBars["区域设置"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "20-region")
        app.navigationBars["区域设置"].buttons.firstMatch.tap()

        tapMoreRow(app, label: "发票设计")
        XCTAssertTrue(app.navigationBars["发票设计"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "21-design")
        app.navigationBars["发票设计"].buttons.firstMatch.tap()

        tapMoreRow(app, label: "备份与恢复")
        XCTAssertTrue(app.navigationBars["备份与恢复"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "22-backup")
        app.navigationBars["备份与恢复"].buttons.firstMatch.tap()

        for _ in 0..<5 {
            app.swipeDown()
        }
        tapMoreRow(app, label: "AI 助理")
        XCTAssertTrue(app.staticTexts["业务建议"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "15-assistant")
        let prepareButton = app.staticTexts["准备提醒"].firstMatch
        XCTAssertTrue(prepareButton.waitForExistence(timeout: 5))
        prepareButton.tap()
        XCTAssertTrue(app.navigationBars["审核催款提醒"].waitForExistence(timeout: 25), "未进入提醒审核页")
        XCTAssertTrue(app.buttons["重新生成"].waitForExistence(timeout: 20), "提醒草稿未生成")
        let editorTLI = app.textViews.firstMatch
        let deadlineTLI = Date().addingTimeInterval(25)
        while Date() < deadlineTLI {
            if let value = editorTLI.value as? String, value.count > 20 { break }
            Thread.sleep(forTimeInterval: 0.5)
        }
        attachScreenshot(app, name: "15b-reminder-review")
        app.buttons["返回"].tap()
        XCTAssertTrue(app.staticTexts["业务建议"].waitForExistence(timeout: 5))
        app.navigationBars["AI 助理"].buttons.firstMatch.tap()

        let supportRow = app.staticTexts["帮助与支持"]
        for _ in 0..<3 where !supportRow.exists {
            app.swipeUp()
        }
        XCTAssertTrue(supportRow.waitForExistence(timeout: 5))
        supportRow.tap()
        XCTAssertTrue(app.staticTexts["常见问题"].waitForExistence(timeout: 5))
        attachScreenshot(app, name: "16-support")
    }

    private func tapMoreRow(_ app: XCUIApplication, label: String) {
        let row = app.staticTexts[label].firstMatch
        for _ in 0..<6 where !row.exists {
            app.swipeUp()
        }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "未找到更多页入口：\(label)")
        row.tap()
    }

    private func attachScreenshot(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
