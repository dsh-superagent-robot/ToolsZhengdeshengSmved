// Architecture: ModelViewUpdate
// Layer: Application
import Foundation
import StoreKit
import UIKit

@MainActor
final class PLWWorkspaceModel: ObservableObject {
    let plwFeature: PLWFeature
    let plwWorkspace: PLWFileWorkspace
    let plwSubscription: PLWSubscriptionStore
    let plwConverter: PLWConversionEngine
    let plwPrinter: PLWPrintService
    let plwSharer: PLWShareService
    let plwImagePicker: PLWImagePicker
    let plwDocumentPicker: PLWDocumentPicker
    let plwNetwork: PLWNetworkMonitor

    @Published var plwSnapshot: PLWSnapshot = .plwEmpty
    @Published var plwShowsSplash = true
    @Published var plwLoaded = false
    @Published var plwLoadError: String?
    @Published var plwPath: [PLWRoute] = []
    @Published var plwHomeSheet: PLWHomeSheet?
    @Published var plwPaywall: PLWPaywallRequest?
    @Published var plwLoadingText: String?
    @Published var plwAlert: PLWAlertRequest?
    @Published var plwQuickLook: PLWQuickLookRequest?

    private let plwEntitlementProvider: any PLWEntitlementProviding
    private var plwStarted = false
    private var plwChanging = false
    private var plwImporting = false

    init(
        plwFeature: PLWFeature,
        plwWorkspace: PLWFileWorkspace,
        plwEntitlementProvider: (any PLWEntitlementProviding)? = nil
    ) {
        self.plwFeature = plwFeature
        self.plwWorkspace = plwWorkspace
        let plwStore = PLWSubscriptionStore()
        self.plwSubscription = plwStore
        self.plwEntitlementProvider = plwEntitlementProvider ?? plwStore
        self.plwConverter = PLWConversionEngine(plwWorkspace: plwWorkspace)
        self.plwPrinter = PLWPrintService()
        self.plwSharer = PLWShareService()
        self.plwImagePicker = PLWImagePicker(plwWorkspace: plwWorkspace)
        self.plwDocumentPicker = PLWDocumentPicker(plwWorkspace: plwWorkspace)
        self.plwNetwork = PLWNetworkMonitor()
    }

    // MARK: - 启动

    func plwStart() async {
        guard !plwStarted else { return }
        plwStarted = true
        let plwBegin = Date()
        await plwLoadSnapshot()
        let plwElapsed = Date().timeIntervalSince(plwBegin)
        if plwElapsed < 0.5 {
            try? await Task.sleep(nanoseconds: UInt64((0.5 - plwElapsed) * 1_000_000_000))
        }
        plwShowsSplash = false
        await plwSubscription.plwPrepare()
    }

    func plwLoadSnapshot() async {
        do {
            try plwWorkspace.plwPrepareDirectories()
            var plwLoadedSnapshot = try await plwFeature.plwLoad()
            if plwLoadedSnapshot.plwOrderId == nil,
               let plwOrderId = await plwSubscription.plwActiveOrderId() {
                try? await plwApply(.plwSetOrderId(plwOrderId))
                plwLoadedSnapshot = plwSnapshot
            }
            plwSnapshot = plwLoadedSnapshot
            plwLoaded = true
            plwLoadError = nil
        } catch {
            plwLoadError = error.localizedDescription
            plwLoaded = true
        }
    }

    func plwRetryLoad() async {
        plwLoadError = nil
        await plwLoadSnapshot()
    }

    // MARK: - 快照更新

    func plwApply(_ plwChange: PLWChange) async throws {
        guard !plwChanging else { throw PLWAppError.plwBusy }
        plwChanging = true
        defer { plwChanging = false }
        plwSnapshot = try await plwFeature.plwChange(plwChange)
    }

    // MARK: - 订阅门槛

    func plwRequireAccess(_ plwOrigin: PLWPaywallOrigin) async -> Bool {
        #if DEBUG
        let plwArguments = ProcessInfo.processInfo.arguments
        if plwArguments.contains("-PLWUITestingForceSubscribed") {
            return true
        }
        if plwArguments.contains("-PLWUITestingForceUnsubscribed") {
            if plwPaywall == nil {
                plwPaywall = PLWPaywallRequest(plwOrigin: plwOrigin)
            }
            return false
        }
        #endif
        if await plwEntitlementProvider.plwHasActiveSubscription() {
            return true
        }
        if plwPaywall == nil {
            plwPaywall = PLWPaywallRequest(plwOrigin: plwOrigin)
        }
        return false
    }

