import SwiftUI

/// Also used when the player opens Keyhole from the map.
struct OnboardingView: View {
    let engine: PuzzleEngine
    var preview: FirstLight? = nil
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene
    @State private var touchedAt: Double = -1
    @State private var misses = 0
    @GestureState private var dragging = false
    @AppStorage("orbit.autoCues") private var cues = true

    private var lock: FirstLight { preview ?? engine.outside.lock }

    var body: some View {
        GeometryReader { geo in
            let unit = min(1.7,min(geo.size.width/330,geo.size.height/376))
            let active = !reduced && scene == .active && preview == nil && !engine.isSolved
            TimelineView(.animation(minimumInterval:OrbitPerformance.frameInterval(reduceMotion:false),paused:!active)) { timeline in
                let state = lock
                let live = !active || state.holding || state.complete ? state.position : FirstLight.displacement(engine.visualLocal)
                let t = active ? timeline.date.timeIntervalSinceReferenceDate : 0
                let age = t-touchedAt
                let bump = age >= 0 && age < 0.55 ? sin(age*29)*0.19*exp(-age*6) : 0
                let idle = abs(live)<0.19 || (state.left && live<0) || (state.right && live>0)
                let nudge = cues && idle && (misses>=2 || engine.outside.time>6)
                ZStack {
                    Canvas { ctx,size in
                        let d = Ink(ctx:ctx,color:OrbitPalette.celestialCyan).at(size.width/2,size.height/2,0,unit)
                        FirstLightArt.draw(d,lock:state,position:live,time:t,bump:bump,nudge:nudge,
                                           seal:engine.skyMemory.seekingSeal)
                    }
                    if preview == nil && engine.isOpening {
                        VStack {
                            Spacer()
                            firstLightCaption(for: state, showEarly: misses >= 1 || engine.outside.time > 1.5)
                                .padding(.horizontal, 28)
                                .padding(.bottom, 22)
                        }
                        .allowsHitTesting(false)
                    }
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0)
                .updating($dragging) { _,value,_ in value = true }
                .onChanged { v in
                    guard preview == nil, !lock.complete, abs(v.translation.width)>8 else { return }
                    engine.outside.lock.drag(Double(v.translation.width/max(0.1,unit)))
                }
                .onEnded { v in
                    guard preview == nil else { return }
                    if abs(v.translation.width)<=8 && !lock.complete {
                        misses += 1
                        touchedAt = Date.timeIntervalSinceReferenceDate
                        engine.markAlignment()
                    }
                    engine.outside.lock.release()
                })
            .onChange(of:dragging) { _,held in
                if !held && preview == nil { engine.outside.lock.release() }
            }
        }
        .accessibilityElement(children:.ignore)
        .accessibilityLabel("A hanging key between two catches")
        .accessibilityValue(lock.complete ? "Open" : (lock.left ? "Left catch lit" : (lock.right ? "Right catch lit" : "Both catches dark")))
        .accessibilityHint("Tilt the phone or adjust the direction of the key")
        .accessibilityAdjustableAction { direction in
            engine.outside.lock.drag(direction == .increment ? 105 : -105)
            engine.outside.lock.release()
        }
    }

    @ViewBuilder
    private func firstLightCaption(for state: FirstLight, showEarly: Bool) -> some View {
        if state.complete {
            Text("First light unlocked")
                .font(.caption.weight(.semibold))
                .tracking(1.2)
                .foregroundStyle(OrbitPalette.auroraMint)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.black.opacity(0.76), in: Capsule())
                .overlay(Capsule().stroke(OrbitPalette.auroraMint.opacity(0.35), lineWidth: 0.75))
        } else if state.left != state.right {
            Text("One catch lit — tip the other side")
                .font(.caption.weight(.medium))
                .foregroundStyle(OrbitPalette.solarAmber)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.black.opacity(0.76), in: Capsule())
                .overlay(Capsule().stroke(OrbitPalette.solarAmber.opacity(0.32), lineWidth: 0.75))
        } else if showEarly {
            Text("Tilt left & right — or drag the key")
                .font(.caption.weight(.medium))
                .foregroundStyle(OrbitPalette.starlight.opacity(0.78))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.black.opacity(0.76), in: Capsule())
                .overlay(Capsule().stroke(OrbitPalette.starlight.opacity(0.16), lineWidth: 0.75))
        }
    }
}
