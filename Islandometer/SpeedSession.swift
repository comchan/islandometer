import Foundation
import SwiftUI

@MainActor
final class SpeedSession: ObservableObject {
    static weak var current: SpeedSession?

    @Published private(set) var isRunning = false
    @Published private(set) var metersPerSecond: Double?
    @Published var unit: SpeedUnit {
        didSet {
            guard unit != oldValue else { return }
            UserDefaults.standard.set(unit.rawValue, forKey: SpeedPreferences.unitKey)
            pushActivityIfNeeded(force: true)
        }
    }
    @Published var scale: Double {
        didSet {
            let clamped = SpeedPreferences.clampedScale(scale)
            if clamped != scale {
                scale = clamped
                return
            }
            guard scale != oldValue else { return }
            UserDefaults.standard.set(scale, forKey: SpeedPreferences.scaleKey)
        }
    }
    @Published var showSettings = false
    /// Unscaled height of the number-and-unit stack, used to fit the reading.
    @Published var readingNaturalHeight: CGFloat = 0
    /// Scale at the start of the current pinch. Not published; the live scale is.
    var pinchStart: Double?

    private let location = LocationSession()
    private let activity = SpeedActivityController()
    private var sceneIsActive = true

    var speedText: String {
        let sample = isRunning ? metersPerSecond : nil
        return SpeedFormat.text(metersPerSecond: sample, unit: unit)
    }

    init() {
        unit = SpeedPreferences.loadUnit()
        scale = SpeedPreferences.loadScale()
        Self.current = self
        location.onSpeed = { [weak self] speed in
            self?.applySpeed(speed)
        }
        activity.endAll()
    }

    func toggleRunning() {
        if isRunning {
            stop()
        } else {
            start()
        }
    }

    func start() {
        isRunning = true
        metersPerSecond = nil
        location.start()
    }

    func stop() {
        isRunning = false
        metersPerSecond = nil
        location.stop()
        activity.end()
    }

    func updateScenePhase(_ phase: ScenePhase) {
        sceneIsActive = phase == .active
        guard isRunning else {
            activity.end()
            return
        }
        if sceneIsActive {
            activity.end()
        } else {
            pushActivityIfNeeded(force: true)
        }
    }

    private func applySpeed(_ speed: Double?) {
        guard isRunning else {
            metersPerSecond = nil
            return
        }
        metersPerSecond = speed
        pushActivityIfNeeded(force: false)
    }

    private func pushActivityIfNeeded(force: Bool) {
        guard isRunning, !sceneIsActive else { return }
        activity.present(speedText: speedText, unitText: unit.label, force: force)
    }
}
