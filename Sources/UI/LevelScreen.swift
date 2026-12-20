import SwiftUI

struct LevelScreen: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle
    @State private var showHint = false
    @State private var seconds = 0
    @Environment(\.scenePhase) private var scenePhase
    private var tier: Int { DiscoveryCue.tier(Double(seconds)) }
    private var counting: Bool {
        scenePhase == .active && !engine.isSolved && !engine.waitingForPeer &&
        !engine.needsMicrophone && !showHint && engine.sensorNotice == nil && seconds < 120
    }
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var tint: Color { Orbit.tint(puzzle) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { engine.exitPuzzle() } label: {
                    Image(systemName: "xmark").frame(width: 48, height: 48)
                }.accessibilityLabel("Back to levels")
                Spacer()
                if puzzle.mode == .coop {
                    HStack(spacing: 6) {
                        Circle().fill(engine.isHost ? tint : .white.opacity(0.2))
                        Circle().fill(engine.isHost ? .white.opacity(0.2) : tint)
                    }.frame(width: 24, height: 9)
                        .accessibilityElement().accessibilityLabel(engine.isHost ? "Player A" : "Player B")
                }
                Spacer()
                Button { showHint = true } label: {
                    Image(systemName: tier == 3 && !engine.isSolved ? "lightbulb.fill" : "lightbulb")
                        .foregroundStyle(tier == 3 ? tint : .white.opacity(0.66))
                        .frame(width: 48, height: 48)
                }.accessibilityLabel("Hint")
            }.padding(.horizontal, 12).foregroundStyle(.white.opacity(0.66))
            .zIndex(1)
            if let settings = puzzle as? SettingsPuzzle {
                switches(settings)
            } else if let field = puzzle as? FieldPuzzle {
                instrument(field)
            } else {
                PuzzleCanvasView(engine: engine, puzzle: puzzle)
                    .environment(\.colorScheme, .dark)
            }
            if !engine.isSolved && !engine.needsMicrophone && engine.sensorNotice == nil {
                DiscoveryStrip(cues: engine.cues(for: puzzle), tint: tint, tier: tier, reduced: reduced)
            }
            if puzzle.stageCount > 1 {
                HStack(spacing: 7) {
                    ForEach(0..<puzzle.stageCount, id: \.self) { stage in
                        Capsule().fill(engine.isSolved || stage < engine.sessionState.stage ? tint : tint.opacity(0.25))
                            .frame(width: stage == engine.sessionState.stage ? 21 : 8, height: 5)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Stage \(min(puzzle.stageCount, engine.sessionState.stage + 1)) of \(puzzle.stageCount)")
            }
            if engine.needsMicrophone {
                Button { engine.listenLocally() } label: {
                    Image(systemName: "mic.fill").frame(width: 52, height: 52)
                        .background(tint.opacity(0.2), in: Circle())
                }.accessibilityLabel("Enable sound level input for this puzzle")
            }
            if let notice = engine.sensorNotice {
                Text(notice).font(.subheadline).multilineTextAlignment(.center).padding()
            }
            Button { if engine.isSolved { engine.exitPuzzle() } } label: {
                ZStack {
                    Circle().stroke(.white.opacity(0.12), lineWidth: 2)
                    Circle().trim(from: 0, to: engine.progress)
                        .stroke(tint, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    if engine.isSolved {
                        Image(systemName: "checkmark").font(.title3.bold())
                    } else if engine.waitingForPeer || engine.isOccluded {
                        Image(systemName: engine.waitingForPeer ? "link" : "eye.slash")
                    } else { Circle().fill(tint).frame(width: 7, height: 7) }
                }.foregroundStyle(tint).frame(width: 48, height: 48)
            }
            .disabled(!engine.isSolved)
            .accessibilityLabel(engine.isSolved ? "Solved. Return to map" : "Hold progress")
            .accessibilityValue(engine.progress.formatted(.percent))
            .padding(.vertical, 18)
        }
        .background(Starfield().ignoresSafeArea())
        .foregroundStyle(.white)
        .task(id: counting) {
            guard counting else { return }
            while seconds < 120 && !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                seconds += 1
            }
        }
        .onChange(of: scheme, initial: true) { _, _ in sampleAppearance() }
        .onChange(of: type) { _, _ in sampleAppearance() }
        .alert(puzzle.levelTitle, isPresented: $showHint) {
            Button("OK", role: .cancel) {}
        } message: { Text((puzzle as? SettingsPuzzle)?.hint ?? puzzle.clue) }
    }

    private func sampleAppearance() {
        if puzzle is SettingsPuzzle { engine.appearanceSample = (scheme == .dark, type) }
    }

    private func switches(_ level: SettingsPuzzle) -> some View {
        let step = engine.localTelemetry.settingsStep
        let index = min(step, level.symbols.count - 1)
        return VStack(spacing: 16) {
            Spacer(minLength: 0)
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    let length = CGFloat(124 + i * 42)
                    Circle().trim(from: 0.06, to: 0.94)
                        .stroke(tint.opacity(i == index ? 0.9 : 0.18),
                                style: StrokeStyle(lineWidth: i == index ? 2 : 1, lineCap: .round))
                        .frame(width: length, height: length)
                        .rotationEffect(.degrees(Double(i * 110 + step * 90)))
                }
                Image(systemName: engine.isSolved ? "checkmark" : level.symbols[index])
                    .font(.system(size: 48, weight: .light))
                    .contentTransition(.symbolEffect(.replace))
            }
            HStack(spacing: 18) {
                ForEach(level.symbols.indices, id: \.self) { i in
                    Image(systemName: i < step ? "checkmark.circle.fill" : level.symbols[i])
                        .font(.system(size: 17)).frame(width: 28, height: 28)
                        .opacity(i <= step ? 1 : 0.27)
                }
            }
            Spacer()
        }
        .foregroundStyle(tint)
        .animation(reduced ? nil : .spring(duration: 0.55), value: step)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Settings puzzle, \(step) of \(level.symbols.count) steps complete")
    }

    private func instrument(_ field: FieldPuzzle) -> some View {
        let a = field.mode == .solo && !engine.isSimulatorOverrideEnabled ? engine.localTelemetry : engine.effectiveAlphaTelemetry
        let b = engine.effectiveBetaTelemetry
        let scores = field.targets.map { $0.score(a, b) }
        return GeometryReader { geometry in
            let radius = min(geometry.size.width, geometry.size.height) * 0.36
            let center = CGPoint(x: geometry.size.width * 0.5, y: geometry.size.height * 0.5)
            ZStack {
                Circle().stroke(tint.opacity(0.23), style: StrokeStyle(lineWidth: 1, dash: [1, 7]))
                    .frame(width: radius * 2, height: radius * 2).position(center)
                Circle().stroke(tint.opacity(0.4), lineWidth: 1)
                    .frame(width: 90, height: 90).position(center)
                Image(systemName: engine.isSolved ? "checkmark" : Orbit.icon(field))
                    .font(.system(size: 30, weight: .light)).position(center)
                ForEach(scores.indices, id: \.self) { i in
                    let angle = Double(i) * 2 * .pi / Double(scores.count) - .pi / 2
                    let distance = 46 + (radius - 46) * CGFloat(1 - scores[i])
                    let target = field.targets[i]
                    let color = target.beta ? Orbit.hues[1] : tint
                    Circle().fill(scores[i] == 1 ? color : Orbit.void)
                        .overlay(Circle().stroke(color, lineWidth: 2))
                        .frame(width: 17, height: 17)
                        .position(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
                        .accessibilityLabel("Signal \(i+1)").accessibilityValue(scores[i].formatted(.percent))
                }
            }.foregroundStyle(tint)
                .animation(reduced ? nil : .linear(duration: 0.08), value: scores)
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) { engine.exitPuzzle() })
    }
}
