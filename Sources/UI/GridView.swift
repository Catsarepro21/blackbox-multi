import SwiftUI

struct GridView: View {
    let engine: PuzzleEngine
    let pair: () -> Void
    @AppStorage("atlas.duo") private var duo = false
    @Environment(\.colorScheme) private var scheme
    @Environment(\.dynamicTypeSize) private var typeSize
    private var theme: SwissTheme { SwissTheme(colorScheme: scheme) }
    private var linked: Bool { engine.connectionState == .connected }
    private var puzzles: [any CoopPuzzle] {
        let list = duo ? PuzzleRegistry.coopPuzzles : PuzzleRegistry.soloPuzzles
        return Array(list.dropFirst(3)) + Array(list.prefix(3))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Label("FIELD ATLAS", systemImage: "viewfinder")
                        .font(.caption.monospaced().bold()).tracking(2)
                    Spacer()
                    Button { if linked { engine.stopPairing() } else { pair() } } label: {
                        Label(linked ? "Disconnect" : "Pair", systemImage: linked ? "link" : "person.2")
                            .font(.subheadline.bold()).padding(.horizontal, 14).frame(minHeight: 44)
                            .background(theme.ink, in: Capsule()).foregroundStyle(theme.background)
                    }
                }
                let count = puzzles.filter { engine.solvedIDs.contains($0.id) }.count
                HStack(alignment: .lastTextBaseline) {
                    Text(duo ? "Together" : "Solo").font(.largeTitle.bold())
                    Spacer()
                    Text("\(count) / \(puzzles.count)").font(.headline.monospacedDigit())
                        .accessibilityLabel("\(count) of \(puzzles.count) solved")
                }
                HStack(spacing: 2) {
                    ForEach(puzzles, id: \.id) { level in
                        Capsule().fill(engine.solvedIDs.contains(level.id) ? theme.ink : theme.hairline).frame(height: 5)
                    }
                }
                Picker("Players", selection: $duo) {
                    Text("One player").tag(false)
                    Text("Two players").tag(true)
                }.pickerStyle(.segmented)
                if linked {
                    Text(!duo ? "Starting solo disconnects your partner." :
                            (engine.isHost ? "You’re A. Choose a level for both phones." : "You’re B. Waiting for A to choose a level."))
                        .font(.subheadline)
                } else if duo {
                    Button("Pair two iPhones to play together  →", action: pair).font(.headline)
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: typeSize.isAccessibilitySize ? 260 : 145), spacing: 12)], spacing: 12) {
                    ForEach(Array(puzzles.enumerated()), id: \.offset) { index, level in
                        tile(level, index: index)
                    }
                }
            }.padding(20)
        }
        .foregroundStyle(theme.ink)
        .onAppear { if linked { duo = true } }
    }

    private func tile(_ level: any CoopPuzzle, index: Int) -> some View {
        let solved = engine.solvedIDs.contains(level.id)
        let locked = !engine.canPlay(level)
        let color = SwissTheme.accent(for: level.id, fallback: level.accentColor)
        let unavailable = level.requiredCapabilities.requiresUWB && linked && locked
        return Button {
            if !linked && duo && !engine.isSimulatorOverrideEnabled { pair() }
            else if locked || (duo && !engine.isHost && !engine.isSimulatorOverrideEnabled) { engine.triggerLockedFeedback() }
            else { engine.enterPuzzle(level.id) }
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(String(format: "%02d", index + 1)).font(.caption.monospacedDigit().bold())
                    if level.stageCount > 1 {
                        Text("×\(level.stageCount)")
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(theme.mutedInk)
                    }
                    Spacer()
                    if solved { Image(systemName: "checkmark.circle.fill") }
                    else if locked { Image(systemName: "lock") }
                }
                Image(systemName: level.glyph).font(.system(size: 30, weight: .medium))
                    .foregroundStyle(scheme == .dark ? theme.ink : color).frame(height: 42)
                Text(level.levelTitle).font(.headline).multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .bottomLeading)
                if unavailable { Text("Both phones need UWB").font(.caption) }
            }
            .padding(16)
            .background(solved ? color.opacity(0.16) : theme.ink.opacity(0.045), in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(theme.hairline))
        }
        .buttonStyle(.plain)
        .accessibilityValue(solved ? "Solved" : (locked ? "Locked" : "Unsolved"))
    }
}