    func plwFinishPaywallPurchase(_ plwRequest: PLWPaywallRequest, plwOrderId: String) async {
        try? await plwApply(.plwSetOrderId(plwOrderId))
        plwPaywall = nil
        try? await Task.sleep(nanoseconds: 350_000_000)
        PLWToastCenter.shared.plwShow("订阅成功")
        await plwContinueAfterPurchase(plwRequest)
    }

    func plwFinishPaywallRestore(_ plwRequest: PLWPaywallRequest, plwOrderId: String) async {
        try? await plwApply(.plwSetOrderId(plwOrderId))
        plwPaywall = nil
        try? await Task.sleep(nanoseconds: 350_000_000)
        PLWToastCenter.shared.plwShow("恢复订阅成功")
        await plwContinueAfterPurchase(plwRequest)
    }

    func plwClosePaywall(_ plwRequest: PLWPaywallRequest) async {
        plwPaywall = nil
        try? await Task.sleep(nanoseconds: 800_000_000)
        await plwContinueAfterClose(plwRequest)
    }

    private func plwContinueAfterPurchase(_ plwRequest: PLWPaywallRequest) async {
        switch plwRequest.plwOrigin {
        case .imagePath(let plwImagePath):
            plwPath.append(.plwPreview(plwImagePath: plwImagePath))
        case .conversion(let plwKind, let plwPathValue):
            await plwExecuteConversion(plwKind: plwKind, plwFilePath: plwPathValue)
        case .importPath(let plwFilePath):
            await plwImportFile(plwFilePath: plwFilePath, plwRecheckGate: true)
        case .imageMarker, .fileMarker, .print, .webPrint, .batchPrint, .none:
            break
        }
    }

    private func plwContinueAfterClose(_ plwRequest: PLWPaywallRequest) async {
        switch plwRequest.plwOrigin {
        case .imageMarker:
            await plwStartImageConversionFlow(plwSkipInitialGate: true)
        case .fileMarker(let plwTarget):
            if plwTarget == .txtToPDF {
                await plwStartTXTConversionFlow(plwSkipInitialGate: true)
            } else {
                await plwStartPrintFileFlow(plwSkipInitialGate: true)
            }
        default:
            break
        }
    }

    // MARK: - 首页导航

    func plwOpenSettings() {
        plwPath.append(.plwSettings)
    }

    func plwOpenSubscriptionCenter() {
        plwPath.append(.plwSubscriptionCenter)
    }

    func plwOpenAbout() {
        plwPath.append(.plwAbout)
    }

    func plwOpenFiles() {
        plwPath.append(.plwFiles)
    }

    func plwOpenSearch() {
        plwPath.append(.plwSearch)
    }

    func plwOpenAgreement(_ plwKind: PLWAgreementKind) {
        plwPath.append(.plwAgreement(plwKind))
    }

