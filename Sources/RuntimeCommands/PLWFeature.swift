// Architecture: ModelViewUpdate
// Layer: Application
import Foundation

struct PLWFeature: PLWFeatureAPI {
    let plwRepository: any PLWRepository

    func plwLoad() async throws -> PLWSnapshot {
        try await plwRepository.plwLoad()
    }

    func plwChange(_ plwCommand: PLWChange) async throws -> PLWSnapshot {
        try await plwSend(.plwEdit(plwCommand))
    }

    func plwSend(_ plwMessage: PLWFeatureMessage) async throws -> PLWSnapshot {
        let plwModel = try await plwRepository.plwLoad()
        let plwOutput = try PLWUpdateFunction.plwUpdate(plwMessage, plwModel: plwModel)
        return try await plwRepository.plwCommit(plwOutput.plwModel, plwExpected: plwOutput.plwExpectedRevision)
    }
}
