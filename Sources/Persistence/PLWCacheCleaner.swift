// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import WebKit

/// 设置抽屉的“清理缓存”：只清理转换/导入/打印副本与 URL 缓存，
/// 不触碰订阅订单号、已保存文件记录、红点标志与 SavedFiles 内文件。
enum PLWCacheCleaner {
    static func plwClearCache(plwWorkspace: PLWFileWorkspace) throws {
        try plwWorkspace.plwClearTransientCache()
    }
}
