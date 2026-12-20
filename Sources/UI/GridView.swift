import SwiftUI
import UIKit

enum Orbit {
    static let void = Color(red: 0.026, green: 0.032, blue: 0.054)
    static let hues = [
        Color(red: 0.38, green: 0.86, blue: 0.99),
        Color(red: 0.99, green: 0.59, blue: 0.43),
        Color(red: 0.68, green: 0.58, blue: 1),
        Color(red: 0.43, green: 0.92, blue: 0.72),
        Color(red: 1, green: 0.77, blue: 0.35),
        Color(red: 1, green: 0.48, blue: 0.64)
    ]
    // Each group introduces one input before combining it with others.
    static let soloOrder = [
        "incline", "port", "keystone",
        "sundial", "blackout", "solo-contrast",
        "switch-phase", "switch-hush", "switch-horizon",
        "pendulum", "coin-flip", "gravity-well",
        "eclipse", "solo-stillness", "heartbeat",
        "dimmer-sweep", "volume-ladder", "switch-twilight",
        "switch-reserve", "reserve", "power-cycle",
        "shutter", "kinetic-jolt", "covert-ops",
        "switch-scale", "whisper-shout", "echo-clap",
        "compass-rose", "horizon-spin", "metronome",
        "solo-polarity", "north-star", "flux-sweep",
        "anchor", "staircase", "morse-dash"
    ]
    static let duoOrder = [
        "twins", "bookends", "waltz",
        "right-angle", "mirror", "see-saw",
        "light-wave", "crossfade", "volume-chorus",
        "domino", "flip-flop", "passing-baton",
        "sync-pulse", "counter-spin", "shutter-duo",
        "power-handoff", "night-watch", "equivalent-exchange",
        "duet-echo", "crescendo", "blind-and-loud",
        "silent-march", "prism-lock", "equilibrium",
        "relay", "elevator", "magnetic-bridge",
        "tether", "accord", "orbit"
    ]
    private static func sortedLevels(_ list: [any CoopPuzzle], _ order: [String]) -> [any CoopPuzzle] {
        let ids = Set(order)
        return order.compactMap(PuzzleRegistry.puzzle(for:)) + list.filter { !ids.contains($0.id) }
    }
    private static let solo = sortedLevels(PuzzleRegistry.soloPuzzles, soloOrder)
    private static let together = sortedLevels(PuzzleRegistry.coopPuzzles, duoOrder)
    static func levels(_ duo: Bool) -> [any CoopPuzzle] { duo ? together : solo }
    static func tint(_ puzzle: any CoopPuzzle) -> Color {
        let duo = puzzle.mode == .coop
        let i = levels(duo).firstIndex { $0.id == puzzle.id } ?? 0
        return hues[(i / 3 + (duo ? 2 : 0)) % hues.count]
    }
    static func icon(_ puzzle: any CoopPuzzle) -> String {
        if let s = puzzle as? SettingsPuzzle { return s.symbols[0] }
        let symbol = ["incline":"angle", "port":"rotate.left", "see-saw":"scalemass",
                "equilibrium":"gyroscope", "tether":"antenna.radiowaves.left.and.right",
                "right-angle":"triangle", "solo-polarity":"waveform.path.ecg"][puzzle.id] ?? puzzle.glyph
        return UIImage(systemName: symbol) != nil ? symbol : "circle.dotted"
    }
}

struct Starfield: View {
    var body: some View {
        Canvas { context, size in
            for i in 1...130 {
                let x = CGFloat((i * 317 + i * i * 17) % 991) / 991 * size.width
                let y = CGFloat((i * 137 + i * i * 23) % 997) / 997 * size.height
                let d: CGFloat = i % 11 == 0 ? 2 : 1
                context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)),
                             with: .color(.white.opacity(i % 11 == 0 ? 0.24 : 0.12)))
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}

struct GridView: View {
    let engine: PuzzleEngine
    private var duo: Bool { engine.exploringTogether }
    @State private var notice: String?
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var linked: Bool { engine.connectionState == .connected }
    private var levels: [any CoopPuzzle] { Orbit.levels(duo) }

