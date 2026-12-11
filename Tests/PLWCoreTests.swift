// Architecture: ModelViewUpdate
// Layer: Tests
import PDFKit
import XCTest
import UIKit
@testable import ToolsZhengdeshengSmved

@MainActor
final class PLWCoreTests: XCTestCase {
    private var plwRoot: URL!
    private var plwWorkspace: PLWFileWorkspace!

    override func setUpWithError() throws {
        plwRoot = FileManager.default.temporaryDirectory.appendingPathComponent("PLWTests-\(UUID().uuidString)")
        plwWorkspace = PLWFileWorkspace(plwRootURL: plwRoot)
        try plwWorkspace.plwPrepareDirectories()
    }

    override func tearDownWithError() throws {
        if let plwRoot {
            try? FileManager.default.removeItem(at: plwRoot)
        }
    }

    func testSizeFormattingMatchesRequirementSamples() {
        XCTAssertEqual(PLWFormatting.plwSize(0), "0 B")
        XCTAssertEqual(PLWFormatting.plwSize(1023), "1.02 KB")
        XCTAssertEqual(PLWFormatting.plwSize(1024), "1.00 KB")
        XCTAssertEqual(PLWFormatting.plwSize(1536), "1.50 KB")
        XCTAssertEqual(PLWFormatting.plwSize(1048576), "1.00 MB")
        XCTAssertEqual(PLWFormatting.plwSize(999), "999 B")
    }

    func testDisplayNameTypeAndTimestamp() {
        XCTAssertEqual(PLWFormatting.plwDisplayName(fromPath: "/tmp/demo.file.pdf"), "demo")
        XCTAssertEqual(PLWFormatting.plwDisplayName(fromPath: "/tmp/no-extension"), "no-extension")
        XCTAssertEqual(PLWFormatting.plwFileType(fromPath: "/tmp/DEMO.PDF"), "pdf")
        XCTAssertNotNil(
            PLWFormatting.plwTimestamp(1_700_000_000_000)
                .range(of: "^\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}$", options: .regularExpression)
        )
    }

    func testURLValidator() {
        XCTAssertTrue(PLWURLValidator.plwIsValid("https://www.example.com"))
        XCTAssertTrue(PLWURLValidator.plwIsValid("http://a-b.~com/path"))
        XCTAssertTrue(PLWURLValidator.plwIsValid("HTTPS://EXAMPLE.COM"))
        XCTAssertFalse(PLWURLValidator.plwIsValid("example.com"))
        XCTAssertFalse(PLWURLValidator.plwIsValid("ftp://example.com"))
        XCTAssertFalse(PLWURLValidator.plwIsValid("http://"))
        XCTAssertFalse(PLWURLValidator.plwIsValid("https://a"))
        XCTAssertFalse(PLWURLValidator.plwIsValid(""))
    }

    func testChangeRulesAppendDedupeRenameAndDelete() throws {
        var plwSnapshot = PLWSnapshot.plwEmpty
        let plwRecord = PLWRecord(
            id: UUID(),
            mainFilePath: "/tmp/a.pdf",
            printableFilePath: "/tmp/a.pdf",
            createdAtMilliseconds: 1,
            displayTime: "2026-01-01 00:00",
            fileSize: 1024,
            displayName: "a",
            sourceKind: "pdf"
        )
        plwSnapshot = try PLWEditRules.plwApply(.plwAppendRecord(plwRecord), plwTo: plwSnapshot)
        XCTAssertEqual(plwSnapshot.plwRecords.count, 1)
        plwSnapshot = try PLWEditRules.plwApply(.plwAppendRecord(plwRecord), plwTo: plwSnapshot)
        XCTAssertEqual(plwSnapshot.plwRecords.count, 1, "同一路径与体积应去重")

        plwSnapshot = try PLWEditRules.plwApply(
            .plwRenameRecord(
                id: plwRecord.id,
                displayName: "新名字",
                mainFilePath: "/tmp/b.pdf",
                printableFilePath: "/tmp/b.pdf"
            ),
            plwTo: plwSnapshot
        )
        XCTAssertEqual(plwSnapshot.plwRecords.first?.displayName, "新名字")
        XCTAssertEqual(plwSnapshot.plwRecords.first?.mainFilePath, "/tmp/b.pdf")

        plwSnapshot = try PLWEditRules.plwApply(.plwSetRedDot(false), plwTo: plwSnapshot)
        XCTAssertFalse(plwSnapshot.plwRedDotVisible)
        plwSnapshot = try PLWEditRules.plwApply(.plwSetOrderId("ORDER-1"), plwTo: plwSnapshot)
        XCTAssertEqual(plwSnapshot.plwOrderId, "ORDER-1")

        plwSnapshot = try PLWEditRules.plwApply(.plwDeleteRecords([plwRecord.id]), plwTo: plwSnapshot)
        XCTAssertTrue(plwSnapshot.plwRecords.isEmpty)
        XCTAssertThrowsError(try PLWEditRules.plwApply(.plwDeleteRecords([plwRecord.id]), plwTo: plwSnapshot))
    }

