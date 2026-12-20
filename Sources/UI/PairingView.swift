import SwiftUI

/// Compact binary orbital indicator inside the map's bottom capsule.
/// Visualizes searching, detecting/connecting, and synchronized connected states wordlessly.
struct LinkOrbit: View {
    let state: ConnectionState
    var partnerActive: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    private var linked: Bool { state == .connected }

    var body: some View {
        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active, idle: true),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced, stationary: linked && !partnerActive)
        )) { clock in
            let t = reduced ? 0.0 : clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let colA = OrbitPalette.celestialCyan
                let colB = OrbitPalette.solarAmber

                switch state {
                case .idle, .searching:
                    // Single luminous star emitting slow sonar gravitational ripples
                    let pulse = (t * 0.55).truncatingRemainder(dividingBy: 1.0)
                    let r1 = CGFloat(6 + pulse * 14)
                    context.stroke(
                        Path(ellipseIn: CGRect(x: c.x - r1, y: c.y - r1, width: r1 * 2, height: r1 * 2)),
                        with: .color(colA.opacity((1.0 - pulse) * 0.55)),
                        style: StrokeStyle(lineWidth: 1.1)
                    )
                    let pulse2 = (t * 0.55 + 0.5).truncatingRemainder(dividingBy: 1.0)
                    let r2 = CGFloat(6 + pulse2 * 14)
                    context.stroke(
                        Path(ellipseIn: CGRect(x: c.x - r2, y: c.y - r2, width: r2 * 2, height: r2 * 2)),
                        with: .color(colA.opacity((1.0 - pulse2) * 0.45)),
                        style: StrokeStyle(lineWidth: 0.9)
                    )
                    OrbitDraw.celestialBody(&context, center: c, radius: 4.2, color: colA, bloomScale: 2.2)

                case .peerDetected:
                    // Partner star detected at periphery with faint harmonic ping
                    let angle = t * 1.4
                    let pA = CGPoint(x: c.x - 9, y: c.y)
                    let pB = CGPoint(x: c.x + 11 + CGFloat(cos(angle)) * 2.5, y: c.y + CGFloat(sin(angle)) * 3.5)
                    OrbitDraw.celestialBody(&context, center: pA, radius: 4.0, color: colA, bloomScale: 2.1)
                    OrbitDraw.celestialBody(&context, center: pB, radius: 3.4, color: colB.opacity(0.85), bloomScale: 2.3)

                case .connecting:
                    // Two stars spiraling inward on a capture trajectory with a nascent filament
                    let spread: CGFloat = 10.5 - CGFloat(sin(t * 2.2) * 2.0)
                    let angle = t * 2.4
                    let pA = CGPoint(x: c.x + CGFloat(cos(angle)) * spread, y: c.y + CGFloat(sin(angle)) * spread * 0.65)
                    let pB = CGPoint(x: c.x - CGFloat(cos(angle)) * spread, y: c.y - CGFloat(sin(angle)) * spread * 0.65)

                    var bridge = Path()
                    bridge.move(to: pA)
                    bridge.addLine(to: pB)
                    context.stroke(bridge, with: .color(OrbitPalette.starlight.opacity(0.42)), style: StrokeStyle(lineWidth: 1.0, dash: [2, 3]))
                    OrbitDraw.celestialBody(&context, center: pA, radius: 3.8, color: colA, bloomScale: 2.1)
                    OrbitDraw.celestialBody(&context, center: pB, radius: 3.8, color: colB, bloomScale: 2.1)

                case .connected:
                    // Synchronized complementary binary orbit
                    let sep: CGFloat = 5.5
                    let r: CGFloat = 9.5
                    let left = CGPoint(x: c.x - sep, y: c.y)
                    let right = CGPoint(x: c.x + sep, y: c.y)

                    OrbitDraw.luminousStroke(
                        &context,
                        path: Path(ellipseIn: CGRect(x: left.x - r, y: left.y - r, width: r * 2, height: r * 2)),
                        color: colA.opacity(0.92),
                        lineWidth: 1.35,
                        glowWidth: 4.5,
                        glowOpacity: 0.22
                    )
                    OrbitDraw.luminousStroke(
                        &context,
                        path: Path(ellipseIn: CGRect(x: right.x - r, y: right.y - r, width: r * 2, height: r * 2)),
                        color: colB.opacity(0.92),
                        lineWidth: 1.35,
                        glowWidth: 4.5,
                        glowOpacity: 0.22
                    )
                    let satA = CGPoint(x: left.x + CGFloat(cos(t * 1.4)) * r, y: left.y + CGFloat(sin(t * 1.4)) * r)
                    let satB = CGPoint(x: right.x + CGFloat(cos(t * 1.4 + .pi)) * r, y: right.y + CGFloat(sin(t * 1.4 + .pi)) * r)
                    context.fill(Path(ellipseIn: CGRect(x: satA.x - 2, y: satA.y - 2, width: 4, height: 4)), with: .color(OrbitPalette.starlight))
                    context.fill(Path(ellipseIn: CGRect(x: satB.x - 2, y: satB.y - 2, width: 4, height: 4)), with: .color(OrbitPalette.starlight))
                }
            }
        }
        .frame(width: 46, height: 40)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        switch state {
        case .connected: return "Connected to nearby player"
        case .peerDetected:
                    // Partner star detected at periphery with faint harmonic ping
                    let angle = t * 1.4
                    let pA = CGPoint(x: c.x - 9, y: c.y)
                    let pB = CGPoint(x: c.x + 11 + CGFloat(cos(angle)) * 2.5, y: c.y + CGFloat(sin(angle)) * 3.5)
                    OrbitDraw.celestialBody(&context, center: pA, radius: 4.0, color: colA, bloomScale: 2.1)
                    OrbitDraw.celestialBody(&context, center: pB, radius: 3.4, color: colB.opacity(0.85), bloomScale: 2.3)

                case .peerDetected: return "Nearby player detected"
        case .connecting: return "Establishing connection with nearby player"
        case .searching, .idle: return "Looking for one nearby player"
        }
    }
}

