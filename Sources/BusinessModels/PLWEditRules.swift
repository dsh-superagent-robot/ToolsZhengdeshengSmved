// Architecture: ModelViewUpdate
// Layer: Domain
import Foundation

enum PLWEditRules {
    static let plwMaximumRecords = 200

    static func plwValidate(_ plwSnapshot: PLWSnapshot) throws {
        guard plwSnapshot.plwRevision >= 0 else { throw PLWAppError.plwCorruptData }
        guard Set(plwSnapshot.plwRecords.map(\.id)).count == plwSnapshot.plwRecords.count else {
            throw PLWAppError.plwDuplicateID
        }
        for plwRecord in plwSnapshot.plwRecords {
            guard !plwRecord.mainFilePath.isEmpty,
                  !plwRecord.printableFilePath.isEmpty,
                  !plwRecord.displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw PLWAppError.plwCorruptData
            }
        }
    }

    static func plwApply(_ plwChange: PLWChange, plwTo plwSource: PLWSnapshot) throws -> PLWSnapshot {
        try plwValidate(plwSource)
        var plwNext = plwSource
        switch plwChange {
        case .plwAppendRecord(var plwRecord):
            plwRecord.displayName = plwRecord.displayName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !plwRecord.displayName.isEmpty else { throw PLWAppError.plwEmptyTitle }
            let plwDuplicate = plwNext.plwRecords.contains {
                $0.mainFilePath == plwRecord.mainFilePath && $0.fileSize == plwRecord.fileSize
            }
            if plwDuplicate { return plwNext }
            guard plwNext.plwRecords.count < plwMaximumRecords else { throw PLWAppError.plwLimitReached }
            plwNext.plwRecords.append(plwRecord)
        case .plwDeleteRecords(let plwIds):
            let plwExisting = Set(plwNext.plwRecords.map(\.id))
            guard !plwIds.isEmpty, plwIds.allSatisfy({ plwExisting.contains($0) }) else {
                throw PLWAppError.plwNotFound
            }
            let plwRemoving = Set(plwIds)
            plwNext.plwRecords.removeAll { plwRemoving.contains($0.id) }
        case .plwRenameRecord(let plwId, let plwDisplayName, let plwMainPath, let plwPrintablePath):
            guard let plwIndex = plwNext.plwRecords.firstIndex(where: { $0.id == plwId }) else {
                throw PLWAppError.plwNotFound
            }
            let plwTrimmed = plwDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !plwTrimmed.isEmpty else { throw PLWAppError.plwEmptyTitle }
            plwNext.plwRecords[plwIndex].displayName = plwTrimmed
            plwNext.plwRecords[plwIndex].mainFilePath = plwMainPath
            plwNext.plwRecords[plwIndex].printableFilePath = plwPrintablePath
        case .plwSetRedDot(let plwVisible):
            plwNext.plwRedDotVisible = plwVisible
        case .plwSetOrderId(let plwOrderId):
            plwNext.plwOrderId = plwOrderId
        }
        return plwNext
    }
}
