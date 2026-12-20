import SwiftUI

struct LevelScreen: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle
    @State private var showHint = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let theme = SwissTheme(colorScheme: scheme)
        VStack(spacing: 12) {
            HStack {
                Button { engine.exitPuzzle() } label: {
                    Image(systemName: "chevron.left").frame(width: 44, height: 44)
                }.accessibilityLabel("Back to levels")
                Spacer()
                Text(puzzle.levelTitle).font(.headline).multilineTextAlignment(.center)
                Spacer()
                Button { showHint = true } label: {
                    Image(systemName: "lightbulb").frame(width: 44, height: 44)
                }.accessibilityLabel("Show hint")
            }
            if puzzle.mode == .coop {
                Text(engine.isHost ? "PLAYER A" : "PLAYER B").tracking(2).font(.caption.bold())
            }
            if let field = puzzle as? FieldPuzzle {
                dial(field, theme: theme)
            } else {
                PuzzleCanvasView(engine: engine, puzzle: puzzle)
            }
            if let notice = engine.sensorNotice { Text(notice).font(.subheadline) }
            if engine.isSolved {
                Button { engine.exitPuzzle() } label: {
                    Label("Solved · All levels", systemImage: "checkmark.circle.fill")
                        .font(.headline).frame(maxWidth: .infinity).padding()
                        .background(theme.ink, in: Capsule()).foregroundStyle(theme.background)
                }
            } else {
                Text(statusPrompt)
                    .font(.headline)
                ProgressView(value: engine.progress).tint(theme.ink).accessibilityLabel("Hold progress")
            }
        }
        .padding(.horizontal, 20).padding(.bottom, 20).foregroundStyle(theme.ink)
        .alert("A small clue", isPresented: $showHint) {
            Button("Got it", role: .cancel) {}
        } message: { Text(puzzle.clue) }
    }

    private var statusPrompt: String {
        if engine.waitingForPeer { return "Waiting for partner…" }
        if engine.isOccluded { return "Restore line of sight" }
        if engine.progress > 0 { return "Hold steady" }
        if puzzle.stageCount > 1 {
            let current = min(engine.sessionState.stage + 1, puzzle.stageCount)
            return "Stage \(current) of \(puzzle.stageCount)"
        }
        return "Find the signal"
    }

    private func dial(_ field: FieldPuzzle, theme: SwissTheme) -> some View {
        let alpha = field.mode == .solo && !engine.isSimulatorOverrideEnabled ? engine.localTelemetry : engine.effectiveAlphaTelemetry
        let beta = engine.effectiveBetaTelemetry
        let ink = scheme == .dark ? theme.ink : field.accentColor
        return ZStack {
            Canvas { context, size in
                theme.drawDraftingGrid(context: &context, rect: CGRect(origin: .zero, size: size), step: 22)
            }
            VStack(spacing: 24) {
                ZStack {
                    Circle().stroke(theme.hairline, lineWidth: 9)
                    Circle().trim(from: 0, to: CGFloat(engine.closeness))
                        .stroke(ink, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(reduced ? nil : .linear(duration: 0.09), value: engine.closeness)
                    Image(systemName: engine.isSolved ? "checkmark" : field.symbol)
                        .font(.system(size: 54, weight: .light))
                }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 260, maxHeight: 260)
                HStack(spacing: 8) {
                    ForEach(field.targets.indices, id: \.self) { i in
                        let target = field.targets[i]
                        VStack {
                            Text(field.mode == .solo ? String(i + 1) : (target.signal.shared ? "A+B" : (target.beta ? "B" : "A")))
                                .font(.caption.monospaced())
                            ProgressView(value: target.score(alpha, beta)).tint(ink)
                                .accessibilityLabel("Signal \(i + 1)")
                        }
                    }
                }
            }.padding(24)
        }
        .modifier(TwoFingerLongPressModifier(minimumPressDuration: 0.75) { engine.exitPuzzle() })
    }
}
