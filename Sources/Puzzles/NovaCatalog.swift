extension NovaPuzzle {
    static let all: [NovaPuzzle] = [
        NovaPuzzle(id: "kite", mode: .solo, shape: 0, clue: "Follow the kite with the top edge. Raise it, bank right while high, then dive straight into the cradle.", beats: [
            .init(0.3, .init(.lift, 0.7, 1.2), .init(.bank, -0.2, 0.2)),
            .init(0.2, .init(.lift, 0.65, 1.3), .init(.bank, 0.42, 1.0)),
            .init(0.4, .init(.lift, -0.6, -0.18), .init(.bank, -0.2, 0.2))
        ]),
        NovaPuzzle(id: "keyhole", mode: .solo, shape: 1, clue: "Slide the key into the lock, then trace a quarter turn clockwise from the top of the dial.", beats: [
            .init(0.1, .init(.slide, 1, 1)),
            .init(0.1, .init(.spin, 1, 1))
        ]),
        NovaPuzzle(id: "paper-plane", mode: .solo, shape: 2, clue: "Flick the plane right through each opening. Aim along the dashed ray before you release.", beats: [
            .init(0.1, .init(.flick, 1, 1)),
            .init(0.1, .init(.flick, 1, 1)),
            .init(0.1, .init(.flick, 1, 1))
        ]),
        NovaPuzzle(id: "negative", mode: .solo, shape: 3, clue: "Rub across the film to develop the picture. Take a screenshot to keep the print.", beats: [
            .init(0.1, .init(.rub, 1, 1)),
            .init(0.1, .init(.snap, 1, 1))
        ]),
        NovaPuzzle(id: "spectrum", mode: .solo, shape: 4, clue: "Tap the three corners of the prism to mix white light. Each corner flips its two neighboring beams. Light all three.", beats: [
            .init(0.1, .init(.mix, 1, 1))
        ]),
        NovaPuzzle(id: "afterimage", mode: .solo, shape: 5, clue: "Watch three flashes, then tap the same windows in order. A miss replays the pattern.", beats: [
            .init(0.1, .init(.recall, 1, 1))
        ]),
        NovaPuzzle(id: "rudder", mode: .solo, shape: 6, clue: "Hold the phone flat. Turn it a quarter turn one way, then back past the start a quarter turn the other way.", beats: [
            .init(0.4, .init(.face, -1.0, -0.94)),
            .init(0.2, .init(.turn, 1.23, 1.95), .init(.face, -1.0, -0.78)),
            .init(0.2, .init(.turn, -1.95, -1.23), .init(.face, -1.0, -0.78))
        ]),
        NovaPuzzle(id: "return-path", mode: .solo, shape: 7, clue: "Mark a heading face up. Turn halfway around, lift the top edge, then return flat to the original heading.", beats: [
            .init(0.4, .init(.face, -1.0, -0.93)),
            .init(0.2, .init(.turn, 2.55, 3.15), .init(.face, -1.0, -0.8)),
            .init(0.3, .init(.lift, 0.7, 1.5)),
            .init(0.4, .init(.turn, -0.25, 0.25), .init(.face, -1.0, -0.9))
        ]),
        NovaPuzzle(id: "sunprint", mode: .solo, shape: 8, clue: "Settle face up, turn about an eighth turn toward the lit side and take a screenshot.", beats: [
            .init(0.4, .init(.face, -1, -0.9)),
            .init(0.1, .init(.turn, -1.12, -0.46), .init(.snap, 1, 1))
        ]),
        NovaPuzzle(id: "hourglass", mode: .solo, shape: 9, clue: "Point the top edge down to fill the glass. Raise it and hold still to pour. Level it to pause or tip back to reverse.", beats: [
            .init(0.4, .init(.lift, -1.4, -0.55)),
            .init(2.0, .init(.lift, 0.65, 1.45), .init(.still, 0.0, 0.09))
        ]),
        NovaPuzzle(id: "firefly", mode: .solo, shape: 10, clue: "Cover and uncover the top sensor. Cover just as the firefly lights up between the leaves, then let go. If you miss, uncover and try again.", beats: [
            .init(0.2, .init(.veil, 1.0, 1.0)),
            .init(0.2, .init(.veil, 0.0, 0.0)),
            .init(0.1, .init(.pulse, 0.35, 0.68), .init(.veil, 1.0, 1.0)),
            .init(0.2, .init(.veil, 0.0, 0.0))
        ]),
        NovaPuzzle(id: "exposure", mode: .solo, shape: 11, clue: "Settle face up. Take a screenshot while the comet is inside the viewfinder.", beats: [
            .init(0.3, .init(.face, -1.0, -0.9)),
            .init(0.1, .init(.pulse, 0.25, 0.65), .init(.snap, 1.0, 1.0))
        ]),
        NovaPuzzle(id: "fold", mode: .solo, shape: 12, clue: "Fold the right edge left across the crease. Fold the bottom upward, then tap the seal.", beats: [
            .init(0.1, .init(.crease, 1, 1)),
            .init(0.1, .init(.crease, 1, 1)),
            .init(0.1, .init(.stamp, 1, 1))
        ]),
        NovaPuzzle(id: "lantern", mode: .solo, shape: 13, clue: "Hum to kindle the flame. Cover the top sensor in silence to trap it, then uncover it quietly.", beats: [
            .init(0.4, .init(.hush, -38, 0)),
            .init(0.2, .init(.veil, 1, 1), .init(.hush, -120, -40)),
            .init(0.4, .init(.veil, 0, 0), .init(.hush, -120, -40))
        ]),
        NovaPuzzle(id: "umbra", mode: .solo, shape: 14, clue: "Cover the top sensor. Uncover it, then cover it again when the two shadows overlap. Release to finish.", beats: [
            .init(0.2, .init(.veil, 1, 1)),
            .init(0.2, .init(.veil, 0, 0)),
            .init(0.1, .init(.veil, 1, 1), .init(.pulse, 0.41, 0.59)),
            .init(0.15, .init(.veil, 0, 0))
        ]),
        NovaPuzzle(id: "breath", mode: .solo, shape: 15, clue: "Start quiet, inflate the balloon with a soft hum, then let the room fall silent.", beats: [
            .init(0.4, .init(.hush, -120.0, -44.0)),
            .init(0.9, .init(.hush, -43.0, -17.0)),
            .init(0.4, .init(.hush, -120.0, -44.0))
        ]),
        NovaPuzzle(id: "ventriloquist", mode: .solo, shape: 16, clue: "Pause audio and mute media. Make a sound while muted. Stay quiet and raise the volume a few clicks.", beats: [
            .init(0.3, .init(.gain, 0.0, 0.01), .init(.hush, -120.0, -42.0)),
            .init(0.1, .init(.gain, 0.0, 0.01), .init(.hush, -28.0, 0.0)),
            .init(0.4, .init(.gain, 0.11, 0.38), .init(.hush, -120.0, -42.0))
        ]),
        NovaPuzzle(id: "thunderhead", mode: .solo, shape: 17, clue: "In silence, give the phone a gentle jolt. Let it settle, then clap once and wait for quiet.", beats: [
            .init(0.1, .init(.still, 0.2, 3), .init(.hush, -120, -37)),
            .init(0.1, .init(.still, 0, 0.14), .init(.hush, -32, 0)),
            .init(0.5, .init(.still, 0, 0.06), .init(.hush, -120, -42))
        ]),
        NovaPuzzle(id: "ratchet", mode: .solo, shape: 18, clue: "Pause audio. Set media volume to zero. Go up two clicks, down one, then up three.", beats: [
            .init(0.3, .init(.gain, 0.0, 0.01)),
            .init(0.2, .init(.gain, 0.1, 0.15)),
            .init(0.2, .init(.gain, 0.04, 0.085)),
            .init(0.2, .init(.gain, 0.22, 0.28))
        ]),
        NovaPuzzle(id: "seesaw-key", mode: .solo, shape: 19, clue: "Slide the weight on the right to balance the beam. The second weight is heavier, so move it closer to the pivot.", beats: [
            .init(0.1, .init(.balance, 1, 1)),
            .init(0.1, .init(.balance, 1, 1))
        ]),
        NovaPuzzle(id: "silhouette", mode: .solo, shape: 20, clue: "Find the figure that matches the shadow. Tap its twin, then find its mirror image.", beats: [
            .init(0.1, .init(.shadow, 1, 1)),
            .init(0.1, .init(.shadow, 1, 1))
        ]),
        NovaPuzzle(id: "umbilical", mode: .solo, shape: 21, clue: "Connect power to feed the spark. Unplug as it reaches the socket. Reconnect to close the circuit.", beats: [
            .init(0.3, .init(.cord, 1, 1)),
            .init(0.1, .init(.cord, 0, 0), .init(.pulse, 0.45, 0.88)),
            .init(0.2, .init(.cord, 1, 1))
        ]),
        NovaPuzzle(id: "snowglobe", mode: .solo, shape: 22, clue: "Tip the phone face down, turn it over and gently jostle it face up. Let the snow settle flat.", beats: [
            .init(0.3, .init(.face, 0.72, 1.0)),
            .init(0.1, .init(.still, 0.21, 3.0), .init(.face, -1.0, -0.48)),
            .init(1.2, .init(.still, 0.0, 0.045), .init(.face, -1.0, -0.93))
        ]),
        NovaPuzzle(id: "pinhole", mode: .solo, shape: 23, clue: "Turn on Low Power Mode. Take a screenshot through the pinhole, then restore full power.", beats: [
            .init(0.3, .init(.cell, 1, 1)),
            .init(0.1, .init(.snap, 1, 1), .init(.cell, 1, 1)),
            .init(0.3, .init(.cell, 0, 0))
        ]),
        NovaPuzzle(id: "drawbridge", mode: .coop, shape: 24, clue: "A raises the bridge while B stays flat. Meet halfway. B keeps climbing as A returns flat.", beats: [
            .init(0.3, .init(.lift, 1.14, 1.6), .init(.face, -1.0, -0.9, true)),
            .init(0.3, .init(.lift, 0.54, 0.95), .init(.lift, 0.54, 0.95, true)),
            .init(0.3, .init(.face, -1.0, -0.9), .init(.lift, 1.14, 1.6, true))
        ]),
        NovaPuzzle(id: "scissors", mode: .coop, shape: 25, clue: "Cross the axes. A banks left as B raises the top edge. Reverse both, then flatten together.", beats: [
            .init(0.3, .init(.bank, -1.0, -0.4), .init(.lift, 0.52, 1.2, true)),
            .init(0.3, .init(.bank, 0.4, 1.0), .init(.lift, -1.0, -0.32, true)),
            .init(0.4, .init(.compass, 0.0, 0.25), .init(.compass, 0.0, 0.25, true))
        ]),
        NovaPuzzle(id: "dock", mode: .coop, shape: 26, clue: "B holds upright while A approaches from the left and then the right. Both rest face down to dock.", beats: [
            .init(0.3, .init(.bank, -1.0, -0.38), .init(.lift, 1.1, 1.6, true)),
            .init(0.3, .init(.bank, 0.38, 1.0), .init(.lift, 1.1, 1.6, true)),
            .init(0.4, .init(.face, 0.75, 1.0), .init(.face, 0.75, 1.0, true))
        ]),
        NovaPuzzle(id: "telegraph", mode: .coop, shape: 27, clue: "A covers the top sensor while B makes a sound. Uncover in silence. Trade jobs.", beats: [
            .init(0.1, .init(.veil, 1.0, 1.0), .init(.hush, -30.0, 0.0, true)),
            .init(0.4, .init(.veil, 0.0, 0.0), .init(.hush, -120.0, -42.0, true)),
            .init(0.1, .init(.hush, -30.0, 0.0), .init(.veil, 1.0, 1.0, true))
        ]),
        NovaPuzzle(id: "conductor", mode: .coop, shape: 28, clue: "A points up to invite a sustained hum from B. Lower the baton for silence, then point right for a short note.", beats: [
            .init(0.5, .init(.lift, 0.65, 1.5), .init(.hush, -42.0, -14.0, true)),
            .init(0.4, .init(.lift, -1.0, -0.2), .init(.hush, -120.0, -43.0, true)),
            .init(0.1, .init(.bank, 0.4, 1.0), .init(.hush, -30.0, 0.0, true))
        ]),
        NovaPuzzle(id: "flashbulb", mode: .coop, shape: 29, clue: "A takes a screenshot while B covers the top sensor. Now A covers and B takes the picture.", beats: [
            .init(0.1, .init(.snap, 1.0, 1.0), .init(.veil, 1.0, 1.0, true)),
            .init(0.1, .init(.veil, 1.0, 1.0), .init(.snap, 1.0, 1.0, true))
        ]),
        NovaPuzzle(id: "transducer", mode: .coop, shape: 30, clue: "Pause audio. B sets a low brightness and A copies it with media volume. B brightens a little and A follows.", beats: [
            .init(0.4, .init(.twin, -0.06, 0.06), .init(.shade, 0.08, 0.22, true)),
            .init(0.4, .init(.twin, -0.06, 0.06), .init(.shade, 0.31, 0.46, true))
        ]),
        NovaPuzzle(id: "parallax", mode: .coop, shape: 31, clue: "One shadow at a time. A covers the top sensor while B stays still. B covers instead while A stays still. Uncover both and gently jostle together.", beats: [
            .init(0.3, .init(.veil, 1, 1), .init(.veil, 0, 0, true), .init(.still, 0, 0.06, true)),
            .init(0.3, .init(.veil, 0, 0), .init(.veil, 1, 1, true), .init(.still, 0, 0.06)),
            .init(0.1, .init(.veil, 0, 0), .init(.veil, 0, 0, true), .init(.still, 0.12, 4), .init(.still, 0.12, 4, true))
        ]),
        NovaPuzzle(id: "darkroom", mode: .coop, shape: 32, clue: "B covers the top sensor while A stays quiet. Uncover it as A takes a screenshot. Cover it once more while A hums.", beats: [
            .init(0.3, .init(.hush, -120, -43), .init(.veil, 1, 1, true)),
            .init(0.1, .init(.snap, 1, 1), .init(.veil, 0, 0, true)),
            .init(0.3, .init(.hush, -36, 0), .init(.veil, 1, 1, true))
        ]),
        NovaPuzzle(id: "capacitor", mode: .coop, shape: 33, clue: "Connect A to power while B uses Low Power Mode. Disconnect A, then B exits Low Power Mode and gives a gentle jolt.", beats: [
            .init(0.3, .init(.cord, 1, 1), .init(.cell, 1, 1, true)),
            .init(0.3, .init(.cord, 0, 0), .init(.cell, 1, 1, true)),
            .init(0.1, .init(.cord, 0, 0), .init(.cell, 0, 0, true), .init(.still, 0.19, 4, true))
        ]),
        NovaPuzzle(id: "earthquake", mode: .coop, shape: 34, clue: "A gently jostles while B stays still. Both freeze. B moves while A stays still. Settle together.", beats: [
            .init(0.1, .init(.still, 0.22, 4.0), .init(.still, 0.0, 0.07, true)),
            .init(0.6, .init(.still, 0.0, 0.07), .init(.still, 0.0, 0.07, true)),
            .init(0.1, .init(.still, 0.0, 0.07), .init(.still, 0.22, 4.0, true)),
            .init(0.6, .init(.still, 0.0, 0.07), .init(.still, 0.0, 0.07, true))
        ]),
        NovaPuzzle(id: "umbrellas", mode: .coop, shape: 35, clue: "Face up together. A covers the top sensor while B turns face down. Swap, then uncover and rest face up.", beats: [
            .init(0.3, .init(.face, -1.0, -0.8), .init(.face, -1.0, -0.8, true)),
            .init(0.3, .init(.veil, 1.0, 1.0), .init(.face, 0.8, 1.0, true)),
            .init(0.3, .init(.face, 0.8, 1.0), .init(.veil, 1.0, 1.0, true)),
            .init(0.3, .init(.face, -1.0, -0.8), .init(.face, -1.0, -0.8, true), .init(.veil, 0.0, 0.0), .init(.veil, 0.0, 0.0, true))
        ])
    ]
}
