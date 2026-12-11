// Architecture: ModelViewUpdate
// Layer: Tests
import StoreKitTest
import XCTest
@testable import ToolsZhengdeshengSmved

@MainActor
final class PLWSubscriptionTests: XCTestCase {
    func testLocalStoreKitPurchaseRestoreAndEntitlement() async throws {
        let plwSession = try SKTestSession(configurationFileNamed: "ToolsZhengdeshengSmved")
        plwSession.resetToDefaultState()
        plwSession.clearTransactions()
        plwSession.disableDialogs = true
        plwSession.askToBuyEnabled = false

        let plwStore = PLWSubscriptionStore()
        await plwStore.plwPrepare()
        XCTAssertEqual(plwStore.plwProducts.count, 2, "应加载周会员与年会员商品")
        let plwActiveBefore = await plwStore.plwHasActiveSubscription()
        XCTAssertFalse(plwActiveBefore)

        let plwOrderId = try await plwStore.plwPurchase(plwProductID: "com.prints.invoice.wave.week.de")
        XCTAssertFalse(plwOrderId.isEmpty)
        let plwActiveAfter = await plwStore.plwHasActiveSubscription()
        XCTAssertTrue(plwActiveAfter)
        let plwActiveOrderId = await plwStore.plwActiveOrderId()
        XCTAssertEqual(plwActiveOrderId, plwOrderId)

        let plwRestoredOrderId = try await plwStore.plwRestore()
        XCTAssertFalse(plwRestoredOrderId.isEmpty)

        plwSession.clearTransactions()
        try await Task.sleep(nanoseconds: 300_000_000)
        let plwActiveAfterClear = await plwStore.plwHasActiveSubscription()
        XCTAssertFalse(plwActiveAfterClear)
    }

    func testSubscriptionPlansUseProjectMetadata() {
        XCTAssertEqual(PLWSubscriptionPlan.plwPlans.count, 2)
        XCTAssertEqual(PLWSubscriptionPlan.plwPlans[0].plwProductID, "com.prints.invoice.wave.week.de")
        XCTAssertEqual(PLWSubscriptionPlan.plwPlans[1].plwProductID, "com.prints.invoice.wave.year.de")
        XCTAssertTrue(PLWSubscriptionPlan.plwPlans[0].plwIsPopular)
    }
}
