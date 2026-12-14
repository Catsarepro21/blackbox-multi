import SwiftUI

struct RootView: View {
    let engine: PuzzleEngine

    #if DEBUG
    @State private var showDebugHarness = false
    #endif

    private var routeKey: String {
        if let puzzle = engine.activePuzzle {
            return "puzzle:\(puzzle.id)"
        }
        if engine.connectionState == .connected || engine.isSimulatorOverrideEnabled {
            return "grid"
        }
        return "pairing"
    }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            if let puzzle = engine.activePuzzle {
                PuzzleCanvasView(engine: engine, puzzle: puzzle)
                    .transition(.opacity)
            } else if engine.connectionState == .connected || engine.isSimulatorOverrideEnabled {
                GridView(engine: engine)
                    .transition(.opacity)
            } else {
                PairingView(engine: engine)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: routeKey)
        .onAppear {
            engine.startPairing()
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
