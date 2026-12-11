// Architecture: ModelViewUpdate
// Layer: Application
import Foundation
import UIKit

@MainActor
final class PLWFileOpenInbox {
    static let shared = PLWFileOpenInbox()
    static let plwIncomingFileNotification = Notification.Name("PLWIncomingFileNotification")

    private(set) var plwPendingURL: URL?

    func plwReceive(_ plwURL: URL) {
        guard let plwNormalized = Self.plwNormalize(plwURL) else { return }
        plwPendingURL = plwNormalized
        NotificationCenter.default.post(name: Self.plwIncomingFileNotification, object: nil)
    }

    func plwConsume() -> URL? {
        defer { plwPendingURL = nil }
        return plwPendingURL
    }

    /// 统一把 file:// URL 与绝对路径规范化为应用可读取的本地绝对路径；一次性消费。
    static func plwNormalize(_ plwURL: URL) -> URL? {
        var plwCandidate = plwURL
        if !plwURL.isFileURL {
            if plwURL.absoluteString.lowercased().hasPrefix("file://"),
               let plwFileURL = URL(string: plwURL.absoluteString) {
                plwCandidate = plwFileURL
            } else {
                let plwPath = plwURL.path
                guard plwPath.hasPrefix("/") else { return nil }
                plwCandidate = URL(fileURLWithPath: plwPath)
            }
        }
        guard plwCandidate.path.count > 5,
              FileManager.default.fileExists(atPath: plwCandidate.path) else {
            return nil
        }
        return plwCandidate.standardizedFileURL
    }
}

@MainActor
final class PLWAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ plwApplication: UIApplication,
        open plwURL: URL,
        options plwOptions: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        PLWFileOpenInbox.shared.plwReceive(plwURL)
        return true
    }

    func applicationDidBecomeActive(_ plwApplication: UIApplication) {
        if PLWFileOpenInbox.shared.plwPendingURL != nil {
            NotificationCenter.default.post(name: PLWFileOpenInbox.plwIncomingFileNotification, object: nil)
        }
    }
}
