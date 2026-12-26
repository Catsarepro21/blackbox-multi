import SwiftUI

enum OrbitWelcomeBeat: Int, CaseIterable, Sendable {
    case dodgeAndTilt = 0
    case reverseTilt = 1
    case pinchToSky = 2

    var next: OrbitWelcomeBeat {
        OrbitWelcomeBeat(rawValue: min(Self.allCases.count - 1, rawValue + 1)) ?? .pinchToSky
    }
}

/// Pure, tactile Blackbox-style onboarding on a single continuous OLED canvas.
/// Zero feature-card slides: breaks the tap habit, teaches physical tilt, then teaches pinch-out to enter the sky.
struct OrbitWelcomeFlow: View {
    let engine: PuzzleEngine

    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scenePhase

    @State private var beat: OrbitWelcomeBeat = .dodgeAndTilt
    @State private var tapCount = 0
    @State private var recoilAt: Double = -10
    @State private var recoilSign: Double = 1
    @State private var dragX: CGFloat = 0
    @State private var beatStartedAt: Double = Date.timeIntervalSinceReferenceDate
    @State private var pinchScale: CGFloat = 1.0
    @State private var finishing = false
    @State private var lockedTargetSign: Double = 1.0

    static func dodgeMessage(forTapCount count: Int) -> String {
        switch count {
        case ...0: return ""
        case 1: return "Nope — tilt your phone."
        case 2: return "Hands off the glass! Tip it sideways."
        default: return "Gravity does the work — tilt or slide into a ring."
        }
    }

    static func directionalProgress(roll: Double, dragX: Double, targetSign: Double) -> Double {
        let tilt = abs(dragX) > 2 ? 0 : (roll * targetSign) / 0.56
        let drag = (dragX * targetSign) / 88.0
        return min(1.0, max(0.0, max(tilt, drag)))
    }

    static func anySideProgress(roll: Double, dragX: Double) -> (progress: Double, sign: Double) {
        let right = directionalProgress(roll: roll, dragX: dragX, targetSign: 1)
        let left = directionalProgress(roll: roll, dragX: dragX, targetSign: -1)
        return right >= left ? (right, 1) : (left, -1)
    }

    static func pinchProgress(magnification: Double) -> Double {
        let clamped = min(1.0, max(0.72, magnification))
        return (1.0 - clamped) / (1.0 - 0.72)
    }

