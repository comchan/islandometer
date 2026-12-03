import ActivityKit
import Foundation

/// Shows the current speed in the Dynamic Island while the app is not active.
/// ActivityKit updates are throttled to about one per second.
@MainActor
final class SpeedActivityController {
    private var activity: Activity<SpeedActivityAttributes>?
    private var lastPush = Date.distantPast
    private var pending: SpeedActivityAttributes.ContentState?
    private var flushTask: Task<Void, Never>?

    func present(speedText: String, unitText: String, force: Bool = false) {
        let state = SpeedActivityAttributes.ContentState(speedText: speedText, unitText: unitText)
        if activity == nil {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            let attributes = SpeedActivityAttributes(unitLabel: unitText)
            do {
                activity = try Activity.request(
                    attributes: attributes,
                    content: ActivityContent(state: state, staleDate: nil),
                    pushType: nil
                )
                lastPush = Date()
                pending = nil
            } catch {
                activity = nil
            }
            return
        }

        if force || Date().timeIntervalSince(lastPush) >= 1 {
            push(state)
        } else {
            pending = state
            scheduleFlush()
        }
    }

    func end() {
        flushTask?.cancel()
        flushTask = nil
        pending = nil
        let current = activity
        activity = nil
        lastPush = .distantPast
        Task {
            await current?.end(nil, dismissalPolicy: .immediate)
        }
        endAll()
    }

    /// Clears activities left behind by a previous process. A fresh launch is
    /// not a running session.
    func endAll() {
        let leftovers = Activity<SpeedActivityAttributes>.activities
        for leftover in leftovers {
            Task {
                await leftover.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    private func push(_ state: SpeedActivityAttributes.ContentState) {
        pending = nil
        lastPush = Date()
        let current = activity
        Task {
            await current?.update(ActivityContent(state: state, staleDate: nil))
        }
    }

    private func scheduleFlush() {
        guard flushTask == nil else { return }
        let delay = max(0, 1 - Date().timeIntervalSince(lastPush))
        let nanos = UInt64(delay * 1_000_000_000)
        flushTask = Task { @MainActor [weak self] in
            do {
                try await Task.sleep(nanoseconds: nanos)
            } catch {
                return
            }
            guard let self, !Task.isCancelled else { return }
            self.flushTask = nil
            if let pending = self.pending, self.activity != nil {
                self.push(pending)
            }
        }
    }
}
