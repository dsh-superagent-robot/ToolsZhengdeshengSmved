// Architecture: ModelViewUpdate
// Layer: Presentation
import Foundation
import UIKit

@MainActor
enum PLWPresentation {
    static func plwTopViewController() -> UIViewController? {
        let plwScenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let plwScene = plwScenes.first(where: { $0.activationState == .foregroundActive }) ?? plwScenes.first
        guard let plwWindow = plwScene?.windows.first(where: \.isKeyWindow) ?? plwScene?.windows.first else {
            return nil
        }
        var plwController = plwWindow.rootViewController
        while let plwPresented = plwController?.presentedViewController {
            plwController = plwPresented
        }
        return plwController
    }
}
