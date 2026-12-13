import Foundation
import Network

final class NetworkManager {
    private let monitor = NWPathMonitor()
    init() {
        monitor.pathUpdateHandler = { path in
            if path.status == .satisfied {
                Task { @MainActor in WeatherData.shared.initData() }
            }
        }
        monitor.start(queue: DispatchQueue.main)
    }
}

