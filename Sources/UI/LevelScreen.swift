import SwiftUI
import UIKit

struct LevelScreen: View {
    let engine: PuzzleEngine
    let puzzle: any CoopPuzzle
    var transition: OrbitTransitionCoordinator? = nil
    var previewSolvedPhase: Double? = nil

    @State private var showHint = false
    @State private var revealSolution = false
    @State private var guided = false
    @AppStorage("orbit.autoCues") private var autoCues = true
    @State private var seconds = 0
    @State private var recoilOffset: CGSize = .zero
    @State private var recoilRipples: [RecoilRipple] = []
    @State private var noTouchCombo = 0
    @State private var showNoTouchWhisper = false
    @State private var lightBloomPulse = 0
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
    private var isSensorOnlyPuzzle: Bool {
        if puzzle is BlackboxPuzzle { return true }
        if puzzle is OutsidePuzzle { return false }
        if let nova = puzzle as? NovaPuzzle, nova.handsOn { return false }
        return !puzzle.requiredCapabilities.isEmpty
    }
    private var currentLitMask: UInt64 {
        if puzzle is BlackboxPuzzle {
            return UInt64(max(0, engine.sessionState.counter))
        }
        let doneCount = engine.isSolved ? puzzle.stageCount : min(puzzle.stageCount, max(0, engine.sessionState.stage))
        return doneCount > 0 ? ((UInt64(1) << UInt64(doneCount)) - 1) : 0
    }
    private var whisperText: String {
        if let bb = puzzle as? BlackboxPuzzle { return bb.whisperHint }
        return OrbitHintNudge.firstSentence(from: solution) ?? "Trust the phone's sensors—not the glass."
    }
    private var nudgeText: String {
        if let bb = puzzle as? BlackboxPuzzle { return bb.nudgeHint }
        return OrbitHintNudge.firstSentence(from: solution) ?? solution
    }

    var body: some View {
        ZStack {
            OrbitStarfield(tint: tint)
                .ignoresSafeArea()

            if !showCompletion {
                ResonanceRim(
                    tint: tint,
                    closeness: engine.closeness,
                    progress: engine.progress,
                    reduced: reduced
                )
                .ignoresSafeArea()

                EdgeBloomOverlay(tint: tint, pulseID: lightBloomPulse, reduced: reduced)
            }

            VStack(spacing: 0) {
                // Minimalist floating top bar
                HStack {
                    Button {
                        if puzzle.id == "power-cycle" && !engine.isSolved { engine.outside.closeTapped = true; engine.skyMemory.exits += 1 }
                        leave()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .medium))
                            .frame(width: 40, height: 40)
                            .background(.black.opacity(0.46), in: Circle())
                            .overlay(Circle().stroke(OrbitPalette.starlight.opacity(0.14), lineWidth: 0.75))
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
                    } else if !engine.usesCoverGuide && !showCompletion && puzzle.id != FirstLight.id {
                        Text(puzzle.levelTitle.uppercased())
                            .font(.caption2.weight(.semibold))
                            .tracking(2.2)
                            .foregroundStyle(engine.closeness > 0.12 ? tint.opacity(0.90) : OrbitPalette.starlight.opacity(0.56))
                            .lineLimit(1)
                            .accessibilityHidden(true)
                    }

                    Spacer()

                    Button {
                        if puzzle.id == "lost-property" { engine.outside.seen = true }
                        guided = true
                        revealSolution = false
                        withAnimation(reduced ? nil : .spring(response: 0.30, dampingFraction: 0.86)) {
                            showHint = true
                        }
                    } label: {
                        Image(systemName: guided ? "questionmark.circle.fill" : (tier == 3 && !engine.isSolved ? "sparkle" : "questionmark.circle"))
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle((guided || tier == 3) && !engine.isSolved ? tint : OrbitPalette.starlight.opacity(0.68))
                            .frame(width: 40, height: 40)
                            .background(.black.opacity(0.46), in: Circle())
                            .overlay(Circle().stroke(((guided || tier == 3) && !engine.isSolved ? tint : OrbitPalette.starlight).opacity(0.22), lineWidth: 0.75))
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
                        if let bb = puzzle as? BlackboxPuzzle {
                            BlackboxCanvas(engine: engine, puzzle: bb, tint: tint)
                        } else if let outside = puzzle as? OutsidePuzzle {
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
                    .offset(recoilOffset)
                    .overlay {
                        if isSensorOnlyPuzzle && !showCompletion {
                            GeometryReader { geo in
                                ZStack {
                                    Color.clear
                                        .contentShape(Rectangle())
                                        .gesture(
                                            SpatialTapGesture()
                                                .onEnded { value in
                                                    triggerNoTouchRecoil(at: value.location, in: geo.size)
                                                }
                                        )
                                    ForEach(recoilRipples) { ripple in
                                        TapRecoilRippleView(ripple: ripple, tint: noTouchCombo >= 3 ? OrbitPalette.solarAmber : tint)
                                    }
                                }
                            }
                        }
                    }
                    .overlay(alignment: .top) {
                        if !showCompletion && puzzle.stageCount > 1 && (puzzle is BlackboxPuzzle || engine.sessionState.stage > 0) {
                            MultiLightHUD(
                                totalLights: puzzle.stageCount,
                                litMask: currentLitMask,
                                activeProgress: max(engine.sessionState.phase, engine.progress),
                                tint: tint,
                                reduced: reduced
                            )
                            .padding(.top, 10)
                            .allowsHitTesting(false)
                        }
                    }
                    .overlay(alignment: .bottom) {
                        if showNoTouchWhisper && !showCompletion {
                            Text("Hands off — move the phone, not the glass")
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(OrbitPalette.solarAmber.opacity(0.88))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.black.opacity(0.65), in: Capsule())
                                .overlay(Capsule().stroke(OrbitPalette.solarAmber.opacity(0.32), lineWidth: 0.75))
                                .padding(.bottom, 12)
                                .transition(.opacity.combined(with: .move(edge: .bottom)))
                                .allowsHitTesting(false)
                        }
                    }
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
                        puzzle.id != FirstLight.id && engine.closeness < 0.45 && seconds < 7 {
                        Text(whisperText)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.76))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 7)
                            .background(Color.black.opacity(0.55), in: Capsule())
                            .overlay(Capsule().stroke(tint.opacity(0.24), lineWidth: 0.75))
                            .padding(.horizontal, 24)
                            .transition(.opacity)
                            .allowsHitTesting(false)
                    }

