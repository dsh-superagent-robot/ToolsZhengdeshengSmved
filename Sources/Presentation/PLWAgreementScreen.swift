// Architecture: ModelViewUpdate
// Layer: Presentation
import SwiftUI
import WebKit

struct PLWAgreementScreen: View {
    let plwKind: PLWAgreementKind
    @State private var plwUseLocalFallback = false
    @State private var plwLoading = true
    @State private var plwPreflightFinished = false
    @State private var plwRemoteIsReachable = true

    private var plwLocalURL: URL? {
        Bundle.main.url(forResource: plwKind.plwLocalFileName, withExtension: "html")
    }

    private var plwRemoteURL: URL? {
        plwKind.plwRemoteURL
    }

    var body: some View {
        Group {
            if !plwPreflightFinished {
                ProgressView()
                    .tint(PLWTheme.plwAccent)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let plwRemoteURL, plwRemoteIsReachable, !plwUseLocalFallback {
                PLWWebView(
                    plwURL: plwRemoteURL,
                    plwOnStarted: { plwLoading = true },
                    plwOnFinished: { plwLoading = false },
                    plwOnFailed: {
                        plwLoading = false
                        plwUseLocalFallback = true
                    }
                )
            } else if let plwLocalURL {
                PLWWebView(
                    plwURL: plwLocalURL,
                    plwOnStarted: { plwLoading = true },
                    plwOnFinished: { plwLoading = false },
                    plwOnFailed: { plwLoading = false }
                )
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "doc.text")
                        .font(.system(size: 36, weight: .light))
                        .foregroundStyle(PLWTheme.plwTertiaryText)
                    Text("协议文档暂不可用")
                        .font(PLWTheme.plwFont(28))
                        .foregroundStyle(PLWTheme.plwSecondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if plwLoading {
                ProgressView()
                    .tint(PLWTheme.plwAccent)
            }
        }
        .background(Color.white.ignoresSafeArea())
        .task {
            if let plwRemoteURL = plwKind.plwRemoteURL {
                plwRemoteIsReachable = await PLWRemoteRecords.plwIsReachable(plwRemoteURL)
            }
            plwPreflightFinished = true
        }
        .navigationTitle(plwKind.plwTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

struct PLWWebView: UIViewRepresentable {
    let plwURL: URL
    var plwOnStarted: (() -> Void)?
    var plwOnFinished: (() -> Void)?
    var plwOnFailed: (() -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(
            plwOnStarted: plwOnStarted,
            plwOnFinished: plwOnFinished,
            plwOnFailed: plwOnFailed
        )
    }

    func makeUIView(context: Context) -> WKWebView {
        let plwConfiguration = WKWebViewConfiguration()
        plwConfiguration.defaultWebpagePreferences.allowsContentJavaScript = true
        let plwWebView = WKWebView(frame: .zero, configuration: plwConfiguration)
        plwWebView.navigationDelegate = context.coordinator
        plwWebView.isOpaque = false
        plwWebView.backgroundColor = .white
        if plwURL.isFileURL {
            plwWebView.loadFileURL(plwURL, allowingReadAccessTo: plwURL.deletingLastPathComponent())
        } else {
            plwWebView.load(URLRequest(url: plwURL, cachePolicy: .reloadRevalidatingCacheData, timeoutInterval: 15))
        }
        return plwWebView
    }

    func updateUIView(_ plwWebView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate {
        let plwOnStarted: (() -> Void)?
        let plwOnFinished: (() -> Void)?
        let plwOnFailed: (() -> Void)?
        private var plwHasFailed = false

        init(plwOnStarted: (() -> Void)?, plwOnFinished: (() -> Void)?, plwOnFailed: (() -> Void)?) {
            self.plwOnStarted = plwOnStarted
            self.plwOnFinished = plwOnFinished
            self.plwOnFailed = plwOnFailed
        }

        func webView(_ plwWebView: WKWebView, didStartProvisionalNavigation plwNavigation: WKNavigation!) {
            plwOnStarted?()
        }

        func webView(_ plwWebView: WKWebView, didFinish plwNavigation: WKNavigation!) {
            plwOnFinished?()
        }

        func webView(
            _ plwWebView: WKWebView,
            decidePolicyFor plwResponse: WKNavigationResponse,
            decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
        ) {
            if let plwHTTP = plwResponse.response as? HTTPURLResponse, plwHTTP.statusCode >= 400 {
                decisionHandler(.cancel)
                if !plwHasFailed {
                    plwHasFailed = true
                    plwOnFailed?()
                }
                return
            }
            decisionHandler(.allow)
        }

        func webView(
            _ plwWebView: WKWebView,
            didFail plwNavigation: WKNavigation!,
            withError plwError: Error
        ) {
            guard !plwHasFailed else { return }
            plwHasFailed = true
            plwOnFailed?()
        }

        func webView(
            _ plwWebView: WKWebView,
            didFailProvisionalNavigation plwNavigation: WKNavigation!,
            withError plwError: Error
        ) {
            guard !plwHasFailed else { return }
            plwHasFailed = true
            plwOnFailed?()
        }
    }
}
