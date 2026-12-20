import SwiftUI
import UIKit
import XCTest
@testable import BlackboxMulti

/// Renders all core screens and all 60 puzzle screens via a scene-attached UIWindow + UIHostingController
/// into crisp contact-sheet PNGs in `/tmp/blackbox-snapshots` for visual QA.
@MainActor
final class ScreenSnapshotTests: XCTestCase {
    private let outputDir = URL(fileURLWithPath: "/tmp/blackbox-snapshots")

    func testRenderAllScreensAndAll60Puzzles() throws {
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        // 1. Core screens (Onboarding, Grid Solo, Grid Together, Pairing) in Light & Dark
        try renderCoreSheet(scheme: .light, filename: "core_screens_light.png")
        try renderCoreSheet(scheme: .dark, filename: "core_screens_dark.png")

        // 2. All 30 Solo puzzle screens (2 sheets of 15)
        let solo = PuzzleRegistry.soloPuzzles
        XCTAssertEqual(solo.count, 30)
        try renderPuzzleSheet(puzzles: Array(solo.prefix(15)), title: "SOLO 01-15", filename: "solo_puzzles_1.png")
        try renderPuzzleSheet(puzzles: Array(solo.dropFirst(15)), title: "SOLO 16-30", filename: "solo_puzzles_2.png")

        // 3. All 30 Co-Op puzzle screens (2 sheets of 15)
        let coop = PuzzleRegistry.coopPuzzles
        XCTAssertEqual(coop.count, 30)
        try renderPuzzleSheet(puzzles: Array(coop.prefix(15)), title: "COOP 01-15", filename: "coop_puzzles_1.png")
        try renderPuzzleSheet(puzzles: Array(coop.dropFirst(15)), title: "COOP 16-30", filename: "coop_puzzles_2.png")
    }

    private func renderCoreSheet(scheme: ColorScheme, filename: String) throws {
        let suite = "com.blackboxmulti.snap.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let previousDuo = UserDefaults.standard.object(forKey: "atlas.duo")
        defer {
            if let previousDuo {
                UserDefaults.standard.set(previousDuo, forKey: "atlas.duo")
            } else {
                UserDefaults.standard.removeObject(forKey: "atlas.duo")
            }
        }

        let engineOnboarding = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        let engineSolo = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engineSolo.solvedIDs = ["incline", "pendulum", "compass-rose"]
        let engineCoop = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)
        engineCoop.connectionState = .connected
        engineCoop.peerUWB = true
        engineCoop.solvedIDs = ["twins", "waltz"]
        let enginePair = PuzzleEngine(userDefaults: defaults, supportsUWB: true, startHardwareLoop: false)

        let bg = SwissTheme(colorScheme: scheme).background
        let phoneSize = CGSize(width: 393, height: 852)

        let img1 = try renderHostedView(
            OnboardingView(engine: engineOnboarding),
            size: phoneSize,
            scheme: scheme,
            label: "Onboarding-\(scheme)"
        )

        UserDefaults.standard.set(false, forKey: "atlas.duo")
        let img2 = try renderHostedView(
            GridView(engine: engineSolo, pair: {}).background(bg),
            size: phoneSize,
            scheme: scheme,
            label: "GridSolo-\(scheme)"
        )

        UserDefaults.standard.set(true, forKey: "atlas.duo")
        let img3 = try renderHostedView(
            GridView(engine: engineCoop, pair: {}).background(bg),
            size: phoneSize,
            scheme: scheme,
            label: "GridCoop-\(scheme)"
        )

        let img4 = try renderHostedView(
            PairingView(engine: enginePair, close: {}).background(bg),
            size: phoneSize,
            scheme: scheme,
            label: "Pairing-\(scheme)"
        )

