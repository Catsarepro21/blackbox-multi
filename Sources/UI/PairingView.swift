import SwiftUI

/// Two wandering lights settle into a shared orbit when the partner arrives.
struct LinkOrbit: View {
    let state: ConnectionState
    @Environment(\.accessibilityReduceMotion) private var reduced
    private var linked: Bool { state == .connected }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: linked || reduced)) { clock in
            let t = reduced || linked ? 0.0 : clock.date.timeIntervalSinceReferenceDate
            let spread: CGFloat = linked ? 5 : state == .connecting ? 7 : 11
            ZStack {
                ForEach(0..<2, id: \.self) { index in
                    let side: CGFloat = index == 0 ? -1 : 1
                    let color = Orbit.hues[index]
                    let radius: CGFloat = linked ? 18 : 14
                    ZStack {
                        Circle().stroke(color.opacity(linked ? 0.95 : 0.48), lineWidth: 1.4)
                        Circle().fill(color).frame(width: 5, height: 5)
                            .offset(y: -radius / 2)
                            .rotationEffect(.radians(t * 2.0 + Double(index) * .pi))
                    }
                    .frame(width: radius, height: radius)
                    .offset(x: side * spread, y: side * CGFloat(sin(t * 2)) * 4)
                }
            }
            .animation(reduced ? nil : .spring(duration: 0.5), value: state)
        }
        .frame(width: 48, height: 44)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(linked ? "Connected" : "Looking for one nearby player")
    }
}
