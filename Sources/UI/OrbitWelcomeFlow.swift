import SwiftUI

enum OrbitWelcomeStep: Int, CaseIterable, Sendable {
    case welcome = 0
    case sensors = 1
    case sky = 2

    var next: OrbitWelcomeStep {
        OrbitWelcomeStep(rawValue: min(Self.allCases.count - 1, rawValue + 1)) ?? .sky
    }

    var previous: OrbitWelcomeStep {
        OrbitWelcomeStep(rawValue: max(0, rawValue - 1)) ?? .welcome
    }

    var isLast: Bool { self == .sky }

    var progressFraction: Double {
        Double(rawValue + 1) / Double(Self.allCases.count)
    }
}

/// Tactile, Blackbox-inspired 3-step onboarding before First Light.
struct OrbitWelcomeFlow: View {
    let engine: PuzzleEngine

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase
    @State private var step: OrbitWelcomeStep = .welcome
    @State private var dragX: CGFloat = 0
    @State private var orbLit = false

    static func tiltProgress(roll: Double, dragX: Double) -> Double {
        let tilt = abs(roll) / 0.58
        let drag = abs(dragX) / 86.0
        return min(1.0, max(0.0, max(tilt, drag)))
    }

    var body: some View {
        let active = !reduced && scenePhase == .active
        ZStack {
            OrbitPalette.oledBlack.ignoresSafeArea()
            OrbitStarfield(
                parallaxOffset: active
                    ? CGSize(width: engine.visualLocal.roll * 18, height: engine.visualLocal.pitch * 12)
                    : .zero,
                tint: stepAccent
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 20)
                    .padding(.top, 12)

                Spacer(minLength: 16)

                Group {
                    switch step {
                    case .welcome:
                        welcomeStage(active: active)
                            .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.96)), removal: .opacity))
                    case .sensors:
                        sensorStage(active: active)
                            .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.96)), removal: .opacity))
                    case .sky:
                        skyStage
                            .transition(.asymmetric(insertion: .opacity.combined(with: .scale(scale: 0.96)), removal: .opacity))
                    }
                }
                .animation(reduced ? nil : .spring(response: 0.44, dampingFraction: 0.86), value: step)

                Spacer(minLength: 20)

                bottomActions
                    .padding(.horizontal, 24)
                    .padding(.bottom, 26)
            }
        }
        .foregroundStyle(OrbitPalette.starlight)
        .onAppear {
            engine.setWelcomeMotionActive(true)
        }
        .onDisappear {
            engine.setWelcomeMotionActive(false)
        }
        .onChange(of: scenePhase) { _, phase in
            engine.setWelcomeMotionActive(phase == .active)
        }
    }

    private var stepAccent: Color {
        switch step {
        case .welcome: return OrbitPalette.celestialCyan
        case .sensors: return orbLit ? OrbitPalette.solarAmber : OrbitPalette.celestialCyan
        case .sky: return OrbitPalette.lunarViolet
        }
    }

    private var topBar: some View {
        HStack {
            if step != .welcome {
                Button {
                    engine.playStarTap()
                    withAnimation(reduced ? nil : .spring(response: 0.36, dampingFraction: 0.86)) {
                        step = step.previous
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.72))
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Previous step")
            } else {
                Color.clear.frame(width: 40, height: 40)
            }

            Spacer()

            HStack(spacing: 7) {
                ForEach(OrbitWelcomeStep.allCases, id: \.rawValue) { item in
                    let isCurrent = item == step
                    let isDone = item.rawValue < step.rawValue
                    Capsule()
                        .fill(isCurrent ? stepAccent : (isDone ? stepAccent.opacity(0.55) : Color.white.opacity(0.18)))
                        .frame(width: isCurrent ? 26 : 8, height: 4.5)
                        .animation(reduced ? nil : .spring(response: 0.34, dampingFraction: 0.82), value: step)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Step \(step.rawValue + 1) of \(OrbitWelcomeStep.allCases.count)")

            Spacer()

            Button {
                engine.playStarTap()
                engine.beginFirstLight()
            } label: {
                Text("Skip")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(OrbitPalette.dimStarlight)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 40)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Skip introduction and start First Light")
        }
    }

    private func welcomeStage(active: Bool) -> some View {
        VStack(spacing: 26) {
            TimelineView(.animation(minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced), paused: !active)) { timeline in
                let t = active ? timeline.date.timeIntervalSinceReferenceDate : 0
                let tiltX = active ? engine.visualLocal.roll * 14 : 0
                let tiltY = active ? engine.visualLocal.pitch * 10 : 0
                Canvas { context, size in
                    let c = CGPoint(x: size.width * 0.5 + tiltX, y: size.height * 0.5 + tiltY)
                    let baseR = min(size.width, size.height) * 0.34
                    let pulse = 1.0 + 0.045 * sin(t * 2.1)

                    OrbitDraw.astrolabeRing(&context, center: c, radius: baseR * 1.18, color: OrbitPalette.starlight.opacity(0.14), lineWidth: 0.9)
                    OrbitDraw.astrolabeRing(&context, center: c, radius: baseR * 0.78, color: OrbitPalette.celestialCyan.opacity(0.18), lineWidth: 0.8)

                    for (tilt, speed, col) in [(-0.46, 0.28, OrbitPalette.celestialCyan), (0.58, -0.22, OrbitPalette.solarAmber)] {
                        var layer = context
                        layer.translateBy(x: c.x, y: c.y)
                        layer.rotate(by: .radians(tilt + sin(t * speed) * 0.08))
                        let rx = baseR * 1.08
                        let ry = baseR * 0.42
                        OrbitDraw.luminousStroke(
                            &layer,
                            path: Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)),
                            color: col.opacity(0.84),
                            lineWidth: 1.5,
                            glowOpacity: 0.22
                        )
                    }

                    OrbitDraw.celestialBody(
                        &context,
                        center: c,
                        radius: 10.5 * pulse,
                        color: OrbitPalette.celestialCyan,
                        bloomScale: 3.1,
                        bloomIntensity: 0.34
                    )
                }
            }
            .frame(height: 210)
            .accessibilityHidden(true)

            VStack(spacing: 12) {
                Text("ORBIT")
                    .font(.caption.weight(.semibold))
                    .tracking(4.5)
                    .foregroundStyle(OrbitPalette.celestialCyan.opacity(0.85))

                Text("Think outside\nthe screen.")
                    .font(.system(size: 32, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(OrbitPalette.starlight)

                Text("Your iPhone is the puzzle. Tilt, whisper, dim the display, plug in power, or pair two phones to light every star.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(OrbitPalette.dimStarlight)
                    .lineSpacing(3)
                    .padding(.horizontal, 28)
            }
        }
    }

    private func sensorStage(active: Bool) -> some View {
        VStack(spacing: 22) {
            TimelineView(.animation(minimumInterval: OrbitPerformance.frameInterval(reduceMotion: reduced), paused: !active)) { timeline in
                let t = active ? timeline.date.timeIntervalSinceReferenceDate : 0
                let roll = active ? engine.visualLocal.roll : 0
                let closeness = orbLit ? 1.0 : Self.tiltProgress(roll: roll, dragX: Double(dragX))
                let rawOffset = abs(dragX) > 1
                    ? Double(dragX)
                    : max(-86.0, min(86.0, roll * 135.0))
                let clampedOffset = orbLit ? 86.0 : max(-86.0, min(86.0, rawOffset))

                Canvas { context, size in
                    let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
                    let ringR: CGFloat = 92
                    let activeColor = orbLit ? OrbitPalette.solarAmber : OrbitPalette.celestialCyan

                    OrbitDraw.astrolabeRing(&context, center: c, radius: ringR, color: activeColor.opacity(0.20 + closeness * 0.35), lineWidth: 1.2)
                    OrbitDraw.astrolabeRing(&context, center: c, radius: ringR * 0.56, color: OrbitPalette.starlight.opacity(0.08), lineWidth: 0.8)

                    // Left and right catches on the horizontal track
                    for sign in [-1.0, 1.0] {
                        let catchPt = CGPoint(x: c.x + CGFloat(sign * 86.0), y: c.y)
                        let litCatch = orbLit && sign > 0
                        OrbitDraw.astrolabeRing(
                            &context,
                            center: catchPt,
                            radius: litCatch ? 16 : 13 + CGFloat(sin(t * 2.5) * 1.2),
                            color: (litCatch ? OrbitPalette.solarAmber : OrbitPalette.solarAmber.opacity(0.45 + closeness * 0.45)),
                            lineWidth: litCatch ? 2.0 : 1.3
                        )
                    }

                    // Horizontal guide track
                    var track = Path()
                    track.move(to: CGPoint(x: c.x - 86, y: c.y))
                    track.addLine(to: CGPoint(x: c.x + 86, y: c.y))
                    OrbitDraw.luminousStroke(&context, path: track, color: activeColor.opacity(0.24), lineWidth: 1.2, glowOpacity: 0.08)

                    // Live moving orb
                    let orbCenter = CGPoint(x: c.x + CGFloat(clampedOffset), y: c.y)
                    OrbitDraw.celestialBody(
                        &context,
                        center: orbCenter,
                        radius: orbLit ? 12.5 : 9.5 + CGFloat(closeness * 2.5),
                        color: activeColor,
                        bloomScale: orbLit ? 3.5 : 2.5 + CGFloat(closeness),
                        bloomIntensity: orbLit ? 0.44 : 0.24 + closeness * 0.18
                    )
                }
                .onChange(of: closeness >= 0.85) { _, reached in
                    if reached && !orbLit {
                        orbLit = true
                        engine.playWelcomeChime()
                    }
                }
            }
            .frame(height: 204)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 2)
                    .onChanged { value in
                        guard !orbLit else { return }
                        dragX = max(-92, min(92, value.translation.width))
                    }
                    .onEnded { _ in
                        withAnimation(reduced ? nil : .spring(response: 0.35, dampingFraction: 0.78)) {
                            dragX = 0
                        }
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(orbLit ? "Warm-up star lit" : "Interactive tilt warm-up")
            .accessibilityHint("Tilt your phone sideways or swipe horizontally to light the star")
            .accessibilityAdjustableAction { _ in
                if !orbLit {
                    orbLit = true
                    engine.playWelcomeChime()
                }
            }

            VStack(spacing: 10) {
                Text(orbLit ? "You felt it." : "Try tilting your phone.")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(orbLit ? OrbitPalette.solarAmber : OrbitPalette.starlight)

                Text(orbLit
                     ? "Every star listens to your real world — and responds with harmonic tones and subtle haptics as you get closer."
                     : "Tip your iPhone left or right (or drag the orb) to slide it into either amber catch.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(OrbitPalette.dimStarlight)
                    .lineSpacing(3)
                    .padding(.horizontal, 28)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                sensorChip("Motion & Tilt", icon: "gyroscope", color: OrbitPalette.celestialCyan)
                sensorChip("Sound & Screen", icon: "sun.max", color: OrbitPalette.solarAmber)
                sensorChip("Power & System", icon: "bolt.fill", color: OrbitPalette.auroraMint)
                sensorChip("Together Co-op", icon: "iphone.gen3.radiowaves.left.and.right", color: OrbitPalette.lunarViolet)
            }
            .padding(.horizontal, 24)
        }
    }

    private func sensorChip(_ title: String, icon: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(color)
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(OrbitPalette.starlight.opacity(0.86))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
        .padding(.horizontal, 12)
        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(color.opacity(0.18), lineWidth: 0.75)
        )
    }

    private var skyStage: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Text("THE CONSTELLATION SKY")
                    .font(.caption.weight(.semibold))
                    .tracking(3.2)
                    .foregroundStyle(OrbitPalette.lunarViolet.opacity(0.9))

                Text("How Orbit unfolds")
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
            }

            VStack(spacing: 12) {
                guideCard(
                    icon: "sparkles",
                    color: OrbitPalette.solarAmber,
                    title: "Constellations & Crowns",
                    detail: "Stars cluster in trios. Light all three in a group to crown it in gold and unlock deeper skies."
                )
                guideCard(
                    icon: "questionmark.circle",
                    color: OrbitPalette.celestialCyan,
                    title: "Gentle Clues, Never Spoilers",
                    detail: "Tap ? once inside any puzzle for subtle sensor cues, or twice for tiered hints. Pinch out or swipe down to exit."
                )
                guideCard(
                    icon: "person.2.wave.2",
                    color: OrbitPalette.lunarViolet,
                    title: "63 Solo · 42 Together",
                    detail: "Switch to Together in the bottom dock to pair two iPhones nearby over local wireless."
                )
            }
            .padding(.horizontal, 22)
        }
    }

    private func guideCard(icon: String, color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(color)
                .frame(width: 38, height: 38)
                .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(OrbitPalette.starlight)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(OrbitPalette.dimStarlight)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.10), lineWidth: 0.75)
        )
    }

    private var bottomActions: some View {
        VStack(spacing: 10) {
            if step.isLast {
                Button {
                    engine.playStarTap()
                    engine.beginFirstLight()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Light Your First Star")
                            .font(.headline.weight(.semibold))
                    }
                    .foregroundStyle(Color.black)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(OrbitPalette.celestialCyan, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    engine.playStarTap()
                    engine.completeOnboarding(skipped: false)
                } label: {
                    Text("Explore the Sky First")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(OrbitPalette.dimStarlight)
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    engine.playStarTap()
                    withAnimation(reduced ? nil : .spring(response: 0.40, dampingFraction: 0.86)) {
                        step = step.next
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(step == .welcome ? "Begin" : (orbLit ? "Continue" : "Next"))
                            .font(.headline.weight(.semibold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(step == .sensors && !orbLit ? OrbitPalette.starlight : Color.black)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(
                        (step == .sensors && !orbLit ? Color.white.opacity(0.12) : stepAccent),
                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
