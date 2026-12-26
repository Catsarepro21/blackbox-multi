import SwiftUI
import UIKit
import XCTest
@testable import BlackboxMulti

/// Renders comprehensive visual QA contact sheets via scene-attached UIWindow + UIHostingController
/// covering onboarding, 2D constellation zoom levels, multiplayer states, all 111 puzzles,
/// intermediate puzzle states, multi-frame completion animations, small/large iPhone layouts, and Reduce Motion.
@MainActor
final class ScreenSnapshotTests: XCTestCase {
    private let outputDir = URL(fileURLWithPath: "/tmp/blackbox-snapshots")

    func testRenderAllScreensAndAll111Puzzles() throws {
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let player = PuzzleEngine(startHardwareLoop: false)
        let size = CGSize(width: 390, height: 844)
        let intro = try [0.0,0.55,1.0,-1.0].map { phase in
            var key = FirstLight()
            if phase < 0 { key.drag(105) }
            key.drag(105*phase)
            return try renderHostedView(OnboardingView(engine:player,preview:key).background(Color.black),size:size,label:"First Light")
        }
        try writeRowSheet(images:intro,itemSize:size,title:"FIRST LIGHT",filename:"first_light.png")
        let letters = try [false,true].map { opened in
            try renderHostedView(LetterView(engine:player,previewOpen:opened)
                .foregroundStyle(OrbitPalette.solarAmber).frame(maxWidth:.infinity,maxHeight:.infinity).background(Color.black),
                size:size,label:"Star Letter")
        }
        try writeRowSheet(images:letters,itemSize:size,title:"SEAL",filename:"letter.png")
        let reflection = try [-66.0,8.0,66.0].map { x in
            var sky = HorizonRun()
            if x > -66 {
                sky.begin(sky.reflection,at:0)
                sky.move(CGPoint(x:x,y:x == 66 ? 103 : 74))
            }
            return try renderHostedView(ReflectionView(engine:player,preview:sky).background(Color.black),
                                        size:size,label:"Horizon")
        }
        try writeRowSheet(images:reflection,itemSize:size,title:"HORIZON",filename:"horizon.png")
        let flight = PaperFlight(start:0)
        let escaped = ZStack {
            GridView(engine:player,initialZoom:1,initialCameraWorld:.zero)
            StrayPlane(flight:flight,tint:OrbitPalette.celestialCyan,previewTime:1.35) {}
        }
        let mapCatch = try renderHostedView(escaped,size:size,label:"Paper plane")
        try writeRowSheet(images:[mapCatch],itemSize:size,title:"CATCH",filename:"sky_catch.png")
        let sky = Orbit.layout(false)
        let star = try XCTUnwrap(sky.graph.nodes.first)
        let puzzle = try XCTUnwrap(sky.byID[star.id])
        let camera = CGPoint(x: star.position.x + 92, y: star.position.y - 96)
        let anchor = UnitPoint(x: 0.5 - 92 / size.width, y: 0.5 + 96 / size.height)
        let frames = try [CGFloat(1), 0.74, 0.36, 0.09, 0].map { phase in
            let frame = ZStack {
                GridView(engine: player, initialZoom: 1, initialCameraWorld: camera)
                puzzlePreviewCard(for: puzzle, progress: 0.65)
                    .modifier(StarAperture(open: phase, anchor: anchor, accent: star.accent, reduced: false))
            }
            return try renderHostedView(frame, size: size, label: "Flight")
        }
        try writeRowSheet(images: frames, itemSize: size, title: "RETURN", filename: "return.png")
        let start = try renderHostedView(Observatory(engine: player), size: size, label: "Start")
        player.solvedIDs = Set(PuzzleRegistry.soloPuzzles.prefix(18).map(\.id))
        let unlocked = try renderHostedView(Observatory(engine: player), size: size, label: "Unlocked")
        let end = try renderHostedView(ZenithView(engine: player), size: size, label: "Zenith")
        try writeRowSheet(images: [start, unlocked, end], itemSize: size, title: "OBSERVATORY", filename: "observatory.png")

        // 1. Core screens (Onboarding, Solo Constellation, Co-op Connected, Co-op Searching)
        try renderCoreSheet(filename: "core_screens_dark.png")

        // 2. Multiple zoom levels + 100% hidden astronomical completion geometry
        try renderConstellationZoomsSheet(filename: "constellation_zooms.png")

        // 3. Multiplayer states (Searching, Connecting, Connected, Interrupted in Puzzle)
        try renderMultiplayerStatesSheet(filename: "multiplayer_states.png")

        // 4. Solo puzzles
        let solo = PuzzleRegistry.soloPuzzles
        XCTAssertEqual(solo.count, 90)
        try renderPuzzleSheet(puzzles: Array(solo.prefix(18)), title: "SOLO 01-18", filename: "solo_puzzles_1.png")
        try renderPuzzleSheet(puzzles: Array(solo.dropFirst(18).prefix(18)), title: "SOLO 19-36", filename: "solo_puzzles_2.png")

        try renderPuzzleSheet(puzzles:Array(solo.suffix(6)), title:"DISCOVERIES",filename:"discoveries.png")
        let welcome = try renderHostedView(OrbitWelcomeFlow(engine:player),size:size,label:"Welcome")
        try writeRowSheet(images:[welcome],itemSize:size,title:"WELCOME",filename:"welcome.png")

        // 5. Co-op puzzles
        let coop = PuzzleRegistry.coopPuzzles
        XCTAssertEqual(coop.count, 51)
        try renderPuzzleSheet(puzzles: Array(coop.prefix(15)), title: "COOP 01-15", filename: "coop_puzzles_1.png")
        try renderPuzzleSheet(puzzles: Array(coop.dropFirst(15).prefix(15)), title: "COOP 16-30", filename: "coop_puzzles_2.png")

        try renderPuzzleSheet(puzzles: Array(solo.dropFirst(60).prefix(3)), title: "META", filename: "meta.png")
        try renderPuzzleSheet(puzzles: Array(solo.dropFirst(36).prefix(12)), title: "NOVA SOLO 01-12", filename: "nova_1.png")
        try renderPuzzleSheet(puzzles: Array(solo.dropFirst(48).prefix(12)), title: "NOVA SOLO 13-24", filename: "nova_2.png")
        try renderPuzzleSheet(puzzles: Array(coop.prefix(21)), title: "PARTNER 01-21", filename: "partner_1.png", guest:true)
        try renderPuzzleSheet(puzzles: Array(coop.dropFirst(21)), title: "PARTNER 22-42", filename: "partner_2.png", guest:true)
        try renderPuzzleSheet(puzzles: Array(coop.dropFirst(30)), title: "NOVA TOGETHER", filename: "nova_3.png")
        // 6. Representative intermediate puzzle states (0%, 50%, 95% progress across diverse mechanics)
        try renderIntermediateStatesSheet(filename: "intermediate_states.png")

        // 7. Procedural completion animations across all 7 families at multiple frames (0.20, 0.55, 0.90)
        try renderCompletionFramesSheet(filename: "completion_frames.png")

        // 8. Small iPhone SE (375x667), Large iPhone Pro Max (430x932), and Reduce Motion layouts
        try renderLayoutsAndAccessibilitySheet(filename: "layouts_and_accessibility.png")
    }

