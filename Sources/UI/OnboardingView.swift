import SwiftUI

struct OnboardingView: View {
    let engine: PuzzleEngine
    var previewProgress: Double? = nil
    var onReplayEnd: (() -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene
    @State private var light = FirstLight()
    @State private var flightStart = 0.0
    @State private var dragging = false
    @State private var ended = false
    @State private var offerTouch = false
    @GestureState private var touching = false

    private var game: FirstLight {
        guard let p = previewProgress else { return light }
        var snapshot = FirstLight()
        snapshot.pull(68*p)
        if p >= 1 {
            snapshot.launch()
            snapshot.arrive()
            snapshot.sweep(p >= 2 ? 85 : 37)
        }
        return snapshot
    }

    private var prompt: String {
        switch game.act {
        case .sling: return game.tension >= FirstLight.releaseThreshold ? "Let go." : "Pull the star down."
        case .flight: return ""
        case .eclipse: return offerTouch ? "Tilt or slide the moon." : "Tilt your phone sideways."
        case .sky, .finished: return "Pinch to return to the sky."
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            OrbitStarfield(tint:OrbitPalette.celestialCyan).ignoresSafeArea().allowsHitTesting(false)
            VStack(spacing:0) {
                HStack {
                    Text("FIRST LIGHT").tracking(3).font(.caption2.weight(.semibold))
                        .foregroundStyle(OrbitPalette.dimStarlight)
                    Spacer()
                    Button("Skip") { end(skipped:true) }
                        .foregroundStyle(.white.opacity(0.8)).font(.subheadline)
                        .frame(minWidth:54,minHeight:48)
                        .accessibilityLabel("Skip introduction")
                }.padding(.horizontal,24)
                GeometryReader { proxy in
                    let unit: CGFloat = max(0.1,min(proxy.size.width/340,proxy.size.height/406,1.5))
                    art(unit:unit)
                        .contentShape(Rectangle())
                        .gesture(pull(unit))
                        .simultaneousGesture(pinch)
                        .accessibilityElement(children:.ignore)
                        .accessibilityLabel(prompt)
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { accessibleStep() }
                }
                Text(prompt).font(.system(.body,design:.rounded).weight(.medium))
                    .foregroundStyle(.white.opacity(0.9)).multilineTextAlignment(.center)
                    .padding(.horizontal,22).frame(minHeight:52)
                    .contentTransition(.opacity)
                HStack(spacing:9) {
                    ForEach(0..<3,id:\.self) { index in
                        let current = min(2,max(0,game.act.rawValue-1))
                        Circle().fill(index <= current ? OrbitPalette.solarAmber : .white.opacity(0.25))
                            .frame(width:5,height:5)
                    }
                }.padding(.top,9).padding(.bottom,29).accessibilityHidden(true)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .onChange(of:touching) { _, active in
            if !active && dragging {
                dragging = false
                light.pull(0)
                light.rebase()
                engine.updateOnboardingHaptic(0)
            }
        }
        .onChange(of:light.act) { _, next in
            if next == .flight {
                flightStart = ProcessInfo.processInfo.systemUptime
                engine.updateOnboardingHaptic(0)
                engine.markAlignment()
            }
            if next == .eclipse || next == .sky { engine.markAlignment() }
            if next == .finished { end(skipped:false) }
        }
        .task(id:scene == .active && !ended) {
            guard previewProgress == nil, scene == .active, !ended else { return }
            await play()
        }
        .onChange(of:scene) { _, phase in
            if phase != .active && previewProgress == nil {
                light.rebase()
                light.pull(0)
                dragging = false
                engine.endOnboardingMotion()
            }
        }
        .onDisappear {
            if previewProgress == nil { engine.endOnboardingMotion() }
        }
    }

    private func art(unit: CGFloat) -> some View {
        let state = game
        let frozen = reduced || previewProgress != nil || scene != .active
        let interval = OrbitPerformance.frameInterval(reduceMotion:false,idle:state.act != .flight)
        return TimelineView(.animation(minimumInterval:interval,paused:frozen)) { _ in
            let now = ProcessInfo.processInfo.systemUptime
            let t = frozen ? 0 : now
            let flight = reduced ? 1 : min(1,max(0,(now-flightStart)/0.58))
            Canvas { ctx,size in
                let ink = Ink(ctx:ctx,color:OrbitPalette.celestialCyan)
                    .at(size.width/2,size.height/2,0,unit)
                FirstLightArt.draw(ink,state:state,time:t,flight:flight)
            }
        }
    }

    private func pull(_ unit: CGFloat) -> some Gesture {
        DragGesture(minimumDistance:0)
            .updating($touching) { _,state,_ in state = true }
            .onChanged { v in
                guard !ended, previewProgress == nil else { return }
                if light.act == .sling {
                    dragging = true
                    light.pull(Double(v.translation.height/unit))
                    engine.updateOnboardingHaptic(light.tension)
                } else if light.act == .eclipse {
                    dragging = true
                    light.sweep(Double(v.translation.width/unit))
                }
            }
            .onEnded { v in
                guard dragging else { return }
                dragging = false
                if light.act == .sling {
                    light.pull(Double(v.translation.height/unit))
                    light.launch()
                    engine.updateOnboardingHaptic(0)
                } else { light.rebase() }
            }
    }

    private var pinch: some Gesture {
        MagnifyGesture().onChanged { v in
            light.pinch(v.magnification,released:false)
        }.onEnded { v in
            light.pinch(v.magnification,released:true)
        }
    }

    private func accessibleStep() {
        switch light.act {
        case .sling: light.pull(68); light.launch()
        case .eclipse: light.sweep(84)
        case .sky: light.pinch(0.5,released:true)
        case .flight,.finished: break
        }
    }

    @MainActor private func play() async {
        // Only request motion for the two acts that use it. A suspended
        // view never advances by the time spent away.
        var listening = false
        var samples = 0
        while !Task.isCancelled && !ended && scene == .active {
            switch light.act {
            case .sling: break
            case .flight:
                if !listening { engine.beginOnboardingMotion(); listening = true }
                if reduced || ProcessInfo.processInfo.systemUptime-flightStart >= 0.58 {
                    light.arrive()
                }
            case .eclipse:
                if !listening { engine.beginOnboardingMotion(); listening = true }
                let pose = engine.visualLocal
                light.tilt(pitch:pose.pitch,roll:pose.roll)
                samples += 1
                if samples == 100 { offerTouch = true }
            case .sky,.finished:
                engine.endOnboardingMotion()
                return
            }
            do { try await Task.sleep(for:.milliseconds(light.act == .sling ? 64 : 33)) }
            catch { return }
        }
    }

    private func end(skipped: Bool) {
        guard !ended, previewProgress == nil else { return }
        ended = true
        engine.endOnboardingMotion()
        if let onReplayEnd { onReplayEnd() }
        else { engine.completeOnboarding(skipped:skipped) }
    }
}
