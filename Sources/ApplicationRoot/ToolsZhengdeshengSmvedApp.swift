// Architecture: ModelViewUpdate
// Layer: Application
import SwiftUI
import UIKit

@main
struct ToolsZhengdeshengSmvedApp: App {
    @UIApplicationDelegateAdaptor(PLWAppDelegate.self) private var plwAppDelegate

    var body: some Scene {
        WindowGroup {
            PLWBootstrapScreen()
                .preferredColorScheme(.light)
        }
    }
}
