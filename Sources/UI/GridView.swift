import SwiftUI
import UIKit

enum Orbit {
    static let void = OrbitPalette.oledBlack
    static let hues = OrbitPalette.ordered

    // Curated Blackbox-style wonder curve: immediate tactile & motion wins first,
    // then iOS controls, sound/power, and clever fourth-wall meta puzzles later.
    static let soloOrder = [
        "keyhole", "plumb-triad", "three-voices",
        "solstice", "four-winds", "thermal-lift",
        "hush-and-roar", "pendulum", "firefly",
        "covert-ops", "kinetic-jolt", "hourglass",
        "umbra", "counterclock", "solo-stillness",
        "switch-phase", "coin-flip", "buried-light",
        "kite", "seesaw-key", "heartbeat",
        "pinhole", "split-eclipse", "sundial",
        "paper-plane", "port", "gravity-well",
        "incline", "keystone", "blackout",
        "solo-contrast", "dormancy", "dispatch",
        "looking-glass", "negative", "spectrum",
        "afterimage", "switch-hush", "switch-horizon",
        "rudder", "return-path", "sunprint",
        "eclipse", "exposure", "dimmer-sweep",
        "volume-ladder", "switch-twilight", "fold",
        "lantern", "switch-reserve", "reserve",
        "power-cycle", "shutter", "breath",
        "ventriloquist", "thunderhead", "switch-scale",
        "whisper-shout", "echo-clap", "ratchet",
        "silhouette", "compass-rose", "horizon-spin",
        "metronome", "solo-polarity", "north-star",
        "flux-sweep", "umbilical", "snowglobe",
        "anchor", "staircase", "morse-dash",
        "breathing-room", "lost-property", "silk-road",
        "level-spirit", "pendulum-arc", "freefall-catch",
        "twilight-dial", "power-triad", "decibel-ladder",
        "blink-code", "shadow-hold", "lodestone",
        "shutter-trio", "hide-and-seek", "silent-eclipse",
        "elevator-shaft", "heartbeat-tap", "north-pole"
    ]

    static let duoOrder = [
        "pass-the-light", "opposite-worlds", "ghost-flip",
        "twins", "bookends", "waltz",
        "right-angle", "mirror", "see-saw",
        "drawbridge", "scissors", "dock",
        "telegraph", "conductor", "flashbulb",
        "light-wave", "crossfade", "volume-chorus",
        "domino", "flip-flop", "passing-baton",
        "sync-pulse", "counter-spin", "shutter-duo",
        "transducer", "parallax", "darkroom",
        "power-handoff", "night-watch", "equivalent-exchange",
        "duet-echo", "crescendo", "blind-and-loud",
        "silent-march", "prism-lock", "equilibrium",
        "capacitor", "earthquake", "umbrellas",
        "relay", "elevator", "magnetic-bridge",
        "tether", "accord", "orbit",
        "mirror-tilt", "brightness-seesaw", "duet-whisper",
        "power-relay", "back-to-back", "blind-volume"
    ]

    private static func sortedLevels(_ list: [any CoopPuzzle], _ order: [String]) -> [any CoopPuzzle] {
        let ids = Set(order)
        return order.compactMap(PuzzleRegistry.puzzle(for:)) + list.filter { !ids.contains($0.id) }
    }

    private static let solo = sortedLevels(PuzzleRegistry.soloPuzzles, soloOrder)
    private static let together = sortedLevels(PuzzleRegistry.coopPuzzles, duoOrder)

    static func levels(_ duo: Bool) -> [any CoopPuzzle] { duo ? together : solo }

    struct Sky: Sendable {
        let levels: [any CoopPuzzle]
        let graph: ConstellationLayout.MapGraph
        let byID: [String: any CoopPuzzle]
        let tints: [String: Color]

        init(_ items: [any CoopPuzzle], duo: Bool) {
            levels = items
            let layout = ConstellationLayout.buildGraph(for: items.map(\.id), duo: duo)
            graph = layout
            byID = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
            tints = Dictionary(uniqueKeysWithValues: layout.nodes.map { ($0.id, $0.accent) })
        }
    }

    private static let soloMap = Sky(solo, duo: false)
    private static let sharedMap = Sky(together, duo: true)

    static func layout(_ duo: Bool) -> Sky { duo ? sharedMap : soloMap }

    static func tint(_ puzzle: any CoopPuzzle) -> Color {
        let duo = puzzle.mode == .coop
        return layout(duo).tints[puzzle.id] ?? hues[0]
    }

    static func icon(_ puzzle: any CoopPuzzle) -> String {
        if let s = puzzle as? SettingsPuzzle { return s.symbols[0] }
        let symbol = ["incline": "angle", "port": "rotate.left", "see-saw": "scalemass",
                      "equilibrium": "gyroscope", "tether": "antenna.radiowaves.left.and.right",
                      "right-angle": "triangle", "solo-polarity": "waveform.path.ecg"][puzzle.id] ?? puzzle.glyph
        return UIImage(systemName: symbol) != nil ? symbol : "circle.dotted"
    }
}

/// Backward-compatible alias backed by the optimized 3-layer parallax `OrbitStarfield`.
struct Starfield: View {
    var body: some View {
        OrbitStarfield()
    }
}

/// Freely explorable 2D spatial constellation universe with inertial panning,
/// gesture-centered pinch-to-zoom, soft elastic boundaries, viewport culling,
/// hidden high-completion astronomical geometry, and seamless star-to-world transitions.
struct GridView: View {
    let engine: PuzzleEngine
    var transition: OrbitTransitionCoordinator? = nil
    var initialZoom: CGFloat? = nil
    var initialCameraWorld: CGPoint? = nil
    var overrideSolvedRatio: Double? = nil

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage("orbit.cam.solo.x") private var savedSoloX: Double = 0
    @AppStorage("orbit.cam.solo.y") private var savedSoloY: Double = 0
    @AppStorage("orbit.cam.solo.zoom") private var savedSoloZoom: Double = 0.72
    @AppStorage("orbit.cam.duo.x") private var savedDuoX: Double = 0
    @AppStorage("orbit.cam.duo.y") private var savedDuoY: Double = 0
    @AppStorage("orbit.cam.duo.zoom") private var savedDuoZoom: Double = 0.72

