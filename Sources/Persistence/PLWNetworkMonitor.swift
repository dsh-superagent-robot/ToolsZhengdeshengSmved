// Architecture: ModelViewUpdate
// Layer: Data
import Foundation
import Network

@MainActor
final class PLWNetworkMonitor: ObservableObject {
    @Published private(set) var plwIsOnline = true
    private let plwMonitor = NWPathMonitor()

    init() {
        plwMonitor.pathUpdateHandler = { [weak self] plwPath in
            let plwOnline = plwPath.status == .satisfied
            Task { @MainActor in
                self?.plwIsOnline = plwOnline
            }
        }
        plwMonitor.start(queue: DispatchQueue(label: "com.prints.invoice.wave.network"))
    }

    deinit {
        plwMonitor.cancel()
    }
}
