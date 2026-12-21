import SwiftUI
import Foundation

/// Core visual identity, restrained luminance primitives, custom geometric puzzle glyphs,
/// and adaptive performance gating for Orbit.
enum OrbitPalette {
    static let oledBlack = Color.black
    static let obsidian = Color(red: 0.028, green: 0.034, blue: 0.052)
    static let deepSlate = Color(red: 0.065, green: 0.078, blue: 0.112)
    static let starlight = Color(red: 0.945, green: 0.960, blue: 0.985)
    static let dimStarlight = Color(red: 0.58, green: 0.63, blue: 0.72)

    // Curated luminous astronomical accents (high craft, never garish neon)
    static let celestialCyan = Color(red: 0.36, green: 0.88, blue: 1.00)  // #5CE1FF
    static let solarAmber = Color(red: 1.00, green: 0.71, blue: 0.28)     // #FFB547
    static let lunarViolet = Color(red: 0.67, green: 0.57, blue: 0.99)    // #AB91FC
    static let auroraMint = Color(red: 0.29, green: 0.89, blue: 0.71)     // #4AE3B5
    static let coralPulse = Color(red: 1.00, green: 0.45, blue: 0.45)     // #FF7373
    static let roseQuartz = Color(red: 0.96, green: 0.47, blue: 0.71)     // #F578B5

    static let ordered: [Color] = [
        celestialCyan, solarAmber, lunarViolet, auroraMint, coralPulse, roseQuartz
    ]
}

/// Adaptive frame-rate and motion gating honoring Reduce Motion, Low Power Mode, and scene lifecycle.
enum OrbitPerformance {
    static var isLowPowerMode: Bool {
        ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    static func frameInterval(reduceMotion: Bool, active: Bool = true, idle: Bool = false) -> TimeInterval {
        if !active || reduceMotion { return 1.0 }
        if isLowPowerMode { return idle ? 1.0 / 12.0 : 1.0 / 24.0 }
        return idle ? 1.0 / 24.0 : 1.0 / 60.0
    }

    static func shouldPause(scenePhase: ScenePhase, reduceMotion: Bool, stationary: Bool = false) -> Bool {
        scenePhase != .active || reduceMotion || stationary
    }
}

/// Reusable restrained-bloom drawing primitives for SwiftUI `Canvas`.
enum OrbitDraw {
    static func clamp01(_ value: Double) -> Double {
        max(0.0, min(1.0, value))
    }

    /// Dual-pass luminous stroke: subtle outer bloom + crisp mathematical hairline.
    static func luminousStroke(
        _ context: inout GraphicsContext,
        path: Path,
        color: Color,
        lineWidth: CGFloat = 1.6,
        glowWidth: CGFloat = 7.0,
        glowOpacity: Double = 0.20,
        lineCap: CGLineCap = .round,
        lineJoin: CGLineJoin = .round,
        dash: [CGFloat] = []
    ) {
        if glowOpacity > 0.005 {
            context.stroke(
                path,
                with: .color(color.opacity(glowOpacity)),
                style: StrokeStyle(lineWidth: glowWidth, lineCap: lineCap, lineJoin: lineJoin, dash: dash)
            )
        }
        context.stroke(
            path,
            with: .color(color),
            style: StrokeStyle(lineWidth: lineWidth, lineCap: lineCap, lineJoin: lineJoin, dash: dash)
        )
    }

