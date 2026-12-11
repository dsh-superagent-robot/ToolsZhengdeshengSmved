// Architecture: ModelViewUpdate
// Layer: Application
import SwiftUI

struct PLWBootstrapScreen: View {
    @StateObject private var plwModel: PLWWorkspaceModel

    @MainActor
    init() {
        _plwModel = StateObject(wrappedValue: PLWAssembly.plwMakeWorkspaceModel())
    }

    var body: some View {
        PLWMessageWorkspace(plwModel: plwModel)
    }
}