    func testRecordLimit() throws {
        var plwSnapshot = PLWSnapshot.plwEmpty
        for plwIndex in 0..<PLWEditRules.plwMaximumRecords {
            let plwRecord = PLWRecord(
                id: UUID(),
                mainFilePath: "/tmp/\(plwIndex).pdf",
                printableFilePath: "/tmp/\(plwIndex).pdf",
                createdAtMilliseconds: 1,
                displayTime: "2026-01-01 00:00",
                fileSize: Int64(plwIndex + 1),
                displayName: "记录\(plwIndex)",
                sourceKind: "pdf"
            )
            plwSnapshot = try PLWEditRules.plwApply(.plwAppendRecord(plwRecord), plwTo: plwSnapshot)
        }
        XCTAssertEqual(plwSnapshot.plwRecords.count, 200)
        let plwExtra = PLWRecord(
            id: UUID(),
            mainFilePath: "/tmp/extra.pdf",
            printableFilePath: "/tmp/extra.pdf",
            createdAtMilliseconds: 1,
            displayTime: "2026-01-01 00:00",
            fileSize: 999,
            displayName: "extra",
            sourceKind: "pdf"
        )
        XCTAssertThrowsError(try PLWEditRules.plwApply(.plwAppendRecord(plwExtra), plwTo: plwSnapshot)) { plwError in
            XCTAssertEqual(plwError as? PLWAppError, .plwLimitReached)
        }
    }

    func testFileStorageCommitConflictAndReload() async throws {
        let plwSnapshotURL = plwRoot.appendingPathComponent("snapshot.json")
        let plwStorage = PLWFileStorage(plwURL: plwSnapshotURL)
        var plwSnapshot = try await plwStorage.plwLoad()
        XCTAssertTrue(plwSnapshot.plwRecords.isEmpty)
        plwSnapshot = try PLWEditRules.plwApply(.plwSetOrderId("ORDER-STORAGE"), plwTo: plwSnapshot)
        let plwCommitted = try await plwStorage.plwCommit(plwSnapshot, plwExpected: 0)
        XCTAssertEqual(plwCommitted.plwRevision, 1)
        XCTAssertEqual(plwCommitted.plwOrderId, "ORDER-STORAGE")

        do {
            _ = try await plwStorage.plwCommit(plwSnapshot, plwExpected: 0)
            XCTFail("陈旧版本提交应失败")
        } catch {
            XCTAssertEqual(error as? PLWAppError, .plwConflict)
        }

        let plwReloaded = try await PLWFileStorage(plwURL: plwSnapshotURL).plwLoad()
        XCTAssertEqual(plwReloaded.plwOrderId, "ORDER-STORAGE")
        XCTAssertEqual(plwReloaded.plwRevision, 1)
    }

