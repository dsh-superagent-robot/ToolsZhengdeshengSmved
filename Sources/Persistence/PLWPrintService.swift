// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import UIKit

@MainActor
final class PLWPrintService {
    func plwPrint(fileURLs plwFiles: [URL], jobName plwJobName: String) async -> PLWPrintOutcome {
        guard UIPrintInteractionController.isPrintingAvailable else { return .plwUnavailable }
        let plwValidFiles = plwFiles.filter {
            FileManager.default.fileExists(atPath: $0.path) && UIPrintInteractionController.canPrint($0)
        }
        guard !plwValidFiles.isEmpty else { return .plwUnsupported }
        let plwController = UIPrintInteractionController.shared
        plwController.printingItems = plwValidFiles
        let plwInfo = UIPrintInfo.printInfo()
        plwInfo.outputType = .general
        plwInfo.duplex = .shortEdge
        plwInfo.jobName = plwJobName
        plwController.printInfo = plwInfo
        return await withCheckedContinuation { plwContinuation in
            plwController.present(animated: true) { _controller, plwCompleted, plwError in
                if let plwError {
                    plwContinuation.resume(returning: .plwFailed(plwError.localizedDescription))
                } else if plwCompleted {
                    plwContinuation.resume(returning: .plwCompleted)
                } else {
                    plwContinuation.resume(returning: .plwCanceled)
                }
            }
        }
    }
}
