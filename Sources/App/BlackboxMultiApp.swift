import SwiftUI

@main
struct BlackboxMultiApp: App {
    @State private var engine = PuzzleEngine()

    var body: some Scene {
        WindowGroup {
            RootView(engine: engine)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
        }
    }
}
