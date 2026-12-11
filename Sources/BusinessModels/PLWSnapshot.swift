// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

struct PLWSnapshot: Codable, Equatable, Sendable {
    var plwRevision: Int
    var plwRecords: [PLWRecord]
    var plwRedDotVisible: Bool
    var plwOrderId: String?

    private enum CodingKeys: String, CodingKey {
        case plwRevision
        case plwRecords
        case plwRedDotVisible
        case plwOrderId
    }

    static let plwEmpty = PLWSnapshot(
        plwRevision: 0,
        plwRecords: [],
        plwRedDotVisible: true,
        plwOrderId: nil
    )
}
