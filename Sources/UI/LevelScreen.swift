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

            if !showCompletion {
                ResonanceRim(
                    tint: tint,
                    closeness: engine.closeness,
                    progress: engine.progress,
                    reduced: reduced
                )
                .ignoresSafeArea()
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
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.46))
                            .lineLimit(1)
                            .accessibilityHidden(true)
                    }

                    Spacer()

                    Button {
                        if puzzle.id == "lost-property" { engine.outside.seen = true }
                        if guided || puzzle.id == "lost-property" {
                            revealSolution = false
                            withAnimation(reduced ? nil : .spring(response: 0.30, dampingFraction: 0.86)) {
                                showHint = true
                            }
                        } else {
                            withAnimation(reduced ? nil : .spring(response: 0.28, dampingFraction: 0.84)) {
                                guided = true
                            }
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
        .overlay {
            if showHint {
                ClueOverlayView(
                    title: puzzle.levelTitle,
                    glyph: puzzle.id == "lost-property" ? DiscoveryScenes.symbols[engine.outside.shape] : Orbit.icon(puzzle),
                    tint: puzzle.id == "lost-property" ? OrbitPalette.solarAmber : tint,
                    cues: engine.cues(for: puzzle),
                    solution: solution,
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

/// Graduated, non-spoiling OLED clue card replacing the system alert.
private struct ClueOverlayView: View {
    let title: String
    let glyph: String
    let tint: Color
    let cues: [DiscoveryCue]
    let solution: String
    @Binding var revealed: Bool
    let reduced: Bool
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: glyph)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(tint)
                        .frame(width: 34, height: 34)
                        .background(tint.opacity(0.14), in: Circle())
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(OrbitPalette.starlight)
                    Spacer()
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
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                if !revealed, let nudge = OrbitHintNudge.firstSentence(from: solution) {
                    Text(nudge)
                        .font(.subheadline)
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.84))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(14)
                        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.10), lineWidth: 0.75))
                }

                if revealed {
                    Text(solution)
                        .font(.subheadline)
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.92))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(14)
                        .background(tint.opacity(0.09), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(tint.opacity(0.28), lineWidth: 0.8))
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                } else {
                    Button {
                        withAnimation(reduced ? nil : .spring(response: 0.30, dampingFraction: 0.85)) {
                            revealed = true
                        }
                    } label: {
                        Label("Reveal Solution", systemImage: "eye")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(OrbitPalette.oledBlack)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(tint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                Button(action: onDismiss) {
                    Text("Back to Puzzle")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.75))
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            .background(OrbitPalette.obsidian.opacity(0.97), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(tint.opacity(0.32), lineWidth: 1))
            .shadow(color: tint.opacity(0.18), radius: 24)
            .padding(.horizontal, 26)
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
