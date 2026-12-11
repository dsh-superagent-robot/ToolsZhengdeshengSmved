// Architecture: ModelViewUpdate
// Layer: Data
import Foundation

/// 应用私有目录内的文件工作区。负责保存转换产物、打印副本、导入副本与记录构造。
struct PLWFileWorkspace: Sendable {
    let plwRootURL: URL

    init(plwRootURL: URL) {
        self.plwRootURL = plwRootURL
    }

    static func plwMakeDefault() throws -> PLWFileWorkspace {
        let plwSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let plwIdentity = Bundle.main.bundleIdentifier ?? "com.prints.invoice.wave"
        let plwRoot = plwSupport
            .appendingPathComponent(plwIdentity, isDirectory: true)
        return PLWFileWorkspace(plwRootURL: plwRoot)
    }

    var plwSnapshotURL: URL {
        plwRootURL.appendingPathComponent("plan-o-records.json")
    }

    var plwSavedFilesURL: URL {
        plwRootURL.appendingPathComponent("SavedFiles", isDirectory: true)
    }

    var plwConvertedURL: URL {
        plwRootURL.appendingPathComponent("Converted", isDirectory: true)
    }

    var plwPrintImagesURL: URL {
        plwRootURL.appendingPathComponent("PrintImages", isDirectory: true)
    }

    var plwImportsURL: URL {
        plwRootURL.appendingPathComponent("Imports", isDirectory: true)
    }

    func plwPrepareDirectories() throws {
        for plwDirectory in [plwRootURL, plwSavedFilesURL, plwConvertedURL, plwPrintImagesURL, plwImportsURL] {
            try FileManager.default.createDirectory(at: plwDirectory, withIntermediateDirectories: true)
        }
    }

    // MARK: - 保存与记录

    func plwPersistPDF(at plwSourceURL: URL, plwBaseName: String, plwSourceKind: String) throws -> PLWRecord {
        try plwPrepareDirectories()
        let plwMilliseconds = PLWFormatting.plwNowMilliseconds()
        let plwSafeBase = PLWFormatting.plwSanitizedName(plwBaseName)
        let plwFileName = "\(plwSafeBase)_\(plwMilliseconds).pdf"
        let plwDestination = plwUniqueURL(in: plwSavedFilesURL, fileName: plwFileName)
        do {
            try FileManager.default.copyItem(at: plwSourceURL, to: plwDestination)
        } catch {
            throw PLWAppError.plwWriteFailed
        }
        let plwAttributes = try? FileManager.default.attributesOfItem(atPath: plwDestination.path)
        let plwSize = (plwAttributes?[.size] as? NSNumber)?.int64Value ?? 0
        let plwCreatedDate = (plwAttributes?[.creationDate] as? Date) ?? Date()
        let plwCreatedMillis = Int64((plwCreatedDate.timeIntervalSince1970 * 1000.0).rounded())
        let plwDisplayName = PLWFormatting.plwDisplayName(fromPath: plwDestination.path)
        return PLWRecord(
            id: UUID(),
            mainFilePath: plwDestination.path,
            printableFilePath: plwDestination.path,
            createdAtMilliseconds: plwCreatedMillis,
            displayTime: PLWFormatting.plwTimestamp(plwCreatedMillis),
            fileSize: plwSize,
            displayName: plwDisplayName,
            sourceKind: plwSourceKind
        )
    }

    func plwPersistConvertedPDF(data plwData: Data, plwBaseName: String) throws -> URL {
        try plwPrepareDirectories()
        let plwSafeBase = PLWFormatting.plwSanitizedName(plwBaseName)
        let plwFileName = "\(plwSafeBase)_\(PLWFormatting.plwNowMilliseconds()).pdf"
        let plwDestination = plwUniqueURL(in: plwConvertedURL, fileName: plwFileName)
        do {
            try plwData.write(to: plwDestination, options: .atomic)
        } catch {
            throw PLWAppError.plwWriteFailed
        }
        return plwDestination
    }

    func plwPersistConvertedImage(data plwData: Data, plwBaseName: String, plwExtension: String) throws -> URL {
        try plwPrepareDirectories()
        let plwSafeBase = PLWFormatting.plwSanitizedName(plwBaseName)
        let plwFileName = "\(plwSafeBase)_\(PLWFormatting.plwNowMilliseconds()).\(plwExtension)"
        let plwDestination = plwUniqueURL(in: plwConvertedURL, fileName: plwFileName)
        do {
            try plwData.write(to: plwDestination, options: .atomic)
        } catch {
            throw PLWAppError.plwWriteFailed
        }
        return plwDestination
    }

