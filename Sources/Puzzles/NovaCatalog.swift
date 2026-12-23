extension NovaPuzzle {
    static let all: [NovaPuzzle] = [
        NovaPuzzle(id: "kite", mode: .solo, shape: 0, clue: "Follow the kite with the top edge. Raise it, bank right while high, then dive straight into the cradle.", beats: [
            .init(0.3, .init(.lift, 0.7, 1.2), .init(.bank, -0.2, 0.2)),
            .init(0.2, .init(.lift, 0.65, 1.3), .init(.bank, 0.42, 1.0)),
            .init(0.4, .init(.lift, -0.6, -0.18), .init(.bank, -0.2, 0.2))
        ]),
        NovaPuzzle(id: "keyhole", mode: .solo, shape: 1, clue: "Find the narrow gap lying flat. Slide sideways through it, then stand the phone up to turn the key.", beats: [
            .init(0.3, .init(.bank, -0.8, -0.42), .init(.lift, -0.14, 0.14)),
            .init(0.3, .init(.bank, 0.42, 0.8), .init(.lift, -0.14, 0.14)),
            .init(0.4, .init(.lift, 1.18, 1.6))
        ]),
        NovaPuzzle(id: "paper-plane", mode: .solo, shape: 2, clue: "Bank left with the nose up. Level the wings, then bank right with the nose down.", beats: [
            .init(0.2, .init(.bank, -1.0, -0.4), .init(.lift, 0.38, 1.0)),
            .init(0.2, .init(.compass, 0.0, 0.26)),
            .init(0.3, .init(.bank, 0.4, 1.0), .init(.lift, -1.0, -0.3))
        ]),
        NovaPuzzle(id: "negative", mode: .solo, shape: 3, clue: "Start with a dim screen. Raise brightness by at least half the slider. Recreate the original light.", beats: [
            .init(0.4, .init(.shade, 0.08, 0.36)),
            .init(0.3, .init(.echo, 0.5, 1.0)),
            .init(0.4, .init(.echo, -0.065, 0.065))
        ]),
        NovaPuzzle(id: "spectrum", mode: .solo, shape: 4, clue: "Pause audio. Set brightness and media volume near a quarter each. Separate the two until their sum is one, with brightness higher.", beats: [
            .init(0.3, .init(.shade, 0.17, 0.34), .init(.gain, 0.17, 0.34)),
            .init(0.4, .init(.inverse, 0.93, 1.07), .init(.blend, 0.35, 0.75))
        ]),
        NovaPuzzle(id: "afterimage", mode: .solo, shape: 5, clue: "Hold a bright screen upright. Lay it flat, dim it, then restore the remembered brightness without lifting it.", beats: [
            .init(0.3, .init(.shade, 0.64, 1.0), .init(.lift, 1.05, 1.6)),
            .init(0.3, .init(.face, -1.0, -0.85), .init(.shade, 0.0, 0.28)),
            .init(0.3, .init(.echo, -0.08, 0.08), .init(.face, -1.0, -0.85))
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
        NovaPuzzle(id: "sunprint", mode: .solo, shape: 8, clue: "Turn a bright, flat phone about an eighth turn toward the lit side. Take a screenshot there.", beats: [
            .init(0.4, .init(.face, -1.0, -0.9), .init(.shade, 0.58, 1.0)),
            .init(0.1, .init(.turn, -1.12, -0.46), .init(.snap, 1.0, 1.0))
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
        NovaPuzzle(id: "fold", mode: .solo, shape: 12, clue: "Darken the display, fold it face down, and unfold it into a brighter sky.", beats: [
            .init(0.3, .init(.shade, 0.0, 0.26), .init(.face, -1.0, -0.82)),
            .init(0.5, .init(.face, 0.8, 1.0)),
            .init(0.3, .init(.face, -1.0, -0.85), .init(.shade, 0.62, 1.0))
        ]),
        NovaPuzzle(id: "lantern", mode: .solo, shape: 13, clue: "Let Low Power Mode trap a bright spark. Dim it, then switch off Low Power Mode while it is dim.", beats: [
            .init(0.3, .init(.cell, 1.0, 1.0), .init(.shade, 0.6, 1.0)),
            .init(0.3, .init(.cell, 1.0, 1.0), .init(.shade, 0.0, 0.3)),
            .init(0.3, .init(.cell, 0.0, 0.0), .init(.shade, 0.0, 0.3))
        ]),
        NovaPuzzle(id: "umbra", mode: .solo, shape: 14, clue: "Make the screen dim, cover the top sensor, then uncover it. Bring back the light and cast one more shadow.", beats: [
            .init(0.3, .init(.shade, 0.0, 0.25), .init(.veil, 1.0, 1.0)),
            .init(0.3, .init(.shade, 0.6, 1.0), .init(.veil, 0.0, 0.0)),
            .init(0.2, .init(.shade, 0.6, 1.0), .init(.veil, 1.0, 1.0))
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
        NovaPuzzle(id: "thunderhead", mode: .solo, shape: 17, clue: "Tilt up in silence. Lower the top edge and make a short sound, then settle flat in silence.", beats: [
            .init(0.3, .init(.lift, 0.7, 1.55), .init(.hush, -120.0, -42.0)),
            .init(0.1, .init(.lift, -1.4, -0.18), .init(.hush, -32.0, 0.0)),
            .init(0.5, .init(.face, -1.0, -0.9), .init(.hush, -120.0, -42.0))
        ]),
        NovaPuzzle(id: "ratchet", mode: .solo, shape: 18, clue: "Pause audio. Set media volume to zero. Go up two clicks, down one, then up three.", beats: [
            .init(0.3, .init(.gain, 0.0, 0.01)),
            .init(0.2, .init(.gain, 0.1, 0.15)),
            .init(0.2, .init(.gain, 0.04, 0.085)),
            .init(0.2, .init(.gain, 0.22, 0.28))
        ]),
        NovaPuzzle(id: "seesaw-key", mode: .solo, shape: 19, clue: "Pause audio. Bank left with media muted. Raise the volume while banking right. Meet in the middle with one or two clicks left.", beats: [
            .init(0.3, .init(.bank, -1.0, -0.36), .init(.gain, 0.0, 0.01)),
            .init(0.3, .init(.bank, 0.36, 1.0), .init(.gain, 0.2, 0.45)),
            .init(0.3, .init(.bank, -0.16, 0.16), .init(.gain, 0.04, 0.15))
        ]),
        NovaPuzzle(id: "silhouette", mode: .solo, shape: 20, clue: "Pause audio. Let brightness exceed media volume by half a slider. Shrink the gap to zero, then mute without changing the light.", beats: [
            .init(0.4, .init(.blend, 0.43, 0.58), .init(.gain, 0.08, 0.35)),
            .init(0.4, .init(.blend, -0.055, 0.055), .init(.shade, 0.25, 0.48)),
            .init(0.3, .init(.gain, 0.0, 0.01), .init(.shade, 0.25, 0.48))
        ]),
        NovaPuzzle(id: "umbilical", mode: .solo, shape: 21, clue: "Connect power with a dim display. Brighten while connected. Disconnect while the light is high.", beats: [
            .init(0.3, .init(.cord, 1.0, 1.0), .init(.shade, 0.0, 0.25)),
            .init(0.3, .init(.cord, 1.0, 1.0), .init(.shade, 0.65, 1.0)),
            .init(0.3, .init(.cord, 0.0, 0.0), .init(.shade, 0.65, 1.0))
        ]),
        NovaPuzzle(id: "snowglobe", mode: .solo, shape: 22, clue: "Tip the phone face down, turn it over and gently jostle it face up. Let the snow settle flat.", beats: [
            .init(0.3, .init(.face, 0.72, 1.0)),
            .init(0.1, .init(.still, 0.21, 3.0), .init(.face, -1.0, -0.48)),
            .init(1.2, .init(.still, 0.0, 0.045), .init(.face, -1.0, -0.93))
        ]),
        NovaPuzzle(id: "pinhole", mode: .solo, shape: 23, clue: "Switch on Low Power Mode. Take a screenshot while dim, then switch it off and brighten the screen.", beats: [
            .init(0.3, .init(.cell, 1.0, 1.0), .init(.shade, 0.0, 0.28)),
            .init(0.1, .init(.snap, 1.0, 1.0), .init(.cell, 1.0, 1.0), .init(.shade, 0.0, 0.28)),
            .init(0.4, .init(.cell, 0.0, 0.0), .init(.shade, 0.52, 1.0))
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
        NovaPuzzle(id: "parallax", mode: .coop, shape: 31, clue: "A holds the phone level and bright while B tilts up in darkness. Exchange only the light, then only the angles.", beats: [
            .init(0.3, .init(.face, -1.0, -0.88), .init(.shade, 0.6, 1.0), .init(.lift, 0.85, 1.6, true), .init(.shade, 0.0, 0.3, true)),
            .init(0.3, .init(.face, -1.0, -0.88), .init(.shade, 0.0, 0.3), .init(.lift, 0.85, 1.6, true), .init(.shade, 0.6, 1.0, true)),
            .init(0.3, .init(.lift, 0.85, 1.6), .init(.shade, 0.0, 0.3), .init(.face, -1.0, -0.88, true), .init(.shade, 0.6, 1.0, true))
        ]),
        NovaPuzzle(id: "darkroom", mode: .coop, shape: 32, clue: "Both dim the display. A takes a screenshot as B shines brightly. Fade both back into darkness.", beats: [
            .init(0.3, .init(.shade, 0.0, 0.23), .init(.shade, 0.0, 0.23, true)),
            .init(0.1, .init(.snap, 1.0, 1.0), .init(.shade, 0.72, 1.0, true)),
            .init(0.3, .init(.shade, 0.0, 0.23), .init(.shade, 0.0, 0.23, true))
        ]),
        NovaPuzzle(id: "capacitor", mode: .coop, shape: 33, clue: "Connect A to power as B enters Low Power Mode. Release A, then brighten B and leave Low Power Mode.", beats: [
            .init(0.3, .init(.cord, 1.0, 1.0), .init(.cell, 1.0, 1.0, true)),
            .init(0.3, .init(.cord, 0.0, 0.0), .init(.cell, 1.0, 1.0, true)),
            .init(0.3, .init(.cord, 0.0, 0.0), .init(.cell, 0.0, 0.0, true), .init(.shade, 0.6, 1.0, true))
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
