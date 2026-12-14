import SwiftUI

@main
struct BlackboxMultiApp: App {
    @State private var engine = PuzzleEngine()

    var body: some Scene {
        WindowGroup {
            RootView(engine: engine)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        }
    }
}