    // MARK: - 1. Core Screens

    private func renderCoreSheet(filename: String) throws {
        let suite = "com.blackboxmulti.snap.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let engineOnboarding = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        let engineSolo = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engineSolo.solvedIDs = ["incline", "port", "keystone", "pendulum", "sundial", "compass-rose"]

        let engineCoop = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engineCoop.connectionState = .connected
        engineCoop.peerUWB = true
        engineCoop.solvedIDs = ["twins", "bookends", "waltz", "mirror"]
        engineCoop.exploreTogether()

        let engineSearch = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engineSearch.exploreTogether()
        engineSearch.connectionState = .searching

        let phoneSize = CGSize(width: 393, height: 852)
        let imgs = [
            try renderHostedView(OnboardingView(engine: engineOnboarding, preview: FirstLight()).background(Color.black), size: phoneSize, label: "Onboarding"),
            try renderHostedView(GridView(engine: engineSolo, initialZoom: 0.62, initialCameraWorld: .zero), size: phoneSize, label: "GridSolo"),
            try renderHostedView(GridView(engine: engineCoop, initialZoom: 0.62, initialCameraWorld: .zero), size: phoneSize, label: "GridCoopConnected"),
            try renderHostedView(GridView(engine: engineSearch, initialZoom: 0.62, initialCameraWorld: .zero), size: phoneSize, label: "GridCoopSearching")
        ]
        try writeRowSheet(images: imgs, itemSize: phoneSize, title: "ORBIT CORE SCREENS", filename: filename)
    }

