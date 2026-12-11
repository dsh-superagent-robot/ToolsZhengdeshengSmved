// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import UIKit

@MainActor
final class PLWShareService {
    func plwShare(items plwItems: [Any]) async -> PLWShareOutcome {
        guard let plwPresenter = PLWPresentation.plwTopViewController() else { return .plwFailed }
        let plwController = UIActivityViewController(activityItems: plwItems, applicationActivities: nil)
        plwController.isModalInPresentation = false
        if let plwPopover = plwController.popoverPresentationController {
            plwPopover.sourceView = plwPresenter.view
            plwPopover.sourceRect = CGRect(
                x: plwPresenter.view.bounds.midX,
                y: plwPresenter.view.bounds.midY,
                width: 1,
                height: 1
            )
            plwPopover.permittedArrowDirections = []
        }
        return await withCheckedContinuation { plwContinuation in
            plwController.completionWithItemsHandler = { _activityType, plwCompleted, _items, plwError in
                if plwError != nil {
                    plwContinuation.resume(returning: .plwFailed)
                } else if plwCompleted {
                    plwContinuation.resume(returning: .plwCompleted)
                } else {
                    plwContinuation.resume(returning: .plwCanceled)
                }
            }
            plwPresenter.present(plwController, animated: true)
        }
    }

    func plwShareApp(plwAppName: String, plwStoreURL: URL, plwIcon: UIImage?) async -> PLWShareOutcome {
        var plwItems: [Any] = [plwAppName, plwStoreURL]
        if let plwIcon { plwItems.append(plwIcon) }
        return await plwShare(items: plwItems)
    }
}