    func testImageToPDFConversion() async throws {
        let plwImageURL = plwRoot.appendingPathComponent("sample.jpg")
        let plwImageRenderer = UIGraphicsImageRenderer(size: CGSize(width: 240, height: 320))
        let plwImage = plwImageRenderer.image { plwContext in
            UIColor.systemTeal.setFill()
            plwContext.fill(CGRect(x: 0, y: 0, width: 240, height: 320))
        }
        try XCTUnwrap(plwImage.jpegData(compressionQuality: 0.9)).write(to: plwImageURL)

        let plwEngine = PLWConversionEngine(plwWorkspace: plwWorkspace)
        let plwProduct = try await plwEngine.plwConvertImageToPDF(imageURL: plwImageURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: plwProduct.plwPDFPath))
        XCTAssertEqual(plwProduct.plwPageImagePaths, [plwImageURL.path])
        let plwDocument = PDFDocument(url: URL(fileURLWithPath: plwProduct.plwPDFPath))
        XCTAssertEqual(plwDocument?.pageCount, 1)
    }

    func testTransparentPNGToPDFConversion() async throws {
        let plwImageURL = plwRoot.appendingPathComponent("transparent.png")
        let plwRenderer = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 600))
        let plwImage = plwRenderer.image { plwContext in
            UIColor.clear.setFill()
            plwContext.fill(CGRect(x: 0, y: 0, width: 900, height: 600))
            UIColor.systemBlue.setFill()
            plwContext.fill(CGRect(x: 100, y: 100, width: 300, height: 200))
        }
        let plwPNG = try XCTUnwrap(plwImage.pngData())
        try plwPNG.write(to: plwImageURL)
        let plwEngine = PLWConversionEngine(plwWorkspace: plwWorkspace)
        let plwProduct = try await plwEngine.plwConvertImageToPDF(imageURL: plwImageURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: plwProduct.plwPDFPath))
        XCTAssertEqual(PDFDocument(url: URL(fileURLWithPath: plwProduct.plwPDFPath))?.pageCount, 1)
    }

    func testTXTToPDFConversionProducesMatchingPageImages() async throws {
        let plwTextURL = plwRoot.appendingPathComponent("sample.txt")
        let plwText = String(repeating: "这是用于验证分页的测试文本行。\n", count: 400)
        try plwText.write(to: plwTextURL, atomically: true, encoding: .utf8)

        let plwEngine = PLWConversionEngine(plwWorkspace: plwWorkspace)
        let plwProduct = try await plwEngine.plwConvertTXTToPDF(fileURL: plwTextURL)
        let plwDocument = PDFDocument(url: URL(fileURLWithPath: plwProduct.plwPDFPath))
        let plwPageCount = try XCTUnwrap(plwDocument?.pageCount)
        XCTAssertGreaterThan(plwPageCount, 1)
        XCTAssertEqual(plwProduct.plwPageImagePaths.count, plwPageCount)
        for plwPagePath in plwProduct.plwPageImagePaths {
            XCTAssertTrue(FileManager.default.fileExists(atPath: plwPagePath))
        }
    }

    func testWorkspacePersistRenameDelete() async throws {
        let plwSourcePDF = plwRoot.appendingPathComponent("source.pdf")
        let plwRenderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 200, height: 200))
        let plwData = plwRenderer.pdfData { plwContext in
            plwContext.beginPage()
        }
        try plwData.write(to: plwSourcePDF)

        let plwRecord = try plwWorkspace.plwPersistPDF(
            at: plwSourcePDF,
            plwBaseName: "图片转PDF_示例",
            plwSourceKind: "pdf"
        )
        XCTAssertTrue(FileManager.default.fileExists(atPath: plwRecord.mainFilePath))
        XCTAssertEqual(plwRecord.mainFilePath, plwRecord.printableFilePath)
        XCTAssertEqual(plwRecord.plwFileType, "pdf")
        XCTAssertTrue(plwRecord.displayName.hasPrefix("图片转PDF_示例"))

        let plwRenamed = try plwWorkspace.plwRenameRecord(plwRecord, plwNewDisplayName: "重命名文件")
        XCTAssertEqual(plwRenamed.displayName, "重命名文件")
        XCTAssertTrue(plwRenamed.mainFilePath.contains("重命名文件"))
        XCTAssertTrue(FileManager.default.fileExists(atPath: plwRenamed.mainFilePath))
        XCTAssertFalse(FileManager.default.fileExists(atPath: plwRecord.mainFilePath))

        try plwWorkspace.plwRemoveFiles(for: [plwRenamed])
        XCTAssertFalse(FileManager.default.fileExists(atPath: plwRenamed.mainFilePath))
    }

    func testWebPageToPDFRenderer() async throws {
        let plwURL = URL(string: "https://example.com")!
        do {
            let plwData = try await PLWWebPDFRenderer.plwRenderPDF(url: plwURL, plwTimeoutInSeconds: 20)
            XCTAssertTrue(plwData.starts(with: Data("%PDF".utf8)))
            let plwDocument = PDFDocument(data: plwData)
            let plwText = plwDocument?.string ?? ""
            print("WEBPDF bytes=\(plwData.count) pages=\(plwDocument?.pageCount ?? -1) text=\(plwText.prefix(200))")
            XCTAssertEqual(plwDocument?.pageCount, 1)
            XCTAssertFalse(plwText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } catch {
            throw XCTSkip("网页渲染依赖模拟器网络：\(error.localizedDescription)")
        }
    }

    func testImportSupportsPDFTXTAndImage() async throws {
        let plwEngine = PLWConversionEngine(plwWorkspace: plwWorkspace)
        let plwPDFURL = plwRoot.appendingPathComponent("import.pdf")
        let plwPDFRenderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 300, height: 400))
        let plwPDFData = plwPDFRenderer.pdfData { plwContext in
            plwContext.beginPage()
        }
        try plwPDFData.write(to: plwPDFURL)
        let plwPDFProduct = try await plwEngine.plwImport(fileURL: plwPDFURL)
        XCTAssertEqual(plwPDFProduct.plwPageImagePaths.count, 1)

        let plwTXTURL = plwRoot.appendingPathComponent("import.txt")
        try "导入测试".write(to: plwTXTURL, atomically: true, encoding: .utf8)
        let plwTXTProduct = try await plwEngine.plwImport(fileURL: plwTXTURL)
        XCTAssertFalse(plwTXTProduct.plwPDFPath.isEmpty)

        let plwUnsupportedURL = plwRoot.appendingPathComponent("import.docx")
        try Data("x".utf8).write(to: plwUnsupportedURL)
        do {
            _ = try await plwEngine.plwImport(fileURL: plwUnsupportedURL)
            XCTFail("不支持的格式应失败")
        } catch {
            XCTAssertEqual(error as? PLWAppError, .plwImportFailed)
        }
    }
}