        let images = [img1, img2, img3, img4]
        let pad: CGFloat = 16
        let totalW = CGFloat(images.count) * phoneSize.width + CGFloat(images.count + 1) * pad
        let totalH = phoneSize.height + pad * 2
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: totalW, height: totalH), format: format)
        let composite = renderer.image { ctx in
            let bgColor = scheme == .dark
                ? UIColor(red: 0.071, green: 0.071, blue: 0.071, alpha: 1)
                : UIColor(red: 0.957, green: 0.945, blue: 0.918, alpha: 1)
            bgColor.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: totalW, height: totalH))
            for (idx, img) in images.enumerated() {
                let x = pad + CGFloat(idx) * (phoneSize.width + pad)
                let rect = CGRect(x: x, y: pad, width: phoneSize.width, height: phoneSize.height)
                img.draw(in: rect)
                UIColor.gray.withAlphaComponent(0.35).setStroke()
                ctx.stroke(rect)
            }
        }
        let data = try XCTUnwrap(composite.pngData(), "Composite PNG failed for \(filename)")
        XCTAssertGreaterThan(data.count, 5000)
        try data.write(to: outputDir.appendingPathComponent(filename), options: .atomic)
    }

    private func renderPuzzleSheet(puzzles: [any CoopPuzzle], title: String, filename: String) throws {
        let columns = 5
        let rows = (puzzles.count + columns - 1) / columns
        let cardSize = CGSize(width: 280, height: 520)
        let pad: CGFloat = 12
        let headerH: CGFloat = 44

        var cardImages: [UIImage] = []
        cardImages.reserveCapacity(puzzles.count)
        for puzzle in puzzles {
            let img = try renderHostedView(
                puzzlePreviewCard(for: puzzle),
                size: cardSize,
                scheme: .light,
                label: "Puzzle-\(puzzle.id)"
            )
            cardImages.append(img)
        }

        let totalW = CGFloat(columns) * cardSize.width + CGFloat(columns + 1) * pad
        let totalH = headerH + CGFloat(rows) * cardSize.height + CGFloat(rows + 1) * pad
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: totalW, height: totalH), format: format)
        let composite = renderer.image { ctx in
            UIColor(red: 0.957, green: 0.945, blue: 0.918, alpha: 1).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: totalW, height: totalH))

            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 22, weight: .bold),
                .foregroundColor: UIColor(red: 0.08, green: 0.08, blue: 0.08, alpha: 1),
            ]
            (title as NSString).draw(at: CGPoint(x: pad, y: 12), withAttributes: attrs)

            for (idx, img) in cardImages.enumerated() {
                let row = idx / columns
                let col = idx % columns
                let x = pad + CGFloat(col) * (cardSize.width + pad)
                let y = headerH + pad + CGFloat(row) * (cardSize.height + pad)
                let rect = CGRect(x: x, y: y, width: cardSize.width, height: cardSize.height)
                img.draw(in: rect)
                UIColor.black.withAlphaComponent(0.25).setStroke()
                ctx.stroke(rect)
            }
        }

        let data = try XCTUnwrap(composite.pngData(), "PNG encoding failed for \(filename)")
        XCTAssertGreaterThan(data.count, 5000)
        try data.write(to: outputDir.appendingPathComponent(filename), options: .atomic)
    }

    private func puzzlePreviewCard(for puzzle: any CoopPuzzle) -> some View {
        let engine = PuzzleEngine(supportsUWB: true, startHardwareLoop: false)
        engine.applySimulatorOverride(
            enabled: true,
            alpha: TelemetryPacket(
                pitch: 0.72,
                roll: 0.48,
                yaw: 1.1,
                userAccelerationMagnitude: 0.45,
                gravityZ: -0.7,
                magneticFieldMicroTesla: 135,
                relativeAltitudeMeters: 0.65,
                micDecibels: -22,
                isProximityCovered: true,
                isCharging: true,
                isLowPowerMode: true,
                screenBrightness: 0.78,
                outputVolume: 0.65
            ),
            beta: TelemetryPacket(
                pitch: 0.65,
                roll: -0.45,
                yaw: -1.1,
                userAccelerationMagnitude: 0.35,
                gravityZ: -0.8,
                magneticFieldMicroTesla: 95,
                relativeAltitudeMeters: 0.55,
                micDecibels: -18,
                isProximityCovered: false,
                isCharging: false,
                isLowPowerMode: false,
                screenBrightness: 0.32,
                outputVolume: 0.45
            ),
            uwb: UWBState(distanceMeters: 1.35, direction: Vector3D(x: 0.15, y: 0, z: -1), isOccluded: false, isSupported: true)
        )
        engine.enterPuzzle(puzzle.id, broadcast: false)
        engine.closeness = 0.65
        engine.progress = 0.45
        engine.sessionState.stage = min(1, max(0, puzzle.stageCount - 1))
        engine.sessionState.stageCount = puzzle.stageCount
        engine.sessionState.phase = 0.62
        engine.sessionState.flagA = true

        return LevelScreen(engine: engine, puzzle: puzzle)
            .background(SwissTheme(colorScheme: .light).background)
    }

    private func renderHostedView<V: View>(
        _ view: V,
        size: CGSize,
        scheme: ColorScheme,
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
        window.overrideUserInterfaceStyle = (scheme == .dark) ? .dark : .light

        let bgColor = scheme == .dark
            ? UIColor(red: 0.071, green: 0.071, blue: 0.071, alpha: 1)
            : UIColor(red: 0.957, green: 0.945, blue: 0.918, alpha: 1)
        window.backgroundColor = bgColor

        let controller = UIHostingController(
            rootView: view
                .frame(width: size.width, height: size.height)
                .environment(\.colorScheme, scheme)
        )
        controller.view.frame = window.bounds
        controller.view.backgroundColor = bgColor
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