                    if !showCompletion && !engine.needsMicrophone && engine.sensorNotice == nil &&
                        (guided || puzzle.id != FirstLight.id) && (tier > 0 || (autoCues && seconds >= 4)) {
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
                        HStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(OrbitPalette.solarAmber)
                            Text(notice)
                                .font(.footnote)
                                .foregroundStyle(OrbitPalette.starlight.opacity(0.88))
                                .multilineTextAlignment(.leading)
                            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                                Link("Settings", destination: settingsURL)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(OrbitPalette.oledBlack)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(tint, in: Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(OrbitPalette.obsidian.opacity(0.92), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(OrbitPalette.solarAmber.opacity(0.32), lineWidth: 0.9))
                        .padding(.horizontal, 20)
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
        .onChange(of: engine.outside.wrong) { wasWrong, isWrong in
            if isWrong && !wasWrong && !showCompletion {
                engine.triggerLockedFeedback()
            }
        }
        .onChange(of: engine.sessionState.stage) { oldStage, newStage in
            if newStage > oldStage && !showCompletion && puzzle.stageCount > 1 {
                lightBloomPulse += 1
                engine.playLightLock(index: max(0, newStage - 1))
            }
        }
        .overlay {
            if showHint {
                ClueOverlayView(
                    puzzleID: puzzle.id,
                    title: puzzle.levelTitle,
                    glyph: puzzle.id == "lost-property" ? DiscoveryScenes.symbols[engine.outside.shape] : Orbit.icon(puzzle),
                    tint: puzzle.id == "lost-property" ? OrbitPalette.solarAmber : tint,
                    cues: engine.cues(for: puzzle),
                    whisper: whisperText,
                    nudge: nudgeText,
                    solution: solution,
                    engine: engine,
                    revealed: $revealSolution,
                    reduced: reduced
                ) {
                    withAnimation(reduced ? nil : .easeOut(duration: 0.20)) {
                        showHint = false
                        revealSolution = false
                    }
                }
                .transition(.opacity)
                .zIndex(5)
            }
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

    private func triggerNoTouchRecoil(at point: CGPoint, in size: CGSize) {
        noTouchCombo = min(4, noTouchCombo + 1)
        engine.playTapRecoil()
        let ripple = RecoilRipple(origin: point, createdAt: Date().timeIntervalSinceReferenceDate)
        recoilRipples.append(ripple)
        if recoilRipples.count > 4 { recoilRipples.removeFirst() }

        if !reduced {
            let kick = OrbitPhysics.recoilKick(tap: point, canvasSize: size, combo: noTouchCombo)
            withAnimation(.spring(duration: 0.14, bounce: 0.35)) {
                recoilOffset = kick
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(110))
                withAnimation(.spring(duration: 0.34, bounce: 0.44)) {
                    recoilOffset = .zero
                }
            }
        }
        if noTouchCombo >= 3 {
            withAnimation(reduced ? nil : .easeOut(duration: 0.2)) {
                showNoTouchWhisper = true
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(2200))
                withAnimation(reduced ? nil : .easeOut(duration: 0.3)) {
                    showNoTouchWhisper = false
                }
            }
        }
        let rippleID = ripple.id
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            recoilRipples.removeAll { $0.id == rippleID }
        }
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


/// Blackbox-inspired continuous "getting warmer" ambient resonance rim + hold-lock perimeter arc.
private struct ResonanceRim: View {
    let tint: Color
    let closeness: Double
    let progress: Double
    let reduced: Bool

    private var clampedClose: Double { min(max(closeness, 0), 1) }
    private var clampedProgress: Double { min(max(progress, 0), 1) }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 42, style: .continuous)
        ZStack {
            if clampedClose > 0.15 {
                let glow = ((clampedClose - 0.15) / 0.85) * 0.42
                shape
                    .strokeBorder(tint.opacity(glow), lineWidth: 1.5 + CGFloat(clampedClose) * 3.5)
                    .blur(radius: reduced ? 0 : 8)
                    .padding(3)
            }
            if clampedProgress > 0.02 {
                shape
                    .trim(from: 0, to: CGFloat(clampedProgress))
                    .stroke(
                        tint.opacity(0.45 + 0.55 * clampedProgress),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .shadow(color: tint.opacity(0.6), radius: reduced ? 0 : 6)
                    .padding(5)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .animation(reduced ? nil : .easeOut(duration: 0.14), value: clampedClose)
        .animation(reduced ? nil : .linear(duration: 0.08), value: clampedProgress)
    }
}

/// Blackbox-inspired 3-tier OLED clue sheet with earned Sparkle credits & hold-to-reveal friction.
private struct ClueOverlayView: View {
    let puzzleID: String
    let title: String
    let glyph: String
    let tint: Color
    let cues: [DiscoveryCue]
    let whisper: String
    let nudge: String
    let solution: String
    let engine: PuzzleEngine
    @Binding var revealed: Bool
    let reduced: Bool
    let onDismiss: () -> Void

    private func text(for tier: HintTier) -> String {
        switch tier {
        case .whisper:  return whisper
        case .nudge:    return nudge
        case .solution: return solution
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 14) {
                HStack(spacing: 10) {
                    Image(systemName: glyph)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(tint)
                        .frame(width: 34, height: 34)
                        .background(tint.opacity(0.14), in: Circle())
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(OrbitPalette.starlight)
                    Spacer()
                    // Earned Hint Sparkles Pill
                    HStack(spacing: 4) {
                        Image(systemName: "sparkle")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(OrbitPalette.solarAmber)
                        Text("\(engine.hintLedger.sparkles)")
                            .font(.caption.monospacedDigit().weight(.bold))
                            .foregroundStyle(OrbitPalette.starlight)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.08), in: Capsule())
                    .overlay(Capsule().stroke(OrbitPalette.solarAmber.opacity(0.35), lineWidth: 0.75))
                    .accessibilityLabel("\(engine.hintLedger.sparkles) hint sparkles")

                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.7))
                            .frame(width: 32, height: 32)
                            .background(Color.white.opacity(0.08), in: Circle())
                    }
                    .accessibilityLabel("Close clue")
                }

                if !cues.isEmpty {
                    DiscoveryStrip(cues: cues, tint: tint, tier: 2, reduced: reduced)
                        .padding(.vertical, 5)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                VStack(spacing: 9) {
                    ForEach(HintTier.allCases, id: \.rawValue) { tier in
                        HintTierCard(
                            tier: tier,
                            text: text(for: tier),
                            decision: engine.hintLedger.canUnlock(tier, for: puzzleID),
                            tint: tierTint(tier),
                            reduced: reduced
                        ) {
                            let result = engine.unlockHint(tier, for: puzzleID)
                            if tier == .solution, result != .lockedByPrerequisite(.nudge) {
                                revealed = true
                            }
                        }
                    }
                }

                HStack {
                    Text("+1 ✦ per star  ·  +2 ✦ per crown")
                        .font(.caption2)
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.45))
                    Spacer()
                    Button(action: onDismiss) {
                        Text("Back to Puzzle")
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.82))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
            .padding(20)
            .background(OrbitPalette.obsidian.opacity(0.97), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(tint.opacity(0.32), lineWidth: 1))
            .shadow(color: tint.opacity(0.18), radius: 24)
            .padding(.horizontal, 22)
        }
    }

    private func tierTint(_ tier: HintTier) -> Color {
        switch tier {
        case .whisper:  return Color(red: 0.68, green: 0.72, blue: 1.00)
        case .nudge:    return OrbitPalette.solarAmber
        case .solution: return tint
        }
    }
}

