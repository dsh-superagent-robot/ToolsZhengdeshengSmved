// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWPrintOutcome: Equatable, Sendable {
    case plwCompleted
    case plwCanceled
    case plwFailed(String)
    case plwUnavailable
    case plwUnsupported

    var plwMessage: String? {
        switch self {
        case .plwCompleted: "打印完成"
        case .plwCanceled: "已取消打印"
        case .plwFailed(let plwReason): plwReason
        case .plwUnavailable: "当前设备无法打印"
        case .plwUnsupported: "该文件暂不支持打印"
        }
    }
}

enum PLWShareOutcome: Equatable, Sendable {
    case plwCompleted
    case plwCanceled
    case plwFailed

    var plwMessage: String? {
        switch self {
        case .plwCompleted: "分享完成"
        case .plwCanceled: "已取消分享"
        case .plwFailed: "分享失败"
        }
    }
}
