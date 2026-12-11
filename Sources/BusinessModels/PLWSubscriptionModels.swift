// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

struct PLWSubscriptionPlan: Identifiable, Equatable, Sendable {
    let id: String
    let plwProductID: String
    let plwTitle: String
    let plwFallbackPrice: String
    let plwFallbackDisplayPrice: String
    let plwTrialText: String?
    let plwIsPopular: Bool
    let plwPeriodSuffix: String

    static let plwPlans: [PLWSubscriptionPlan] = [
        PLWSubscriptionPlan(
            id: "week",
            plwProductID: "com.prints.invoice.wave.week.de",
            plwTitle: "周会员",
            plwFallbackPrice: "7.99",
            plwFallbackDisplayPrice: "€7.99",
            plwTrialText: "三天免费使用",
            plwIsPopular: true,
            plwPeriodSuffix: "/周"
        ),
        PLWSubscriptionPlan(
            id: "year",
            plwProductID: "com.prints.invoice.wave.year.de",
            plwTitle: "年会员",
            plwFallbackPrice: "39.99",
            plwFallbackDisplayPrice: "€39.99",
            plwTrialText: nil,
            plwIsPopular: false,
            plwPeriodSuffix: "/年"
        )
    ]
}

enum PLWPaywallOrigin: Equatable, Sendable {
    case imageMarker
    case fileMarker(target: PLWConversionKind?)
    case imagePath(String)
    case conversion(kind: PLWConversionKind, path: String)
    case importPath(String)
    case print
    case webPrint
    case batchPrint
    case none
}

struct PLWPaywallRequest: Identifiable, Equatable, Sendable {
    let id = UUID()
    let plwOrigin: PLWPaywallOrigin
}

enum PLWSubscriptionError: Error, LocalizedError {
    case plwUnavailable
    case plwPurchaseFailed
    case plwRestoreFailed
    case plwCanceled

    var errorDescription: String? {
        switch self {
        case .plwUnavailable: "商品暂不可用"
        case .plwPurchaseFailed: "购买失败"
        case .plwRestoreFailed: "恢复订阅失败"
        case .plwCanceled: "已取消购买"
        }
    }
}