    @State private var cameraWorld: CGPoint = .zero
    @State private var zoom: CGFloat = 0.72
    @State private var velocity: CGSize = .zero
    @State private var notice: String?
    @State private var landingID: String?
    @State private var pendingReveal: Int?
    @State private var inertiaTask: Task<Void, Never>? = nil
    @State private var didRestoreCamera = false
    @State private var observatory = false
    @AppStorage("orbit.haptics") private var haptics = true

    private var duo: Bool { engine.exploringTogether }
    private var linked: Bool { engine.connectionState == .connected }
    private var levels: [any CoopPuzzle] { Orbit.levels(duo) }
    private var minZoom: CGFloat { 0.40 }
    private var maxZoom: CGFloat { 1.90 }

    /// Preserved static layout helper for backward compatibility with `OrbitTests.testMapCoverageAndTapSpacing`.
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

    @State private var frames = MapFrames()

    private var journey: OrbitProgress {
        let items = levels
        let offline = duo && !linked && !engine.isSimulatorOverrideEnabled
        let missing = offline ? Set<String>() : Set(items.filter { !engine.canPlay($0) }.map(\.id))
        return OrbitProgress(ids: items.map(\.id), solvedIDs: engine.solvedIDs, unavailable: missing,
                             minimumOpen: engine.unlockedFloor(duo: duo))
    }

    private var trace: SkyMemory.Trace? {
        guard !duo, engine.activePuzzleID == nil else { return nil }
        return engine.skyMemory.trace
    }

