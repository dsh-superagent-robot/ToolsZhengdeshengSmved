// Architecture: ModelViewUpdate
// Layer: Application
import Foundation

enum PLWUpdateFunction {
    static func plwUpdate(_ plwMessage: PLWFeatureMessage, plwModel: PLWSnapshot) throws -> PLWUpdateResult {
        switch plwMessage {
        case .plwEdit(let plwChange):
            let plwNext = try PLWEditRules.plwApply(plwChange, plwTo: plwModel)
            return PLWUpdateResult(plwModel: plwNext, plwExpectedRevision: plwModel.plwRevision)
        }
    }
}