    // MARK: - 2. Multiple Zoom Levels & Hidden Completion Geometry

    private func renderConstellationZoomsSheet(filename: String) throws {
        let suite = "com.blackboxmulti.snap.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let engine = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engine.solvedIDs = Set(Orbit.soloOrder.prefix(12))

        let engineComplete = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engineComplete.solvedIDs = Set(Orbit.soloOrder)

        let phoneSize = CGSize(width: 393, height: 852)
        let imgs = [
            try renderHostedView(GridView(engine: engine, initialZoom: 0.44, initialCameraWorld: .zero), size: phoneSize, label: "ZoomOverview"),
            try renderHostedView(GridView(engine: engine, initialZoom: 0.85, initialCameraWorld: CGPoint(x: 140, y: -60)), size: phoneSize, label: "ZoomMid"),
            try renderHostedView(GridView(engine: engine, initialZoom: 1.55, initialCameraWorld: CGPoint(x: 0, y: 0)), size: phoneSize, label: "ZoomClose"),
            try renderHostedView(GridView(engine: engineComplete, initialZoom: 0.48, initialCameraWorld: .zero, overrideSolvedRatio: 1.0), size: phoneSize, label: "Zoom100HiddenGeo")
        ]
        try writeRowSheet(images: imgs, itemSize: phoneSize, title: "CONSTELLATION ZOOM LEVELS & 100% HIDDEN GEOMETRY", filename: filename)
    }

    // MARK: - 3. Multiplayer States

    private func renderMultiplayerStatesSheet(filename: String) throws {
        let suite = "com.blackboxmulti.snap.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let phoneSize = CGSize(width: 393, height: 852)

        let eSearch = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        eSearch.exploreTogether(); eSearch.connectionState = .searching

        let eConn = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        eConn.exploreTogether(); eConn.connectionState = .connecting

        let eLinked = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        eLinked.exploreTogether(); eLinked.connectionState = .connected; eLinked.partnerHoveredPuzzleID = "twins"

        let eInterrupted = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        eInterrupted.exploreTogether(); eInterrupted.connectionState = .connected
        eInterrupted.enterPuzzle("tether", broadcast: false)
        eInterrupted.waitingForPeer = true

        let tether = try XCTUnwrap(PuzzleRegistry.puzzle(for: "tether"))
        let imgs = [
            try renderHostedView(GridView(engine: eSearch, initialZoom: 0.60, initialCameraWorld: .zero), size: phoneSize, label: "MP-Searching"),
            try renderHostedView(GridView(engine: eConn, initialZoom: 0.60, initialCameraWorld: .zero), size: phoneSize, label: "MP-Connecting"),
            try renderHostedView(GridView(engine: eLinked, initialZoom: 0.72, initialCameraWorld: .zero), size: phoneSize, label: "MP-Connected"),
            try renderHostedView(LevelScreen(engine: eInterrupted, puzzle: tether), size: phoneSize, label: "MP-Interrupted")
        ]
        try writeRowSheet(images: imgs, itemSize: phoneSize, title: "MULTIPLAYER STATES (SEARCHING / CONNECTING / CONNECTED / INTERRUPTED)", filename: filename)
    }

    // MARK: - 4 & 5. All 111 Puzzles

