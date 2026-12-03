import Foundation

enum SpeedUnit: String, CaseIterable, Identifiable {
    case kilometersPerHour
    case milesPerHour
    case metersPerSecond
    case knots

    var id: String { rawValue }

    /// Labels the person asked to see under the number and in Settings.
    var label: String {
        switch self {
        case .kilometersPerHour:
            return "km/h"
        case .milesPerHour:
            return "miles/h"
        case .metersPerSecond:
            return "meters/second"
        case .knots:
            return "knots"
        }
    }

    /// `CLLocation.speed` is meters per second. Multiply by this.
    var metersPerSecondFactor: Double {
        switch self {
        case .kilometersPerHour:
            return 3.6
        case .milesPerHour:
            return 2.2369362921
        case .metersPerSecond:
            return 1
        case .knots:
            return 1.9438444924
        }
    }
}

enum SpeedFormat {
    /// Absolute speed under 10 uses one decimal. 10 or more is a whole number.
    /// Missing fix and negative GPS speed display as 0 through the same rule.
    static func text(metersPerSecond: Double?, unit: SpeedUnit) -> String {
        let value = converted(metersPerSecond: metersPerSecond, unit: unit)
        let pattern = value < 10 ? "%.1f" : "%.0f"
        return String(format: pattern, locale: Locale(identifier: "en_US_POSIX"), value)
    }

    static func converted(metersPerSecond: Double?, unit: SpeedUnit) -> Double {
        guard let metersPerSecond, metersPerSecond >= 0 else {
            return 0
        }
        return abs(metersPerSecond * unit.metersPerSecondFactor)
    }
}

enum SpeedPreferences {
    static let unitKey = "islandometer.unit"
    static let scaleKey = "islandometer.scale"
    static let defaultScale = 0.70
    static let minimumScale = 0.10
    static let maximumScale = 1.0

    static func clampedScale(_ value: Double) -> Double {
        min(maximumScale, max(minimumScale, value))
    }

    static func loadUnit() -> SpeedUnit {
        let raw = UserDefaults.standard.string(forKey: unitKey) ?? ""
        return SpeedUnit(rawValue: raw) ?? .kilometersPerHour
    }

    static func loadScale() -> Double {
        guard UserDefaults.standard.object(forKey: scaleKey) != nil else {
            return defaultScale
        }
        return clampedScale(UserDefaults.standard.double(forKey: scaleKey))
    }
}
