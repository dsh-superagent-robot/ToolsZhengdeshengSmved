// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWConversionKind: String, Codable, Equatable, Hashable, Sendable {
    case imageToPDF
    case txtToPDF

    var plwTitle: String {
        switch self {
        case .imageToPDF: "图片转PDF"
        case .txtToPDF: "TXT转PDF"
        }
    }

    var plwSubtitle: String {
        switch self {
        case .imageToPDF: "转换图片格式"
        case .txtToPDF: "转换文档格式"
        }
    }

    var plwResultNotification: String { "已转换为PDF格式" }
}

struct PLWConversionProduct: Equatable, Sendable {
    var plwPDFPath: String
    var plwPageImagePaths: [String]
    var plwSourceDescription: String

    func plwResultPayload(plwBaseName: String) -> PLWResultPayload {
        PLWResultPayload(plwPDFPath: plwPDFPath, plwPageImagePaths: plwPageImagePaths, plwBaseName: plwBaseName)
    }
}

/// 结果页载荷：结果 PDF 本地路径、页面图数组与保存时使用的业务名称。
struct PLWResultPayload: Hashable, Sendable {
    var plwPDFPath: String
    var plwPageImagePaths: [String]
    var plwBaseName: String
}