private struct HintTierCard: View {
    let tier: HintTier
    let text: String
    let decision: HintUnlockResult
    let tint: Color
    let reduced: Bool
    let onUnlock: () -> Void

    @State private var holding = false
    @State private var holdProgress: CGFloat = 0
    @State private var holdTask: Task<Void, Never>?

    private var isUnlocked: Bool { decision == .alreadyUnlocked }
    private var isPrereqLocked: Bool {
        if case .lockedByPrerequisite = decision { return true }
        return false
    }
    private var isFreeFallback: Bool { decision == .freeFallbackHold }

    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(isUnlocked ? tint.opacity(0.10) : Color.white.opacity(0.045))

            if !isUnlocked && !isPrereqLocked && holdProgress > 0 {
                GeometryReader { proxy in
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(tint.opacity(0.22))
                        .frame(width: proxy.size.width * holdProgress)
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(isUnlocked ? tint.opacity(0.36) : Color.white.opacity(holding ? 0.30 : 0.10), lineWidth: 0.9)

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(tier.title)
                        .font(.caption2.weight(.bold))
                        .tracking(1.1)
                        .foregroundStyle(isUnlocked ? tint : OrbitPalette.starlight.opacity(0.55))
                    Spacer()
                    if isUnlocked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(tint)
                    } else if isPrereqLocked {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.30))
                    } else if isFreeFallback {
                        Text("FREE HOLD")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.60))
                    } else {
                        Text("✦ \(tier.sparkleCost)")
                            .font(.caption2.monospacedDigit().weight(.bold))
                            .foregroundStyle(OrbitPalette.solarAmber)
                    }
                }

                if isUnlocked {
                    Text(text)
                        .font(.subheadline)
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.94))
                        .fixedSize(horizontal: false, vertical: true)
                } else if isPrereqLocked {
                    Text("Reveal the previous clue first.")
                        .font(.caption)
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.34))
                } else {
                    Text(isFreeFallback ? "Hold slightly longer for a free peek" : tier.holdPrompt)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(OrbitPalette.starlight.opacity(holding ? 0.96 : 0.68))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
        }
        .scaleEffect(holding && !reduced ? 0.98 : 1.0)
        .animation(reduced ? nil : .spring(response: 0.25, dampingFraction: 0.72), value: holding)
        .onLongPressGesture(
            minimumDuration: 10,
            maximumDistance: 36,
            pressing: { pressing in
                guard !isUnlocked && !isPrereqLocked else { return }
                if pressing {
                    startHold()
                } else {
                    cancelHold()
                }
            },
            perform: {}
        )
        .accessibilityAction(named: Text("Reveal \(tier.title)")) {
            if !isUnlocked && !isPrereqLocked { onUnlock() }
        }
    }

    private func startHold() {
        holding = true
        holdProgress = 0
        holdTask?.cancel()
        let duration = tier.holdDuration(freeFallback: isFreeFallback)
        holdTask = Task { @MainActor in
            let steps = 20
            let stepNs = UInt64((duration / Double(steps)) * 1_000_000_000)
            for s in 1...steps {
                if Task.isCancelled { return }
                try? await Task.sleep(nanoseconds: stepNs)
                if Task.isCancelled { return }
                holdProgress = CGFloat(s) / CGFloat(steps)
            }
            holding = false
            holdProgress = 0
            onUnlock()
        }
    }

    private func cancelHold() {
        holding = false
        holdTask?.cancel()
        holdTask = nil
        withAnimation(reduced ? nil : .easeOut(duration: 0.16)) {
            holdProgress = 0
        }
    }
}

enum OrbitHintNudge {
    /// Extracts a non-spoiling opening nudge when a clue contains multiple sentences.
    static func firstSentence(from clue: String) -> String? {
        let trimmed = clue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let dot = trimmed.firstIndex(of: ".") else { return nil }
        let after = trimmed.index(after: dot)
        guard after < trimmed.endIndex else { return nil }
        let remainder = trimmed[after...].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !remainder.isEmpty else { return nil }
        return String(trimmed[...dot])
    }
}