    @ViewBuilder private func traceButton(_ mark: SkyMemory.Trace, graph: ConstellationLayout.MapGraph) -> some View {
        if let star = graph.nodes.first(where: { $0.id == mark.star }),
           let level = Orbit.layout(false).byID[mark.star] {
            Button {
                stopInertia()
                travel(star.position,toZoom:zoom)
            } label: {
                HStack(spacing:9) {
                    Image(systemName:mark.symbol)
                    if mark.returnReady { Image(systemName:"arrow.turn.up.left") }
                    Canvas { ctx,size in
                        OrbitGlyph.draw(for:mark.star,in:&ctx,center:CGPoint(x:12,y:12),radius:10,color:star.accent)
                    }.frame(width:24,height:24)
                }
                .font(.system(size:16,weight:.medium))
                .foregroundStyle(mark.returnReady ? OrbitPalette.solarAmber : star.accent)
                .padding(.horizontal,14).frame(height:44)
                .background(.black.opacity(0.92),in:Capsule())
                .overlay(Capsule().stroke(star.accent.opacity(mark.returnReady ? 0.9 : 0.42)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Locate " + level.levelTitle)
        }
    }

    @ViewBuilder
    private func mapControls(_ path: OrbitProgress, _ graph: ConstellationLayout.MapGraph,
                             _ viewport: CGSize, _ bottom: CGFloat) -> some View {
        VStack {
            HStack(spacing: 8) {
                Button {
                    stopInertia()
                    engine.skyMemory.observatory = true
                    observatory = true
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(duo ? OrbitPalette.lunarViolet : OrbitPalette.celestialCyan)
                            .frame(width: 6, height: 6)
                            .shadow(color: (duo ? OrbitPalette.lunarViolet : OrbitPalette.celestialCyan).opacity(0.8), radius: 3)
                        Text("\(path.count)/\(levels.count)")
                            .font(.caption2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(OrbitPalette.starlight.opacity(0.85))
                        if engine.solveStreak >= 2 {
                            HStack(spacing: 2) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 9))
                                Text("\(engine.solveStreak)")
                                    .font(.caption2.monospacedDigit().weight(.bold))
                            }
                            .foregroundStyle(OrbitPalette.solarAmber)
                        }
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(.black.opacity(0.84), in: Capsule())
                    .overlay(Capsule().stroke(OrbitPalette.starlight.opacity(0.14), lineWidth: 0.75))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(path.count) of \(levels.count) stars solved")

                Spacer(minLength: 4)

                OrbitTrail(progress: path, duo: duo, highlighted:pendingReveal) {
                    if trace?.star == "north-star", let index = graph.nodes.firstIndex(where: { $0.id == "north-star" }) {
                        engine.skyMemory.followed = true
                        focus(index,in:graph)
                    } else {
                        pendingReveal = nil
                        focus(path.next ?? 0, in: graph)
                    }
                }
                .layoutPriority(1)
                .overlay {
                    if trace?.star == "north-star" && !engine.skyMemory.followed {
                        Capsule().stroke(OrbitPalette.solarAmber).frame(height:27).allowsHitTesting(false)
                    }
                }

                Spacer(minLength: 4)

                Button {
                    stopInertia()
                    engine.skyMemory.observatory = true
                    observatory = true
                } label: {
                    Image(systemName: engine.zenithComplete && trace?.star != "silhouette" ? "crown.fill" : "circle.hexagongrid")
                        .font(.system(size: 19))
                        .foregroundStyle(engine.canOpenZenith ? OrbitPalette.solarAmber : OrbitPalette.starlight.opacity(0.8))
                        .frame(width: 44, height: 44)
                        .background(.black.opacity(0.84), in: Circle())
                        .overlay(Circle().stroke(OrbitPalette.starlight.opacity(0.14), lineWidth: 0.75))
                }
                .overlay {
                    if trace?.star == "silhouette" && !engine.skyMemory.observatory {
                        Circle().stroke(OrbitPalette.solarAmber).allowsHitTesting(false)
                    }
                }
                .accessibilityLabel("Progress, Zenith and settings")
            }
            .padding(.horizontal, 12)
            Spacer()
        }

        // Minimalist floating bottom control capsule
        VStack(spacing: 10) {
            Spacer()
            if let trace {
                traceButton(trace,graph:graph)
            } else if engine.welcomeStar && !duo {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(OrbitPalette.solarAmber)
                    Text("Tap the glowing star · Pinch to zoom · ? for clues")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.9))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Button {
                        withAnimation(reduced ? nil : .easeOut(duration: 0.2)) {
                            engine.welcomeStar = false
                        }
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(OrbitPalette.dimStarlight)
                            .frame(width: 24, height: 24)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss tip")
                }
                .padding(.leading, 14)
                .padding(.trailing, 8)
                .padding(.vertical, 8)
                .background(.black.opacity(0.86), in: Capsule())
                .overlay(Capsule().stroke(OrbitPalette.solarAmber.opacity(0.32), lineWidth: 0.85))
                .padding(.horizontal, 16)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
            controls(viewport: viewport, graph: graph)
                .padding(.bottom, max(14, bottom > 0 ? 6 : 16))
        }
    }

    private func catchPlane(_ flight: PaperFlight) {
        stopInertia()
        guard let star = Orbit.layout(false).graph.nodes.first(where: { $0.id == "paper-plane" }) else { return }
        cameraWorld = star.position
        persistCamera()
        engine.catchPlane(flight)
    }

    private func finishTravel(_ scale: CGFloat) {
        if !duo { engine.skyMemory.magnify(Double(scale)) }
        persistCamera()
    }

    private func focus(_ index: Int, in graph: ConstellationLayout.MapGraph) {
        guard graph.nodes.indices.contains(index) else { return }
        stopInertia()
        travel(graph.nodes[index].position, toZoom: 0.93)
    }

    private func travel(_ target: CGPoint, toZoom: CGFloat) {
        let start = cameraWorld
        let initial = zoom
        if reduced {
            cameraWorld = target
            zoom = toZoom
            finishTravel(toZoom)
            return
        }
        let began = CACurrentMediaTime()
        frames.start { now in
            let t = min(1, max(0, (now - began)/0.55))
            let eased = t*t*(3-2*t)
            cameraWorld = CGPoint(x:start.x+(target.x-start.x)*eased, y:start.y+(target.y-start.y)*eased)
            zoom = initial+(toZoom-initial)*eased
            if t >= 1 { finishTravel(toZoom) }
            return t < 1
        }
    }

    var body: some View {
        let path = journey
        let solvedRatio = OrbitDraw.clamp01(overrideSolvedRatio ?? Double(path.count) / Double(max(1, levels.count)))
        let layout = Orbit.layout(duo)
        let graph = layout.graph
        let levelByID = layout.byID

        GeometryReader { geo in
            let viewport = geo.size
            let effectiveZoom = max(minZoom * 0.85, min(maxZoom * 1.1, zoom))
            let isCoopDimmed = duo && !linked && !engine.isSimulatorOverrideEnabled

            ZStack {
                // 3-layer parallax starfield on true OLED black
                OrbitStarfield(
                    parallaxOffset: CGSize(width: -cameraWorld.x * effectiveZoom, height: -cameraWorld.y * effectiveZoom),
                    zoom: effectiveZoom,
                    tint: duo ? OrbitPalette.roseQuartz : OrbitPalette.celestialCyan
                )
                .ignoresSafeArea()

                // Spatial constellation sky canvas (culls offscreen nodes & filaments)
                TimelineView(.animation(
                    minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active, idle: true),
                    paused: observatory || engine.activePuzzleID != nil || OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced, stationary: !isCoopDimmed && transition?.recentlySolvedPuzzleID == nil && engine.partnerHoveredPuzzleID == nil && solvedRatio == 0)
                )) { clock in
                    let t = reduced ? 0.0 : clock.date.timeIntervalSinceReferenceDate
                    Canvas { context, size in
                        drawConstellationSky(
                            context: &context,
                            size: size,
                            graph: graph,
                            levelByID: levelByID,
                            time: t,
                            zoom: effectiveZoom,
                            path: path, solvedRatio: solvedRatio, isCoopDimmed: isCoopDimmed
                        )
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }

                if engine.welcomeStar && !duo, let star = graph.nodes.first(where: { $0.id == "pendulum" }) {
                    FirstStarBeacon()
                        .position(worldToScreen(star.position,viewport:viewport,zoom:effectiveZoom))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }

                if !reduced, let landingID, let star = graph.nodes.first(where: { $0.id == landingID }) {
                    LandingRing(accent: star.accent, solved: engine.solvedIDs.contains(landingID))
                        .position(worldToScreen(star.position, viewport: viewport, zoom: effectiveZoom))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .id(landingID)
                }

                // Interactive hit targets only for nodes visible in the viewport (culled)
                let visibleRect = visibleWorldRect(viewport: viewport, zoom: effectiveZoom, margin: 110)
                ForEach(graph.nodes) { node in
                    if visibleRect.contains(node.position), let level = levelByID[node.id] {
                        let screenPt = worldToScreen(node.position, viewport: viewport, zoom: effectiveZoom)
                        let repelledPt = repelledPosition(for: node, screenPt: screenPt, viewport: viewport, graph: graph, zoom: effectiveZoom)
                        let state = ConstellationLayout.nodeState(
                            for: level,
                            clusterIndex: node.clusterIndex,
                            solvedIDs: engine.solvedIDs,
                            canPlay: engine.canPlay(level),
                            isCoopLocked: isCoopDimmed,
                            progress: path
                        )
                        let hitSize = max(44, (node.isMajor ? 56 : 48) * min(1.25, max(0.78, effectiveZoom)))

                        Button {
                            handleStarTap(level: level, node: node, screenPoint: repelledPt, viewport: viewport)
                        } label: {
                            Color.clear
                                .frame(width: hitSize, height: hitSize)
                                .contentShape(Circle())
                        }
                        .buttonStyle(.plain)
                        .position(repelledPt)
                        .accessibilityLabel(level.levelTitle)
                        .accessibilityValue(accessibilityValue(for: state))
                    }
                }

                // Ambient multiplayer discovery aura when in Co-op mode and searching/connecting
                if duo && !linked && !engine.isSimulatorOverrideEnabled {
                    MultiplayerSkyAura(state: engine.connectionState)
                        .allowsHitTesting(false)
                }

                SkyTouch(start: {
                    stopInertia()
                    velocity = .zero
                }, move: { from, to, factor in
                    let next = max(minZoom, min(maxZoom, zoom * factor))
                    let center = SkyGeometry.camera(cameraWorld, viewport: viewport, from: from, to: to,
                                                    oldZoom: zoom, newZoom: next)
                    cameraWorld = hardClamp(center, bounds: graph.worldBounds)
                    zoom = next
                    if !duo { engine.skyMemory.magnify(next) }
                }, finish: { speed in
                    let scale = max(1, hypot(speed.x, speed.y) / 1350) * zoom
                    velocity = CGSize(width: -speed.x / scale, height: -speed.y / scale)
                    startInertiaAndElasticSettle(bounds: graph.worldBounds)
                }, tap: { point, count in
                    if !duo, let flight = engine.loosePlane,
                       flight.catches(point,in:viewport,at:ProcessInfo.processInfo.systemUptime,reduced:reduced) {
                        catchPlane(flight)
                        return
                    }
                    let positions = graph.nodes.map { node in
                        let pt = worldToScreen(node.position, viewport: viewport, zoom: zoom)
                        return repelledPosition(for: node, screenPt: pt, viewport: viewport, graph: graph, zoom: zoom)
                    }
                    if let i = SkyGeometry.nearest(point, stars: positions), let level = levelByID[graph.nodes[i].id] {
                        handleStarTap(level: level, node: graph.nodes[i], screenPoint: positions[i], viewport: viewport)
                    } else if count == 2 {
                        let next: CGFloat = zoom > 1.1 ? 0.72 : 1.45
                        let center = SkyGeometry.camera(cameraWorld, viewport: viewport, from: point, to: point,
                                                        oldZoom: zoom, newZoom: next)
                        withAnimation(reduced ? nil : .easeOut(duration: 0.2)) {
                            cameraWorld = hardClamp(center, bounds: graph.worldBounds)
                            zoom = next
                        }
                        persistCamera()
                    }
                })
                .accessibilityHidden(true)

                if !duo, let flight = engine.loosePlane, !observatory {
                    StrayPlane(flight:flight,tint:OrbitPalette.celestialCyan) { catchPlane(flight) }
                }
                mapControls(path,graph,viewport,geo.safeAreaInsets.bottom)
            }
            .contentShape(Rectangle())
            .onAppear {
                restoreOrCenterCamera(graph: graph)
            }
            .onChange(of: engine.discoveryIssue) { _, issue in
                if let issue { notice = issue }
            }
            .onChange(of: engine.solvedIDs) { old, new in
                if !old.isEmpty && new.isEmpty {
                    pendingReveal = nil
                    transition?.recentlySolvedPuzzleID = nil
                    transition?.lastPlayedPuzzleID = nil
                    cameraWorld = .zero
                    zoom = 0.78
                    savedSoloX = 0
                    savedSoloY = 0
                    savedDuoX = 0
                    savedDuoY = 0
                    savedSoloZoom = zoom
                    savedDuoZoom = zoom
                }
            }
            .onChange(of: path.open) { old, new in
                if new > old && engine.isSolved { pendingReveal = new - 1 }
            }
            .onChange(of: engine.activePuzzleID) { old, id in
                stopInertia()
                if let id {
                    // A partner can start a round on a star outside our viewport.
                    if transition?.selectedStarID != id,
                       let node = Orbit.layout(duo).graph.nodes.first(where: { $0.id == id }) {
                        cameraWorld = node.position
                        transition?.beginEntering(puzzleID: id, anchorUnit: CGPoint(x: 0.5, y: 0.5), accent: node.accent)
                        transition?.finishEntering()
                    }
                } else if let old {
                    if !reduced { land(on:old) }
                }
            }
            .onChange(of: duo) { _, _ in
                stopInertia()
                pendingReveal = nil
                didRestoreCamera = false
                let sky = Orbit.layout(duo).graph
                if let id = engine.activePuzzleID, let star = sky.nodes.first(where: { $0.id == id }) {
                    cameraWorld = star.position
                    didRestoreCamera = true
                } else { restoreOrCenterCamera(graph: sky) }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { stopInertia() }
            }
            .onDisappear {
                stopInertia()
                persistCamera()
            }
        }
        .foregroundStyle(OrbitPalette.starlight)
        .sensoryFeedback(.selection, trigger: trace?.returnReady ?? false) { old,new in
            haptics && !old && new
        }
        .sensoryFeedback(.success, trigger: linked) { _, connected in connected && haptics }
        .sheet(isPresented: $observatory) { Observatory(engine: engine) }
        #if DEBUG
        .onThreeFingerSwipeDown {
            guard engine.activePuzzleID == nil, !observatory else { return }
            stopInertia()
            observatory = true
        }
        #endif
        .alert(notice ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
            Button("OK") { notice = nil }
        }
    }

