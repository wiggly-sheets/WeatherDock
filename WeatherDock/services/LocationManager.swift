import Foundation
import CoreLocation

final class LocationManager: NSObject, CLLocationManagerDelegate, @unchecked Sendable {
    static let shared = LocationManager()
    private let manager = CLLocationManager()
    private override init() {
        super.init()
        manager.delegate = self
    }

    func requestLocation() {
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        manager.requestWhenInUseAuthorization()
        manager.requestLocation()
    }

    func hasLocationPermission() -> Bool {
        switch CLLocationManager().authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: return true
        default: return CLLocationManager.locationServicesEnabled() && CLLocationManager().authorizationStatus != .denied
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in
            let name = await LocationManager.reverseName(location)
            await WeatherData.shared.load(latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, cityName: name ?? "Current Location")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("[Location] \(error.localizedDescription)")
    }

    static func reverseName(_ location: CLLocation) async -> String? {
        guard let marks = try? await CLGeocoder().reverseGeocodeLocation(location), let place = marks.first else { return nil }
        let parts = [place.locality, place.administrativeArea, place.country].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: ", ")
    }
}

