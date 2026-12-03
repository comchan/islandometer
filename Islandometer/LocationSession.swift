import CoreLocation
import Foundation

/// Foreground and background GPS for one explicit Start/Stop session.
/// Uses continuous updates only. Significant-change, visits, and region
/// monitoring are intentionally unused so a killed app is not relaunched.
@MainActor
final class LocationSession: NSObject {
    var onSpeed: ((Double?) -> Void)?

    private let manager = CLLocationManager()
    private var updatesWanted = false
    private var didAskForAlwaysUpgrade = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .fitness
        manager.pausesLocationUpdatesAutomatically = false
        manager.allowsBackgroundLocationUpdates = false
    }

    func start() {
        updatesWanted = true
        didAskForAlwaysUpgrade = false
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestAlwaysAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            beginUpdates(status: manager.authorizationStatus)
        case .denied, .restricted:
            onSpeed?(nil)
        @unknown default:
            manager.requestAlwaysAuthorization()
        }
    }

    func stop() {
        updatesWanted = false
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        onSpeed?(nil)
    }

    private func beginUpdates(status: CLAuthorizationStatus) {
        guard updatesWanted else { return }
        // Background delivery is only legal with Always. When In Use still
        // updates on screen, and we ask once to upgrade.
        if status == .authorizedAlways {
            manager.allowsBackgroundLocationUpdates = true
        } else {
            manager.allowsBackgroundLocationUpdates = false
        }
        manager.startUpdatingLocation()
        if status == .authorizedWhenInUse, !didAskForAlwaysUpgrade {
            didAskForAlwaysUpgrade = true
            manager.requestAlwaysAuthorization()
        }
    }

    private func handleAuthorization(_ status: CLAuthorizationStatus) {
        guard updatesWanted else { return }
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            beginUpdates(status: status)
        case .denied, .restricted:
            manager.stopUpdatingLocation()
            manager.allowsBackgroundLocationUpdates = false
            onSpeed?(nil)
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }
}

extension LocationSession: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.handleAuthorization(status)
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let speed = locations.last?.speed
        Task { @MainActor in
            guard self.updatesWanted else { return }
            if let speed, speed >= 0 {
                self.onSpeed?(speed)
            } else {
                self.onSpeed?(nil)
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            guard self.updatesWanted else { return }
            self.onSpeed?(nil)
        }
    }
}
