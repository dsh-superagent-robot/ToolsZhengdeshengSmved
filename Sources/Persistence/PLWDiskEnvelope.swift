// Architecture: ModelViewUpdate
// Layer: Data
import Foundation

struct PLWDiskEnvelope: Codable, Sendable {
    let plwSchemaVersion: Int
    let plwSnapshot: PLWSnapshot

    private enum CodingKeys: String, CodingKey {
        case plwSchemaVersion = "schemaVersion"
        case plwSnapshot = "snapshot"
    }
}