    /// Soft radial luminance halo (no harsh GPU blur filters required).
    static func radialBloom(
        _ context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color,
        intensity: Double = 0.24
    ) {
        guard radius > 1, intensity > 0.005 else { return }
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [
                    color.opacity(intensity),
                    color.opacity(intensity * 0.38),
                    color.opacity(0.0)
                ]),
                center: center,
                startRadius: 0,
                endRadius: radius
            )
        )
    }

    /// Crisp celestial orb with subtle corona and luminous white-hot core.
    static func celestialBody(
        _ context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color,
        coreFraction: CGFloat = 0.45,
        bloomScale: CGFloat = 2.6,
        bloomIntensity: Double = 0.30
    ) {
        radialBloom(&context, center: center, radius: radius * bloomScale, color: color, intensity: bloomIntensity)
        let bodyRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: bodyRect), with: .color(color))
        let coreR = radius * coreFraction
        if coreR >= 1.2 {
            let coreRect = CGRect(x: center.x - coreR, y: center.y - coreR, width: coreR * 2, height: coreR * 2)
            context.fill(Path(ellipseIn: coreRect), with: .color(OrbitPalette.starlight.opacity(0.92)))
        }
    }

    /// Precision astrolabe reference ring with optional degree tick marks.
    static func astrolabeRing(
        _ context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color,
        ticks: Int = 0,
        tickLength: CGFloat = 4.0,
        lineWidth: CGFloat = 0.9
    ) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.stroke(Path(ellipseIn: rect), with: .color(color), style: StrokeStyle(lineWidth: lineWidth))
        guard ticks > 0 else { return }
        var tickPath = Path()
        for i in 0..<ticks {
            let a = Double(i) * (2.0 * .pi / Double(ticks))
            let len = i.isMultiple(of: max(1, ticks / 4)) ? tickLength * 1.6 : tickLength
            let p1 = CGPoint(x: center.x + CGFloat(cos(a)) * (radius - len * 0.5),
                             y: center.y + CGFloat(sin(a)) * (radius - len * 0.5))
            let p2 = CGPoint(x: center.x + CGFloat(cos(a)) * (radius + len * 0.5),
                             y: center.y + CGFloat(sin(a)) * (radius + len * 0.5))
            tickPath.move(to: p1)
            tickPath.addLine(to: p2)
        }
        context.stroke(tickPath, with: .color(color.opacity(0.85)), style: StrokeStyle(lineWidth: 0.8))
    }

    /// Regular polygon path centered at `center`.
    static func polygonPath(
        center: CGPoint,
        radius: CGFloat,
        sides: Int,
        rotation: Double = -.pi * 0.5
    ) -> Path {
        var path = Path()
        guard sides >= 3 else { return path }
        for i in 0..<sides {
            let angle = rotation + Double(i) * (2.0 * .pi / Double(sides))
            let pt = CGPoint(
                x: center.x + CGFloat(cos(angle)) * radius,
                y: center.y + CGFloat(sin(angle)) * radius
            )
            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
        }
        path.closeSubpath()
        return path
    }

    /// Subtle integrated orbital progress arc around a focal structure.
    static func harmonicProgressArc(
        _ context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        progress: Double,
        color: Color,
        lineWidth: CGFloat = 2.2
    ) {
        let clamped = clamp01(progress)
        guard clamped > 0.005 else { return }
        var arc = Path()
        arc.addArc(
            center: center,
            radius: radius,
            startAngle: .radians(-.pi * 0.5),
            endAngle: .radians(-.pi * 0.5 + clamped * 2.0 * .pi),
            clockwise: false
        )
        luminousStroke(&context, path: arc, color: color, lineWidth: lineWidth, glowWidth: lineWidth * 3.5, glowOpacity: 0.24)
    }

    /// Deterministic hash in 0...1 for procedural star/puzzle variation.
    static func hash01(_ seed: Int) -> Double {
        var x = UInt64(bitPattern: Int64(seed &* 0x9E3779B1))
        x ^= x >> 33
        x &*= 0xff51afd7ed558ccd
        x ^= x >> 33
        x &*= 0xc4ceb9fe1a85ec53
        x ^= x >> 33
        return Double(x & 0xFFFF_FFFF) / Double(UInt32.max)
    }

    static func puzzleSeed(_ id: String) -> Int {
        id.unicodeScalars.reduce(5381) { (($0 << 5) &+ $0) &+ Int($1.value) }
    }
}

/// Custom mathematical geometric emblems drawn inside constellation stars (replaces generic SF Symbols).
enum OrbitGlyph {
    enum Archetype: Sendable {
        case inclination, orbitArc, solarDisc, lunarCrescent, eclipseRing
        case acousticWave, powerConduit, magneticDipole, prismDiamond
        case gyroSphere, apertureBlades, altitudeSteps, binaryLink, phaseSplit
    }

    static func archetype(for puzzleID: String) -> Archetype {
        switch puzzleID {
        case "incline", "port", "bookends", "right-angle", "domino":
            return .inclination
        case "keystone", "prism-lock", "gravity-well", "coin-flip", "flip-flop":
            return .prismDiamond
        case "sundial", "dimmer-sweep", "switch-horizon", "twins", "light-wave", "see-saw":
            return .solarDisc
        case "blackout", "night-watch", "switch-twilight":
            return .lunarCrescent
        case "eclipse", "solo-stillness", "blind-and-loud", "covert-ops":
            return .eclipseRing
        case "solo-contrast", "volume-ladder", "whisper-shout", "echo-clap", "switch-hush",
             "duet-echo", "crescendo", "volume-chorus", "crossfade", "silent-march":
            return .acousticWave
        case "reserve", "anchor", "power-cycle", "switch-reserve", "power-handoff", "relay", "equivalent-exchange":
            return .powerConduit
        case "solo-polarity", "north-star", "flux-sweep", "magnetic-bridge":
            return .magneticDipole
        case "compass-rose", "horizon-spin", "equilibrium", "counter-spin", "waltz", "pendulum", "metronome":
            return .gyroSphere
        case "shutter", "shutter-duo", "heartbeat", "morse-dash", "kinetic-jolt":
            return .apertureBlades
        case "staircase", "elevator", "switch-scale":
            return .altitudeSteps
        case "tether", "accord", "orbit", "mirror", "passing-baton", "sync-pulse":
            return .binaryLink
        case "switch-phase":
            return .phaseSplit
        default:
            return .orbitArc
        }
    }

