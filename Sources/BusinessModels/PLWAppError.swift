// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWAppError: Error, LocalizedError, Equatable {
    case plwEmptyTitle
    case plwDuplicateID
    case plwNotFound
    case plwConflict
    case plwCorruptData
    case plwBusy
    case plwLimitReached
    case plwFileMissing
    case plwWriteFailed
    case plwReadFailed
    case plwUnsupported
    case plwConversionFailed
    case plwImportFailed
    case plwNetwork
    case plwURLInvalid
    case plwURLLoadFailed
    case plwTimeout
    case plwPrintUnavailable
    case plwPrintUnsupported
    case plwShareUnavailable
    case plwSubscriptionUnavailable
    case plwPurchaseCanceled
    case plwPermissionDenied
    case plwOperationCanceled
    case plwUnavailable

    var errorDescription: String? {
        switch self {
        case .plwEmptyTitle: "请输入名称"
        case .plwDuplicateID: "数据标识重复"
        case .plwNotFound: "记录已不存在"
        case .plwConflict: "数据已更新，请刷新后重试"
        case .plwCorruptData: "无法读取保存的数据"
        case .plwBusy: "操作进行中，请稍后重试"
        case .plwLimitReached: "文件数量已达上限，请先清理文件"
        case .plwFileMissing: "文件不存在"
        case .plwWriteFailed: "文件保存失败"
        case .plwReadFailed: "文件读取失败"
        case .plwUnsupported: "暂不支持该文件"
        case .plwConversionFailed: "转换失败"
        case .plwImportFailed: "导入失败"
        case .plwNetwork: "网络错误"
        case .plwURLInvalid: "网址无效"
        case .plwURLLoadFailed: "网址加载失败"
        case .plwTimeout: "转换超时"
        case .plwPrintUnavailable: "当前设备无法打印"
        case .plwPrintUnsupported: "该文件暂不支持打印"
        case .plwShareUnavailable: "当前无法分享"
        case .plwSubscriptionUnavailable: "订阅服务暂不可用"
        case .plwPurchaseCanceled: "已取消购买"
        case .plwPermissionDenied: "无法访问相机，是否去往设置开启相机权限"
        case .plwOperationCanceled: "已取消"
        case .plwUnavailable: "功能暂不可用"
        }
    }
}
