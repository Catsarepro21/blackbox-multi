import SwiftUI
import UIKit
import XCTest
@testable import BlackboxMulti

/// Renders all core screens and all 60 puzzle screens via SwiftUI ImageRenderer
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

        let img1 = try renderImage(
            OnboardingView(engine: engineOnboarding)
                .frame(width: 393, height: 852)
                .clipped()
                .environment(\.colorScheme, scheme)
        )

        UserDefaults.standard.set(false, forKey: "atlas.duo")
        let img2 = try renderImage(
            GridView(engine: engineSolo, pair: {})
                .background(bg)
                .frame(width: 393, height: 852)
                .clipped()
                .environment(\.colorScheme, scheme)
        )

        UserDefaults.standard.set(true, forKey: "atlas.duo")
        let img3 = try renderImage(
            GridView(engine: engineCoop, pair: {})
                .background(bg)
                .frame(width: 393, height: 852)
                .clipped()
                .environment(\.colorScheme, scheme)
        )

        let img4 = try renderImage(
            PairingView(engine: enginePair, close: {})
                .background(bg)
                .frame(width: 393, height: 852)
                .clipped()
                .environment(\.colorScheme, scheme)
        )

        let images = [img1, img2, img3, img4]
        let pad: CGFloat = 16
        let totalW = CGFloat(images.count) * 393 + CGFloat(images.count + 1) * pad
        let totalH = 852 + pad * 2
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: totalW, height: totalH))
        let composite = renderer.image { ctx in
            UIColor(scheme == .dark ? Color(red: 0.071, green: 0.071, blue: 0.071) : Color(red: 0.957, green: 0.945, blue: 0.918)).setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: totalW, height: totalH))
            for (idx, img) in images.enumerated() {
                let x = pad + CGFloat(idx) * (393 + pad)
                let rect = CGRect(x: x, y: pad, width: 393, height: 852)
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
        let bg = SwissTheme(colorScheme: .light).background

        let sheet = VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title2.monospaced().bold())
                .foregroundStyle(SwissTheme(colorScheme: .light).ink)
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(0..<columns, id: \.self) { col in
                        let idx = row * columns + col
                        if idx < puzzles.count {
                            self.puzzlePreviewCard(for: puzzles[idx])
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(bg)
        .environment(\.colorScheme, .light)

        let image = try renderImage(sheet)
        let data = try XCTUnwrap(image.pngData(), "PNG encoding failed for \(filename)")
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
            .frame(width: 280, height: 520)
            .clipped()
            .border(Color.black.opacity(0.25))
    }

    private func renderImage<V: View>(_ view: V) throws -> UIImage {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1.0
        let image = try XCTUnwrap(renderer.uiImage, "ImageRenderer returned nil")
        XCTAssertGreaterThan(image.size.width, 100)
        XCTAssertGreaterThan(image.size.height, 100)
        return image
    }
}
