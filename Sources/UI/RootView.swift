import SwiftUI

struct RootView: View {
    let engine: PuzzleEngine

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase

    #if DEBUG
    @State private var showDebugHarness = false
    #endif

    private var routeKey: String {
        if !engine.isOnboarded {
            return "onboarding"
        }
        if let puzzle = engine.activePuzzle {
            return "puzzle:\(puzzle.id)"
        }
        return "grid"
    }

    var body: some View {

        ZStack {
            Orbit.void
                .ignoresSafeArea()

            if !engine.isOnboarded {
                OnboardingView(engine: engine).environment(\.colorScheme, .dark)
                    .transition(.opacity)
            } else if let puzzle = engine.activePuzzle {
                LevelScreen(engine: engine, puzzle: puzzle).id(puzzle.id)
                    .transition(.opacity)
            } else {
                GridView(engine: engine)
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.23), value: routeKey)
        .onChange(of: scenePhase) { _, phase in
            if engine.activePuzzle is SettingsPuzzle {
                engine.suspendSettings(phase != .active)
            } else if phase == .background, engine.isOnboarded {
                engine.stopPairing()
            }
        }
        #if DEBUG
        .modifier(ThreeFingerSwipeDownModifier {
            showDebugHarness = true
        })
        .sheet(isPresented: $showDebugHarness) {
            SimulatorHarnessView(engine: engine, isPresented: $showDebugHarness)
        }
        #endif
    }
}
