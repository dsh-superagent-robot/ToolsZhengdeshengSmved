// Architecture: ModelViewUpdate
// Layer: Data
import AVFoundation
import Foundation
import PhotosUI
import UIKit
import UniformTypeIdentifiers

@MainActor
final class PLWImagePicker: NSObject, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    private let plwWorkspace: PLWFileWorkspace
    private var plwPhotoContinuation: CheckedContinuation<[URL], Error>?
    private var plwCameraContinuation: CheckedContinuation<URL, Error>?

    init(plwWorkspace: PLWFileWorkspace) {
        self.plwWorkspace = plwWorkspace
    }

    func plwPickImages(limit plwLimit: Int) async throws -> [URL] {
        guard let plwPresenter = PLWPresentation.plwTopViewController() else {
            throw PLWAppError.plwUnavailable
        }
        return try await withCheckedThrowingContinuation { plwContinuation in
            self.plwPhotoContinuation = plwContinuation
            var plwConfiguration = PHPickerConfiguration(photoLibrary: .shared())
            plwConfiguration.filter = .images
            plwConfiguration.selectionLimit = max(1, plwLimit)
            plwConfiguration.preferredAssetRepresentationMode = .current
            let plwPicker = PHPickerViewController(configuration: plwConfiguration)
            plwPicker.delegate = self
            plwPresenter.present(plwPicker, animated: true)
        }
    }

    func plwCapturePhoto() async throws -> URL {
        let plwStatus = AVCaptureDevice.authorizationStatus(for: .video)
        switch plwStatus {
        case .authorized:
            break
        case .notDetermined:
            let plwGranted = await AVCaptureDevice.requestAccess(for: .video)
            guard plwGranted else { throw PLWAppError.plwPermissionDenied }
        case .denied, .restricted:
            throw PLWAppError.plwPermissionDenied
        @unknown default:
            throw PLWAppError.plwPermissionDenied
        }
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            throw PLWAppError.plwUnavailable
        }
        guard let plwPresenter = PLWPresentation.plwTopViewController() else {
            throw PLWAppError.plwUnavailable
        }
        return try await withCheckedThrowingContinuation { plwContinuation in
            self.plwCameraContinuation = plwContinuation
            let plwPicker = UIImagePickerController()
            plwPicker.sourceType = .camera
            plwPicker.delegate = self
            plwPresenter.present(plwPicker, animated: true)
        }
    }

    // MARK: - PHPickerViewControllerDelegate

    func picker(_ plwPicker: PHPickerViewController, didFinishPicking plwResults: [PHPickerResult]) {
        plwPicker.dismiss(animated: true)
        guard let plwContinuation = plwPhotoContinuation else { return }
        plwPhotoContinuation = nil
        guard !plwResults.isEmpty else {
            plwContinuation.resume(throwing: PLWAppError.plwOperationCanceled)
            return
        }
        let plwWorkspace = self.plwWorkspace
        Task { @MainActor in
            var plwURLs: [URL] = []
            for plwResult in plwResults {
                if let plwURL = try? await Self.plwLoadImageURL(
                    from: plwResult.itemProvider,
                    workspace: plwWorkspace
                ) {
                    plwURLs.append(plwURL)
                }
            }
            if plwURLs.isEmpty {
                plwContinuation.resume(throwing: PLWAppError.plwReadFailed)
            } else {
                plwContinuation.resume(returning: plwURLs)
            }
        }
    }

    @MainActor private static func plwLoadImageURL(
        from plwProvider: NSItemProvider,
        workspace plwWorkspace: PLWFileWorkspace
    ) async throws -> URL {
        let plwTypeIdentifiers = plwProvider.registeredTypeIdentifiers
        let plwType = plwTypeIdentifiers.first {
            UTType($0)?.conforms(to: .image) == true
        } ?? UTType.image.identifier
        return try await withCheckedThrowingContinuation { plwContinuation in
            plwProvider.loadFileRepresentation(forTypeIdentifier: plwType) { plwTemporaryURL, plwError in
                guard plwError == nil, let plwTemporaryURL else {
                    plwContinuation.resume(throwing: PLWAppError.plwReadFailed)
                    return
                }
                do {
                    let plwCopy = try plwWorkspace.plwCopyIntoImports(source: plwTemporaryURL)
                    plwContinuation.resume(returning: plwCopy)
                } catch {
                    plwContinuation.resume(throwing: PLWAppError.plwWriteFailed)
                }
            }
        }
    }

    // MARK: - UIImagePickerControllerDelegate

    func imagePickerControllerDidCancel(_ plwPicker: UIImagePickerController) {
        plwPicker.dismiss(animated: true)
        plwCameraContinuation?.resume(throwing: PLWAppError.plwOperationCanceled)
        plwCameraContinuation = nil
    }

    func imagePickerController(
        _ plwPicker: UIImagePickerController,
        didFinishPickingMediaWithInfo plwInfo: [UIImagePickerController.InfoKey: Any]
    ) {
        plwPicker.dismiss(animated: true)
        guard let plwContinuation = plwCameraContinuation else { return }
        plwCameraContinuation = nil
        guard let plwImage = plwInfo[.originalImage] as? UIImage,
              let plwData = plwImage.jpegData(compressionQuality: 0.95) else {
            plwContinuation.resume(throwing: PLWAppError.plwReadFailed)
            return
        }
        do {
            let plwURL = try plwWorkspace.plwPersistConvertedImage(
                data: plwData,
                plwBaseName: "拍摄",
                plwExtension: "jpg"
            )
            plwContinuation.resume(returning: plwURL)
        } catch {
            plwContinuation.resume(throwing: PLWAppError.plwWriteFailed)
        }
    }
}
