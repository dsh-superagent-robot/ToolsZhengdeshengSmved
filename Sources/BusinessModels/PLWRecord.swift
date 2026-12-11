// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

/// 已保存文件的业务记录。主文件与可打印文件均为沙盒绝对路径。
/// 普通转换场景下两者相同；字段名保持语义明确，避免“打开/打印/分享”指向不同文件。
struct PLWRecord: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var mainFilePath: String
    var printableFilePath: String
    var createdAtMilliseconds: Int64
    var displayTime: String
    var fileSize: Int64
    var displayName: String
    var sourceKind: String

    private enum CodingKeys: String, CodingKey {
        case id
        case mainFilePath
        case printableFilePath
        case createdAtMilliseconds
        case displayTime
        case fileSize
        case displayName
        case sourceKind
    }

    var plwFileType: String {
        PLWFormatting.plwFileType(fromPath: mainFilePath)
    }
}
