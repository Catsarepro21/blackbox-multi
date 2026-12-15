import SwiftUI

struct RootView: View {
    let engine: PuzzleEngine

    @State private var showPairingOverlay = false

    #if DEBUG
    @State private var showDebugHarness = false
    #endif

    private var routeKey: String {
        if let puzzle = engine.activePuzzle {
            return "puzzle:\(puzzle.id)"
        }
        if showPairingOverlay {
            return "pairing"
        }
        return "grid"
    }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            if let puzzle = engine.activePuzzle {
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
        .animation(.easeInOut(duration: 0.4), value: routeKey)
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
