// Architecture: ModelViewUpdate
// Layer: Application
import Foundation

struct PLWUpdateResult: Sendable {
    let plwModel: PLWSnapshot
    let plwExpectedRevision: Int
}
