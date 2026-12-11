// Architecture: ModelViewUpdate
// Layer: UITests
import XCTest

final class PLWUITests: XCTestCase {
    private var plwApp: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        plwApp = XCUIApplication()
    }

    private func plwLaunch(_ plwExtraArguments: [String] = []) {
        plwApp.launchArguments = ["-PLWUITesting"] + plwExtraArguments
        plwApp.launch()
        XCTAssertTrue(
            plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 15),
            "启动后应进入首页"
        )
    }

    private func plwSnapshot(_ plwName: String) {
        let plwShot = XCUIScreen.main.screenshot()
        let plwAttachment = XCTAttachment(screenshot: plwShot)
        plwAttachment.name = plwName
        plwAttachment.lifetime = .keepAlways
        add(plwAttachment)
        let plwDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PLWScreenshots", isDirectory: true)
        try? FileManager.default.createDirectory(at: plwDirectory, withIntermediateDirectories: true)
        try? plwShot.pngRepresentation.write(to: plwDirectory.appendingPathComponent("\(plwName).png"))
    }

    private func plwTapBack() {
        let plwBack = plwApp.buttons["plw.back"]
        XCTAssertTrue(plwBack.waitForExistence(timeout: 5))
        plwBack.tap()
    }

    func testHomeStructureAndSettingsRoutes() {
        plwLaunch()
        XCTAssertEqual(plwApp.tabBars.count, 0, "本应用不使用底部 TabBar")
        XCTAssertTrue(plwApp.buttons["home.photo"].exists)
        XCTAssertTrue(plwApp.buttons["home.printFile"].exists)
        XCTAssertTrue(plwApp.buttons["home.wrongTopic"].exists)
        XCTAssertTrue(plwApp.buttons["home.web"].exists)
        XCTAssertTrue(plwApp.buttons["home.files"].exists)
        XCTAssertTrue(plwApp.buttons["home.convert.imageToPDF"].exists)
        XCTAssertTrue(plwApp.buttons["home.convert.txtToPDF"].exists)
        XCTAssertTrue(plwApp.buttons["home.guide.print"].exists)
        XCTAssertTrue(plwApp.buttons["home.guide.import"].exists)
        plwSnapshot("01-home")

        plwApp.buttons["home.menu"].tap()
        XCTAssertTrue(plwApp.staticTexts["设置"].waitForExistence(timeout: 5))
        XCTAssertEqual(plwApp.navigationBars.count, 0, "设置页应使用自定义顶栏")
        plwSnapshot("02-settings")

        plwApp.buttons["settings.about"].tap()
        XCTAssertTrue(plwApp.staticTexts["关于我们"].waitForExistence(timeout: 5))
        XCTAssertTrue(plwApp.staticTexts["about.version"].exists)
        plwSnapshot("03-about")
        plwTapBack()

        XCTAssertTrue(plwApp.buttons["settings.printGuide"].waitForExistence(timeout: 5))
        plwApp.buttons["settings.printGuide"].tap()
        XCTAssertTrue(plwApp.staticTexts["打印指引"].waitForExistence(timeout: 5))
        XCTAssertTrue(plwApp.staticTexts["连接同一网络"].waitForExistence(timeout: 5))
        XCTAssertEqual(plwApp.buttons.matching(identifier: "plw.back").count, 1)
        plwSnapshot("04-print-guide")
        plwTapBack()
        XCTAssertTrue(plwApp.buttons["settings.privacy"].waitForExistence(timeout: 5))

        plwApp.buttons["settings.privacy"].tap()
        XCTAssertTrue(plwApp.navigationBars["隐私政策"].waitForExistence(timeout: 8))
        XCTAssertTrue(plwApp.webViews.firstMatch.waitForExistence(timeout: 10), "协议页应使用系统 WebView")
        Thread.sleep(forTimeInterval: 3.0)
        plwSnapshot("05-privacy-agreement")
        plwApp.navigationBars.buttons.element(boundBy: 0).tap()

        XCTAssertTrue(plwApp.buttons["settings.subscription"].waitForExistence(timeout: 5))
        plwApp.buttons["settings.subscription"].tap()
        XCTAssertTrue(plwApp.staticTexts["订阅中心"].waitForExistence(timeout: 5))
        XCTAssertEqual(plwApp.navigationBars.count, 0, "订阅中心应使用自定义顶栏")
        XCTAssertTrue(plwApp.buttons["subscription.plan.week"].exists)
        XCTAssertTrue(plwApp.buttons["subscription.plan.year"].exists)
        plwSnapshot("06-subscription")
        plwApp.buttons["subscription.plan.year"].tap()
        plwSnapshot("07-subscription-year-selected")
        plwApp.buttons["subscription.terms"].tap()
        XCTAssertTrue(plwApp.navigationBars["使用条款"].waitForExistence(timeout: 8))
        XCTAssertTrue(plwApp.webViews.firstMatch.waitForExistence(timeout: 10), "协议页应使用系统 WebView")
        Thread.sleep(forTimeInterval: 2.0)
        plwSnapshot("07a-terms")
        plwApp.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(plwApp.staticTexts["订阅中心"].waitForExistence(timeout: 5))
        plwTapBack()

        XCTAssertTrue(plwApp.buttons["settings.shareApp"].waitForExistence(timeout: 5))
        plwTapBack()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 5))
        XCTAssertFalse(plwApp.otherElements["home.redDot.menu"].exists, "进入打印指引后红点应隐藏")
        plwSnapshot("08-home-after-settings")
    }

    func testHomeSheetsAndFilesRoutes() {
        plwLaunch()
        plwApp.buttons["home.photo"].tap()
        XCTAssertTrue(plwApp.staticTexts["照片打印"].waitForExistence(timeout: 5))
        XCTAssertTrue(
            plwApp.buttons["photo.add"].waitForExistence(timeout: 5) || plwApp.buttons["添加图片"].exists,
            "照片弹层应有添加图片按钮"
        )
        plwSnapshot("09-photo-sheet")
        plwApp.buttons["plw.sheet.cancel"].tap()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 5))

        plwApp.buttons["home.web"].tap()
        XCTAssertTrue(plwApp.staticTexts["网页打印"].waitForExistence(timeout: 5))
        plwSnapshot("10-web-sheet")
        let plwField = plwApp.textViews["web.urlField"]
        XCTAssertTrue(plwField.waitForExistence(timeout: 5))
        plwField.tap()
        plwField.typeText("abc")
        if plwApp.buttons["web.keyboardDone"].waitForExistence(timeout: 3) {
            plwApp.buttons["web.keyboardDone"].tap()
        }
        plwApp.buttons["web.confirm"].tap()
        XCTAssertTrue(plwApp.staticTexts["请输入正确的网址"].waitForExistence(timeout: 5))
        plwSnapshot("11-web-invalid-toast")
        plwApp.buttons["plw.sheet.cancel"].tap()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 5))

        plwApp.buttons["home.files"].tap()
        XCTAssertTrue(plwApp.staticTexts["文件管理"].waitForExistence(timeout: 5))
        XCTAssertTrue(plwApp.staticTexts["暂无保存记录"].exists)
        XCTAssertEqual(plwApp.navigationBars.count, 0, "文件管理应使用自定义顶栏")
        plwSnapshot("12-files-empty")

        plwApp.buttons["files.search"].tap()
        XCTAssertTrue(plwApp.textFields["search.field"].waitForExistence(timeout: 5))
        plwSnapshot("13-search-empty")
        plwApp.buttons["search.back"].tap()
        XCTAssertTrue(plwApp.buttons["files.manage"].waitForExistence(timeout: 5))

        plwApp.buttons["files.manage"].tap()
        XCTAssertTrue(plwApp.staticTexts["请选择文件"].waitForExistence(timeout: 5))
        XCTAssertEqual(plwApp.buttons.matching(identifier: "files.cancelSelection").count, 1)
        plwSnapshot("14-files-selecting-empty")
        plwApp.buttons["files.cancelSelection"].tap()
        plwTapBack()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 5))
    }

    func testPaywallAndGuideRoutes() {
        plwLaunch(["-PLWUITestingForceUnsubscribed"])
        plwApp.buttons["home.convert.imageToPDF"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        plwSnapshot("15-paywall")
        XCTAssertTrue(plwApp.buttons["paywall.purchase"].waitForExistence(timeout: 8), "无订阅时应进入付费墙")
        XCTAssertTrue(plwApp.staticTexts["不限次数"].exists)
        XCTAssertTrue(plwApp.buttons["paywall.close"].exists)
        XCTAssertTrue(plwApp.buttons["paywall.restore"].exists)
        plwSnapshot("15-paywall")
        plwApp.buttons["paywall.privacy"].tap()
        XCTAssertTrue(plwApp.navigationBars["隐私政策"].waitForExistence(timeout: 8))
        plwApp.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(plwApp.buttons["paywall.close"].waitForExistence(timeout: 5))
        plwApp.buttons["paywall.close"].tap()

        let plwCancelSheet = plwApp.buttons["取消"]
        if plwCancelSheet.waitForExistence(timeout: 5) {
            plwCancelSheet.tap()
        }
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 5))

        plwApp.buttons["home.guide.print"].tap()
        XCTAssertTrue(plwApp.staticTexts["打印指引"].waitForExistence(timeout: 5))
        plwSnapshot("16-print-guide-home-entry")
        plwTapBack()

        plwApp.buttons["home.guide.import"].tap()
        XCTAssertTrue(plwApp.staticTexts["如何从微信QQ等第三方应用导入"].waitForExistence(timeout: 5))
        plwSnapshot("17-import-guide")
        plwTapBack()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 5))
    }

    func testConversionAndFileManagementFlow() {
        plwLaunch(["-PLWUITestingForceSubscribed", "-PLWUITestingUseBundledImage"])
        plwApp.buttons["home.convert.imageToPDF"].tap()
        XCTAssertTrue(plwApp.staticTexts["图像预览"].waitForExistence(timeout: 20), "选图后应进入预览页")
        XCTAssertTrue(plwApp.buttons["plw.bottom.confirm"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1.0)
        plwSnapshot("20-image-preview")
        plwApp.buttons["plw.bottom.confirm"].tap()

        XCTAssertTrue(plwApp.staticTexts["转换结果"].waitForExistence(timeout: 25), "转换后应进入结果页")
        XCTAssertTrue(plwApp.staticTexts["1 / 1"].exists)
        plwSnapshot("21-conversion-result")

        plwApp.buttons["plw.bottom.save"].tap()
        XCTAssertTrue(plwApp.staticTexts["保存成功"].waitForExistence(timeout: 10), "保存成功后才提示")
        plwSnapshot("22-save-success")
        plwApp.buttons["plw.back"].tap()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 6))

        plwApp.buttons["home.files"].tap()
        XCTAssertTrue(plwApp.staticTexts["文件管理"].waitForExistence(timeout: 6))
        XCTAssertTrue(plwApp.buttons["files.row.0"].waitForExistence(timeout: 6), "保存后文件管理应有记录")
        plwSnapshot("23-files-populated")

        plwApp.buttons["files.search"].tap()
        let plwField = plwApp.textFields["search.field"]
        XCTAssertTrue(plwField.waitForExistence(timeout: 6))
        plwField.tap()
        plwField.typeText("图片")
        XCTAssertTrue(plwApp.buttons["search.row.0"].waitForExistence(timeout: 6), "空输入外的搜索应命中记录")
        plwSnapshot("24-search-result")
        plwApp.buttons["search.back"].tap()

        XCTAssertTrue(plwApp.buttons["files.manage"].waitForExistence(timeout: 6))
        plwApp.buttons["files.manage"].tap()
        plwApp.buttons["files.row.0"].tap()
        XCTAssertTrue(plwApp.buttons["plw.bottom.rename"].exists, "选中 1 条时重命名可用")
        plwSnapshot("25-files-selected")

        plwApp.buttons["plw.bottom.share"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        plwSnapshot("25a-files-share-pending")
        XCTAssertTrue(plwApp.otherElements["ActivityListView"].waitForExistence(timeout: 15), "系统分享面板应出现")
        Thread.sleep(forTimeInterval: 1.0)
        plwSnapshot("25a-files-share-sheet")
        if plwApp.buttons["关闭"].waitForExistence(timeout: 5) {
            plwApp.buttons["关闭"].tap()
        } else if plwApp.buttons["Close"].waitForExistence(timeout: 2) {
            plwApp.buttons["Close"].tap()
        } else {
            plwApp.swipeDown()
        }

        plwApp.buttons["plw.bottom.print"].tap()
        Thread.sleep(forTimeInterval: 1.0)
        plwSnapshot("25b-files-print-pending")
        XCTAssertTrue(plwApp.navigationBars["Options"].waitForExistence(timeout: 15), "系统打印面板应出现")
        plwSnapshot("25b-files-print-panel")
        if plwApp.buttons["Cancel"].waitForExistence(timeout: 3) {
            plwApp.buttons["Cancel"].tap()
        } else if plwApp.buttons["取消"].waitForExistence(timeout: 2) {
            plwApp.buttons["取消"].tap()
        } else {
            plwApp.swipeDown()
        }
        Thread.sleep(forTimeInterval: 1.0)

        plwApp.buttons["plw.bottom.rename"].tap()
        let plwRenameField = plwApp.textFields["rename.field"]
        XCTAssertTrue(plwRenameField.waitForExistence(timeout: 6))
        plwRenameField.tap()
        if plwApp.buttons["rename.clear"].waitForExistence(timeout: 3) {
            plwApp.buttons["rename.clear"].tap()
        }
        plwRenameField.typeText("重命名测试")
        plwApp.buttons["rename.confirm"].tap()
        XCTAssertTrue(plwApp.staticTexts["重命名测试"].waitForExistence(timeout: 8), "重命名应写回记录")
        plwSnapshot("26-files-renamed")

        plwApp.buttons["plw.bottom.delete"].tap()
        XCTAssertTrue(plwApp.staticTexts["您确定要删除文件吗？"].waitForExistence(timeout: 5))
        plwApp.buttons["确定"].tap()
        XCTAssertTrue(plwApp.staticTexts["暂无保存记录"].waitForExistence(timeout: 8), "删除后应回到空态")
        plwSnapshot("27-files-after-delete")
        if plwApp.buttons["files.cancelSelection"].exists {
            plwApp.buttons["files.cancelSelection"].tap()
        }
        plwTapBack()
        XCTAssertTrue(plwApp.staticTexts["手机打印机"].waitForExistence(timeout: 6))
    }

    func testButtonFrameEvidence() {
        plwLaunch()
        XCTAssertEqual(plwApp.tabBars.count, 0)
        let plwHomeFrame = plwApp.windows.element(boundBy: 0).frame
        let plwTile = plwApp.buttons["home.photo"]
        XCTAssertTrue(plwTile.exists)
        XCTAssertTrue(plwHomeFrame.contains(plwTile.frame))
        plwSnapshot("18-home-frame-check")
    }
}
