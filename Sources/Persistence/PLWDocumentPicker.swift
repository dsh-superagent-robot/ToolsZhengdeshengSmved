// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import UIKit
import UniformTypeIdentifiers

@MainActor
final class PLWDocumentPicker: NSObject, UIDocumentPickerDelegate {
    private let plwWorkspace: PLWFileWorkspace
    private var plwContinuation: CheckedContinuation<URL, Error>?

    init(plwWorkspace: PLWFileWorkspace) {
        self.plwWorkspace = plwWorkspace
    }

    func plwPickFile() async throws -> URL {
        guard let plwPresenter = PLWPresentation.plwTopViewController() else {
            throw PLWAppError.plwUnavailable
        }
        return try await withCheckedThrowingContinuation { plwContinuation in
            self.plwContinuation = plwContinuation
            let plwPicker = UIDocumentPickerViewController(forOpeningContentTypes: [UTType.data], asCopy: false)
            plwPicker.allowsMultipleSelection = false
            plwPicker.shouldShowFileExtensions = true
            plwPicker.delegate = self
            plwPresenter.present(plwPicker, animated: true)
        }
    }

    func documentPicker(_ plwController: UIDocumentPickerViewController, didPickDocumentsAt plwUrls: [URL]) {
        plwController.dismiss(animated: true)
        guard let plwContinuation else { return }
        self.plwContinuation = nil
        guard let plwURL = plwUrls.first else {
            plwContinuation.resume(throwing: PLWAppError.plwOperationCanceled)
            return
        }
        let plwAccessing = plwURL.startAccessingSecurityScopedResource()
        defer {
            if plwAccessing { plwURL.stopAccessingSecurityScopedResource() }
        }
        do {
            let plwCopy = try plwWorkspace.plwCopyIntoImports(source: plwURL)
            plwContinuation.resume(returning: plwCopy)
        } catch {
            plwContinuation.resume(throwing: PLWAppError.plwReadFailed)
        }
    }

    func documentPickerWasCancelled(_ plwController: UIDocumentPickerViewController) {
        plwController.dismiss(animated: true)
        plwContinuation?.resume(throwing: PLWAppError.plwOperationCanceled)
        plwContinuation = nil
    }
}