    var body: some View {
        let sampling = scenePhase == .active && !finishing
        let active = sampling && !reduced
        ZStack {
            OrbitPalette.oledBlack.ignoresSafeArea()
            OrbitStarfield(
                parallaxOffset: active
                    ? CGSize(width: engine.visualLocal.roll * 20, height: engine.visualLocal.pitch * 14)
                    : .zero,
                tint: beatAccent
            )
            .ignoresSafeArea()

            TimelineView(.animation(minimumInterval: OrbitPerformance.frameInterval(reduceMotion:false,idle:reduced), paused: !sampling)) { timeline in
                let now = sampling ? timeline.date.timeIntervalSinceReferenceDate : beatStartedAt
                let elapsed = max(0, now - beatStartedAt)
                let roll = sampling ? FirstLight.displacement(engine.visualLocal)*0.56 : 0
                let recoilAge = now - recoilAt
                let recoilOffset = (!reduced && recoilAge >= 0 && recoilAge < 0.45)
                    ? sin(recoilAge * 36) * exp(-recoilAge * 7.5) * 18.0 * recoilSign
                    : 0.0

                let eval = currentProgress(roll: roll, dragX: Double(dragX))
                let visualX = orbVisualOffset(roll: roll, dragX: Double(dragX), recoil: recoilOffset)

                ZStack {
                    Canvas { context, size in
                        drawScene(
                            &context,
                            size: size,
                            time: reduced ? 0 : now,
                            elapsed: elapsed,
                            visualX: visualX,
                            progress: eval.progress,
                            pinch: Double(pinchScale)
                        )
                    }
                    .scaleEffect(beat == .pinchToSky ? max(0.74, pinchScale) : 1.0)
                    .opacity(finishing ? 0 : 1)

                    VStack {
                        // Ultra-minimal top bar: 3 tiny constellation pearls + faint skip
                        HStack {
                            Color.clear.frame(width: 44, height: 44)
                            Spacer()
                            HStack(spacing: 10) {
                                ForEach(OrbitWelcomeBeat.allCases, id: \.rawValue) { item in
                                    let lit = item.rawValue < beat.rawValue || finishing
                                    let current = item == beat && !finishing
                                    Circle()
                                        .fill(lit ? OrbitPalette.solarAmber : (current ? beatAccent : Color.white.opacity(0.18)))
                                        .frame(width: current ? 7 : 5, height: current ? 7 : 5)
                                        .shadow(color: lit ? OrbitPalette.solarAmber.opacity(0.7) : .clear, radius: 4)
                                }
                            }
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("Light \(min(3, beat.rawValue + 1)) of 3")
                            Spacer()
                            Button {
                                engine.playStarTap()
                                engine.leaveWelcome(beat,skipped:true)
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 13, weight: .light))
                                    .foregroundStyle(OrbitPalette.starlight.opacity(0.36))
                                    .frame(width: 44, height: 44)
                                    .contentShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Skip introduction")
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 6)

                        Spacer()

                        whisperCaption(elapsed: elapsed)
                            .padding(.horizontal, 32)
                            .padding(.bottom, 44)
                    }
                }
                .onChange(of: eval.reached) { _, reached in
                    if reached {
                        advanceFromTilt(sign: eval.sign)
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard beat != .pinchToSky, !finishing else { return }
                        if abs(value.translation.width) > 10 {
                            dragX = max(-96, min(96, value.translation.width))
                        }
                    }
                    .onEnded { value in
                        guard !finishing else { return }
                        if beat == .pinchToSky {
                            let elapsed = Date.timeIntervalSinceReferenceDate - beatStartedAt
                            if abs(value.translation.width) <= 10 && abs(value.translation.height) <= 10 && elapsed >= 3.2 {
                                completeIntoSky()
                            }
                            return
                        }
                        if abs(value.translation.width) <= 10 && abs(value.translation.height) <= 10 {
                            handlePlayfulTap()
                        }
                        withAnimation(reduced ? nil : .spring(response: 0.34, dampingFraction: 0.78)) {
                            dragX = 0
                        }
                    }
            )
            .simultaneousGesture(
                MagnifyGesture()
                    .onChanged { value in
                        guard beat == .pinchToSky, !finishing else { return }
                        pinchScale = min(1.08, max(0.66, value.magnification))
                        if value.magnification <= 0.76 {
                            completeIntoSky()
                        }
                    }
                    .onEnded { value in
                        guard beat == .pinchToSky, !finishing else { return }
                        if value.magnification <= 0.80 {
                            completeIntoSky()
                        } else {
                            withAnimation(reduced ? nil : .spring(response: 0.36, dampingFraction: 0.8)) {
                                pinchScale = 1.0
                            }
                        }
                    }
            )
        }
        .foregroundStyle(OrbitPalette.starlight)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityPrompt)
        .accessibilityAdjustableAction { _ in
            switch beat {
            case .dodgeAndTilt: advanceFromTilt(sign: 1)
            case .reverseTilt: advanceFromTilt(sign: -lockedTargetSign)
            case .pinchToSky: completeIntoSky()
            }
        }
        .onAppear {
            beatStartedAt = Date.timeIntervalSinceReferenceDate
            engine.setWelcomeMotionActive(true)
        }
        .onDisappear {
            engine.setWelcomeMotionActive(false)
        }
        .onChange(of: scenePhase) { _, phase in
            engine.setWelcomeMotionActive(phase == .active && !finishing)
        }
    }

    private var beatAccent: Color {
        switch beat {
        case .dodgeAndTilt: return OrbitPalette.celestialCyan
        case .reverseTilt: return OrbitPalette.solarAmber
        case .pinchToSky: return OrbitPalette.auroraMint
        }
    }

    private var accessibilityPrompt: String {
        switch beat {
        case .dodgeAndTilt: return "A glowing star between two sockets. Tilt your phone sideways to light it."
        case .reverseTilt: return "First light locked. Tilt your phone the opposite way to light the second socket."
        case .pinchToSky: return "Both lights active. Pinch inward to step back into the constellation sky."
        }
    }

    private func currentProgress(roll: Double, dragX: Double) -> (progress: Double, sign: Double, reached: Bool) {
        switch beat {
        case .dodgeAndTilt:
            let any = Self.anySideProgress(roll: roll, dragX: dragX)
            return (any.progress, any.sign, any.progress >= 0.86)
        case .reverseTilt:
            let target = -lockedTargetSign
            let prog = Self.directionalProgress(roll: roll, dragX: dragX, targetSign: target)
            return (prog, target, prog >= 0.86)
        case .pinchToSky:
            return (Self.pinchProgress(magnification: Double(pinchScale)), 0, false)
        }
    }

    private func orbVisualOffset(roll: Double, dragX: Double, recoil: Double) -> Double {
        guard beat != .pinchToSky else { return 0 }
        let raw = abs(dragX) > 2 ? dragX : max(-92.0, min(92.0, roll * 145.0))
        return max(-92.0, min(92.0, raw)) + recoil
    }

    private func handlePlayfulTap() {
        tapCount += 1
        recoilSign = tapCount.isMultiple(of: 2) ? -1.0 : 1.0
        recoilAt = Date.timeIntervalSinceReferenceDate
        engine.playTapRecoil()
    }

    private func advanceFromTilt(sign: Double) {
        guard !finishing else { return }
        dragX = 0
        beatStartedAt = Date.timeIntervalSinceReferenceDate
        if beat == .dodgeAndTilt {
            lockedTargetSign = sign
            engine.playWelcomeChime(stage: 0)
            withAnimation(reduced ? nil : .spring(response: 0.42, dampingFraction: 0.82)) {
                beat = .reverseTilt
                tapCount = 0
            }
        } else if beat == .reverseTilt {
            engine.playWelcomeChime(stage: 1)
            withAnimation(reduced ? nil : .spring(response: 0.48, dampingFraction: 0.84)) {
                beat = .pinchToSky
                tapCount = 0
            }
        }
    }

    private func completeIntoSky() {
        guard !finishing, beat == .pinchToSky else { return }
        finishing = true
        engine.playWelcomeComplete()
        withAnimation(reduced ? nil : .easeInOut(duration: 0.34)) {
            pinchScale = 0.55
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduced ? 0.05 : 0.32)) {
            engine.leaveWelcome(beat)
        }
    }

    @ViewBuilder
    private func whisperCaption(elapsed: Double) -> some View {
        VStack(spacing: 10) {
            switch beat {
            case .dodgeAndTilt:
                HStack(spacing: 6) {
                    Image(systemName: "iphone.gen3.radiowaves.left.and.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tapCount >= 2 ? OrbitPalette.solarAmber : OrbitPalette.celestialCyan)
                    Text("ORBIT")
                        .font(.caption2.weight(.bold))
                        .tracking(3.5)
                        .foregroundStyle(OrbitPalette.starlight.opacity(0.55))
                }

                if tapCount > 0 {
                    Text(Self.dodgeMessage(forTapCount: tapCount))
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(tapCount >= 2 ? OrbitPalette.solarAmber : OrbitPalette.starlight)
                        .transition(.opacity)
                } else {
                    Text("Don't tap. Move your phone.")
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(OrbitPalette.starlight)
                        .transition(.opacity)
                }

                Text("Tilt sideways (or slide) to roll the star into either glowing ring.")
                    .font(.footnote)
                    .foregroundStyle(OrbitPalette.starlight.opacity(0.68))

            case .reverseTilt:
                Text("Light locked! Now tip the other way.")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(OrbitPalette.solarAmber)
                    .transition(.opacity)

                Text("Many puzzles hide multiple lights — listen for the rising chime as each locks in.")
                    .font(.footnote)
                    .foregroundStyle(OrbitPalette.starlight.opacity(0.68))

            case .pinchToSky:
                Text("Welcome to Orbit.")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(OrbitPalette.auroraMint)

                Text("Tilt, volume, brightness, mic, and two-phone co-op. Pinch inward to enter the sky — tap ? anytime for hints.")
                    .font(.footnote)
                    .foregroundStyle(OrbitPalette.starlight.opacity(0.74))

                if elapsed >= 1.1 {
                    Button {
                        completeIntoSky()
                    } label: {
                        Label("Enter the Sky", systemImage: "sparkles")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(OrbitPalette.oledBlack)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(OrbitPalette.auroraMint, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }
        }
        .multilineTextAlignment(.center)
        .frame(minHeight: 88)
        .animation(reduced ? nil : .easeInOut(duration: 0.25), value: beat)
        .animation(reduced ? nil : .easeInOut(duration: 0.2), value: tapCount)
    }

    private func drawScene(
        _ context: inout GraphicsContext,
        size: CGSize,
        time: Double,
        elapsed: Double,
        visualX: Double,
        progress: Double,
        pinch: Double
    ) {
        let c = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
        let trackHalf: CGFloat = min(size.width * 0.31, 108)
        let breath = sin(time * 2.2)

        // Subtle outer astrolabe frame
        OrbitDraw.astrolabeRing(
            &context,
            center: c,
            radius: trackHalf + 34,
            color: OrbitPalette.starlight.opacity(0.10 + progress * 0.14),
            lineWidth: 0.9
        )

        if beat != .pinchToSky {
            // Horizontal guide thread
            var track = Path()
            track.move(to: CGPoint(x: c.x - trackHalf, y: c.y))
            track.addLine(to: CGPoint(x: c.x + trackHalf, y: c.y))
            OrbitDraw.luminousStroke(&context, path: track, color: beatAccent.opacity(0.18), lineWidth: 1.1, glowOpacity: 0.06)

            // Left & right sockets
            for sign in [-1.0, 1.0] {
                let pt = CGPoint(x: c.x + CGFloat(sign) * trackHalf, y: c.y)
                let alreadyLit = (beat == .reverseTilt && sign == lockedTargetSign)
                let isTarget = (beat == .dodgeAndTilt) || (beat == .reverseTilt && sign == -lockedTargetSign)
                let col = alreadyLit ? OrbitPalette.solarAmber : (isTarget ? beatAccent : OrbitPalette.starlight.opacity(0.2))

                OrbitDraw.astrolabeRing(
                    &context,
                    center: pt,
                    radius: alreadyLit ? 15 : 13 + CGFloat(breath * 1.3),
                    color: col.opacity(alreadyLit ? 0.95 : 0.45 + progress * 0.45),
                    lineWidth: alreadyLit ? 2.0 : 1.3
                )
                if alreadyLit {
                    OrbitDraw.celestialBody(&context, center: pt, radius: 6.5, color: OrbitPalette.solarAmber, bloomScale: 2.8, bloomIntensity: 0.40)
                }
            }

            // Moving central star (responds to live tilt or drag; recoils playfully on tap)
            let orbPt = CGPoint(x: c.x + CGFloat(visualX / 92.0) * trackHalf, y: c.y)
            OrbitDraw.celestialBody(
                &context,
                center: orbPt,
                radius: 10.5 + CGFloat(progress * 2.5),
                color: beatAccent,
                bloomScale: 2.7 + CGFloat(progress * 1.1),
                bloomIntensity: 0.28 + progress * 0.22
            )

            // Whisper-quiet tilted phone silhouette only if player stalls (> 4.5s or >= 2 taps)
            if beat == .dodgeAndTilt && (tapCount >= 2 || elapsed > 4.5) {
                let tiltAngle = sin(time * 2.3) * 0.34
                var phoneLayer = context
                phoneLayer.translateBy(x: c.x, y: c.y + trackHalf + 76)
                phoneLayer.rotate(by: .radians(tiltAngle))
                let rect = CGRect(x: -10, y: -18, width: 20, height: 36)
                let body = Path(roundedRect: rect, cornerRadius: 4.5)
                OrbitDraw.luminousStroke(&phoneLayer, path: body, color: OrbitPalette.starlight.opacity(0.45), lineWidth: 1.2, glowOpacity: 0.05)
            }
        } else {
            // Beat 3: Both stars orbiting in harmony inside a breathing pinch ring
            let ringR = (trackHalf + 18) * CGFloat(pinch)
            let inwardPulse = 1.0 - 0.14 * (0.5 + 0.5 * sin(time * 2.6))

            OrbitDraw.astrolabeRing(
                &context,
                center: c,
                radius: ringR * CGFloat(inwardPulse),
                color: OrbitPalette.auroraMint.opacity(0.42),
                lineWidth: 1.4
            )

            for (tilt, col) in [(-0.46, OrbitPalette.celestialCyan), (0.56, OrbitPalette.solarAmber)] {
                var layer = context
                layer.translateBy(x: c.x, y: c.y)
                layer.rotate(by: .radians(tilt + time * 0.35))
                let rx = trackHalf * 0.78
                let ry = trackHalf * 0.30
                OrbitDraw.luminousStroke(
                    &layer,
                    path: Path(ellipseIn: CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)),
                    color: col.opacity(0.82),
                    lineWidth: 1.4,
                    glowOpacity: 0.20
                )
            }

            // Two paired golden/cyan stars orbiting the center
            let a = time * 1.4
            let p1 = CGPoint(x: c.x + CGFloat(cos(a)) * 34, y: c.y + CGFloat(sin(a)) * 18)
            let p2 = CGPoint(x: c.x - CGFloat(cos(a)) * 34, y: c.y - CGFloat(sin(a)) * 18)
            OrbitDraw.celestialBody(&context, center: p1, radius: 7.5, color: OrbitPalette.celestialCyan, bloomScale: 2.8, bloomIntensity: 0.35)
            OrbitDraw.celestialBody(&context, center: p2, radius: 7.5, color: OrbitPalette.solarAmber, bloomScale: 2.8, bloomIntensity: 0.35)

            // Subtle inward pinch chevrons at top-right and bottom-left of the ring
            let chevronDist = ringR * CGFloat(inwardPulse) + 12
            for sign in [-1.0, 1.0] {
                var arrow = Path()
                let tip = CGPoint(x: c.x + CGFloat(sign * 0.707) * (chevronDist - 8), y: c.y + CGFloat(sign * 0.707) * (chevronDist - 8))
                let tail = CGPoint(x: c.x + CGFloat(sign * 0.707) * (chevronDist + 6), y: c.y + CGFloat(sign * 0.707) * (chevronDist + 6))
                arrow.move(to: tail)
                arrow.addLine(to: tip)
                OrbitDraw.luminousStroke(&context, path: arrow, color: OrbitPalette.starlight.opacity(0.42), lineWidth: 1.3, glowOpacity: 0.08)
            }
        }
    }
}