    // Alternate the constellation direction every six puzzles.
    static func point(_ i: Int, width: CGFloat, height: CGFloat) -> CGPoint {
        let coordinates: [(CGFloat, CGFloat)] = [
            (0.16, 0.32), (0.40, 0.16), (0.38, 0.54),
            (0.65, 0.48), (0.84, 0.71), (0.57, 0.86)
        ]
        let p = coordinates[i % 6]
        let band = i / 6
        return CGPoint(x: (band % 2 == 0 ? p.0 : 1 - p.0) * width,
                       y: (CGFloat(band) + p.1) * height)
    }

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width, 460)
            let rows = max(1, (levels.count + 5) / 6)
            let height = max(192, min(290, (geo.size.height - 100) / CGFloat(rows)))
            VStack(spacing: 0) {
                ScrollView(.vertical, showsIndicators: false) {
                    sky(width, height)
                        .opacity(duo && !linked && !engine.isSimulatorOverrideEnabled ? 0.48 : 1)
                        .animation(reduced ? nil : .easeOut(duration: 0.7), value: linked)
                        .frame(width: width, height: height * CGFloat(rows))
                        .padding(.vertical, 10)
                }
                .id(duo)
                .frame(maxWidth: .infinity)
                .scrollBounceBehavior(.basedOnSize)
                .mask(LinearGradient(colors: [.clear, .black, .black, .clear], startPoint: .top, endPoint: .bottom)
                    .overlay(Rectangle().padding(.vertical, 12)))
                controls.padding(.vertical, 10)
            }
        }
        .background(Starfield().ignoresSafeArea())
        .foregroundStyle(.white)
        .sensoryFeedback(.success, trigger: linked) { _, connected in connected }
        .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") { notice = nil }
        }
    }

    private func sky(_ width: CGFloat, _ height: CGFloat) -> some View {
        let items = levels
        let points = items.indices.map { Self.point($0, width: width, height: height) }
        return ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                for i in items.indices {
                    let ink = Orbit.tint(items[i])
                    let p = points[i]
                    if i % 3 == 1 {
                        let r = CGRect(x: p.x - 128, y: p.y - 128, width: 256, height: 256)
                        context.fill(Path(ellipseIn: r), with: .radialGradient(
                            Gradient(colors: [ink.opacity(0.10), .clear]), center: p, startRadius: 0, endRadius: 128))
                    }
                    if i > 0 {
                        var path = Path()
                        path.move(to: points[i - 1])
                        path.addLine(to: p)
                        let bridge = i % 3 == 0
                        context.stroke(path, with: .color(bridge ? .white.opacity(0.19) : ink.opacity(0.38)),
                                       style: StrokeStyle(lineWidth: 1, dash: bridge ? [2, 6] : []))
                    }
                    if i % 3 == 2 {
                        var arc = Path()
                        arc.move(to: points[i - 2])
                        arc.addLine(to: p)
                        context.stroke(arc, with: .color(ink.opacity(0.23)), lineWidth: 1)
                    }
                }
            }.accessibilityHidden(true)
            ForEach(items.indices, id: \.self) { i in
                star(items[i], major: i % 3 == 1).position(points[i])
            }
        }
    }

    private func star(_ level: any CoopPuzzle, major: Bool) -> some View {
        let ink = Orbit.tint(level)
        let done = engine.solvedIDs.contains(level.id)
        let size: CGFloat = major ? 52 : 42
        return Button {
            if duo && !linked && !engine.isSimulatorOverrideEnabled {
                engine.triggerLockedFeedback()
                if engine.connectionState == .idle { engine.exploreTogether() }
            } else if !engine.canPlay(level) {
                notice = "Both phones need Ultra Wideband."
            } else { engine.chooseStar(level.id) }
        } label: {
            ZStack {
                if major || done {
                    Circle().stroke(ink.opacity(done ? 0.52 : 0.24), lineWidth: 1)
                        .frame(width: size + 10, height: size + 10)
                }
                Circle().fill(Orbit.void).frame(width: size, height: size)
                Circle().fill(ink.opacity(done ? 1 : 0.075)).frame(width: size, height: size)
                    .overlay(Circle().stroke(ink, lineWidth: major ? 1.8 : 1.3))
                Image(systemName: Orbit.icon(level))
                    .font(.system(size: major ? 20 : 16, weight: .medium))
                    .foregroundStyle(done ? Orbit.void : ink)
                if done {
                    Image(systemName: "checkmark.circle.fill").font(.caption)
                        .foregroundStyle(.white, Orbit.void).offset(x: size * 0.37, y: -size * 0.37)
                }
            }.frame(width: 56, height: 56).contentShape(Circle())
        }.buttonStyle(.plain)
        .accessibilityLabel(level.levelTitle).accessibilityValue(done ? "Solved" : "Unsolved")
    }

    private var controls: some View {
        HStack(spacing: 5) {
            ForEach([false, true], id: \.self) { mode in
                Button {
                    withAnimation(reduced ? nil : .easeInOut(duration: 0.24)) {
                        if mode { engine.exploreTogether() }
                        else if duo { engine.stopPairing() }
                    }
                } label: {
                    Image(systemName: mode ? "person.2.fill" : "person.fill")
                        .foregroundStyle(duo == mode ? Orbit.void : Color.white.opacity(0.6))
                        .frame(width: 60, height: 44)
                        .background(duo == mode ? Color.white : .clear, in: Capsule())
                }.accessibilityLabel(mode ? "Together" : "Solo")
                    .accessibilityAddTraits(duo == mode ? .isSelected : [])
            }
            if duo { LinkOrbit(state: engine.connectionState) }
            if !duo { OrbitUpdates() }
        }.padding(5).background(.white.opacity(0.085), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.10)))
    }
}
