import SwiftUI

struct RootView: View {
    let engine: PuzzleEngine

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var transition = OrbitTransitionCoordinator()
    @State private var showLaunchOverlay = true

    #if DEBUG && targetEnvironment(simulator)
    @State private var showDebugHarness = false
    #endif

    @GestureState(resetTransaction: Transaction(animation: .spring(response: 0.32, dampingFraction: 0.84)))
    private var pull: CGFloat = 0
    @GestureState(resetTransaction: Transaction(animation: .spring(response: 0.32, dampingFraction: 0.84)))
    private var pinch: CGFloat = 0

    private var preview: CGFloat { reduceMotion ? 0 : OrbitExit.preview(max(pull, pinch)) }

    private var routeKey: String {
        if !engine.isOnboarded {
            return "onboarding"
        }
        if let puzzle = engine.activePuzzle {
            return "puzzle:\(puzzle.id)"
        }
        return "grid"
    }

    private var anchorUnitPoint: UnitPoint {
        UnitPoint(x: transition.activeAnchorUnit.x, y: transition.activeAnchorUnit.y)
    }

    var body: some View {
        ZStack {
            Orbit.void
                .ignoresSafeArea()

            if !engine.isOnboarded {
                OnboardingView(engine: engine)
                    .environment(\.colorScheme, .dark)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.04)))
            } else {
                // Keep the 2D constellation universe alive underneath so star-to-world transitions
                // expand and contract continuously without reloading or losing camera continuity.
                GridView(engine: engine, transition: transition)
                    .scaleEffect(engine.activePuzzle == nil ? 1.0 : (reduceMotion ? 1.0 : 1.08 - preview * 0.14), anchor: anchorUnitPoint)
                    .opacity(engine.activePuzzle == nil ? 1.0 : Double(min(1, preview * 2.8)))
                    .allowsHitTesting(engine.activePuzzle == nil)
                    .accessibilityHidden(engine.activePuzzle != nil)

                if let puzzle = engine.activePuzzle {
                    LevelScreen(engine: engine, puzzle: puzzle, transition: transition)
                        .id(puzzle.id)
                        .transition(StarFlight(anchor: anchorUnitPoint, accent: Orbit.tint(puzzle),
                                               preview: preview, reduced: reduceMotion))
                        .zIndex(2)
                        .simultaneousGesture(MagnifyGesture()
                            .updating($pinch) { value, state, _ in
                                guard puzzle.id != "umbra" else { return }
                                state = OrbitExit.pinch(value.magnification)
                            }
                            .onEnded { value in
                                if puzzle.id != "umbra" && value.magnification < 0.72 && engine.activePuzzleID == puzzle.id { engine.exitPuzzle() }
                            })
                        .simultaneousGesture(DragGesture(minimumDistance: 12, coordinateSpace: .global)
                            .updating($pull) { value, state, _ in
                                guard !(puzzle is OutsidePuzzle), (puzzle as? NovaPuzzle)?.handsOn != true else { return }
                                state = OrbitExit.pull(startX: value.startLocation.x, translation: value.translation)
                            }
                            .onEnded { value in
                                guard !(puzzle is OutsidePuzzle), (puzzle as? NovaPuzzle)?.handsOn != true else { return }
                                if OrbitExit.pull(startX: value.startLocation.x, translation: value.translation) > 1,
                                   engine.activePuzzleID == puzzle.id { engine.exitPuzzle() }
                            })
                }
            }

            if showLaunchOverlay && !reduceMotion {
                LaunchOverlayView {
                    showLaunchOverlay = false
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(
            reduceMotion
                ? .easeInOut(duration: 0.20)
                : (engine.activePuzzleID == nil
                   ? .timingCurve(0.32, 0, 0.22, 1, duration: 0.46)
                   : .spring(response: 0.52, dampingFraction: 0.94)),
            value: routeKey
        )
        .onChange(of: engine.activePuzzleID) { oldID, newID in
            if newID != nil {
                transition.finishEntering()
            } else if let oldID {
                transition.markReturning(from: oldID, solved: engine.solvedIDs.contains(oldID))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if let outside = engine.activePuzzle as? OutsidePuzzle, outside.mode == .solo {
                engine.outsideScene(phase)
            } else if engine.activePuzzle is MetaPuzzle {
                engine.metaPhase(phase)
            } else if engine.activePuzzle is SettingsPuzzle {
                engine.suspendSettings(phase != .active)
            } else if phase == .background, engine.isOnboarded {
                engine.stopPairing()
            }
        }
        #if DEBUG && targetEnvironment(simulator)
        .modifier(ThreeFingerSwipeDownModifier {
            if engine.activePuzzleID != nil { showDebugHarness = true }
        })
        .sheet(isPresented: $showDebugHarness) {
            SimulatorHarnessView(engine: engine, isPresented: $showDebugHarness)
        }
        #endif
    }
}

/// Subtle 0.65s launch transition matching the Orbit LaunchMark on true OLED black.
private struct LaunchOverlayView: View {
    let onComplete: () -> Void
    @State private var expand = false

    var body: some View {
        ZStack {
            OrbitPalette.oledBlack.ignoresSafeArea()
            Canvas { context, size in
                let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let baseR: CGFloat = min(size.width, size.height) * 0.16
                let scale: CGFloat = expand ? 1.35 : 1.0
                let alpha: Double = expand ? 0.0 : 1.0

                OrbitDraw.astrolabeRing(&context, center: c, radius: baseR * 1.15 * scale, color: OrbitPalette.starlight.opacity(0.14 * alpha), lineWidth: 0.8)
                for (tilt, col) in [(-0.48, OrbitPalette.celestialCyan), (0.58, OrbitPalette.solarAmber)] {
                    var layer = context
                    layer.translateBy(x: c.x, y: c.y)
                    layer.rotate(by: .radians(tilt))
                    let rx = baseR * 1.05 * scale
                    let ry = baseR * 0.42 * scale
                    OrbitDraw.luminousStroke(&layer, path: Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)),
                                             color: col.opacity(0.85 * alpha), lineWidth: 1.5, glowOpacity: 0.22 * alpha)
                }
                OrbitDraw.celestialBody(&context, center: c, radius: 9 * scale, color: OrbitPalette.celestialCyan.opacity(alpha), bloomScale: 2.6, bloomIntensity: 0.30 * alpha)
            }
        }
        .allowsHitTesting(false)
        .task {
            try? await Task.sleep(for: .milliseconds(220))
            withAnimation(.easeInOut(duration: 0.48)) {
                expand = true
            }
            try? await Task.sleep(for: .milliseconds(480))
            onComplete()
        }
    }
}
