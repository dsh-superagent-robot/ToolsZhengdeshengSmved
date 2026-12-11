// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import UIKit

enum PLWImageSource {
    case plwCamera
    case plwLibrary
}

@MainActor
enum PLWImageSourcePrompt {
    static func plwAsk() async -> PLWImageSource? {
        guard let plwPresenter = PLWPresentation.plwTopViewController() else { return nil }
        return await withCheckedContinuation { plwContinuation in
            let plwAlert = UIAlertController(title: nil, message: nil, preferredStyle: .actionSheet)
            plwAlert.addAction(UIAlertAction(title: "拍照", style: .default) { _ in
                plwContinuation.resume(returning: .plwCamera)
            })
            plwAlert.addAction(UIAlertAction(title: "从相册选择", style: .default) { _ in
                plwContinuation.resume(returning: .plwLibrary)
            })
            plwAlert.addAction(UIAlertAction(title: "取消", style: .cancel) { _ in
                plwContinuation.resume(returning: nil)
            })
            if let plwPopover = plwAlert.popoverPresentationController {
                plwPopover.sourceView = plwPresenter.view
                plwPopover.sourceRect = CGRect(
                    x: plwPresenter.view.bounds.midX,
                    y: plwPresenter.view.bounds.midY,
                    width: 1,
                    height: 1
                )
                plwPopover.permittedArrowDirections = []
            }
            plwPresenter.present(plwAlert, animated: true)
        }
    }
}
