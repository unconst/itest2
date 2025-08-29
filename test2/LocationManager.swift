import Foundation
import CoreLocation
import os

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var authorizationStatus: CLAuthorizationStatus
    @Published var currentLocation: CLLocation?

    private let manager: CLLocationManager

    override init() {
        self.manager = CLLocationManager()
        self.authorizationStatus = manager.authorizationStatus
        super.init()
        self.manager.delegate = self
        self.manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func requestWhenInUseAuthorization() {
        manager.requestWhenInUseAuthorization()
    }

    func startUpdatingLocation() {
        manager.startUpdatingLocation()
    }

    func stopUpdatingLocation() {
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        DispatchQueue.main.async {
            self.authorizationStatus = status
            AppLogger.log(.info, "Auth changed: \(status.rawValue)")
            if status == .authorizedWhenInUse || status == .authorizedAlways {
                AppLogger.log(.info, "Starting location updates")
                self.startUpdatingLocation()
            }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        DispatchQueue.main.async {
            self.currentLocation = last
            if let loc = last {
                AppLogger.log(.debug, String(format: "Location: lat=%.5f lon=%.5f acc=%.1fm", loc.coordinate.latitude, loc.coordinate.longitude, loc.horizontalAccuracy))
            }
        }
    }
}