    static func draw(
        for puzzleID: String,
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        let style = StrokeStyle(lineWidth: max(1.15, radius * 0.13), lineCap: .round, lineJoin: .round)
        var path = Path()

        if let mark = NovaMark.path(puzzleID, center: center, radius: radius) {
            context.stroke(mark, with: .color(color), style: style)
            return
        }
        switch archetype(for: puzzleID) {
        case .inclination:
            path.move(to: CGPoint(x: center.x - radius * 0.72, y: center.y + radius * 0.45))
            path.addLine(to: CGPoint(x: center.x + radius * 0.72, y: center.y + radius * 0.45))
            path.move(to: CGPoint(x: center.x - radius * 0.55, y: center.y + radius * 0.45))
            path.addLine(to: CGPoint(x: center.x + radius * 0.48, y: center.y - radius * 0.55))
            path.addArc(center: CGPoint(x: center.x - radius * 0.55, y: center.y + radius * 0.45),
                        radius: radius * 0.52, startAngle: .degrees(-44), endAngle: .degrees(0), clockwise: false)
            context.stroke(path, with: .color(color), style: style)

        case .prismDiamond:
            let diamond = OrbitDraw.polygonPath(center: center, radius: radius * 0.78, sides: 4)
            context.stroke(diamond, with: .color(color), style: style)
            let inner = OrbitDraw.polygonPath(center: center, radius: radius * 0.30, sides: 4)
            context.fill(inner, with: .color(color.opacity(0.85)))

        case .solarDisc:
            let core = CGRect(x: center.x - radius * 0.32, y: center.y - radius * 0.32, width: radius * 0.64, height: radius * 0.64)
            context.fill(Path(ellipseIn: core), with: .color(color))
            for i in 0..<8 {
                let a = Double(i) * .pi / 4.0
                path.move(to: CGPoint(x: center.x + CGFloat(cos(a)) * radius * 0.52, y: center.y + CGFloat(sin(a)) * radius * 0.52))
                path.addLine(to: CGPoint(x: center.x + CGFloat(cos(a)) * radius * 0.82, y: center.y + CGFloat(sin(a)) * radius * 0.82))
            }
            context.stroke(path, with: .color(color), style: style)

        case .lunarCrescent:
            path.addArc(center: center, radius: radius * 0.66, startAngle: .degrees(-55), endAngle: .degrees(135), clockwise: false)
            path.addArc(center: CGPoint(x: center.x + radius * 0.24, y: center.y - radius * 0.16),
                        radius: radius * 0.52, startAngle: .degrees(125), endAngle: .degrees(-65), clockwise: true)
            path.closeSubpath()
            context.stroke(path, with: .color(color), style: style)

        case .eclipseRing:
            let outer = CGRect(x: center.x - radius * 0.68, y: center.y - radius * 0.68, width: radius * 1.36, height: radius * 1.36)
            context.stroke(Path(ellipseIn: outer), with: .color(color), style: style)
            let occ = CGRect(x: center.x - radius * 0.34, y: center.y - radius * 0.50, width: radius * 0.96, height: radius * 0.96)
            context.fill(Path(ellipseIn: occ), with: .color(color.opacity(0.32)))

        case .acousticWave:
            for idx in -2...2 {
                let x = center.x + CGFloat(idx) * radius * 0.30
                let h = radius * (idx == 0 ? 0.78 : (abs(idx) == 1 ? 0.50 : 0.24))
                path.move(to: CGPoint(x: x, y: center.y - h))
                path.addLine(to: CGPoint(x: x, y: center.y + h))
            }
            context.stroke(path, with: .color(color), style: style)

        case .powerConduit:
            path.move(to: CGPoint(x: center.x + radius * 0.14, y: center.y - radius * 0.78))
            path.addLine(to: CGPoint(x: center.x - radius * 0.36, y: center.y + radius * 0.04))
            path.addLine(to: CGPoint(x: center.x + radius * 0.04, y: center.y + radius * 0.04))
            path.addLine(to: CGPoint(x: center.x - radius * 0.14, y: center.y + radius * 0.78))
            context.stroke(path, with: .color(color), style: style)

        case .magneticDipole:
            let top = CGPoint(x: center.x, y: center.y - radius * 0.65)
            let bot = CGPoint(x: center.x, y: center.y + radius * 0.65)
            for s in [-1.0, 1.0] {
                path.move(to: top)
                path.addCurve(to: bot,
                              control1: CGPoint(x: center.x + CGFloat(s) * radius * 0.85, y: center.y - radius * 0.35),
                              control2: CGPoint(x: center.x + CGFloat(s) * radius * 0.85, y: center.y + radius * 0.35))
            }
            context.stroke(path, with: .color(color), style: style)
            context.fill(Path(ellipseIn: CGRect(x: center.x - 2, y: center.y - 2, width: 4, height: 4)), with: .color(color))

        case .gyroSphere:
            let r = radius * 0.72
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r * 0.42, width: r * 2, height: r * 0.84)),
                           with: .color(color), style: style)
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r * 0.42, y: center.y - r, width: r * 0.84, height: r * 2)),
                           with: .color(color.opacity(0.8)), style: style)

        case .apertureBlades:
            let hex = OrbitDraw.polygonPath(center: center, radius: radius * 0.74, sides: 6)
            context.stroke(hex, with: .color(color), style: style)
            let tri = OrbitDraw.polygonPath(center: center, radius: radius * 0.34, sides: 3)
            context.stroke(tri, with: .color(color.opacity(0.85)), style: style)

        case .altitudeSteps:
            for step in 0..<3 {
                let y = center.y + radius * 0.48 - CGFloat(step) * radius * 0.48
                let w = radius * (1.2 - CGFloat(step) * 0.25)
                path.move(to: CGPoint(x: center.x - w * 0.5, y: y))
                path.addLine(to: CGPoint(x: center.x + w * 0.5, y: y))
            }
            context.stroke(path, with: .color(color), style: style)

        case .binaryLink:
            let r = radius * 0.46
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r * 1.45, y: center.y - r, width: r * 2, height: r * 2)),
                           with: .color(color), style: style)
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r * 0.55, y: center.y - r, width: r * 2, height: r * 2)),
                           with: .color(color.opacity(0.75)), style: style)

        case .phaseSplit:
            let r = radius * 0.68
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                           with: .color(color), style: style)
            var half = Path()
            half.addArc(center: center, radius: r, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
            half.closeSubpath()
            context.fill(half, with: .color(color.opacity(0.85)))

        case .orbitArc:
            let r = radius * 0.68
            context.stroke(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                           with: .color(color.opacity(0.75)), style: style)
            context.fill(Path(ellipseIn: CGRect(x: center.x - radius * 0.22, y: center.y - radius * 0.22, width: radius * 0.44, height: radius * 0.44)),
                         with: .color(color))
        }
    }
}

