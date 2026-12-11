// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWChange: Codable, Equatable, Sendable {
    case plwAppendRecord(PLWRecord)
    case plwDeleteRecords([UUID])
    case plwRenameRecord(id: UUID, displayName: String, mainFilePath: String, printableFilePath: String)
    case plwSetRedDot(Bool)
    case plwSetOrderId(String?)

    private enum CodingKeys: String, CodingKey {
        case plwAppendRecord
        case plwDeleteRecords
        case plwRenameRecord
        case plwSetRedDot
        case plwSetOrderId
    }
}
