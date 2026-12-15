import SwiftUI

struct RootView: View {
    let engine: PuzzleEngine

    @Environment(\.colorScheme) private var colorScheme
    @State private var showPairingOverlay = false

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
        if showPairingOverlay {
            return "pairing"
        }
        return "grid"
    }

    var body: some View {
        let theme = SwissTheme(colorScheme: colorScheme)

        ZStack {
            theme.background
                .ignoresSafeArea()

            if !engine.isOnboarded {
                OnboardingView(engine: engine)
                    .transition(.opacity)
            } else if let puzzle = engine.activePuzzle {
                PuzzleCanvasView(engine: engine, puzzle: puzzle)
                    .transition(.opacity)
            } else if showPairingOverlay {
                PairingView(engine: engine) {
                    showPairingOverlay = false
                }
                .transition(.opacity)
            } else {
                GridView(engine: engine) {
                    showPairingOverlay = true
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: routeKey)
        .onAppear {
            engine.startPairing()
        }
        .onChange(of: engine.connectionState) { _, newState in
            if newState == .connected {
                showPairingOverlay = false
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