    // MARK: - Coordinate Space & Viewport Culling

    private func worldToScreen(_ world: CGPoint, viewport: CGSize, zoom: CGFloat) -> CGPoint {
        CGPoint(
            x: (world.x - cameraWorld.x) * zoom + viewport.width * 0.5,
            y: (world.y - cameraWorld.y) * zoom + viewport.height * 0.5
        )
    }

    private func visibleWorldRect(viewport: CGSize, zoom: CGFloat, margin: CGFloat) -> CGRect {
        let halfW = (viewport.width * 0.5 + margin) / max(0.2, zoom)
        let halfH = (viewport.height * 0.5 + margin) / max(0.2, zoom)
        return CGRect(
            x: cameraWorld.x - halfW,
            y: cameraWorld.y - halfH,
            width: halfW * 2,
            height: halfH * 2
        )
    }

    private func repelledPosition(
        for node: ConstellationLayout.PlacedNode,
        screenPt: CGPoint,
        viewport: CGSize,
        graph: ConstellationLayout.MapGraph,
        zoom: CGFloat
    ) -> CGPoint {
        guard !reduced,
              let selectedID = transition?.selectedStarID,
              selectedID != node.id,
              let selectedNode = graph.nodes.first(where: { $0.id == selectedID }) else {
            return screenPt
        }
        let selScreen = worldToScreen(selectedNode.position, viewport: viewport, zoom: zoom)
        let dx = screenPt.x - selScreen.x
        let dy = screenPt.y - selScreen.y
        let dist = hypot(dx, dy)
        guard dist > 1 && dist < 240 else { return screenPt }
        let push = (1.0 - dist / 240.0) * 26.0
        return CGPoint(x: screenPt.x + (dx / dist) * push, y: screenPt.y + (dy / dist) * push)
    }

