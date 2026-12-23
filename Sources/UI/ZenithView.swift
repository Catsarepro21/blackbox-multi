import SwiftUI

struct ZenithView: View {
    let engine: PuzzleEngine
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var run = Zenith()
    @State private var hub = SensorHub()
    @State private var hint = false
    @State private var showCrown = false
    private let colors = [OrbitPalette.celestialCyan, OrbitPalette.lunarViolet, OrbitPalette.solarAmber]

    var body: some View {
        ZStack {
            OrbitStarfield(tint: OrbitPalette.solarAmber).ignoresSafeArea()
            if run.finished && !showCrown {
                CompletionAnimationView(puzzleID: "orbit", accent: OrbitPalette.solarAmber) {
                    showCrown = true
                }
            } else {
                instrument
            }
            VStack {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "xmark").frame(width: 48, height: 48) }
                        .accessibilityLabel("Leave Zenith")
                    Spacer()
                    if !run.finished {
                        Button { hint = true } label: { Image(systemName: "questionmark.circle").frame(width: 48, height: 48) }
                            .accessibilityLabel("Zenith hint")
                    }
                }
                Spacer()
                if showCrown {
                    Button { dismiss() } label: {
                        Image(systemName: "checkmark.circle").font(.largeTitle).foregroundStyle(OrbitPalette.solarAmber)
                    }.accessibilityLabel("Finish").padding()
                } else if !run.finished {
                    Image(systemName: ["rotate.3d","iphone","sun.max","arrow.uturn.backward"][min(3,run.stage)])
                        .font(.title2).padding(24)
                }
            }.padding()
        }
        .foregroundStyle(.white)
        .background(.black)
        .alert("Zenith", isPresented: $hint) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(["Bank the phone until the cyan light reaches the top.",
                  "Lift the top edge until the violet light aligns.",
                  "Move screen brightness toward the gold mark. Remember where you started.",
                  "Return to the original brightness and lay the phone flat, face up."][min(run.stage,3)])
        }
        .task(id: phase == .active && !hint && !run.finished) {
            guard phase == .active, !hint, !run.finished else { return }
            let inputs: SensorCapability = [.motion, .screenAndVolume]
            hub.activate(inputs)
            defer { hub.deactivate(inputs); run.interrupt() }
            var previous = ProcessInfo.processInfo.systemUptime
            while !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(reduced || OrbitPerformance.isLowPowerMode ? 33 : 16)) } catch { return }
                let t = hub.currentTelemetry(senderID: "", uwb: .empty, hoveredPuzzleID: nil)
                let old = run.stage
                let now = ProcessInfo.processInfo.systemUptime
                run.sample(t, dt: now - previous)
                previous = now
                if run.finished { engine.finishZenith(); return }
                if old != run.stage { engine.markAlignment() }
            }
        }
    }

    private var instrument: some View {
        Canvas { context, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(size.width,size.height) * 0.38
            for i in 0..<3 {
                let radius = r * (1 - CGFloat(i) * 0.24)
                let active = run.stage == i || run.stage >= 3
                let color = colors[i].opacity(active || i < run.stage ? 1 : 0.32)
                OrbitDraw.astrolabeRing(&context, center: c, radius: radius, color: color.opacity(0.57), ticks: 36, tickLength: 4)
                let a = run.finished ? 0 : CGFloat(min(2.9, max(-2.9, run.values[i] * 1.7)))
                let pt = CGPoint(x: c.x + radius * sin(a), y: c.y - radius * cos(a))
                var path = Path()
                path.addArc(center: c, radius: radius, startAngle: .degrees(-106), endAngle: .degrees(-74), clockwise: false)
                OrbitDraw.luminousStroke(&context, path: path, color: color, lineWidth: 4, glowOpacity: 0.22)
                OrbitDraw.celestialBody(&context, center: pt, radius: active ? 9 : 6, color: color)
            }
            if run.finished {
                for i in 0..<12 {
                    var layer = context
                    layer.translateBy(x: c.x, y: c.y)
                    layer.rotate(by: .degrees(Double(i) * 15))
                    let ellipse = Path(ellipseIn: CGRect(x: -r, y: -r*0.38, width: 2*r, height: 0.76*r))
                    layer.stroke(ellipse, with: .color(colors[i % 3].opacity(0.52)), lineWidth: 1)
                }
            }
            OrbitDraw.celestialBody(&context, center: c, radius: r * (run.finished ? 0.24 : 0.08 + 0.09 * run.progress),
                                     color: run.finished ? OrbitPalette.solarAmber : .white)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(run.finished ? "Zenith complete" : "Zenith, stage \(run.stage + 1) of 4")
    }
}
