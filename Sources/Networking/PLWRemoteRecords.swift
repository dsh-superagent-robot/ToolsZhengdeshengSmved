// Architecture: ModelViewUpdate
// Layer: Data
import Foundation

/// 远程文档可用性预检。用于在展示协议页前确认项目方配置的远程地址可访问；
/// 非 2xx（例如当前隐私地址返回 404）时由界面回退到内置协议文本，避免把错误页当作协议正文。
enum PLWRemoteRecords {
    static func plwIsReachable(_ plwURL: URL, plwTimeoutInSeconds: TimeInterval = 10) async -> Bool {
        guard let plwScheme = plwURL.scheme?.lowercased(), plwScheme == "https" || plwScheme == "http" else {
            return false
        }
        let plwConfiguration = URLSessionConfiguration.ephemeral
        plwConfiguration.timeoutIntervalForRequest = plwTimeoutInSeconds
        plwConfiguration.timeoutIntervalForResource = plwTimeoutInSeconds
        let plwSession = URLSession(configuration: plwConfiguration)
        defer { plwSession.invalidateAndCancel() }
        var plwRequest = URLRequest(url: plwURL, cachePolicy: .reloadIgnoringLocalCacheData)
        plwRequest.httpMethod = "GET"
        do {
            let (_, plwResponse) = try await plwSession.data(for: plwRequest)
            guard let plwHTTP = plwResponse as? HTTPURLResponse else { return false }
            return (200..<300).contains(plwHTTP.statusCode)
        } catch {
            return false
        }
    }
}
