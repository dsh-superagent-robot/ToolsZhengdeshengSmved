// Architecture: ModelViewUpdate
// Layer: Application
import Foundation

@MainActor
enum PLWAssembly {
    static func plwMakeWorkspaceModel() -> PLWWorkspaceModel {
        let plwWorkspace: PLWFileWorkspace
        if let plwDefault = try? PLWFileWorkspace.plwMakeDefault() {
            plwWorkspace = plwDefault
        } else {
            let plwFallback = URL(fileURLWithPath: NSHomeDirectory())
                .appendingPathComponent("Library/Application Support/PrintLinkFallback", isDirectory: true)
            plwWorkspace = PLWFileWorkspace(plwRootURL: plwFallback)
        }
        let plwRepository = PLWFileStorage(plwURL: plwWorkspace.plwSnapshotURL)
        let plwFeature = PLWFeature(plwRepository: plwRepository)
        return PLWWorkspaceModel(plwFeature: plwFeature, plwWorkspace: plwWorkspace)
    }
}
