// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

protocol PLWRepository: Sendable {
    func plwLoad() async throws -> PLWSnapshot
    func plwCommit(_ plwCandidate: PLWSnapshot, plwExpected plwRevision: Int) async throws -> PLWSnapshot
}

protocol PLWFeatureAPI: Sendable {
    func plwLoad() async throws -> PLWSnapshot
    func plwChange(_ plwCommand: PLWChange) async throws -> PLWSnapshot
}
