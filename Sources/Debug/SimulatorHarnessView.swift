#if DEBUG
import SwiftUI

struct SimulatorHarnessView: View {
    let engine: PuzzleEngine
    @Binding var isPresented: Bool

    var body: some View {
        NavigationStack {
            Form {
                statusSection
                sessionSection
                levelJumpSection
                presetsSection
                uwbSection
                alphaSection
                betaSection
            }
            .scrollContentBackground(.hidden)
            .background(Color.black)
            .navigationTitle("Simulator Harness")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        isPresented = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    // MARK: - Sections

    private var statusSection: some View {
        Section("Live Engine Telemetry") {
            LabeledContent("Active Puzzle", value: engine.activePuzzleID ?? "Grid / Lobby")
            LabeledContent("Progress", value: String(format: "%.0f%%", engine.progress * 100))
            LabeledContent("Closeness", value: String(format: "%.0f%%", engine.closeness * 100))
            LabeledContent("Solved", value: engine.isSolved ? "Yes" : "No")
            LabeledContent("Occluded", value: engine.isOccluded ? "Yes" : "No")
        }
    }

    private var sessionSection: some View {
        Section("Session & Role") {
            Toggle("Simulator Override Active", isOn: overrideBinding)
                .tint(.cyan)

            Picker("Local Role", selection: localRoleBinding) {
                Text("Alpha (Host)").tag(PlayerRole.alpha)
                Text("Beta (Guest)").tag(PlayerRole.beta)
            }
            .pickerStyle(.segmented)
        }
    }

    private var levelJumpSection: some View {
        Section("Level Quick-Jump") {
            ForEach(PuzzleRegistry.all, id: \.id) { puzzle in
                Button {
                    if !engine.isSimulatorOverrideEnabled {
                        engine.applySimulatorOverride(enabled: true)
                    }
                    engine.enterPuzzle(puzzle.id)
                } label: {
                    HStack {
                        Circle()
                            .fill(puzzle.accentColor)
                            .frame(width: 10, height: 10)
                        Text(puzzle.id)
                            .foregroundStyle(.primary)
                        Spacer()
                        if engine.activePuzzleID == puzzle.id {
                            Text("Active")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else if engine.solvedIDs.contains(puzzle.id) {
                            Text("Solved")
                                .font(.caption)
                                .foregroundStyle(puzzle.accentColor)
                        }
                    }
                }
            }

            if engine.activePuzzleID != nil {
                Button("Exit Active Puzzle", role: .destructive) {
                    engine.exitPuzzle()
                }
            }
        }
    }

    private var presetsSection: some View {
        Section("Quick Presets") {
            Button("Solve Tether") {
                applySolveTetherPreset()
            }
            .foregroundStyle(.cyan)

            Button("Solve Equivalent Exchange") {
                applySolveEquivalentExchangePreset()
            }
            .foregroundStyle(.orange)

            Button("Solve Blind & Loud") {
                applySolveBlindAndLoudPreset()
            }
            .foregroundStyle(Color(red: 1.0, green: 0.36, blue: 0.32))

            Button("Solve Solo Contrast") {
                applySolveSoloContrastPreset()
            }
            .foregroundStyle(.orange)

            Button("Solve Solo Stillness") {
                applySolveSoloStillnessPreset()
            }
            .foregroundStyle(Color(red: 1.0, green: 0.36, blue: 0.32))

            Button("Solve Solo Polarity") {
                applySolveSoloPolarityPreset()
            }
            .foregroundStyle(Color(red: 0.18, green: 0.92, blue: 0.68))

            Button("Reset Onboarding", role: .destructive) {
                engine.resetOnboarding()
                isPresented = false
            }

            Button("Reset Solved Progress", role: .destructive) {
                engine.resetSolvedProgress()
            }
        }
    }

    private var uwbSection: some View {
        Section("UWB State") {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Distance")
                    Spacer()
                    Text(String(format: "%.2f m", uwbDistanceBinding.wrappedValue))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: uwbDistanceBinding, in: 0.2...3.0, step: 0.05)
                    .tint(.cyan)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Direction X")
                    Spacer()
                    Text(String(format: "%.2f", uwbDirectionXBinding.wrappedValue))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Slider(value: uwbDirectionXBinding, in: -1.0...1.0, step: 0.02)
                    .tint(.cyan)
            }

            Toggle("Occluded", isOn: uwbOccludedBinding)
                .tint(.cyan)
        }
    }

    private var alphaSection: some View {
        Section("Alpha Telemetry (.alpha)") {
            Toggle("Charging", isOn: alphaChargingBinding)
                .tint(.orange)

            sliderRow(
                title: "Brightness",
                value: alphaBrightnessBinding,
                range: 0.0...1.0,
                step: 0.01,
                format: "%.2f",
                tint: .orange
            )

            Toggle("Proximity Covered", isOn: alphaProximityBinding)
                .tint(Color(red: 1.0, green: 0.36, blue: 0.32))

            Toggle("Face Down (gravityZ)", isOn: alphaFaceDownBinding)
                .tint(Color(red: 1.0, green: 0.36, blue: 0.32))

            sliderRow(
                title: "Pitch",
                value: alphaPitchBinding,
                range: -Double.pi / 2.0...Double.pi / 2.0,
                step: 0.05,
                format: "%.2f rad",
                tint: .gray
            )

            sliderRow(
                title: "Roll",
                value: alphaRollBinding,
                range: -Double.pi...Double.pi,
                step: 0.05,
                format: "%.2f rad",
                tint: .gray
            )

            sliderRow(
                title: "Output Volume",
                value: alphaVolumeBinding,
                range: 0.0...1.0,
                step: 0.01,
                format: "%.2f",
                tint: .orange
            )

            sliderRow(
                title: "User Accel",
                value: alphaAccelBinding,
                range: 0.0...0.5,
                step: 0.01,
                format: "%.2f G",
                tint: Color(red: 1.0, green: 0.36, blue: 0.32)
            )

            sliderRow(
                title: "Magnetic Field",
                value: alphaMagnetBinding,
                range: 0.0...250.0,
                step: 5.0,
                format: "%.0f µT",
                tint: Color(red: 0.18, green: 0.92, blue: 0.68)
            )
        }
    }

    private var betaSection: some View {
        Section("Beta Telemetry (.beta)") {
            Toggle("Low Power Mode", isOn: betaLowPowerBinding)
                .tint(.orange)

            sliderRow(
                title: "Brightness",
                value: betaBrightnessBinding,
                range: 0.0...1.0,
                step: 0.01,
                format: "%.2f",
                tint: .orange
            )

            sliderRow(
                title: "Mic dBFS",
                value: betaMicBinding,
                range: -80.0...0.0,
                step: 1.0,
                format: "%.0f dBFS",
                tint: Color(red: 1.0, green: 0.36, blue: 0.32)
            )

            sliderRow(
                title: "Pitch",
                value: betaPitchBinding,
                range: -Double.pi / 2.0...Double.pi / 2.0,
                step: 0.05,
                format: "%.2f rad",
                tint: .gray
            )

            sliderRow(
                title: "Roll",
                value: betaRollBinding,
                range: -Double.pi...Double.pi,
                step: 0.05,
                format: "%.2f rad",
                tint: .gray
            )
        }
    }

    private func sliderRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        format: String,
        tint: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text(String(format: format, value.wrappedValue))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Slider(value: value, in: range, step: step)
                .tint(tint)
        }
    }

    // MARK: - Bindings

    private var overrideBinding: Binding<Bool> {
        Binding(
            get: { engine.isSimulatorOverrideEnabled },
            set: { newValue in
                engine.applySimulatorOverride(enabled: newValue)
            }
        )
    }

    private var localRoleBinding: Binding<PlayerRole> {
        Binding(
            get: { engine.localRole },
            set: { engine.localRole = $0 }
        )
    }

    private var uwbDistanceBinding: Binding<Double> {
        Binding(
            get: { Double(engine.simulatedUWBState.distanceMeters ?? 1.5) },
            set: { newValue in
                var uwb = engine.simulatedUWBState
                uwb.distanceMeters = Float(newValue)
                uwb.isSupported = true
                if !uwb.isOccluded && uwb.direction == nil {
                    uwb.direction = Vector3D(x: 0, y: 0, z: -1)
                }
                engine.applySimulatorOverride(enabled: true, uwb: uwb)
            }
        )
    }

    private var uwbDirectionXBinding: Binding<Double> {
        Binding(
            get: { Double(engine.simulatedUWBState.direction?.x ?? 0.0) },
            set: { newValue in
                var uwb = engine.simulatedUWBState
                uwb.isOccluded = false
                uwb.isSupported = true
                uwb.direction = Vector3D(x: Float(newValue), y: 0, z: -1)
                if uwb.distanceMeters == nil {
                    uwb.distanceMeters = 1.5
                }
                engine.applySimulatorOverride(enabled: true, uwb: uwb)
            }
        )
    }

    private var uwbOccludedBinding: Binding<Bool> {
        Binding(
            get: { engine.simulatedUWBState.isOccluded },
            set: { newValue in
                var uwb = engine.simulatedUWBState
                uwb.isOccluded = newValue
                uwb.isSupported = true
                uwb.direction = newValue ? nil : Vector3D(x: 0, y: 0, z: -1)
                engine.applySimulatorOverride(enabled: true, uwb: uwb)
            }
        )
    }

    private var alphaChargingBinding: Binding<Bool> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.isCharging },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.isCharging = newValue
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaBrightnessBinding: Binding<Double> {
        Binding(
            get: { Double(engine.simulatedAlphaTelemetry.screenBrightness) },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.screenBrightness = Float(newValue)
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaProximityBinding: Binding<Bool> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.isProximityCovered },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.isProximityCovered = newValue
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaFaceDownBinding: Binding<Bool> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.isFaceDown },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.gravityZ = newValue ? 1.0 : -1.0
                if !newValue && abs(alpha.roll) >= 2.3 {
                    alpha.roll = 0.0
                }
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaPitchBinding: Binding<Double> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.pitch },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.pitch = newValue
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaRollBinding: Binding<Double> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.roll },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.roll = newValue
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var betaLowPowerBinding: Binding<Bool> {
        Binding(
            get: { engine.simulatedBetaTelemetry.isLowPowerMode },
            set: { newValue in
                var beta = engine.simulatedBetaTelemetry
                beta.isLowPowerMode = newValue
                engine.applySimulatorOverride(enabled: true, beta: beta)
            }
        )
    }

    private var betaBrightnessBinding: Binding<Double> {
        Binding(
            get: { Double(engine.simulatedBetaTelemetry.screenBrightness) },
            set: { newValue in
                var beta = engine.simulatedBetaTelemetry
                beta.screenBrightness = Float(newValue)
                engine.applySimulatorOverride(enabled: true, beta: beta)
            }
        )
    }

    private var betaMicBinding: Binding<Double> {
        Binding(
            get: { Double(engine.simulatedBetaTelemetry.micDecibels) },
            set: { newValue in
                var beta = engine.simulatedBetaTelemetry
                beta.micDecibels = Float(newValue)
                engine.applySimulatorOverride(enabled: true, beta: beta)
            }
        )
    }

    private var betaPitchBinding: Binding<Double> {
        Binding(
            get: { engine.simulatedBetaTelemetry.pitch },
            set: { newValue in
                var beta = engine.simulatedBetaTelemetry
                beta.pitch = newValue
                engine.applySimulatorOverride(enabled: true, beta: beta)
            }
        )
    }

    private var betaRollBinding: Binding<Double> {
        Binding(
            get: { engine.simulatedBetaTelemetry.roll },
            set: { newValue in
                var beta = engine.simulatedBetaTelemetry
                beta.roll = newValue
                engine.applySimulatorOverride(enabled: true, beta: beta)
            }
        )
    }

    private var alphaVolumeBinding: Binding<Double> {
        Binding(
            get: { Double(engine.simulatedAlphaTelemetry.outputVolume) },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.outputVolume = Float(newValue)
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaAccelBinding: Binding<Double> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.userAccelerationMagnitude },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.userAccelerationMagnitude = newValue
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    private var alphaMagnetBinding: Binding<Double> {
        Binding(
            get: { engine.simulatedAlphaTelemetry.magneticFieldMicroTesla },
            set: { newValue in
                var alpha = engine.simulatedAlphaTelemetry
                alpha.magneticFieldMicroTesla = newValue
                engine.applySimulatorOverride(enabled: true, alpha: alpha)
            }
        )
    }

    // MARK: - Presets

    private func applySolveTetherPreset() {
        var uwb = engine.simulatedUWBState
        uwb.distanceMeters = 1.5
        uwb.direction = Vector3D(x: 0.0, y: 0.0, z: -1.0)
        uwb.isOccluded = false
        uwb.isSupported = true

        var alpha = engine.simulatedAlphaTelemetry
        alpha.uwbDistanceMeters = 1.5
        alpha.uwbDirection = Vector3D(x: 0.0, y: 0.0, z: -1.0)
        alpha.isUWBOccluded = false
        alpha.pitch = 0.0
        alpha.roll = 0.0

        var beta = engine.simulatedBetaTelemetry
        beta.uwbDistanceMeters = 1.5
        beta.uwbDirection = Vector3D(x: 0.0, y: 0.0, z: -1.0)
        beta.isUWBOccluded = false
        beta.pitch = 0.0
        beta.roll = 0.0

        engine.applySimulatorOverride(enabled: true, alpha: alpha, beta: beta, uwb: uwb)
        engine.enterPuzzle("tether")
    }

    private func applySolveEquivalentExchangePreset() {
        var alpha = engine.simulatedAlphaTelemetry
        alpha.isCharging = true
        alpha.screenBrightness = 0.95

        var beta = engine.simulatedBetaTelemetry
        beta.isLowPowerMode = true
        beta.screenBrightness = 0.05

        engine.applySimulatorOverride(enabled: true, alpha: alpha, beta: beta)
        engine.enterPuzzle("equivalent-exchange")
    }

    private func applySolveBlindAndLoudPreset() {
        var alpha = engine.simulatedAlphaTelemetry
        alpha.isProximityCovered = true
        alpha.gravityZ = 1.0

        var beta = engine.simulatedBetaTelemetry
        beta.micDecibels = -8.0

        engine.applySimulatorOverride(enabled: true, alpha: alpha, beta: beta)
        engine.enterPuzzle("blind-and-loud")
    }

    private func applySolveSoloContrastPreset() {
        var alpha = engine.simulatedAlphaTelemetry
        alpha.screenBrightness = 0.05
        alpha.outputVolume = 0.95
        engine.applySimulatorOverride(enabled: true, alpha: alpha)
        engine.enterPuzzle("solo-contrast")
    }

    private func applySolveSoloStillnessPreset() {
        var alpha = engine.simulatedAlphaTelemetry
        alpha.isProximityCovered = true
        alpha.gravityZ = 1.0
        alpha.userAccelerationMagnitude = 0.01
        engine.applySimulatorOverride(enabled: true, alpha: alpha)
        engine.enterPuzzle("solo-stillness")
    }

    private func applySolveSoloPolarityPreset() {
        var alpha = engine.simulatedAlphaTelemetry
        alpha.magneticFieldMicroTesla = 165.0
        engine.applySimulatorOverride(enabled: true, alpha: alpha)
        engine.enterPuzzle("solo-polarity")
    }
}
#endif