    // MARK: - Canvas Rendering

    private func drawConstellationSky(
        context: inout GraphicsContext,
        size: CGSize,
        graph: ConstellationLayout.MapGraph,
        levelByID: [String: any CoopPuzzle],
        time: TimeInterval,
        zoom: CGFloat,
        path: OrbitProgress, solvedRatio: Double, isCoopDimmed: Bool
    ) {
        let visible = visibleWorldRect(viewport: size, zoom: zoom, margin: 160)
        let originScreen = worldToScreen(.zero, viewport: size, zoom: zoom)

        // 1. Hidden Astronomical Geometry (unlocks progressively as completion increases)
        drawHiddenCompletionGeometry(
            context: &context,
            origin: originScreen,
            zoom: zoom,
            ratio: solvedRatio,
            time: time,
            duo: duo
        )

        // 2. Subtle cluster atmospheric nebula washes (culled to viewport)
        let clusterCount = (graph.nodes.count + 2) / 3
        for c in 0..<clusterCount {
            let center = ConstellationLayout.clusterCenter(index: c, duo: duo)
            guard visible.insetBy(dx: -200, dy: -200).contains(center) else { continue }
            let sc = worldToScreen(center, viewport: size, zoom: zoom)
            let accent = OrbitPalette.ordered[(c + (duo ? 2 : 0)) % OrbitPalette.ordered.count]
            let r = 175 * zoom
            let dimFactor = c >= path.open ? 0.08 : (isCoopDimmed ? 0.45 : 1.0)
            if path.crowns.contains(c) {
                OrbitDraw.astrolabeRing(&context, center: sc, radius: 132 * zoom,
                                        color: OrbitPalette.solarAmber.opacity(0.48), ticks: 12, tickLength: 4)
            }
            OrbitDraw.radialBloom(&context, center: sc, radius: r, color: accent, intensity: 0.075 * dimFactor)
        }

        // 2b. Subtle periodic OLED shooting star across the open sky (alive map easter egg)
        if !reduced {
            let period = 11.0
            let cycle = floor(time / period)
            let localT = time.truncatingRemainder(dividingBy: period)
            if localT < 0.95 {
                let p = CGFloat(localT / 0.95)
                let seed = Int(cycle) * 31 + 7
                let startX = size.width * (0.15 + 0.70 * CGFloat(OrbitDraw.hash01(seed)))
                let startY = size.height * (0.12 + 0.35 * CGFloat(OrbitDraw.hash01(seed + 3)))
                let dx: CGFloat = (seed % 2 == 0 ? 1 : -1) * 140
                let dy: CGFloat = 85
                let head = CGPoint(x: startX + dx * p, y: startY + dy * p)
                let tailP = max(0, p - 0.18)
                let tail = CGPoint(x: startX + dx * tailP, y: startY + dy * tailP)
                let fade = sin(Double(p) * Double.pi) * 0.42
                var streak = Path()
                streak.move(to: tail)
                streak.addLine(to: head)
                context.stroke(streak, with: .color(OrbitPalette.starlight.opacity(fade)), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
        }

        // 3. Constellation Filaments & Animated Completed Connections (culled)
        for filament in graph.filaments {
            let a = graph.nodes[filament.fromIndex]
            let b = graph.nodes[filament.toIndex]
            guard visible.contains(a.position) || visible.contains(b.position) else { continue }

            let pa = repelledPosition(for: a, screenPt: worldToScreen(a.position, viewport: size, zoom: zoom), viewport: size, graph: graph, zoom: zoom)
            let pb = repelledPosition(for: b, screenPt: worldToScreen(b.position, viewport: size, zoom: zoom), viewport: size, graph: graph, zoom: zoom)

            let aSolved = engine.solvedIDs.contains(a.id)
            let bSolved = engine.solvedIDs.contains(b.id)
            let bothSolved = aSolved && bSolved
            let eitherSolved = aSolved || bSolved

            var line = Path()
            line.move(to: pa)
            line.addLine(to: pb)

            let veiled = max(a.clusterIndex, b.clusterIndex) >= path.open
            let alphaScale = veiled ? 0.14 : (isCoopDimmed ? 0.35 : 1.0)
            if filament.isBridge {
                let opacity = (bothSolved ? 0.34 : 0.14) * alphaScale
                context.stroke(line, with: .color(OrbitPalette.starlight.opacity(opacity)),
                               style: StrokeStyle(lineWidth: 0.9, dash: [2, 7]))
            } else if bothSolved {
                OrbitDraw.luminousStroke(
                    &context,
                    path: line,
                    color: OrbitPalette.solarAmber.opacity(0.78 * alphaScale),
                    lineWidth: max(1.3, 1.65 * min(1.3, zoom)),
                    glowWidth: 8.0,
                    glowOpacity: 0.24 * alphaScale
                )
                // Traveling light pulse along completed constellation filament
                if !reduced {
                    let phase = (time * 0.38 + OrbitDraw.hash01(filament.fromIndex * 13 + filament.toIndex)).truncatingRemainder(dividingBy: 1.0)
                    let pulsePt = CGPoint(x: pa.x + (pb.x - pa.x) * CGFloat(phase), y: pa.y + (pb.y - pa.y) * CGFloat(phase))
                    OrbitDraw.celestialBody(&context, center: pulsePt, radius: 2.3 * min(1.2, zoom), color: filament.accent, bloomScale: 2.4, bloomIntensity: 0.28 * alphaScale)
                }
            } else {
                let opacity = (eitherSolved ? 0.36 : 0.22) * alphaScale
                context.stroke(line, with: .color(filament.accent.opacity(opacity)), style: StrokeStyle(lineWidth: 1.0))
            }
        }

        // 4. Individual Puzzle Stars (4 distinct states: solved, available, unavailable, undiscovered)
        let mark = trace
        for node in graph.nodes {
            guard visible.contains(node.position), let level = levelByID[node.id] else { continue }
            let rawPt = worldToScreen(node.position, viewport: size, zoom: zoom)
            let pt = repelledPosition(for: node, screenPt: rawPt, viewport: size, graph: graph, zoom: zoom)
            let state = ConstellationLayout.nodeState(
                for: level,
                clusterIndex: node.clusterIndex,
                solvedIDs: engine.solvedIDs,
                canPlay: engine.canPlay(level),
                isCoopLocked: isCoopDimmed,
                progress: path
            )
            if mark?.star == node.id {
                let radius = 32 * min(1.35,max(0.62,zoom))
                let box = CGRect(x:pt.x-radius,y:pt.y-radius,width:radius*2,height:radius*2)
                let tone = mark?.returnReady == true ? OrbitPalette.solarAmber : node.accent
                context.stroke(Path(ellipseIn:box),with:.color(tone),style:StrokeStyle(lineWidth:1.7,dash:[5,4]))
            }
            let isSelected = transition?.selectedStarID == node.id
            let isPartnerHovered = (engine.partnerHoveredPuzzleID == node.id)
            let isRecentlySolved = (transition?.recentlySolvedPuzzleID == node.id)

            drawStarNode(
                context: &context,
                node: node,
                center: pt,
                state: state,
                zoom: zoom,
                time: time,
                isSelected: isSelected,
                isPartnerHovered: isPartnerHovered,
                isRecentlySolved: isRecentlySolved
            )
        }
    }

    private func drawStarNode(
        context: inout GraphicsContext,
        node: ConstellationLayout.PlacedNode,
        center: CGPoint,
        state: ConstellationLayout.NodeState,
        zoom: CGFloat,
        time: TimeInterval,
        isSelected: Bool,
        isPartnerHovered: Bool,
        isRecentlySolved: Bool
    ) {
        let scale = min(1.35, max(0.62, zoom))
        let baseRadius: CGFloat = (node.isMajor ? 22 : 17.5) * scale * (isSelected ? 1.18 : 1.0)
        let accent = node.accent
        let breathe = reduced ? 0.0 : sin(time * 1.4 + Double(node.index) * 0.7) * 0.5 + 0.5

        // Partner hover ring in co-op
        if isPartnerHovered {
            let hoverR = baseRadius + 10 * scale + CGFloat(breathe) * 3
            OrbitDraw.luminousStroke(
                &context,
                path: Path(ellipseIn: CGRect(x: center.x - hoverR, y: center.y - hoverR, width: hoverR * 2, height: hoverR * 2)),
                color: OrbitPalette.roseQuartz.opacity(0.75),
                lineWidth: 1.2,
                glowOpacity: 0.22,
                dash: [4, 4]
            )
        }

        switch state {
        case .solved:
            // Permanent luminous transformation: radiant bloom, precision outer orbital ring, filled jewel core
            OrbitDraw.radialBloom(&context, center: center, radius: baseRadius * (isRecentlySolved ? 2.8 : 2.1), color: accent, intensity: isRecentlySolved ? 0.36 : 0.24)

            let orbitR = baseRadius + 6.5 * scale
            OrbitDraw.astrolabeRing(&context, center: center, radius: orbitR, color: accent.opacity(0.45), ticks: node.isMajor ? 8 : 4, tickLength: 2.5 * scale, lineWidth: 0.85)

            // Orbiting solved satellite pip
            let satAngle = (reduced ? 0.4 : time * 0.55) + Double(node.index) * 1.1
            let sat = CGPoint(x: center.x + CGFloat(cos(satAngle)) * orbitR, y: center.y + CGFloat(sin(satAngle)) * orbitR)
            context.fill(Path(ellipseIn: CGRect(x: sat.x - 2.0 * scale, y: sat.y - 2.0 * scale, width: 4.0 * scale, height: 4.0 * scale)),
                         with: .color(OrbitPalette.starlight))

            let bodyRect = CGRect(x: center.x - baseRadius, y: center.y - baseRadius, width: baseRadius * 2, height: baseRadius * 2)
            context.fill(Path(ellipseIn: bodyRect), with: .color(accent))
            OrbitDraw.luminousStroke(&context, path: Path(ellipseIn: bodyRect), color: OrbitPalette.starlight.opacity(0.65), lineWidth: 1.1, glowOpacity: 0.14)

            // Inverted OLED-black mathematical glyph inside solved star
            OrbitGlyph.draw(for: node.id, in: &context, center: center, radius: baseRadius * 0.58, color: OrbitPalette.oledBlack)

        case .available:
            // Crisp dark obsidian core with luminous wireframe ring and custom geometric glyph
            OrbitDraw.radialBloom(&context, center: center, radius: baseRadius * 1.75, color: accent, intensity: 0.12 + breathe * 0.06)

            if node.isMajor || isSelected {
                let outerR = baseRadius + 6.0 * scale
                context.stroke(
                    Path(ellipseIn: CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)),
                    with: .color(accent.opacity(isSelected ? 0.65 : 0.26)),
                    style: StrokeStyle(lineWidth: 0.9)
                )
            }

            let bodyRect = CGRect(x: center.x - baseRadius, y: center.y - baseRadius, width: baseRadius * 2, height: baseRadius * 2)
            context.fill(Path(ellipseIn: bodyRect), with: .color(OrbitPalette.obsidian))
            OrbitDraw.luminousStroke(
                &context,
                path: Path(ellipseIn: bodyRect),
                color: accent.opacity(isSelected ? 1.0 : 0.88),
                lineWidth: node.isMajor ? 1.6 : 1.25,
                glowWidth: isSelected ? 8.0 : 5.0,
                glowOpacity: isSelected ? 0.30 : 0.16
            )

            OrbitGlyph.draw(for: node.id, in: &context, center: center, radius: baseRadius * 0.56, color: accent.opacity(0.95))

        case .unavailable:
            // Muted geometric silhouette with fractured dashed outer ring
            let bodyRect = CGRect(x: center.x - baseRadius, y: center.y - baseRadius, width: baseRadius * 2, height: baseRadius * 2)
            context.fill(Path(ellipseIn: bodyRect), with: .color(OrbitPalette.oledBlack.opacity(0.92)))
            context.stroke(
                Path(ellipseIn: bodyRect),
                with: .color(accent.opacity(0.32)),
                style: StrokeStyle(lineWidth: 1.0, dash: [3, 4])
            )
            OrbitGlyph.draw(for: node.id, in: &context, center: center, radius: baseRadius * 0.52, color: accent.opacity(0.34))

        case .undiscovered:
            // Distant starlight opens as the player solves puzzles
            let r = baseRadius * 0.52
            OrbitDraw.radialBloom(&context, center: center, radius: r * 2.6, color: accent, intensity: 0.14 + breathe * 0.05)
            let ringRect = CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: ringRect), with: .color(OrbitPalette.obsidian))
            context.stroke(Path(ellipseIn: ringRect), with: .color(OrbitPalette.starlight.opacity(0.35)), style: StrokeStyle(lineWidth: 1.0))
            context.fill(Path(ellipseIn: CGRect(x: center.x - 2.2 * scale, y: center.y - 2.2 * scale, width: 4.4 * scale, height: 4.4 * scale)),
                         with: .color(accent.opacity(0.75)))
        }
    }

    private func drawHiddenCompletionGeometry(
        context: inout GraphicsContext,
        origin: CGPoint,
        zoom: CGFloat,
        ratio: Double,
        time: TimeInterval,
        duo: Bool
    ) {
        let baseTint = duo ? OrbitPalette.roseQuartz : OrbitPalette.celestialCyan

        // Always-present faint astronomical coordinate origin ring
        OrbitDraw.astrolabeRing(&context, center: origin, radius: 145 * zoom, color: OrbitPalette.starlight.opacity(0.05), ticks: 12, tickLength: 4 * zoom, lineWidth: 0.7)

        // Milestone 1 (>= 15%): Inner sacred geometry ring
        if ratio >= 0.15 {
            let alpha = min(1.0, (ratio - 0.15) / 0.20) * 0.14
            OrbitDraw.astrolabeRing(&context, center: origin, radius: 340 * zoom, color: baseTint.opacity(alpha), ticks: 24, tickLength: 5 * zoom, lineWidth: 0.8)
        }

        // Milestone 2 (>= 40%): Golden-ratio inclined orbital ellipses
        if ratio >= 0.40 {
            let alpha = min(1.0, (ratio - 0.40) / 0.25) * 0.16
            for tilt in [-0.42, 0.42] {
                var ctx = context
                ctx.translateBy(x: origin.x, y: origin.y)
                ctx.rotate(by: .radians(tilt))
                let rx = 560 * zoom
                let ry = 240 * zoom
                ctx.stroke(Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)),
                           with: .color(OrbitPalette.solarAmber.opacity(alpha)), style: StrokeStyle(lineWidth: 0.85, dash: [4, 8]))
            }
        }

        // Milestone 3 (>= 70%): Outer celestial meridian & harmonic octagon
        if ratio >= 0.70 {
            let alpha = min(1.0, (ratio - 0.70) / 0.25) * 0.18
            let poly = OrbitDraw.polygonPath(center: origin, radius: 640 * zoom, sides: 8, rotation: reduced ? 0 : time * 0.02)
            context.stroke(poly, with: .color(baseTint.opacity(alpha)), style: StrokeStyle(lineWidth: 0.9))
        }

        // Milestone 4 (100%): Full luminous crown bloom at origin
        if ratio >= 0.999 {
            OrbitDraw.radialBloom(&context, center: origin, radius: 220 * zoom, color: OrbitPalette.solarAmber, intensity: 0.14)
        }
    }

    // MARK: - Gestures (Inertial Pan, Gesture-Centered Pinch, Soft Elastic Bounds)

    private func hardClamp(_ point: CGPoint, bounds: CGRect) -> CGPoint {
        CGPoint(x: max(bounds.minX, min(bounds.maxX, point.x)),
                y: max(bounds.minY, min(bounds.maxY, point.y)))
    }

    private func startInertiaAndElasticSettle(bounds: CGRect) {
        stopInertia()
        let speed = hypot(velocity.width, velocity.height)
        if reduced || speed < 40 {
            let settled = hardClamp(cameraWorld, bounds: bounds)
            withAnimation(reduced ? nil : .spring(response: 0.45, dampingFraction: 0.85)) {
                cameraWorld = settled
            }
            persistCamera()
            return
        }

        var vx = velocity.width
        var vy = velocity.height
        var previous = CACurrentMediaTime()
        frames.start { now in
            let dt = min(0.05, max(0, now - previous))
            previous = now
            let decay = pow(0.92, dt*60)
            let step = (1-decay) / (60*0.08)
            let next = CGPoint(x:cameraWorld.x+vx*step,y:cameraWorld.y+vy*step)
            cameraWorld = hardClamp(next,bounds:bounds)
            vx = cameraWorld.x == next.x ? vx*decay : 0
            vy = cameraWorld.y == next.y ? vy*decay : 0
            if hypot(vx,vy) > 18 { return true }
            velocity = .zero
            persistCamera()
            return false
        }
    }

    // Share cancellation with map input so touching the sky always takes control.
    private func land(on id: String) {
        inertiaTask = Task { @MainActor in
            do {
                try await Task.sleep(for: .milliseconds(315))
                guard engine.activePuzzleID == nil else { return }
                landingID = id
                try await Task.sleep(for: .milliseconds(560))
                landingID = nil
            } catch { return }
        }
    }

    private func stopInertia() {
        landingID = nil
        frames.stop()
        inertiaTask?.cancel()
        inertiaTask = nil
    }

    private func toggleOverviewZoom(bounds: CGRect) {
        stopInertia()
        if let trace, ["rudder","flux-sweep"].contains(trace.star),
           let node = Orbit.layout(false).graph.nodes.first(where: { $0.id == trace.star }) {
            let target = zoom <= 0.46 ? maxZoom : minZoom
            travel(node.position,toZoom:target)
            return
        }
        let isZoomedOut = zoom < 0.64
        travel(isZoomedOut ? hardClamp(cameraWorld, bounds: bounds) : .zero, toZoom: isZoomedOut ? 1.05 : 0.48)
    }

    // MARK: - Star Selection & Persistence

    private func handleStarTap(level: any CoopPuzzle, node: ConstellationLayout.PlacedNode, screenPoint: CGPoint, viewport: CGSize) {
        stopInertia()
        if duo && !linked && !engine.isSimulatorOverrideEnabled {
            engine.triggerLockedFeedback()
            if engine.connectionState == .idle { engine.exploreTogether() }
            return
        }
        let path = journey
        if !path.allows(level.id, cluster: node.clusterIndex) {
            engine.triggerLockedFeedback()
            if let next = path.next { focus(next, in: Orbit.layout(duo).graph) }
            return
        }
        if !engine.canPlay(level) {
            notice = level.requiredCapabilities.requiresUWB ? "Both phones need Ultra Wideband." : "Required sensor unavailable."
            return
        }

        let anchorUnit = CGPoint(
            x: viewport.width > 1 ? screenPoint.x / viewport.width : 0.5,
            y: viewport.height > 1 ? screenPoint.y / viewport.height : 0.5
        )
        persistCamera(overrideTarget: node.position)

        guard engine.activePuzzleID == nil else { return }
        if node.clusterIndex == pendingReveal { pendingReveal = nil }
        transition?.beginEntering(puzzleID: level.id, anchorUnit: anchorUnit, accent: node.accent)
        if !duo { engine.skyMemory.zoom = zoom }
        engine.playStarTap()
        engine.chooseStar(level.id)
    }

    private func restoreOrCenterCamera(graph: ConstellationLayout.MapGraph) {
        if let initialZoom {
            zoom = initialZoom
        }
        if let initialCameraWorld {
            cameraWorld = initialCameraWorld
            didRestoreCamera = true
            return
        }
        guard !didRestoreCamera else { return }
        didRestoreCamera = true

        if (engine.welcomeStar || engine.isOpening) && !duo {
            cameraWorld = graph.nodes.first(where: { $0.id == FirstLight.id })?.position ?? .zero
            zoom = 1
        } else if let lastID = transition?.lastPlayedPuzzleID,
           let node = graph.nodes.first(where: { $0.id == lastID }) {
            cameraWorld = node.position
            zoom = CGFloat(duo ? savedDuoZoom : savedSoloZoom)
            if zoom < 0.65 { zoom = 0.85 }
        } else if duo {
            cameraWorld = CGPoint(x: savedDuoX, y: savedDuoY)
            zoom = CGFloat(max(Double(minZoom), min(Double(maxZoom), savedDuoZoom)))
        } else {
            cameraWorld = CGPoint(x: savedSoloX, y: savedSoloY)
            zoom = CGFloat(max(Double(minZoom), min(Double(maxZoom), savedSoloZoom)))
        }
    }

    private func persistCamera(overrideTarget: CGPoint? = nil) {
        guard initialZoom == nil && initialCameraWorld == nil else { return }
        let pt = overrideTarget ?? cameraWorld
        if duo {
            savedDuoX = Double(pt.x)
            savedDuoY = Double(pt.y)
            savedDuoZoom = Double(zoom)
        } else {
            savedSoloX = Double(pt.x)
            savedSoloY = Double(pt.y)
            savedSoloZoom = Double(zoom)
        }
    }

    private func accessibilityValue(for state: ConstellationLayout.NodeState) -> String {
        switch state {
        case .solved: return "Solved"
        case .available: return "Unsolved"
        case .unavailable: return "Unavailable"
        case .undiscovered: return "Locked. Activate to find an open puzzle"
        }
    }

    // MARK: - Minimalist Floating Control Capsule

    private var zoomSymbol: String {
        if trace?.star == "rudder" || trace?.star == "flux-sweep" {
            return zoom <= 0.46 ? "plus.magnifyingglass" : "minus.magnifyingglass"
        }
        return zoom < 0.64 ? "plus.magnifyingglass" : "scope"
    }

    private func controls(viewport: CGSize, graph: ConstellationLayout.MapGraph) -> some View {
        HStack(spacing: 6) {
            ForEach([false, true], id: \.self) { mode in
                Button {
                    withAnimation(reduced ? nil : .spring(response: 0.36, dampingFraction: 0.85)) {
                        if mode { engine.exploreTogether() }
                        else if duo { engine.stopPairing() }
                    }
                } label: {
                    modeGlyph(isDuo: mode, selected: duo == mode)
                        .frame(width: 54, height: 40)
                        .background(duo == mode ? OrbitPalette.starlight : Color.clear, in: Capsule())
                }
                .accessibilityLabel(mode ? "Together" : "Solo")
                .accessibilityAddTraits(duo == mode ? .isSelected : [])
            }

            if duo {
                LinkOrbit(state: engine.connectionState)
            }

            Button {
                toggleOverviewZoom(bounds: graph.worldBounds)
            } label: {
                Image(systemName: zoomSymbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(OrbitPalette.starlight.opacity(0.75))
                    .frame(width: 40, height: 40)
            }
            .accessibilityLabel(zoom < 0.64 ? "Zoom into constellation" : "Zoom to full universe overview")

            if !duo && engine.activePuzzleID == nil {
                OrbitUpdates()
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background(OrbitPalette.obsidian.opacity(0.92), in: Capsule())
        .overlay(Capsule().stroke(OrbitPalette.starlight.opacity(0.14), lineWidth: 0.85))
    }

    private func modeGlyph(isDuo: Bool, selected: Bool) -> some View {
        let color = selected ? OrbitPalette.oledBlack : OrbitPalette.starlight.opacity(0.68)
        return Canvas { ctx, size in
            let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            if isDuo {
                let r: CGFloat = 6.2
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r * 1.5, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(color), style: StrokeStyle(lineWidth: 1.5))
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r * 0.5, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(color), style: StrokeStyle(lineWidth: 1.5))
            } else {
                let r: CGFloat = 6.5
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(color), style: StrokeStyle(lineWidth: 1.5))
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 2.3, y: c.y - 2.3, width: 4.6, height: 4.6)),
                         with: .color(color))
            }
        }
    }
}

private final class MapFrames: NSObject {
    private var link: CADisplayLink?
    private var advance: ((TimeInterval) -> Bool)?

    func start(_ callback: @escaping (TimeInterval) -> Bool) {
        stop()
        advance = callback
        let display = CADisplayLink(target:self, selector:#selector(frame(_:)))
        link = display
        display.add(to:.main,forMode:.common)
    }

    @objc private func frame(_ display: CADisplayLink) {
        guard display === link, let advance else { return }
        if !advance(display.targetTimestamp), display === link { stop() }
    }

    func stop() {
        link?.invalidate()
        link = nil
        advance = nil
    }
}
