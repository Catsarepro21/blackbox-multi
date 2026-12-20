import SwiftUI

/// Minimalist, wordless harmonic telemetry cue strip integrated beneath puzzle artwork.
/// Replaces conventional progress bars and slider chrome with delicate luminous phase ticks.
struct DiscoveryStrip: View {
    let cues: [DiscoveryCue]
    let tint: Color
    let tier: Int
    let reduced: Bool

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        HStack(spacing: cues.count > 2 ? 12 : 18) {
            ForEach(cues.indices, id: \.self) { i in
                let cue = cues[i]
                VStack(spacing: 6) {
                    HStack(spacing: 5) {
                        Image(systemName: cue.icon)
                            .font(.system(size: 13, weight: .light))
                            .scaleEffect(reduced ? 1 : (0.94 + 0.12 * cue.value))
                        if tier >= 2 {
                            Image(systemName: cue.action)
                                .font(.system(size: 10, weight: .regular))
                                .opacity(0.75)
                        }
                    }
                    .foregroundStyle(cue.aligned ? tint : OrbitPalette.starlight.opacity(0.58))
                    .frame(height: 16)

                    harmonicRail(cue)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(Image(systemName: cue.icon)))
                .accessibilityValue(cue.aligned ? "In range" : cue.value.formatted(.percent))
            }
        }
        .frame(maxWidth: min(316, CGFloat(cues.count) * 116))
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
    }

    private func harmonicRail(_ cue: DiscoveryCue) -> some View {
        GeometryReader { proxy in
            let w = max(1, proxy.size.width - 10)
            let x = 5 + w * cue.value
            let targetX = 5 + w * cue.midpoint
            let bandW = max(8, w * (cue.band.upperBound - cue.band.lowerBound))
            let midY = proxy.size.height * 0.5

            ZStack {
                // Fine astronomical hairline
                Rectangle()
                    .fill(OrbitPalette.starlight.opacity(0.14))
                    .frame(width: w, height: 0.75)
                    .position(x: proxy.size.width * 0.5, y: midY)

                // Target harmonic bracket (emerges at tier >= 1 or when aligned)
                if tier > 0 || cue.aligned {
                    Capsule()
                        .fill(tint.opacity(cue.aligned ? 0.42 : 0.18))
                        .frame(width: bandW, height: cue.aligned ? 5 : 4)
                        .position(x: targetX, y: midY)
                }

                // Subtle guiding echo pulse at tier >= 1 when not yet aligned
                if tier > 0 && !cue.aligned && !reduced {
                    TimelineView(.animation(
                        minimumInterval: OrbitPerformance.frameInterval(reduceMotion: false, active: scenePhase == .active, idle: true),
                        paused: scenePhase != .active
                    )) { clock in
                        let cycle = clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.0)
                        let f = min(1, cycle / 1.8)
                        let eased = (1 - cos(f * .pi)) * 0.5
                        Circle()
                            .stroke(tint.opacity(0.75), lineWidth: 1.0)
                            .frame(width: 8, height: 8)
                            .position(x: x + (targetX - x) * eased, y: midY)
                            .opacity(min(1, max(0, 2.6 - cycle)))
                    }
                }

                // Live luminous telemetry pip
                Circle()
                    .fill(cue.aligned ? tint : OrbitPalette.starlight.opacity(0.88))
                    .frame(width: cue.aligned ? 6.5 : 5, height: cue.aligned ? 6.5 : 5)
                    .shadow(color: cue.aligned ? tint.opacity(0.55) : .clear, radius: 4)
                    .position(x: x, y: midY)
            }
            .animation(reduced ? nil : .linear(duration: 0.06), value: cue.value)
        }
        .frame(height: 12)
    }
}