@MainActor
final class PLWGateTests: XCTestCase {
    private final class PLWMockEntitlementProvider: PLWEntitlementProviding {
        var plwActive = false

        func plwHasActiveSubscription() async -> Bool {
            plwActive
        }
    }

    func testGatePresentsPaywallAndContinuation() async throws {
        let plwRoot = FileManager.default.temporaryDirectory.appendingPathComponent("PLWGate-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: plwRoot) }
        let plwWorkspace = PLWFileWorkspace(plwRootURL: plwRoot)
        try plwWorkspace.plwPrepareDirectories()
        let plwStorage = PLWFileStorage(plwURL: plwWorkspace.plwSnapshotURL)
        let plwFeature = PLWFeature(plwRepository: plwStorage)
        let plwMock = PLWMockEntitlementProvider()
        let plwModel = PLWWorkspaceModel(
            plwFeature: plwFeature,
            plwWorkspace: plwWorkspace,
            plwEntitlementProvider: plwMock
        )
        await plwModel.plwLoadSnapshot()

        let plwImagePath = "/tmp/plw-preview-image.jpg"
        let plwAllowedBefore = await plwModel.plwRequireAccess(.imagePath(plwImagePath))
        XCTAssertFalse(plwAllowedBefore)
        XCTAssertNotNil(plwModel.plwPaywall)

        plwMock.plwActive = true
        let plwAllowedAfter = await plwModel.plwRequireAccess(.imagePath(plwImagePath))
        XCTAssertTrue(plwAllowedAfter)

        let plwRequest = try XCTUnwrap(plwModel.plwPaywall)
        await plwModel.plwFinishPaywallPurchase(plwRequest, plwOrderId: "ORDER-GATE")
        try await Task.sleep(nanoseconds: 700_000_000)
        XCTAssertEqual(plwModel.plwSnapshot.plwOrderId, "ORDER-GATE")
        XCTAssertEqual(plwModel.plwPath.count, 1)
        guard case .plwPreview(let plwPath) = plwModel.plwPath[0] else {
            return XCTFail("购买成功后应直接进入预览页")
        }
        XCTAssertEqual(plwPath, plwImagePath)
    }
}