/// Multi-layer parallax starfield cached deterministically with zero per-frame heap allocations.
struct OrbitStarfield: View {
    var parallaxOffset: CGSize = .zero
    var zoom: CGFloat = 1.0
    var tint: Color = OrbitPalette.celestialCyan

    private struct StarData: Sendable {
        let nx: CGFloat
        let ny: CGFloat
        let size: CGFloat
        let opacity: Double
        let layer: Int
    }

    private static let cachedStars: [StarData] = (0..<110).map { i in
        let nx = CGFloat(OrbitDraw.hash01(i * 31 + 7))
        let ny = CGFloat(OrbitDraw.hash01(i * 73 + 19))
        let layer = i % 3
        let size: CGFloat = layer == 2 ? (i % 9 == 0 ? 2.1 : 1.4) : (layer == 1 ? 1.15 : 0.85)
        let opacity: Double = layer == 2 ? 0.34 : (layer == 1 ? 0.20 : 0.11)
        return StarData(nx: nx, ny: ny, size: size, opacity: opacity, layer: layer)
    }

    var body: some View {
        Canvas(rendersAsynchronously: true) { context, size in
            guard size.width > 1, size.height > 1 else { return }
            let factors: [CGFloat] = [0.05, 0.12, 0.22]
            for star in Self.cachedStars {
                let f = factors[star.layer]
                var x = (star.nx * size.width + parallaxOffset.width * f).truncatingRemainder(dividingBy: size.width)
                var y = (star.ny * size.height + parallaxOffset.height * f).truncatingRemainder(dividingBy: size.height)
                if x < 0 { x += size.width }
                if y < 0 { y += size.height }
                let d = star.size * (0.92 + min(0.25, (zoom - 1.0) * 0.15))
                let color = star.layer == 2 && star.size > 1.8 ? tint.opacity(star.opacity * 1.15) : OrbitPalette.starlight.opacity(star.opacity)
                context.fill(Path(ellipseIn: CGRect(x: x - d * 0.5, y: y - d * 0.5, width: d, height: d)), with: .color(color))
            }
        }
        .background(OrbitPalette.oledBlack)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
