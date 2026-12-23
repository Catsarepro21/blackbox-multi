import SwiftUI

/// Optional hints show the input and direction without plotting sensor values.
struct DiscoveryStrip: View {
    let cues: [DiscoveryCue]
    let tint: Color
    let tier: Int
    let reduced: Bool

    var body: some View {
        HStack(spacing: 17) {
            ForEach(cues.indices, id: \.self) { i in
                let cue = cues[i]
                HStack(spacing: 5) {
                    Image(systemName: cue.icon)
                    if tier >= 2 || cue.aligned {
                        Image(systemName: cue.aligned ? "checkmark" : cue.action)
                            .font(.system(size: 11, weight: .medium))
                    }
                }
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(cue.aligned ? tint : Color.white.opacity(0.7))
                .animation(reduced ? nil : .easeOut(duration: 0.16), value: cue.aligned)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(Image(systemName: cue.icon)))
                .accessibilityValue(cue.aligned ? "In range" : cue.value.formatted(.percent))
            }
        }
        .frame(height: 32)
    }
}
