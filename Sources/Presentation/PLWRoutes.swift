// Architecture: ModelViewUpdate
// Layer: Presentation
import Foundation

enum PLWHomeSheet: String, Identifiable {
    case plwPhoto
    case plwWrongTopic
    case plwWeb

    var id: String { rawValue }

    var plwTitle: String {
        switch self {
        case .plwPhoto: "照片打印"
        case .plwWrongTopic: "错题打印"
        case .plwWeb: "网页打印"
        }
    }
}

enum PLWAgreementKind: String, Hashable {
    case plwPrivacy
    case plwTerms

    var plwTitle: String {
        switch self {
        case .plwPrivacy: "隐私政策"
        case .plwTerms: "使用条款"
        }
    }

    var plwRemoteURL: URL? {
        switch self {
        case .plwPrivacy:
            URL(string: "https://autochiptrade.com/wuxiandayinyusaomiaozhushou/privacy.html")
        case .plwTerms:
            nil
        }
    }

    var plwLocalFileName: String {
        switch self {
        case .plwPrivacy: "PrivacyPolicy"
        case .plwTerms: "TermsOfUse"
        }
    }
}

enum PLWRoute: Hashable {
    case plwSettings
    case plwSubscriptionCenter
    case plwAbout
    case plwPrintGuide
    case plwImportGuide
    case plwFiles
    case plwSearch
    case plwPreview(plwImagePath: String)
    case plwResult(PLWResultPayload)
    case plwAgreement(PLWAgreementKind)
}

struct PLWAlertRequest: Identifiable {
    let id = UUID()
    let plwTitle: String
    let plwMessage: String
    let plwConfirmTitle: String
    let plwCancelTitle: String?
    let plwOnConfirm: () -> Void
    let plwOnCancel: (() -> Void)?
}

struct PLWQuickLookRequest: Identifiable {
    let id = UUID()
    let plwURLs: [URL]
    let plwInitialIndex: Int
}
