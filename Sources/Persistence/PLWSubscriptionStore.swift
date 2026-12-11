// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import StoreKit

@MainActor
protocol PLWEntitlementProviding: AnyObject {
    func plwHasActiveSubscription() async -> Bool
}

/// 订阅状态完全由 StoreKit 2 的已验证交易权益在本地判定。
/// 未匹配到订阅校验服务接口文档，因此不发出订单号查询请求；购买与恢复均通过 StoreKit 完成。
@MainActor
final class PLWSubscriptionStore: ObservableObject, PLWEntitlementProviding {
    @Published private(set) var plwProducts: [String: Product] = [:]
    @Published private(set) var plwProductQueryFailed = false

    let plwPlans: [PLWSubscriptionPlan] = PLWSubscriptionPlan.plwPlans
    private var plwUpdatesTask: Task<Void, Never>?

    init() {
        plwUpdatesTask = Task { [weak self] in
            for await plwResult in Transaction.updates {
                guard let self else { return }
                if case .verified(let plwTransaction) = plwResult {
                    await plwTransaction.finish()
                    self.plwProductQueryFailed = false
                }
            }
        }
    }

    deinit {
        plwUpdatesTask?.cancel()
    }

    private var plwProductIDs: Set<String> {
        Set(plwPlans.map(\.plwProductID))
    }

    func plwPrepare() async {
        guard plwProducts.isEmpty else { return }
        do {
            let plwLoaded = try await Product.products(for: Array(plwProductIDs))
            plwProducts = Dictionary(uniqueKeysWithValues: plwLoaded.map { ($0.id, $0) })
            plwProductQueryFailed = plwLoaded.isEmpty
        } catch {
            plwProductQueryFailed = true
        }
    }

    func plwDisplayPrice(for plwPlan: PLWSubscriptionPlan) -> String {
        plwProducts[plwPlan.plwProductID]?.displayPrice ?? plwPlan.plwFallbackDisplayPrice
    }

    func plwPlan(for plwProductID: String) -> PLWSubscriptionPlan? {
        plwPlans.first { $0.plwProductID == plwProductID }
    }

    var plwWeeklyPlan: PLWSubscriptionPlan {
        plwPlans.first(where: \.plwIsPopular) ?? plwPlans[0]
    }

    func plwHasActiveSubscription() async -> Bool {
        await plwActiveOrderId() != nil
    }

    func plwActiveOrderId() async -> String? {
        for await plwResult in Transaction.currentEntitlements {
            guard case .verified(let plwTransaction) = plwResult else { continue }
            guard plwProductIDs.contains(plwTransaction.productID) else { continue }
            if plwTransaction.revocationDate != nil { continue }
            if let plwExpiration = plwTransaction.expirationDate, plwExpiration <= Date() { continue }
            return String(plwTransaction.originalID)
        }
        return nil
    }

    func plwPurchase(plwProductID: String) async throws -> String {
        await plwPrepare()
        let plwProduct: Product?
        if let plwCached = plwProducts[plwProductID] {
            plwProduct = plwCached
        } else {
            plwProduct = try? await Product.products(for: [plwProductID]).first
        }
        guard let plwProduct else { throw PLWSubscriptionError.plwUnavailable }
        let plwResult: Product.PurchaseResult
        do {
            plwResult = try await plwProduct.purchase()
        } catch {
            throw PLWSubscriptionError.plwPurchaseFailed
        }
        switch plwResult {
        case .success(let plwVerification):
            guard case .verified(let plwTransaction) = plwVerification else {
                throw PLWSubscriptionError.plwPurchaseFailed
            }
            await plwTransaction.finish()
            return String(plwTransaction.originalID)
        case .userCancelled:
            throw PLWSubscriptionError.plwCanceled
        case .pending:
            throw PLWSubscriptionError.plwPurchaseFailed
        @unknown default:
            throw PLWSubscriptionError.plwPurchaseFailed
        }
    }

    func plwRestore() async throws -> String {
        do {
            try await AppStore.sync()
        } catch {
            throw PLWSubscriptionError.plwRestoreFailed
        }
        guard let plwOrderId = await plwActiveOrderId() else {
            throw PLWSubscriptionError.plwRestoreFailed
        }
        return plwOrderId
    }
}
