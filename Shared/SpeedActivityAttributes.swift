import ActivityKit
import Foundation

/// Compiled into both the app and the Live Activity extension.
/// ActivityKit matches this type by name across the two processes, so the
/// name and the content fields have to stay in lockstep.
struct SpeedActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var speedText: String
        var unitText: String
    }

    var unitLabel: String
}