    func plwCopyIntoPrintImages(source plwSourceURL: URL, plwIndex: Int) throws -> URL {
        try plwPrepareDirectories()
        let plwExtension = plwSourceURL.pathExtension.isEmpty ? "jpg" : plwSourceURL.pathExtension
        let plwName = "print_\(PLWFormatting.plwNowMilliseconds())_\(plwIndex).\(plwExtension)"
        let plwDestination = plwUniqueURL(in: plwPrintImagesURL, fileName: plwName)
        do {
            try FileManager.default.copyItem(at: plwSourceURL, to: plwDestination)
        } catch {
            throw PLWAppError.plwWriteFailed
        }
        return plwDestination
    }

    func plwCopyIntoImports(source plwSourceURL: URL) throws -> URL {
        try plwPrepareDirectories()
        let plwOriginalName = plwSourceURL.lastPathComponent.isEmpty ? "import.dat" : plwSourceURL.lastPathComponent
        let plwFolderName = "import_\(UUID().uuidString)"
        let plwFolder = plwImportsURL.appendingPathComponent(plwFolderName, isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: plwFolder, withIntermediateDirectories: true)
            let plwDestination = plwFolder.appendingPathComponent(plwOriginalName)
            if plwSourceURL.standardizedFileURL == plwDestination.standardizedFileURL {
                return plwDestination
            }
            try FileManager.default.copyItem(at: plwSourceURL, to: plwDestination)
            return plwDestination
        } catch {
            throw PLWAppError.plwWriteFailed
        }
    }

    func plwRenameRecord(_ plwRecord: PLWRecord, plwNewDisplayName: String) throws -> PLWRecord {
        let plwTrimmed = plwNewDisplayName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !plwTrimmed.isEmpty else { throw PLWAppError.plwEmptyTitle }
        let plwSafeBase = PLWFormatting.plwSanitizedName(plwTrimmed)
        let plwExtension = PLWFormatting.plwFileType(fromPath: plwRecord.mainFilePath)
        let plwFileName = plwExtension.isEmpty ? plwSafeBase : "\(plwSafeBase).\(plwExtension)"
        let plwDirectory = URL(fileURLWithPath: plwRecord.mainFilePath).deletingLastPathComponent()
        let plwDestination = plwUniqueURL(in: plwDirectory, fileName: plwFileName)
        do {
            try FileManager.default.moveItem(at: URL(fileURLWithPath: plwRecord.mainFilePath), to: plwDestination)
        } catch {
            throw PLWAppError.plwWriteFailed
        }
        var plwUpdated = plwRecord
        plwUpdated.mainFilePath = plwDestination.path
        plwUpdated.printableFilePath = plwDestination.path
        plwUpdated.displayName = plwTrimmed
        return plwUpdated
    }

    func plwRemoveFiles(for plwRecords: [PLWRecord]) throws {
        for plwRecord in plwRecords {
            for plwPath in Set([plwRecord.mainFilePath, plwRecord.printableFilePath]) where !plwPath.isEmpty {
                if FileManager.default.fileExists(atPath: plwPath) {
                    do {
                        try FileManager.default.removeItem(atPath: plwPath)
                    } catch {
                        throw PLWAppError.plwWriteFailed
                    }
                }
            }
        }
    }

    func plwExistingURL(forPath plwPath: String) -> URL? {
        guard !plwPath.isEmpty, FileManager.default.fileExists(atPath: plwPath) else { return nil }
        return URL(fileURLWithPath: plwPath)
    }

    func plwClearTransientCache() throws {
        let plwTransientDirectories = [plwConvertedURL, plwImportsURL, plwPrintImagesURL]
        for plwDirectory in plwTransientDirectories where FileManager.default.fileExists(atPath: plwDirectory.path) {
            let plwEntries = try FileManager.default.contentsOfDirectory(
                at: plwDirectory,
                includingPropertiesForKeys: nil
            )
            for plwEntry in plwEntries {
                try? FileManager.default.removeItem(at: plwEntry)
            }
        }
        URLCache.shared.removeAllCachedResponses()
    }

    private func plwUniqueURL(in plwDirectory: URL, fileName plwFileName: String) -> URL {
        let plwBase = (plwFileName as NSString).deletingPathExtension
        let plwExtension = (plwFileName as NSString).pathExtension
        var plwCandidate = plwDirectory.appendingPathComponent(plwFileName)
        var plwCounter = 1
        while FileManager.default.fileExists(atPath: plwCandidate.path) {
            let plwName = plwExtension.isEmpty
                ? "\(plwBase)_\(plwCounter)"
                : "\(plwBase)_\(plwCounter).\(plwExtension)"
            plwCandidate = plwDirectory.appendingPathComponent(plwName)
            plwCounter += 1
        }
        return plwCandidate
    }
}
