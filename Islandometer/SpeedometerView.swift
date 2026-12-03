import SwiftUI

/// Full-screen speed reading. The number and unit stay centered. The settings
/// and start/stop controls float in the top corners and do not move the reading.
struct SpeedometerView: View {
    @ObservedObject var session: SpeedSession

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            let reference = landscape ? geo.size.height : geo.size.width
            let targetHeight = reference * session.scale

            ZStack {
                Color.black
                FittedSpeedReading(
                    speedText: session.speedText,
                    unitText: session.unit.label,
                    targetHeight: targetHeight,
                    naturalHeight: $session.readingNaturalHeight
                )
                .allowsHitTesting(false)
                Color.clear
                    .contentShape(Rectangle())
                    .gesture(pinch)
            }
            .overlay(alignment: .top) {
                cornerControls(insets: geo.safeAreaInsets)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .ignoresSafeArea()
        .background(Color.black)
        .preferredColorScheme(.dark)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $session.showSettings) {
            SpeedUnitSettingsSheet(unit: $session.unit)
        }
    }

    private var pinch: some Gesture {
        MagnificationGesture()
            .onChanged { value in
                if session.pinchStart == nil {
                    session.pinchStart = session.scale
                }
                let base = session.pinchStart ?? session.scale
                session.scale = SpeedPreferences.clampedScale(base * Double(value))
            }
            .onEnded { value in
                let base = session.pinchStart ?? session.scale
                session.scale = SpeedPreferences.clampedScale(base * Double(value))
                session.pinchStart = nil
            }
    }

    private func cornerControls(insets: EdgeInsets) -> some View {
        HStack(alignment: .center, spacing: 12) {
            CornerButton(title: "Settings", systemImage: "gearshape.fill") {
                session.showSettings = true
            }
            .accessibilityLabel("Settings")
            Spacer(minLength: 12)
            CornerButton(
                title: session.isRunning ? "Stop" : "Start",
                systemImage: session.isRunning ? "stop.fill" : "play.fill"
            ) {
                session.toggleRunning()
            }
            .accessibilityLabel(session.isRunning ? "Stop" : "Start")
        }
        .padding(.top, insets.top + 8)
        .padding(.leading, max(insets.leading, 16))
        .padding(.trailing, max(insets.trailing, 16))
    }
}

/// Scales a fixed-ratio reading so its height matches the pinch target.
/// The unit is 20% of the numeric font size. Both sizes scale together,
/// so the ratio holds at every pinch level.
private struct FittedSpeedReading: View {
    let speedText: String
    let unitText: String
    let targetHeight: CGFloat
    @Binding var naturalHeight: CGFloat

    private static let sampleNumberSize: CGFloat = 100

    var body: some View {
        let numberSize = Self.sampleNumberSize
        let unitSize = numberSize * 0.2
        let spacing = numberSize * 0.04
        let scale = naturalHeight > 1 ? targetHeight / naturalHeight : 1

        SpeedReadingStack(
            speedText: speedText,
            unitText: unitText,
            numberSize: numberSize,
            unitSize: unitSize,
            spacing: spacing
        )
        .fixedSize()
        .background(heightReader)
        .scaleEffect(scale, anchor: .center)
        .opacity(naturalHeight > 1 ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Speed")
        .accessibilityValue("\(speedText) \(unitText)")
    }

    private var heightReader: some View {
        GeometryReader { proxy in
            Color.clear.preference(key: ReadingHeightKey.self, value: proxy.size.height)
        }
        .onPreferenceChange(ReadingHeightKey.self) { height in
            guard height > 1, abs(height - naturalHeight) > 0.5 else { return }
            naturalHeight = height
        }
    }
}

private struct SpeedReadingStack: View {
    let speedText: String
    let unitText: String
    let numberSize: CGFloat
    let unitSize: CGFloat
    let spacing: CGFloat

    var body: some View {
        VStack(spacing: spacing) {
            Text(speedText)
                .font(.system(size: numberSize, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
            Text(unitText)
                .font(.system(size: unitSize, weight: .medium, design: .rounded))
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
    }
}

private struct ReadingHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private struct CornerButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                Text(title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .background(.white.opacity(0.14), in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct SpeedUnitSettingsSheet: View {
    @Binding var unit: SpeedUnit
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Speed unit", selection: $unit) {
                        ForEach(SpeedUnit.allCases) { choice in
                            Text(choice.label).tag(choice)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Speed unit")
                } footer: {
                    Text("Start asks for Always location so the speed can stay in the Dynamic Island while another app is in front, for example while planting flowers in Pikmin Bloom. Stop, or closing the app, ends tracking. Under 10 the reading shows one decimal. At 10 or more it shows a whole number.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}
