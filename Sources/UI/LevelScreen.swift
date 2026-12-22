import SwiftUI

struct LevelScreen: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle
    var transition: OrbitTransitionCoordinator? = nil
    var previewSolvedPhase: Double? = nil

    @State private var showHint = false
    @State private var guided = false
    @AppStorage("orbit.autoCues") private var autoCues = true
    @State private var seconds = 0
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var type
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var tier: Int { guided ? 2 : (autoCues ? OrbitGuidance.tier(seconds: seconds, bonus: engine.guidanceBonus) : 0) }
    private var counting: Bool {
        autoCues && !guided && scenePhase == .active && !engine.isSolved && !engine.waitingForPeer &&
        !engine.needsMicrophone && !showHint && engine.sensorNotice == nil && seconds < 120
    }
    private var tint: Color { Orbit.tint(puzzle) }
    private var showCompletion: Bool { engine.isSolved || previewSolvedPhase != nil }

    var body: some View {
        ZStack {
            OrbitStarfield(tint: tint)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Minimalist floating top bar
                HStack {
                    Button {
                        engine.exitPuzzle()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .light))
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel("Back to levels")

                    Spacer()

                    if puzzle.mode == .coop {
                        PartnerConnectionBadge(
                            isHost: engine.isHost,
                            accent: tint,
                            isInterrupted: engine.waitingForPeer,
                            partnerActive: engine.remoteTelemetry.userAccelerationMagnitude > 0.15
                        )
                    }

                    Spacer()

                    Button {
                        if guided { showHint = true }
                        else { guided = true }
                    } label: {
                        Image(systemName: guided ? "questionmark.circle.fill" : (tier == 3 && !engine.isSolved ? "sparkle" : "questionmark.circle"))
                            .font(.system(size: 16, weight: .light))
                            .foregroundStyle((guided || tier == 3) && !engine.isSolved ? tint : OrbitPalette.starlight.opacity(0.45))
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .accessibilityLabel(guided ? "Show solution" : "Reveal visual clue")
                    .disabled(showCompletion)
                }
                .padding(.horizontal, 12)
                .padding(.top, 4)
                .foregroundStyle(OrbitPalette.starlight.opacity(0.58))
                .zIndex(2)

                // Purpose-built puzzle artwork (full visual prominence)
                ZStack {
                    if let nova = puzzle as? NovaPuzzle {
                        NovaCanvas(engine: engine, puzzle: nova, tint: tint)
                    } else if let settings = puzzle as? SettingsPuzzle {
                        SettingsPuzzleRendererView(engine: engine, puzzle: settings, accent: tint)
                    } else if let field = puzzle as? FieldPuzzle {
                        FieldPuzzleRendererView(engine: engine, puzzle: field, accent: tint)
                    } else {
                        PuzzleCanvasView(engine: engine, puzzle: puzzle)
                            .environment(\.colorScheme, .dark)
                    }

                    if showCompletion {
                        CompletionAnimationView(
                            puzzleID: puzzle.id,
                            accent: tint,
                            fixedPhase: previewSolvedPhase
                        ) {
                            if previewSolvedPhase == nil && engine.isSolved {
                                engine.exitPuzzle()
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if previewSolvedPhase == nil && engine.isSolved {
                                engine.exitPuzzle()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                .contentShape(Rectangle())
                .simultaneousGesture(MagnifyGesture().onEnded { value in
                    if value.magnification < 0.72 { leave() }
                })
                .simultaneousGesture(DragGesture(minimumDistance: 18).onEnded { value in
                    let d = value.translation
                    if (value.startLocation.x < 36 && d.width > 65 && d.width > abs(d.height))
                        || (d.height > 105 && d.height > abs(d.width) * 1.6) { leave() }
                })

                // Minimal integrated bottom chrome (stages, mic consent, or subtle harmonic cues)
                VStack(spacing: 8) {
                    if puzzle.stageCount > 1 && !showCompletion {
                        HStack(spacing: 7) {
                            ForEach(0..<puzzle.stageCount, id: \.self) { stage in
                                let active = stage == engine.sessionState.stage
                                let done = engine.isSolved || stage < engine.sessionState.stage
                                Capsule()
                                    .fill(done ? tint : (active ? tint.opacity(0.75) : OrbitPalette.starlight.opacity(0.18)))
                                    .frame(width: active ? 20 : 7, height: 3.5)
                            }
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Stage \(min(puzzle.stageCount, engine.sessionState.stage + 1)) of \(puzzle.stageCount)")
                    }

                    if !showCompletion && !engine.needsMicrophone && engine.sensorNotice == nil && (tier > 0 || (autoCues && seconds >= 8)) {
                        DiscoveryStrip(cues: engine.cues(for: puzzle), tint: tint, tier: tier, reduced: reduced)
                    }

                    if engine.needsMicrophone {
                        Button {
                            engine.listenLocally()
                        } label: {
                            ZStack {
                                Circle().stroke(tint.opacity(0.45), lineWidth: 1.2)
                                Circle().fill(tint.opacity(0.14))
                                Image(systemName: "mic")
                                    .font(.system(size: 18, weight: .light))
                                    .foregroundStyle(tint)
                            }
                            .frame(width: 48, height: 48)
                        }
                        .accessibilityLabel("Enable sound level input for this puzzle")
                    }

                    if let notice = engine.sensorNotice {
                        Text(notice)
                            .font(.footnote)
                            .foregroundStyle(OrbitPalette.dimStarlight)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    // Subtle bottom harmonic lock pulse (replaces chunky progress ring)
                    if !showCompletion {
                        bottomProgressSpine
                    }
                }
                .padding(.bottom, 16)
            }
        }
        .foregroundStyle(OrbitPalette.starlight)
        .onTwoFingerLongPress(minimumPressDuration: 0.65) { leave() }
        .accessibilityAction(.escape) { leave() }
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
        } message: {
            Text(solution)
        }
    }

    private var solution: String {
        let clue = (puzzle as? SettingsPuzzle)?.hint ?? puzzle.clue
        let role = engine.localRole == .alpha ? "A" : "B"
        return puzzle.mode == .coop ? "You are \(role). \(clue)" : clue
    }

    private func leave() {
        guard !showHint, engine.activePuzzleID == puzzle.id else { return }
        engine.exitPuzzle()
    }

    private var bottomProgressSpine: some View {
        let p = OrbitDraw.clamp01(engine.progress)
        return GeometryReader { geo in
            let w = min(140, geo.size.width * 0.42)
            let cx = geo.size.width * 0.5
            ZStack {
                Capsule()
                    .fill(OrbitPalette.starlight.opacity(0.10))
                    .frame(width: w, height: 2.5)
                    .position(x: cx, y: 8)
                if p > 0.005 {
                    Capsule()
                        .fill(tint)
                        .frame(width: max(4, w * p), height: 2.5)
                        .shadow(color: tint.opacity(0.55), radius: 5)
                        .position(x: cx, y: 8)
                }
            }
        }
        .frame(height: 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(engine.waitingForPeer ? "Waiting for partner" : (engine.isOccluded ? "Signal occluded" : "Hold progress"))
        .accessibilityValue(engine.progress.formatted(.percent))
    }

    private func sampleAppearance() {
        if puzzle is SettingsPuzzle {
            engine.appearanceSample = (scheme == .dark, type)
        }
    }
}