    func plwOpenGuide(_ plwRoute: PLWRoute) {
        plwLoadingText = "加载"
        plwPath.append(plwRoute)
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 200_000_000)
            if self?.plwLoadingText == "加载" {
                self?.plwLoadingText = nil
            }
        }
    }

    func plwOpenPrintGuideFromSettings() {
        Task {
            try? await plwApply(.plwSetRedDot(false))
            plwOpenGuide(.plwPrintGuide)
        }
    }

    func plwReturnHome() {
        plwPath.removeAll()
    }

    func plwPopRoute() {
        if !plwPath.isEmpty {
            plwPath.removeLast()
        }
    }

    func plwPresentQuickLook(plwPaths: [String], plwInitialIndex: Int) {
        let plwURLs = plwPaths.compactMap { plwWorkspace.plwExistingURL(forPath: $0) }
        guard !plwURLs.isEmpty else {
            PLWToastCenter.shared.plwShow("文件不存在")
            return
        }
        plwQuickLook = PLWQuickLookRequest(
            plwURLs: plwURLs,
            plwInitialIndex: min(max(plwInitialIndex, 0), plwURLs.count - 1)
        )
    }

    func plwOpenRecord(_ plwRecord: PLWRecord) {
        plwPresentQuickLook(plwPaths: [plwRecord.printableFilePath], plwInitialIndex: 0)
    }

    // MARK: - 首页弹层与转换入口

    /// 转换类入口的前置网络检查：离线时直接进入无参数付费墙且不提示。
    func plwConversionsRequireNetwork() -> Bool {
        if plwNetwork.plwIsOnline { return true }
        if plwPaywall == nil {
            plwPaywall = PLWPaywallRequest(plwOrigin: .none)
        }
        return false
    }

    func plwPickImagePaths(limit plwLimit: Int) async throws -> [URL] {
        guard let plwSource = await PLWImageSourcePrompt.plwAsk() else {
            throw PLWAppError.plwOperationCanceled
        }
        switch plwSource {
        case .plwCamera:
            return [try await plwImagePicker.plwCapturePhoto()]
        case .plwLibrary:
            return try await plwImagePicker.plwPickImages(limit: plwLimit)
        }
    }

    func plwStartImageConversionFlow(plwSkipInitialGate: Bool = false) async {
        if !plwSkipInitialGate {
            guard await plwRequireAccess(.imageMarker) else { return }
        }
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-PLWUITestingUseBundledImage") {
            let plwSize = CGSize(width: 900, height: 600)
            let plwImage = UIGraphicsImageRenderer(size: plwSize).image { plwContext in
                UIColor(plwHex: 0x5568E8).setFill()
                plwContext.fill(CGRect(origin: .zero, size: plwSize))
                let plwText = "PrintLink UITest" as NSString
                plwText.draw(
                    at: CGPoint(x: 120, y: 270),
                    withAttributes: [
                        .font: UIFont.systemFont(ofSize: 48, weight: .bold),
                        .foregroundColor: UIColor.white
                    ]
                )
            }
            guard let plwData = plwImage.jpegData(compressionQuality: 0.95),
                  let plwURL = try? plwWorkspace.plwPersistConvertedImage(
                    data: plwData,
                    plwBaseName: "UITestSample",
                    plwExtension: "jpg"
                  ) else { return }
            guard await plwRequireAccess(.imagePath(plwURL.path)) else { return }
            plwPath.append(.plwPreview(plwImagePath: plwURL.path))
            return
        }
        #endif
        guard let plwSource = await PLWImageSourcePrompt.plwAsk() else { return }
        do {
            let plwURLs: [URL]
            switch plwSource {
            case .plwCamera:
                plwURLs = [try await plwImagePicker.plwCapturePhoto()]
            case .plwLibrary:
                plwURLs = try await plwImagePicker.plwPickImages(limit: 1)
            }
            guard let plwImagePath = plwURLs.first?.path else { return }
            guard await plwRequireAccess(.imagePath(plwImagePath)) else { return }
            plwPath.append(.plwPreview(plwImagePath: plwImagePath))
        } catch {
            plwPresentError(error)
        }
    }

    func plwPickSingleImageForPreview() async -> String? {
        do {
            let plwURLs = try await plwImagePicker.plwPickImages(limit: 1)
            return plwURLs.first?.path
        } catch {
            plwPresentError(error)
            return nil
        }
    }

    func plwStartTXTConversionFlow(plwSkipInitialGate: Bool = false) async {
        if !plwSkipInitialGate {
            guard await plwRequireAccess(.fileMarker(target: .txtToPDF)) else { return }
        }
        do {
            let plwURL = try await plwDocumentPicker.plwPickFile()
            await plwHandlePickedFile(plwURL, plwTarget: .txtToPDF)
        } catch {
            plwPresentError(error)
        }
    }

    func plwStartPrintFileFlow(plwSkipInitialGate: Bool = false) async {
        if !plwSkipInitialGate {
            guard await plwRequireAccess(.fileMarker(target: nil)) else { return }
        }
        do {
            let plwURL = try await plwDocumentPicker.plwPickFile()
            await plwHandlePickedFile(plwURL, plwTarget: nil)
        } catch {
            plwPresentError(error)
        }
    }

    private func plwHandlePickedFile(_ plwURL: URL, plwTarget: PLWConversionKind?) async {
        let plwExtension = plwURL.pathExtension.lowercased()
        switch plwTarget {
        case .txtToPDF:
            guard plwExtension == "txt" else {
                plwShowTypeMismatch {
                    Task { await self.plwStartTXTConversionFlow(plwSkipInitialGate: true) }
                }
                return
            }
            guard await plwRequireAccess(.conversion(kind: .txtToPDF, path: plwURL.path)) else { return }
            await plwExecuteConversion(plwKind: .txtToPDF, plwFilePath: plwURL.path)
        case nil:
            if plwExtension == "pdf" {
                guard await plwRequireAccess(.print) else { return }
                await plwPrintPaths([plwURL.path], plwJobName: plwURL.lastPathComponent)
            } else if plwExtension == "txt" {
                guard await plwRequireAccess(.conversion(kind: .txtToPDF, path: plwURL.path)) else { return }
                plwLoadingText = "转换"
                let plwProduct: PLWConversionProduct
                do {
                    plwProduct = try await plwConverter.plwConvertTXTToPDF(fileURL: plwURL)
                } catch {
                    plwLoadingText = nil
                    PLWToastCenter.shared.plwShow("转换失败")
                    return
                }
                plwLoadingText = nil
                guard await plwRequireAccess(.print) else { return }
                await plwPrintPaths([plwProduct.plwPDFPath], plwJobName: plwURL.lastPathComponent)
            } else {
                PLWToastCenter.shared.plwShow("暂不支持该文件")
            }
        case .imageToPDF:
            break
        }
    }

    private func plwExecuteConversion(plwKind: PLWConversionKind, plwFilePath: String) async {
        guard await plwRequireAccess(.conversion(kind: plwKind, path: plwFilePath)) else { return }
        plwLoadingText = "转换"
        do {
            let plwProduct: PLWConversionProduct
            switch plwKind {
            case .imageToPDF:
                plwProduct = try await plwConverter.plwConvertImageToPDF(imageURL: URL(fileURLWithPath: plwFilePath))
            case .txtToPDF:
                plwProduct = try await plwConverter.plwConvertTXTToPDF(fileURL: URL(fileURLWithPath: plwFilePath))
            }
            plwLoadingText = nil
            let plwPayload = plwProduct.plwResultPayload(plwBaseName: plwProduct.plwSourceDescription)
            plwPath.append(.plwResult(plwPayload))
        } catch {
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow("转换失败")
        }
    }

    func plwConvertImageForPreview(plwImagePath: String) async {
        plwLoadingText = "转换"
        do {
            let plwProduct = try await plwConverter.plwConvertImageToPDF(
                imageURL: URL(fileURLWithPath: plwImagePath)
            )
            plwLoadingText = nil
            let plwPayload = plwProduct.plwResultPayload(plwBaseName: plwProduct.plwSourceDescription)
            plwPath.append(.plwResult(plwPayload))
        } catch {
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow("转换失败")
        }
    }

    // MARK: - 网页打印

    func plwSubmitWebPrint(plwRawURL: String) async {
        let plwTrimmed = plwRawURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !plwTrimmed.isEmpty else { return }
        guard PLWURLValidator.plwIsValid(plwTrimmed),
              let plwURL = URL(string: plwTrimmed) else {
            PLWToastCenter.shared.plwShow("请输入正确的网址")
            return
        }
        plwHomeSheet = nil
        try? await Task.sleep(nanoseconds: 320_000_000)
        guard await plwRequireAccess(.webPrint) else { return }
        plwLoadingText = "加载"
        do {
            let plwPDFURL = try await plwConverter.plwConvertWebPageToPDF(url: plwURL)
            plwLoadingText = nil
            await plwPrintPaths([plwPDFURL.path], plwJobName: plwPDFURL.lastPathComponent)
        } catch {
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow(error.localizedDescription)
        }
    }

    // MARK: - 批量打印

    func plwPrintPhotoPaths(_ plwPaths: [String]) async {
        plwHomeSheet = nil
        try? await Task.sleep(nanoseconds: 320_000_000)
        guard await plwRequireAccess(.batchPrint) else { return }
        await plwPrintPaths(plwPaths, plwJobName: plwPaths.first.map { ($0 as NSString).lastPathComponent } ?? "打印")
    }

    // MARK: - 导入

    func plwReceiveIncomingURL(_ plwURL: URL) {
        PLWFileOpenInbox.shared.plwReceive(plwURL)
    }

    func plwConsumeIncomingFile() {
        guard !plwImporting, let plwURL = PLWFileOpenInbox.shared.plwConsume() else { return }
        plwImporting = true
        Task {
            defer { plwImporting = false }
            await plwImportFile(plwFilePath: plwURL.path, plwRecheckGate: false)
        }
    }

    func plwImportFile(plwFilePath: String, plwRecheckGate: Bool) async {
        guard await plwRequireAccess(.importPath(plwFilePath)) else { return }
        plwLoadingText = "导入"
        do {
            let plwProduct = try await plwConverter.plwImport(fileURL: URL(fileURLWithPath: plwFilePath))
            plwLoadingText = nil
            let plwPayload = plwProduct.plwResultPayload(plwBaseName: plwProduct.plwSourceDescription)
            plwPath.append(.plwResult(plwPayload))
        } catch {
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow("导入失败")
        }
    }

    // MARK: - 结果页动作

    func plwSaveResult(_ plwPayload: PLWResultPayload) async {
        do {
            let plwRecord = try plwWorkspace.plwPersistPDF(
                at: URL(fileURLWithPath: plwPayload.plwPDFPath),
                plwBaseName: plwPayload.plwBaseName,
                plwSourceKind: "pdf"
            )
            try await plwApply(.plwAppendRecord(plwRecord))
            PLWToastCenter.shared.plwShow("保存成功")
        } catch {
            PLWToastCenter.shared.plwShow(error.localizedDescription)
        }
    }

    func plwPrintResult(_ plwPayload: PLWResultPayload) async {
        await plwPrintPaths(
            [plwPayload.plwPDFPath],
            plwJobName: (plwPayload.plwPDFPath as NSString).lastPathComponent
        )
    }

    func plwShareResult(_ plwPayload: PLWResultPayload) async {
        await plwSharePaths([plwPayload.plwPDFPath], plwDebounce: false)
    }

    // MARK: - 文件管理

    func plwSharePaths(_ plwPaths: [String], plwDebounce: Bool) async {
        var plwURLs = plwPaths.compactMap { plwWorkspace.plwExistingURL(forPath: $0) }
        guard !plwURLs.isEmpty else {
            PLWToastCenter.shared.plwShow("文件不存在")
            return
        }
        if plwDebounce {
            try? await Task.sleep(nanoseconds: 500_000_000)
            plwURLs = plwURLs.filter { FileManager.default.fileExists(atPath: $0.path) }
            guard !plwURLs.isEmpty else {
                PLWToastCenter.shared.plwShow("文件不存在")
                return
            }
        }
        let plwNameText = plwURLs.count == 1
            ? plwURLs[0].lastPathComponent
            : "\(plwURLs.count) 个文件"
        var plwItems: [Any] = [plwNameText]
        plwItems.append(contentsOf: plwURLs)
        let plwOutcome = await plwSharer.plwShare(items: plwItems)
        if let plwMessage = plwOutcome.plwMessage {
            PLWToastCenter.shared.plwShow(plwMessage)
        }
    }

    func plwShareApp() async {
        let plwAppName = "无线打印与扫描助手"
        let plwStoreURL = URL(string: "https://apps.apple.com/app/id6844851526")!
        let plwIcon = UIImage(named: "BrandIcon")
        let plwOutcome = await plwSharer.plwShareApp(
            plwAppName: plwAppName,
            plwStoreURL: plwStoreURL,
            plwIcon: plwIcon
        )
        if let plwMessage = plwOutcome.plwMessage {
            PLWToastCenter.shared.plwShow(plwMessage)
        }
    }

    func plwPrintPaths(_ plwPaths: [String], plwJobName: String) async {
        let plwURLs = plwPaths.compactMap { plwWorkspace.plwExistingURL(forPath: $0) }
        guard !plwURLs.isEmpty else {
            PLWToastCenter.shared.plwShow("文件不存在")
            return
        }
        plwLoadingText = "加载"
        try? await Task.sleep(nanoseconds: 120_000_000)
        plwLoadingText = nil
        let plwOutcome = await plwPrinter.plwPrint(fileURLs: plwURLs, jobName: plwJobName)
        if let plwMessage = plwOutcome.plwMessage {
            PLWToastCenter.shared.plwShow(plwMessage)
        }
    }

    func plwDeleteRecords(_ plwRecords: [PLWRecord]) async -> Bool {
        guard !plwRecords.isEmpty else { return false }
        do {
            try plwWorkspace.plwRemoveFiles(for: plwRecords)
            try await plwApply(.plwDeleteRecords(plwRecords.map(\.id)))
            return true
        } catch {
            PLWToastCenter.shared.plwShow(error.localizedDescription)
            return false
        }
    }

    func plwRenameRecord(_ plwRecord: PLWRecord, plwNewName: String) async -> Bool {
        do {
            let plwUpdated = try plwWorkspace.plwRenameRecord(plwRecord, plwNewDisplayName: plwNewName)
            try await plwApply(.plwRenameRecord(
                id: plwRecord.id,
                displayName: plwUpdated.displayName,
                mainFilePath: plwUpdated.mainFilePath,
                printableFilePath: plwUpdated.printableFilePath
            ))
            return true
        } catch {
            PLWToastCenter.shared.plwShow(error.localizedDescription)
            return false
        }
    }

    // MARK: - 订阅中心

    func plwPurchasePlan(_ plwPlan: PLWSubscriptionPlan) async {
        plwLoadingText = "加载"
        do {
            let plwOrderId = try await plwSubscription.plwPurchase(plwProductID: plwPlan.plwProductID)
            try await plwApply(.plwSetOrderId(plwOrderId))
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow("订阅成功")
        } catch {
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow(error.localizedDescription)
        }
    }

    func plwRestorePurchaseFromCenter() async {
        plwLoadingText = "加载"
        do {
            let plwOrderId = try await plwSubscription.plwRestore()
            try await plwApply(.plwSetOrderId(plwOrderId))
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow("恢复订阅成功")
        } catch {
            plwLoadingText = nil
            PLWToastCenter.shared.plwShow("恢复订阅失败")
        }
    }

    func plwRecordOrderId(_ plwOrderId: String) async {
        try? await plwApply(.plwSetOrderId(plwOrderId))
    }

    // MARK: - 清理缓存

    func plwClearCache() {
        do {
            try PLWCacheCleaner.plwClearCache(plwWorkspace: plwWorkspace)
            PLWToastCenter.shared.plwShow("清理成功")
        } catch {
            PLWToastCenter.shared.plwShow("清理失败")
        }
    }

    // MARK: - 通用提示

    func plwShowTypeMismatch(plwRetry: @escaping () -> Void) {
        plwAlert = PLWAlertRequest(
            plwTitle: "提示",
            plwMessage: "请选择对应的格式文件",
            plwConfirmTitle: "确定",
            plwCancelTitle: "重新选择",
            plwOnConfirm: {},
            plwOnCancel: plwRetry
        )
    }

    func plwPresentError(_ plwError: Error) {
        if let plwAppError = plwError as? PLWAppError {
            switch plwAppError {
            case .plwOperationCanceled:
                return
            case .plwPermissionDenied:
                plwShowPermissionAlert()
                return
            default:
                PLWToastCenter.shared.plwShow(plwAppError.localizedDescription)
                return
            }
        }
        if let plwWebError = plwError as? PLWWebPDFError {
            PLWToastCenter.shared.plwShow(plwWebError.localizedDescription ?? "网络错误")
            return
        }
        PLWToastCenter.shared.plwShow(plwError.localizedDescription)
    }

    func plwShowPermissionAlert() {
        plwAlert = PLWAlertRequest(
            plwTitle: "无法访问相机，是否去往设置开启相机权限",
            plwMessage: "",
            plwConfirmTitle: "确定",
            plwCancelTitle: "取消",
            plwOnConfirm: { [weak self] in
                self?.plwOpenAppSettings()
            },
            plwOnCancel: nil
        )
    }

    private func plwOpenAppSettings() {
        guard let plwURL = URL(string: UIApplication.openSettingsURLString) else {
            PLWToastCenter.shared.plwShow("无法打开设置，请手动前往系统设置")
            return
        }
        UIApplication.shared.open(plwURL, options: [:]) { plwSuccess in
            if !plwSuccess {
                Task { @MainActor in
                    PLWToastCenter.shared.plwShow("无法打开设置，请手动前往系统设置")
                }
            }
        }
    }

    // MARK: - 评分（候选能力）

    func plwRequestReviewIfNeeded() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-PLWUITesting") { return }
        #endif
        let plwKey = "plw.didRequestReview"
        guard !UserDefaults.standard.bool(forKey: plwKey) else { return }
        UserDefaults.standard.set(true, forKey: plwKey)
        if let plwScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive }) {
            SKStoreReviewController.requestReview(in: plwScene)
        }
    }
}