/// Atmospheric sky-level multiplayer discovery visual rendered softly over the dimmed Co-op map
/// while automatically searching or establishing a nearby link. Zero text, zero pairing menus.
struct MultiplayerSkyAura: View {
    let state: ConnectionState

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active, idle: true),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced)
        )) { clock in
            let t = reduced ? 0.45 : clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let center = CGPoint(x: size.width * 0.5, y: size.height * 0.46)
                let maxR = min(size.width, size.height) * 0.36
                let isConnecting = state == .connecting || state == .peerDetected

                // 3 expanding harmonic discovery rings
                for i in 0..<3 {
                    let speed = isConnecting ? 0.42 : 0.22
                    let raw = (t * speed + Double(i) / 3.0).truncatingRemainder(dividingBy: 1.0)
                    let phase = raw < 0 ? raw + 1.0 : raw
                    let r = maxR * CGFloat(0.18 + phase * 0.82)
                    let fade = (1.0 - phase) * (isConnecting ? 0.42 : 0.24)
                    let color = isConnecting ? OrbitPalette.solarAmber : OrbitPalette.celestialCyan
                    context.stroke(
                        Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)),
                        with: .color(color.opacity(fade)),
                        style: StrokeStyle(lineWidth: 1.1, dash: isConnecting ? [] : [4, 8])
                    )
                }

                // Local celestial beacon at center
                OrbitDraw.celestialBody(&context, center: center, radius: 6.5, color: OrbitPalette.celestialCyan, bloomScale: 3.0, bloomIntensity: 0.28)

                // Detecting / Establishing Connection: partner star approaches along a spiral
                if isConnecting {
                    let orbitR = maxR * 0.34
                    let a = t * 1.6
                    let partner = CGPoint(x: center.x + CGFloat(cos(a)) * orbitR, y: center.y + CGFloat(sin(a)) * orbitR * 0.7)
                    var link = Path()
                    link.move(to: center)
                    link.addLine(to: partner)
                    OrbitDraw.luminousStroke(&context, path: link, color: OrbitPalette.starlight.opacity(0.45), lineWidth: 1.0, glowOpacity: 0.16, dash: [3, 5])
                    OrbitDraw.celestialBody(&context, center: partner, radius: 5.5, color: OrbitPalette.solarAmber, bloomScale: 2.8, bloomIntensity: 0.30)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Top-of-level binary presence indicator for Co-op puzzles showing role, live partner interaction,
/// temporary interruption (`waitingForPeer`), and smooth reconnection.
struct PartnerConnectionBadge: View {
    let isHost: Bool
    let accent: Color
    let isInterrupted: Bool
    let partnerActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.animation(
            minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced, active: scenePhase == .active, idle: true),
            paused: OrbitPerformance.shouldPause(scenePhase: scenePhase, reduceMotion: reduced, stationary: !isInterrupted && !partnerActive)
        )) { clock in
            let t = reduced ? 0.0 : clock.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                let sep: CGFloat = isInterrupted ? 14 : 9
                let left = CGPoint(x: c.x - sep, y: c.y)
                let right = CGPoint(x: c.x + sep, y: c.y)

                // Connecting filament (solid when linked, fractured when interrupted)
                var link = Path()
                link.move(to: left)
                link.addLine(to: right)
                context.stroke(
                    link,
                    with: .color(OrbitPalette.starlight.opacity(isInterrupted ? 0.18 : 0.35)),
                    style: StrokeStyle(lineWidth: 1.0, dash: isInterrupted ? [2, 3] : [])
                )

                // Player A (left) and Player B (right)
                let aCol = isHost ? accent : OrbitPalette.starlight.opacity(isInterrupted ? 0.28 : 0.62)
                let bCol = isHost ? OrbitPalette.starlight.opacity(isInterrupted ? 0.28 : 0.62) : accent
                let pulse = 1.0 + (partnerActive ? sin(t * 5.0) * 0.22 : 0.0)

                OrbitDraw.celestialBody(&context, center: left, radius: CGFloat(isHost ? 4.2 : 3.2 * pulse), color: aCol, bloomScale: 2.0, bloomIntensity: isHost ? 0.28 : 0.14)
                OrbitDraw.celestialBody(&context, center: right, radius: CGFloat(isHost ? 3.2 * pulse : 4.2), color: bCol, bloomScale: 2.0, bloomIntensity: isHost ? 0.14 : 0.28)
            }
        }
        .frame(width: 56, height: 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isInterrupted ? "Waiting for partner signal" : (isHost ? "Player A connected" : "Player B connected"))
    }
}
