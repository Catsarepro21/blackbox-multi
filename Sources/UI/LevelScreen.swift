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
                        if puzzle.id == "power-cycle" && !engine.isSolved { engine.outside.closeTapped = true; engine.skyMemory.exits += 1 }
                        leave()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .light))
                            .frame(width: 44, height: 44)
                            .contentShape(Circle())
                    }
                    .overlay {
                        if !showCompletion && ["port","power-cycle","rudder","flux-sweep","north-star","return-path","keystone","silhouette"].contains(puzzle.id) {
                            Circle().stroke(tint.opacity(0.7)).frame(width:32,height:32)
                                .allowsHitTesting(false)
                        }
                    }
                    .overlay { target(0) }
                    .accessibilityLabel("Back to levels")

                    Spacer()

                    if engine.usesCoverGuide && !showCompletion {
                        SensorRim(tint:tint,covered:engine.visualLocal.isProximityCovered)
                    }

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
                    .overlay { target(1) }
                    .accessibilityLabel(guided ? "Show solution" : "Reveal visual clue")
                    .disabled(showCompletion)
                }
                .padding(.horizontal, 12)
                .padding(.top, 4)
                .foregroundStyle(OrbitPalette.starlight.opacity(0.58))
                .zIndex(2)

                // Purpose-built puzzle artwork (full visual prominence)
                ZStack {
                    Group {
                        if let outside = puzzle as? OutsidePuzzle {
                            if outside.mode == .solo {
                                OutsideCanvas(engine:engine,puzzle:outside,tint:tint)
                            } else {
                                PairCanvas(engine:engine,puzzle:outside,tint:tint)
                            }
                        } else if let meta = puzzle as? MetaPuzzle {
                            MetaCanvas(engine: engine, puzzle: meta, tint: tint)
                        } else if let nova = puzzle as? NovaPuzzle {
                            if nova.handsOn {
                                HandCanvas(engine: engine, puzzle: nova, tint: tint)
                            } else {
                                NovaCanvas(engine: engine, puzzle: nova, tint: tint)
                            }
                        } else if let settings = puzzle as? SettingsPuzzle {
                            SettingsPuzzleRendererView(engine: engine, puzzle: settings, accent: tint)
                        } else if let field = puzzle as? FieldPuzzle {
                            FieldPuzzleRendererView(engine: engine, puzzle: field, accent: tint)
                        } else {
                            PuzzleCanvasView(engine: engine, puzzle: puzzle)
                                .environment(\.colorScheme, .dark)
                        }

                    }
                    .saturation(1 + 0.4 * engine.progress)
                    .scaleEffect(reduced ? 1 : 1 + 0.032 * engine.progress)
                    .accessibilityElement(children: .contain)
                    .accessibilityValue(engine.waitingForPeer ? "Waiting for partner" : engine.progress.formatted(.percent))

                    if showCompletion {
                        CompletionAnimationView(
                            puzzleID: puzzle.id,
                            accent: tint,
                            fixedPhase: previewSolvedPhase
                        ) {
                            if previewSolvedPhase == nil && engine.isSolved {
                                leave()
                            }
                        }
                        .overlay { Color.clear.contentShape(Rectangle()) }
                        .onTapGesture {
                            if previewSolvedPhase == nil && engine.isSolved {
                                leave()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                .contentShape(Rectangle())
                // Minimal integrated bottom chrome (stages, mic consent, or subtle harmonic cues)
                VStack(spacing: 8) {
                    if (guided || engine.sessionState.stage > 0) && puzzle.stageCount > 1 && !showCompletion {
                        HStack(spacing: 7) {
                            ForEach(0..<puzzle.stageCount, id: \.self) { stage in
                                let active = stage == engine.sessionState.stage
                                let done = engine.isSolved || stage < engine.sessionState.stage
                                Capsule()
                                    .fill(done ? tint : (active ? tint.opacity(0.75) : OrbitPalette.starlight.opacity(0.18)))
                                    .frame(width: active ? 20 : 7, height: 3.5)
                            }
                        }
                        .animation(reduced ? nil : .spring(response: 0.32, dampingFraction: 0.78), value: engine.sessionState.stage)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Stage \(min(puzzle.stageCount, engine.sessionState.stage + 1)) of \(puzzle.stageCount)")
                    }

                    if !showCompletion && !engine.needsMicrophone && engine.sensorNotice == nil &&
                        (guided || puzzle.id != FirstLight.id) && (tier > 0 || (autoCues && seconds >= 8)) {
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

                }
                .padding(.bottom, 16)
            }
        }
        .coordinateSpace(name:GravityRun.space)
        .foregroundStyle(OrbitPalette.starlight)
        .onTwoFingerLongPress(minimumPressDuration: 0.65) {
            if puzzle.id != "umbra" && puzzle.id != "pinhole" { leave() }
        }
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

    @ViewBuilder private func target(_ side: Int) -> some View {
        if puzzle.id == "gravity-well" && !showCompletion {
            GravityTarget(side:side,caught:engine.gravity.absorbed.contains(side))
        }
    }

    private var solution: String {
        let clue = (puzzle as? SettingsPuzzle)?.hint ?? puzzle.clue
        let role = engine.localRole == .alpha ? "A" : "B"
        let instruction = puzzle.mode == .coop ? "You are \(role). \(clue)" : clue
        guard engine.usesCoverGuide else { return instruction }
        let enabled = UserDefaults.standard.object(forKey:"orbit.haptics") as? Bool != false
        let extra = enabled ? CoverGuide.note(id:puzzle.id,role:engine.localRole)
            : "The screen goes dark while covered. For tactile cues, enable Haptics in the observatory."
        return instruction + "\n\n" + extra
    }

    private func leave() {
        guard !showHint, engine.activePuzzleID == puzzle.id else { return }
        engine.exitPuzzle()
    }

    private func sampleAppearance() {
        if puzzle.id == "blackout" { engine.outside.dark = scheme == .dark }
        if puzzle is SettingsPuzzle {
            engine.appearanceSample = (scheme == .dark, type)
        }
    }
}


/// Point at the real sensor, without asking for a tap on the canvas.
private struct SensorRim: View {
    let tint: Color
    let covered: Bool
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var lifted = false

    var body: some View {
        VStack(spacing:2) {
            Capsule().fill(tint.opacity(covered ? 1 : 0.25))
                .frame(width:54,height:6)
                .overlay { Circle().fill(tint).frame(width:5,height:5) }
            Image(systemName:"hand.raised.fill")
                .font(.system(size:19))
                .foregroundStyle(tint)
                .offset(y:lifted ? -9 : 3)
                .opacity(lifted ? 1 : 0.65)
        }
        .onAppear {
            if !reduced { withAnimation(.easeInOut(duration:1.15).repeatForever()) { lifted = true } }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("Proximity sensor at the top edge")
    }
}