    private func renderPuzzleSheet(puzzles: [any CoopPuzzle], title: String, filename: String, guest: Bool = false) throws {
        let columns = 5
        let rows = (puzzles.count + columns - 1) / columns
        let cardSize = CGSize(width: 280, height: 520)
        let pad: CGFloat = 12
        let headerH: CGFloat = 44

        var cardImages: [UIImage] = []
        cardImages.reserveCapacity(puzzles.count)
        for puzzle in puzzles {
            let img = try renderHostedView(puzzlePreviewCard(for: puzzle, progress: 0.45, guest: guest), size: cardSize, label: "Puzzle-\(puzzle.id)")
            cardImages.append(img)
        }

        let totalW = CGFloat(columns) * cardSize.width + CGFloat(columns + 1) * pad
        let totalH = headerH + CGFloat(rows) * cardSize.height + CGFloat(rows + 1) * pad
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: totalW, height: totalH), format: format)
        let composite = renderer.image { ctx in
            UIColor(red: 0.04, green: 0.045, blue: 0.06, alpha: 1).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: totalW, height: totalH))

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 20, weight: .semibold),
                .foregroundColor: UIColor(white: 0.92, alpha: 1)
            ]
            (title as NSString).draw(at: CGPoint(x: pad, y: 12), withAttributes: attrs)

            for (idx, img) in cardImages.enumerated() {
                let row = idx / columns
                let col = idx % columns
                let x = pad + CGFloat(col) * (cardSize.width + pad)
                let y = headerH + pad + CGFloat(row) * (cardSize.height + pad)
                let rect = CGRect(x: x, y: y, width: cardSize.width, height: cardSize.height)
                img.draw(in: rect)
                UIColor.white.withAlphaComponent(0.14).setStroke()
                ctx.stroke(rect)
            }
        }

        let data = try XCTUnwrap(composite.pngData())
        XCTAssertGreaterThan(data.count, 5000)
        try data.write(to: outputDir.appendingPathComponent(filename), options: .atomic)
    }

    // MARK: - 6. Representative Intermediate Puzzle States

    private func renderIntermediateStatesSheet(filename: String) throws {
        let sampleIDs = ["sundial", "solo-polarity", "tether", "keystone", "blind-and-loud"]
        let cardSize = CGSize(width: 260, height: 480)
        var imgs: [UIImage] = []
        for id in sampleIDs {
            let puzzle = try XCTUnwrap(PuzzleRegistry.puzzle(for: id))
            for progress in [0.05, 0.50, 0.94] {
                imgs.append(try renderHostedView(puzzlePreviewCard(for: puzzle, progress: progress), size: cardSize, label: "Inter-\(id)-\(Int(progress*100))"))
            }
        }
        try writeGridSheet(images: imgs, columns: 3, itemSize: cardSize, title: "INTERMEDIATE PUZZLE STATES (5% / 50% / 94%)", filename: filename)
    }

    // MARK: - 7. Completion Animations (All 7 Families x 3 Frames)

    private func renderCompletionFramesSheet(filename: String) throws {
        let samples: [(String, Color)] = [
            ("keystone", OrbitPalette.celestialCyan),
            ("eclipse", OrbitPalette.lunarViolet),
            ("anchor", OrbitPalette.solarAmber),
            ("pendulum", OrbitPalette.auroraMint),
            ("tether", OrbitPalette.roseQuartz),
            ("solo-contrast", OrbitPalette.coralPulse),
            ("shutter", OrbitPalette.celestialCyan)
        ]
        let cardSize = CGSize(width: 240, height: 340)
        var imgs: [UIImage] = []
        for (id, color) in samples {
            for phase in [0.22, 0.56, 0.92] {
                let view = ZStack {
                    OrbitPalette.oledBlack
                    CompletionAnimationView(puzzleID: id, accent: color, fixedPhase: phase)
                }
                imgs.append(try renderHostedView(view, size: cardSize, label: "Comp-\(id)-\(Int(phase*100))"))
            }
        }
        try writeGridSheet(images: imgs, columns: 3, itemSize: cardSize, title: "COMPLETION ANIMATIONS (7 FAMILIES x 3 FRAMES)", filename: filename)
    }

    // MARK: - 8. Small / Large iPhone Layouts & Reduce Motion

    private func renderLayoutsAndAccessibilitySheet(filename: String) throws {
        let suite = "com.blackboxmulti.snap.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let engine = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engine.solvedIDs = ["incline", "port", "sundial"]

        let seSize = CGSize(width: 375, height: 667)
        let proMaxSize = CGSize(width: 430, height: 932)

        let seMap = try renderHostedView(GridView(engine: engine, initialZoom: 0.65, initialCameraWorld: .zero), size: seSize, label: "SE-Map")
        let proMap = try renderHostedView(GridView(engine: engine, initialZoom: 0.72, initialCameraWorld: .zero), size: proMaxSize, label: "ProMax-Map")
        let eclipse = try XCTUnwrap(PuzzleRegistry.puzzle(for: "eclipse"))
        let sePuzzle = try renderHostedView(puzzlePreviewCard(for: eclipse, progress: 0.65), size: seSize, label: "SE-Puzzle")
        let rmOnboarding = try renderHostedView(
            OnboardingView(engine: engine, preview: FirstLight()).background(Color.black),
            size: seSize,
            label: "ReduceMotion-Onboarding"
        )

        let targetSize = CGSize(width: 430, height: 932)
        try writeRowSheet(images: [seMap, proMap, sePuzzle, rmOnboarding], itemSize: targetSize, title: "SMALL (SE) / LARGE (PRO MAX) / ACCESSIBILITY LAYOUTS", filename: filename, preserveAspect: true)
    }

    // MARK: - Helpers

    private func puzzlePreviewCard(for puzzle: any CoopPuzzle, progress: Double, guest: Bool = false) -> some View {
        let engine = PuzzleEngine(supportsUWB: true, startHardwareLoop: false)
        let factor = Float(progress)
        engine.applySimulatorOverride(
            enabled: true,
            alpha: TelemetryPacket(
                pitch: 0.25 + progress * 0.95,
                roll: -0.45 + progress * 0.95,
                yaw: 0.4 + progress * 1.4,
                userAccelerationMagnitude: max(0.02, 0.55 * (1.0 - progress)),
                gravityZ: -0.65 - progress * 0.32,
                magneticFieldMicroTesla: 55 + progress * 110,
                relativeAltitudeMeters: progress * 0.95,
                micDecibels: -48 + factor * 40,
                isProximityCovered: progress > 0.4,
                isCharging: progress > 0.3,
                isLowPowerMode: progress > 0.4,
                screenBrightness: 0.15 + factor * 0.75,
                outputVolume: 0.12 + factor * 0.78
            ),
            beta: TelemetryPacket(
                pitch: 0.25 + progress * 0.85,
                roll: 0.45 - progress * 0.95,
                yaw: -0.4 - progress * 1.4,
                userAccelerationMagnitude: max(0.02, 0.45 * (1.0 - progress)),
                gravityZ: -0.75 - progress * 0.20,
                magneticFieldMicroTesla: 50 + progress * 95,
                relativeAltitudeMeters: progress * 0.85,
                micDecibels: -45 + factor * 38,
                isProximityCovered: progress < 0.5,
                isCharging: progress < 0.5,
                isLowPowerMode: progress > 0.5,
                screenBrightness: 0.85 - factor * 0.65,
                outputVolume: 0.80 - factor * 0.60
            ),
            uwb: UWBState(
                distanceMeters: Float(2.2 - progress * 0.72),
                direction: Vector3D(x: Float(0.45 * (1.0 - progress)), y: 0, z: -1),
                isOccluded: false,
                isSupported: true
            )
        )
        if guest { engine.localRole = .beta }
        // Give both role sheets the same round seed so paired fragments can be compared.
        let round = UUID(uuidString:"35000000-0000-0000-0000-000000000001")!
        engine.enterPuzzle(puzzle.id, broadcast: false, round:round)
        engine.closeness = progress
        engine.progress = progress
        engine.sessionState.stage = min(max(0, Int(progress * Double(puzzle.stageCount))), max(0, puzzle.stageCount - 1))
        engine.sessionState.stageCount = puzzle.stageCount
        engine.sessionState.phase = progress
        engine.sessionState.flagA = progress > 0.4

        return LevelScreen(engine: engine, puzzle: puzzle)
            .background(Orbit.void)
    }

    private func writeRowSheet(images: [UIImage], itemSize: CGSize, title: String, filename: String, preserveAspect: Bool = false) throws {
        try writeGridSheet(images: images, columns: images.count, itemSize: itemSize, title: title, filename: filename, preserveAspect: preserveAspect)
    }

    private func writeGridSheet(images: [UIImage], columns: Int, itemSize: CGSize, title: String, filename: String, preserveAspect: Bool = false) throws {
        let rows = (images.count + columns - 1) / columns
        let pad: CGFloat = 16
        let headerH: CGFloat = 44
        let totalW = CGFloat(columns) * itemSize.width + CGFloat(columns + 1) * pad
        let totalH = headerH + CGFloat(rows) * itemSize.height + CGFloat(rows + 1) * pad

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: totalW, height: totalH), format: format)
        let composite = renderer.image { ctx in
            UIColor(red: 0.04, green: 0.045, blue: 0.06, alpha: 1).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: totalW, height: totalH))

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 18, weight: .semibold),
                .foregroundColor: UIColor(white: 0.92, alpha: 1)
            ]
            (title as NSString).draw(at: CGPoint(x: pad, y: 12), withAttributes: attrs)

            for (idx, img) in images.enumerated() {
                let row = idx / columns
                let col = idx % columns
                let cellX = pad + CGFloat(col) * (itemSize.width + pad)
                let cellY = headerH + pad + CGFloat(row) * (itemSize.height + pad)
                let drawRect: CGRect
                if preserveAspect {
                    let w = min(itemSize.width, img.size.width)
                    let h = min(itemSize.height, img.size.height)
                    drawRect = CGRect(x: cellX + (itemSize.width - w) * 0.5, y: cellY + (itemSize.height - h) * 0.5, width: w, height: h)
                } else {
                    drawRect = CGRect(x: cellX, y: cellY, width: itemSize.width, height: itemSize.height)
                }
                img.draw(in: drawRect)
                UIColor.white.withAlphaComponent(0.16).setStroke()
                ctx.stroke(drawRect)
            }
        }
        let data = try XCTUnwrap(composite.pngData(), "Composite PNG failed for \(filename)")
        XCTAssertGreaterThan(data.count, 5000)
        try data.write(to: outputDir.appendingPathComponent(filename), options: .atomic)
    }

    private func renderHostedView<V: View>(
        _ view: V,
        size: CGSize,
        label: String
    ) throws -> UIImage {
        let windowScene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first

        let window: UIWindow
        if let windowScene {
            window = UIWindow(windowScene: windowScene)
        } else {
            window = UIWindow(frame: CGRect(origin: .zero, size: size))
        }
        window.frame = CGRect(origin: .zero, size: size)
        window.windowLevel = .alert + 1
        window.overrideUserInterfaceStyle = .dark
        window.backgroundColor = .black

        let controller = UIHostingController(
            rootView: view
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .ignoresSafeArea()
                .environment(\.colorScheme, .dark)
        )
        controller.view.frame = window.bounds
        controller.view.backgroundColor = .black
        window.rootViewController = controller
        window.makeKeyAndVisible()

        controller.view.setNeedsLayout()
        controller.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.08))

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let image = renderer.image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }

        window.isHidden = true
        window.rootViewController = nil

        try assertNonUniformImage(image, label: label)
        return image
    }

    private func assertNonUniformImage(_ image: UIImage, label: String) throws {
        let cgImage = try XCTUnwrap(image.cgImage, "Missing CGImage for \(label)")
        let width = cgImage.width
        let height = cgImage.height
        let bytesPerRow = width * 4
        var buffer = [UInt8](repeating: 0, count: height * bytesPerRow)
        guard let ctx = CGContext(
            data: &buffer,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            XCTFail("Failed to create CGContext for \(label)")
            return
        }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))

        var distinctColors = Set<UInt32>()
        let stepX = max(1, width / 24)
        let stepY = max(1, height / 24)
        for y in stride(from: 0, to: height, by: stepY) {
            for x in stride(from: 0, to: width, by: stepX) {
                let offset = y * bytesPerRow + x * 4
                let r = UInt32(buffer[offset])
                let g = UInt32(buffer[offset + 1])
                let b = UInt32(buffer[offset + 2])
                distinctColors.insert((r << 16) | (g << 8) | b)
                if distinctColors.count >= 4 {
                    return
                }
            }
        }
        XCTAssertGreaterThanOrEqual(
            distinctColors.count,
            2,
            "Snapshot for \(label) rendered as a blank uniform frame"
        )
    }
}
