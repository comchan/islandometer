import ActivityKit
import SwiftUI
import WidgetKit

struct SpeedLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: SpeedActivityAttributes.self) { context in
            lockScreen(context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.speedText)
                            .font(.system(size: 36, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text(context.state.unitText)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                    }
                    .foregroundStyle(.white)
                }
            } compactLeading: {
                Image(systemName: "speedometer")
            } compactTrailing: {
                Text(context.state.speedText)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
            } minimal: {
                Text(context.state.speedText)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
            }
            .keylineTint(.white)
        }
    }

    private func lockScreen(_ state: SpeedActivityAttributes.ContentState) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(state.speedText)
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(state.unitText)
                .font(.system(size: 16, weight: .medium, design: .rounded))
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .activityBackgroundTint(.black)
        .activitySystemActionForegroundColor(.white)
    }
}
