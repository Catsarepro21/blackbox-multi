import SwiftUI

/// Solid points are live. The hollow point only demonstrates a movement.
struct DiscoveryStrip: View {
    let cues: [DiscoveryCue]
    let tint: Color
    let tier: Int
    let reduced: Bool

    var body: some View {
        HStack(spacing: 14) {
            ForEach(cues.indices, id: \.self) { i in
                let cue = cues[i]
                VStack(spacing: 9) {
                    HStack(spacing: 6) {
                        Image(systemName: cue.icon)
                            .scaleEffect(reduced ? 1 : 0.92 + 0.16 * cue.value)
                        if tier >= 2 {
                            Image(systemName: cue.action).font(.caption).opacity(0.85)
                        }
                    }
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(cue.aligned ? tint : .white.opacity(0.84))
                    .frame(height: 21)
                    track(cue)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(Image(systemName: cue.icon)))
                .accessibilityValue(cue.aligned ? "In range" : cue.value.formatted(.percent))
            }
        }
        .frame(maxWidth: min(340, CGFloat(cues.count) * 128))
        .padding(.horizontal, 20).padding(.vertical, 10)
    }

    private func track(_ cue: DiscoveryCue) -> some View {
        GeometryReader { proxy in
            let width = max(1, proxy.size.width - 12)
            let x = 6 + width * cue.value
            let target = 6 + width * cue.midpoint
            let length = max(10, width * (cue.band.upperBound - cue.band.lowerBound))
            ZStack {
                Capsule().fill(.white.opacity(0.2)).frame(width: width, height: 1)
                if tier > 0 || cue.aligned {
                    Capsule().fill(tint.opacity(cue.aligned ? 0.52 : 0.24))
                        .frame(width: length, height: 10).position(x: target, y: 7)
                }
                if tier > 0 && !cue.aligned && !reduced {
                    TimelineView(.animation(minimumInterval: 1.0 / 20)) { clock in
                        let cycle = clock.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3.2)
                        let f = min(1, cycle / 1.9)
                        let t = (1 - cos(f * .pi)) * 0.5
                        Circle().stroke(tint, lineWidth: 1.5).frame(width: 11, height: 11)
                            .position(x: x + (target - x) * t, y: 7)
                            .opacity(min(1, max(0, 2.8 - cycle)))
                    }
                }
                if cue.aligned {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: 13))
                        .foregroundStyle(Orbit.void, tint).position(x: x, y: 7)
                } else {
                    Circle().fill(.white).frame(width: 7, height: 7).position(x: x, y: 7)
                }
            }.animation(reduced ? nil : .linear(duration: 0.06), value: cue.value)
        }.frame(height: 14)
    }
}
