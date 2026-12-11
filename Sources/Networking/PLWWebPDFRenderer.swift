// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import WebKit

enum PLWWebPDFError: Error, LocalizedError {
    case plwInvalidURL
    case plwTimeout
    case plwLoadFailed
    case plwRenderFailed

    var errorDescription: String? {
        switch self {
        case .plwInvalidURL: "网址无效"
        case .plwTimeout: "网址加载失败"
        case .plwLoadFailed: "网址无效"
        case .plwRenderFailed: "网络错误"
        }
    }
}

/// 用系统 WKWebView 将网页渲染为 PDF，替代缺失的网址转 PDF 服务。
@MainActor
final class PLWWebPDFRenderer: NSObject {
    private var plwWebView: WKWebView?
    private var plwContinuation: CheckedContinuation<Data, Error>?
    private var plwTimeoutTask: Task<Void, Never>?
    private var plwFinished = false

    static func plwRenderPDF(url plwURL: URL, plwTimeoutInSeconds: TimeInterval = 15) async throws -> Data {
        let plwRenderer = PLWWebPDFRenderer()
        return try await plwRenderer.plwRenderPDF(url: plwURL, plwTimeoutInSeconds: plwTimeoutInSeconds)
    }

    func plwRenderPDF(url plwURL: URL, plwTimeoutInSeconds: TimeInterval = 15) async throws -> Data {
        guard let plwScheme = plwURL.scheme?.lowercased(), plwScheme == "http" || plwScheme == "https" else {
            throw PLWWebPDFError.plwInvalidURL
        }
        return try await withCheckedThrowingContinuation { plwCont in
            self.plwContinuation = plwCont
            self.plwFinished = false
            let plwConfiguration = WKWebViewConfiguration()
            let plwView = WKWebView(frame: CGRect(x: 0, y: 0, width: 390, height: 844), configuration: plwConfiguration)
            plwView.navigationDelegate = self
            self.plwWebView = plwView
            let plwRequest = URLRequest(url: plwURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: plwTimeoutInSeconds)
            plwView.load(plwRequest)
            self.plwTimeoutTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(plwTimeoutInSeconds * 1_000_000_000))
                guard !Task.isCancelled else { return }
                self?.plwFinish(.failure(PLWWebPDFError.plwTimeout))
            }
        }
    }

    private func plwFinish(_ plwResult: Result<Data, Error>) {
        guard !plwFinished else { return }
        plwFinished = true
        plwTimeoutTask?.cancel()
        plwTimeoutTask = nil
        plwWebView?.stopLoading()
        plwWebView?.navigationDelegate = nil
        plwWebView = nil
        let plwCont = plwContinuation
        plwContinuation = nil
        switch plwResult {
        case .success(let plwData): plwCont?.resume(returning: plwData)
        case .failure(let plwError): plwCont?.resume(throwing: plwError)
        }
    }

    private func plwRenderCurrentPage() {
        guard let plwView = plwWebView else {
            plwFinish(.failure(PLWWebPDFError.plwRenderFailed))
            return
        }
        plwView.layoutIfNeeded()
        plwView.scrollView.layoutIfNeeded()
        let plwContentSize = plwView.scrollView.contentSize
        let plwCaptureSize = CGSize(
            width: max(plwContentSize.width, plwView.bounds.width, 1),
            height: max(plwContentSize.height, plwView.bounds.height, 1)
        )
        let plwConfiguration = WKPDFConfiguration()
        plwConfiguration.rect = CGRect(origin: .zero, size: plwCaptureSize)
        plwView.createPDF(configuration: plwConfiguration) { [weak self] plwResult in
            guard let self else { return }
            switch plwResult {
            case .success(let plwData) where !plwData.isEmpty:
                self.plwFinish(.success(plwData))
            default:
                self.plwFinish(.failure(PLWWebPDFError.plwRenderFailed))
            }
        }
    }
}

extension PLWWebPDFRenderer: WKNavigationDelegate {
    func webView(_ plwWebView: WKWebView, didFinish plwNavigation: WKNavigation!) {
        plwRenderCurrentPage()
    }

    func webView(_ plwWebView: WKWebView, didFail plwNavigation: WKNavigation!, withError plwError: Error) {
        plwFinish(.failure(PLWWebPDFError.plwLoadFailed))
    }

    func webView(_ plwWebView: WKWebView, didFailProvisionalNavigation plwNavigation: WKNavigation!, withError plwError: Error) {
        plwFinish(.failure(PLWWebPDFError.plwLoadFailed))
    }
}
