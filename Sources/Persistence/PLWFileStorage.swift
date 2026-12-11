// Architecture: ModelViewUpdate
// Layer: Data
import Foundation

actor PLWFileStorage: PLWRepository {
    private let plwURL: URL
    private var plwCached: PLWSnapshot?

    init(plwURL: URL) {
        self.plwURL = plwURL
    }

    func plwLoad() throws -> PLWSnapshot {
        if let plwCached { return plwCached }
        guard FileManager.default.fileExists(atPath: plwURL.path) else {
            let plwEmpty = PLWSnapshot.plwEmpty
            plwCached = plwEmpty
            return plwEmpty
        }
        do {
            let plwData = try Data(contentsOf: plwURL)
            let plwEnvelope = try JSONDecoder().decode(PLWDiskEnvelope.self, from: plwData)
            guard plwEnvelope.plwSchemaVersion == 1 else { throw PLWAppError.plwCorruptData }
            try PLWEditRules.plwValidate(plwEnvelope.plwSnapshot)
            plwCached = plwEnvelope.plwSnapshot
            return plwEnvelope.plwSnapshot
        } catch let plwError as PLWAppError {
            throw plwError
        } catch {
            throw PLWAppError.plwCorruptData
        }
    }

    func plwCommit(_ plwCandidate: PLWSnapshot, plwExpected plwRevision: Int) throws -> PLWSnapshot {
        let plwSaved = try plwLoad()
        guard plwSaved.plwRevision == plwRevision,
              plwCandidate.plwRevision == plwRevision,
              plwRevision < Int.max else {
            throw PLWAppError.plwConflict
        }
        try PLWEditRules.plwValidate(plwCandidate)
        var plwNext = plwCandidate
        plwNext.plwRevision += 1
        do {
            let plwPayload = try JSONEncoder().encode(PLWDiskEnvelope(plwSchemaVersion: 1, plwSnapshot: plwNext))
            try FileManager.default.createDirectory(
                at: plwURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try plwPayload.write(to: plwURL, options: .atomic)
            plwCached = plwNext
            return plwNext
        } catch {
            throw PLWAppError.plwWriteFailed
        }
    }
}
