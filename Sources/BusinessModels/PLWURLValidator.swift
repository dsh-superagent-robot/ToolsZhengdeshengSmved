// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWURLValidator {
    /// 与需求文档一致：必须以 http:// 或 https:// 开头，后接至少一级主机名与可打印路径字符。
    private static let plwPattern = "^([hH][tT]{2}[pP]:\\/\\/|[hH][tT]{2}[pP][sS]:\\/\\/)(([A-Za-z0-9-~]+)\\.)+([A-Za-z0-9-~\\/])+$"

    static func plwIsValid(_ plwText: String) -> Bool {
        plwText.range(of: plwPattern, options: .regularExpression) != nil
    }
}
