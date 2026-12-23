import SwiftUI

/// Catalog entries keep the original map identifiers, but own their input contracts.
struct OutsidePuzzle: CoopPuzzle {
    let id: String
    let mode: PuzzleMode
    let glyph: String
    let alpha: SensorCapability
    let beta: SensorCapability
    let action: String
    let clue: String
    let stageCount: Int
    var accentColor: Color { .mint }
    var holdDuration: TimeInterval { 0.08 }
    var requiredCapabilities: SensorCapability { alpha.union(beta) }
    func requiredCapabilities(for role: PlayerRole) -> SensorCapability { role == .alpha ? alpha : beta }

    static let entries: [OutsidePuzzle] = [
        .init(id:"kite", mode:.solo, glyph:"wind", alpha:.microphone, beta:[], action:"mic",
              clue:"Lift the kite with a continuous hum. Go quiet to land it inside the two clouds.", stageCount:1),
        .init(id:"keyhole", mode:.solo, glyph:"key.fill", alpha:.motion, beta:[], action:"iphone",
              clue:"Hold a finger on the key. Turn the whole phone to landscape while holding, then release it sideways.", stageCount:1),
        .init(id:"paper-plane", mode:.solo, glyph:"paperplane", alpha:[], beta:[], action:"arrow.right",
              clue:"Send the plane out through the right edge. Catch it when it comes back in from the left.", stageCount:1),
        .init(id:"sundial", mode:.solo, glyph:"sun.max", alpha:[], beta:[], action:"clock",
              clue:"Point the shadow at the current hour on a twelve-hour clock. Tap the rim where the hour belongs.", stageCount:1),
        .init(id:"blackout", mode:.solo, glyph:"moon.fill", alpha:.systemEvents, beta:[], action:"camera",
              clue:"Make a photograph of the night. Switch iOS to Dark Mode if necessary, then take a screenshot here.", stageCount:1),
        .init(id:"solo-contrast", mode:.solo, glyph:"circle.lefthalf.filled", alpha:[], beta:[], action:"photo",
              clue:"Choose a picture containing both dark shadows and white highlights. A screenshot of this frame works too.", stageCount:1),
        .init(id:"incline", mode:.solo, glyph:"triangle", alpha:.motion, beta:[], action:"iphone",
              clue:"Use the phone as a level. Touch the summit to mark a starting slope, then raise the top edge by another 30 degrees.", stageCount:1),
        .init(id:"port", mode:.solo, glyph:"arrow.up.left", alpha:[], beta:[], action:"square.and.arrow.up",
              clue:"The comet needs an escape route. Drag it onto the actual close button at the top left without lifting.", stageCount:1),
        .init(id:"keystone", mode:.solo, glyph:"diamond", alpha:[], beta:[], action:"hand.point.up.left",
              clue:"The key is in another level. Open the lock in the first trio, solve it, then return to the diamond.", stageCount:1),
        .init(id:"spectrum", mode:.solo, glyph:"paintpalette", alpha:[], beta:[], action:"photo",
              clue:"Feed the prism a picture dominated by red, then a different one dominated by blue. Only the colors count.", stageCount:1),
        .init(id:"afterimage", mode:.solo, glyph:"eye", alpha:[], beta:[], action:"square.on.square",
              clue:"When Orbit goes inactive the veil lifts. Peek in the app switcher, then return and select the missing shape. Hold the eye for a second peek.", stageCount:1),
        .init(id:"switch-hush", mode:.solo, glyph:"speaker.slash", alpha:[], beta:[], action:"keyboard",
              clue:"Answer without making a sound. Type the muted speaker emoji into the empty bubble.", stageCount:1),
        .init(id:"switch-horizon", mode:.solo, glyph:"rectangle.portrait.rotate", alpha:.motion, beta:[], action:"iphone",
              clue:"Put the horizon on a real edge. Stand the phone on its left side in your hands, then turn it to the other landscape side.", stageCount:1),
        .init(id:"pendulum", mode:.solo, glyph:"clock", alpha:[], beta:[], action:"clock",
              clue:"Match the pendulum without touching it. Open the clue with the question mark at one end of the swing, then tap the bob at the other end.", stageCount:1),
        .init(id:"coin-flip", mode:.solo, glyph:"circle", alpha:.motion, beta:[], action:"hand.tap",
              clue:"Call the coin by tapping its bright or dark face. Turn your phone over and back once for bright, twice for dark.", stageCount:1),
        .init(id:"gravity-well", mode:.solo, glyph:"arrow.down.circle", alpha:[], beta:[], action:"arrow.down",
              clue:"Gravity applies to the whole level. Pull the puzzle down from its middle until the planet disappears below the screen, then release.", stageCount:1),
        .init(id:"rudder", mode:.solo, glyph:"safari", alpha:[], beta:[], action:"location.north",
              clue:"The needle points to the next port. Leave, zoom all the way out on the map, then reopen this star while still zoomed out.", stageCount:1),
        .init(id:"return-path", mode:.solo, glyph:"arrow.uturn.backward", alpha:[], beta:[], action:"arrow.left",
              clue:"Go back to the map, visit any other solo star, then retrace your steps to this one without a detour.", stageCount:1),
        .init(id:"solo-stillness", mode:.solo, glyph:"moon.zzz", alpha:.motion, beta:[], action:"hand.raised",
              clue:"Touch the feather to wake it. Set the phone face up and leave it alone for eight seconds. Any further touch or jolt restarts the wait.", stageCount:1),
        .init(id:"hourglass", mode:.solo, glyph:"hourglass", alpha:.motion, beta:[], action:"clock",
              clue:"Invert the phone so its top edge points down. Turn it upright again after three seconds, before the fourth second ends.", stageCount:1),
        .init(id:"dimmer-sweep", mode:.solo, glyph:"sun.min", alpha:[], beta:[], action:"circle.lefthalf.filled",
              clue:"Dim Orbit itself. Turn on Reduce Transparency in iOS Accessibility under Display & Text Size. If already on, toggle it off and back.", stageCount:1),
        .init(id:"volume-ladder", mode:.solo, glyph:"music.note", alpha:[], beta:[], action:"keyboard",
              clue:"The ladder is a scale. Type the seven ascending note names starting at C with no spaces.", stageCount:1),
        .init(id:"switch-twilight", mode:.solo, glyph:"sunset", alpha:[], beta:[], action:"clock",
              clue:"The sky changes at the minute boundary. Stay here until the minute changes, then tap the sun within ten seconds.", stageCount:1),
        .init(id:"fold", mode:.solo, glyph:"envelope", alpha:[], beta:[], action:"square.and.arrow.down",
              clue:"Unfold what Orbit exports. Save the letter using the folder button, then open that same file with the envelope.", stageCount:1),
        .init(id:"umbra", mode:.solo, glyph:"moon", alpha:[], beta:[], action:"hand.point.up.left",
              clue:"The moon is too large. Pinch it down until the sun vanishes behind it. Release inside the thin outer halo.", stageCount:1),
        .init(id:"power-cycle", mode:.solo, glyph:"power", alpha:[], beta:[], action:"xmark",
              clue:"Use the actual close button twice. Reopen this star directly after each exit. A swipe or a detour breaks the circuit.", stageCount:1),
        .init(id:"shutter", mode:.solo, glyph:"camera", alpha:.systemEvents, beta:[], action:"photo",
              clue:"Take a screenshot of this frame, then select it from Photos. The image must contain this round’s stamp.", stageCount:1),
        .init(id:"kinetic-jolt", mode:.solo, glyph:"eraser", alpha:.motion, beta:[], action:"pencil",
              clue:"Make a mark across the slate with one finger. Gently shake the phone to erase the entire drawing.", stageCount:1),
        .init(id:"covert-ops", mode:.solo, glyph:"eye.slash", alpha:[], beta:[], action:"questionmark.circle",
              clue:"The eye wants no help. Leave, turn automatic hints off in Orbit’s observatory, then return and touch the eye. If already off, touch the closed eye.", stageCount:1),
        .init(id:"whisper-shout", mode:.solo, glyph:"textformat.size", alpha:[], beta:[], action:"keyboard",
              clue:"Whisper with the keyboard. Type orbit in lowercase and press Return, then type it in capitals and press Return.", stageCount:1),
        .init(id:"seesaw-key", mode:.solo, glyph:"scalemass", alpha:.batteryAndPower, beta:[], action:"battery.100",
              clue:"The counterweight is your battery. Slide the brass weight along the beam to the phone’s current battery percentage.", stageCount:1),
        .init(id:"silhouette", mode:.solo, glyph:"person.crop.square", alpha:[], beta:[], action:"square.on.square",
              clue:"The missing silhouette belongs to the app. Leave and look at the seven-dot observatory emblem, then choose the matching arrangement.", stageCount:1),
        .init(id:"metronome", mode:.solo, glyph:"metronome", alpha:[], beta:[], action:"clock",
              clue:"Tap on three consecutive ticks of your phone’s clock. Begin on any second, then keep the same pace.", stageCount:1),
        .init(id:"north-star", mode:.solo, glyph:"location.north", alpha:[], beta:[], action:"star",
              clue:"Look above the map. Tap the constellation progress trail at the top, then return to this star.", stageCount:1),
        .init(id:"flux-sweep", mode:.solo, glyph:"wave.3.right", alpha:[], beta:[], action:"arrow.left.and.right",
              clue:"Sweep the sky itself. Leave, pinch the map fully out, then zoom all the way back in and revisit this star.", stageCount:1),
        .init(id:"umbilical", mode:.solo, glyph:"powerplug", alpha:.batteryAndPower, beta:[], action:"bolt",
              clue:"Let power write a line. Connect a charger, wait until the spark reaches the marked gap, then disconnect it there.", stageCount:1),
        .init(id:"pinhole", mode:.solo, glyph:"viewfinder", alpha:[], beta:[], action:"plus.magnifyingglass",
              clue:"Spread two fingers over the pinhole to reveal a hidden number. Tap the lens that many times.", stageCount:1),
        .init(id:"sunprint", mode:.solo, glyph:"sun.max", alpha:[], beta:[], action:"calendar",
              clue:"Stamp today’s date. Select today’s weekday on the left and the day of the month on the right, then touch the sun.", stageCount:1),
        .init(id:"firefly", mode:.solo, glyph:"sparkles", alpha:[], beta:[], action:"hand.tap",
              clue:"The firefly flees direct taps. Hold a finger on the empty sky and let it fly to you. Release when it lands.", stageCount:1),
        .init(id:"echo-clap", mode:.solo, glyph:"hands.clap", alpha:.microphone, beta:[], action:"mic",
              clue:"Watch the flash pattern. Clap once on each of its two returning echoes, leaving silence between them.", stageCount:1),
        .init(id:"twins", mode:.coop, glyph:"square.on.square", alpha:[], beta:[], action:"eye",
              clue:"Compare both skies. There is only one symbol on both phones. Each person must select that symbol.", stageCount:1),
        .init(id:"see-saw", mode:.coop, glyph:"scalemass", alpha:[], beta:[], action:"plus",
              clue:"Count the gold dots on both phones together. Each person selects a weight so the two weights add to that total. Use different weights.", stageCount:1),
        .init(id:"drawbridge", mode:.coop, glyph:"lock", alpha:[], beta:[], action:"hand.point.up.left",
              clue:"A must hold the winch while B moves the boat all the way across. A lets go only after the boat docks.", stageCount:3),
        .init(id:"scissors", mode:.coop, glyph:"scissors", alpha:[], beta:[], action:"arrow.up.right",
              clue:"Cut a single X across the two screens. A draws from bottom left to top right. B draws from top left to bottom right.", stageCount:1),
        .init(id:"dock", mode:.coop, glyph:"paperplane", alpha:[], beta:[], action:"arrow.right",
              clue:"Place A to the left of B. Slide the ship out of A’s right edge. B catches it by dragging from the left edge into the dock.", stageCount:2),
        .init(id:"conductor", mode:.coop, glyph:"music.note", alpha:[], beta:.microphone, action:"mic",
              clue:"A holds the baton up to let B hum. A lowers it for silence, then gives one more cue for a second hum.", stageCount:3),
        .init(id:"light-wave", mode:.coop, glyph:"lightbulb", alpha:[], beta:[], action:"sun.max",
              clue:"Only the other phone controls your lamp. Tap to cycle the other lamp through its colors until both match the little stars above them.", stageCount:1),
        .init(id:"crossfade", mode:.coop, glyph:"circle.lefthalf.filled", alpha:[], beta:[], action:"arrow.left.and.right",
              clue:"A sets the moon to the phase shown on B. B slides the sun to the opposite phase. Together they make one full disc.", stageCount:1),
        .init(id:"volume-chorus", mode:.coop, glyph:"speaker.wave.2", alpha:[], beta:.screenAndVolume, action:"speaker",
              clue:"A sees a row of sound bars. B sets media volume to the same fraction of the row. Start at mute and keep playback paused.", stageCount:2),
        .init(id:"domino", mode:.coop, glyph:"rectangle.portrait", alpha:.motion, beta:[], action:"hand.tap",
              clue:"Stand A upright, then tip it face up. B taps the last domino within two seconds of the fall.", stageCount:3),
        .init(id:"sync-pulse", mode:.coop, glyph:"heart", alpha:[], beta:[], action:"hand.tap",
              clue:"Each person presses one half of the heart at the same time. Hold it together for two seconds, then release together.", stageCount:2),
        .init(id:"counter-spin", mode:.coop, glyph:"gearshape", alpha:[], beta:[], action:"arrow.clockwise",
              clue:"A winds the gear one full clockwise turn with a finger while B winds the other counterclockwise. Follow the teeth all the way around.", stageCount:1),
        .init(id:"transducer", mode:.coop, glyph:"bolt", alpha:[], beta:[], action:"eye",
              clue:"B sees a binary number. A selects its value. A sees dots and B selects their count. Read the binary places as four, two, one.", stageCount:1),
        .init(id:"parallax", mode:.coop, glyph:"square.stack", alpha:[], beta:[], action:"square.on.square",
              clue:"Imagine the two grids laid over one another. On each phone tap the single cell left empty by both.", stageCount:1),
        .init(id:"darkroom", mode:.coop, glyph:"camera", alpha:.systemEvents, beta:[], action:"camera",
              clue:"B keeps the shutter held down while A takes a screenshot. B must release the shutter to develop it.", stageCount:2),
        .init(id:"power-handoff", mode:.coop, glyph:"bolt.horizontal", alpha:.batteryAndPower, beta:.batteryAndPower, action:"powerplug",
              clue:"Share one charging cable. Power A alone, disconnect it completely, then power B alone.", stageCount:3),
        .init(id:"duet-echo", mode:.coop, glyph:"music.mic", alpha:.microphone, beta:[], action:"hand.tap",
              clue:"A makes three distinct sounds with quiet gaps. B echoes each one by tapping the ripple once before the next sound.", stageCount:6),
        .init(id:"crescendo", mode:.coop, glyph:"chart.bar", alpha:[], beta:[], action:"arrow.up",
              clue:"Build a staircase across both screens. Tap one on A, two on B, three on A, then four on B.", stageCount:4),
        .init(id:"prism-lock", mode:.coop, glyph:"triangle", alpha:[], beta:[], action:"paintpalette",
              clue:"Each phone shows a secondary color. Choose the one primary shared by both mixtures on both phones. Use light, where red and green make yellow.", stageCount:1),
        .init(id:"equilibrium", mode:.coop, glyph:"gyroscope", alpha:[], beta:[], action:"hand.point.up.left",
              clue:"A and B touch opposite halves of an imaginary sheet of glass. Keep both fingers at the same height and at equal distances from the shared edge, away from the center.", stageCount:1),
        .init(id:"capacitor", mode:.coop, glyph:"bolt.circle", alpha:[], beta:[], action:"bolt",
              clue:"Charge with alternating touches. A holds until the first plate fills, B joins to fill the next, A releases, then B releases.", stageCount:4),
        .init(id:"earthquake", mode:.coop, glyph:"waveform", alpha:.motion, beta:.motion, action:"hand.tap",
              clue:"Set the phones flat on the same table. Wait for stillness, tap the table so both feel the vibration, then let them settle.", stageCount:3),
        .init(id:"relay", mode:.coop, glyph:"arrow.right", alpha:[], beta:[], action:"hand.tap",
              clue:"Read the four arrows across A and B, alternating phones starting with A. Swipe each arrow on the opposite phone.", stageCount:4),
        .init(id:"waltz", mode:.coop, glyph:"figure.walk", alpha:[], beta:[], action:"clock",
              clue:"The lead changes on every beat. Tap A, B, A on three successive beats of the moving spotlight.", stageCount:3),
        .init(id:"flashbulb", mode:.coop, glyph:"bolt.fill", alpha:[], beta:[], action:"eye",
              clue:"A reveals a short flash pattern by holding the bulb. B copies the pattern with the three switches, then A lets go.", stageCount:3),
        .init(id:"night-watch", mode:.coop, glyph:"moon.stars", alpha:.proximity, beta:[], action:"moon",
              clue:"A covers its top sensor so B can see the hidden moon. B selects the moon among the craters while the cover stays in place.", stageCount:1),
        .init(id:"equivalent-exchange", mode:.coop, glyph:"equal.circle", alpha:[], beta:[], action:"arrow.left.and.right",
              clue:"Trade cargo across the gap. A starts with five seeds and B with one. Send exactly enough to equalize the two piles.", stageCount:1),
    ]
    static let index = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
    func evaluate(alpha: TelemetryPacket, beta: TelemetryPacket, uwb: UWBState) -> PuzzleEvaluation {
        var state = PuzzleSessionState()
        return step(alpha:alpha,beta:beta,uwb:uwb,deltaTime:0,state:&state)
    }

    func step(alpha a: TelemetryPacket, beta b: TelemetryPacket, uwb: UWBState,
              deltaTime dt: TimeInterval, state s: inout PuzzleSessionState) -> PuzzleEvaluation {
        if mode == .solo {
            let solved = a.localGesture == true
            return PuzzleEvaluation(isConditionMet:solved,closeness:solved ? 1 : s.phase)
        }
        return pairStep(a,b,dt,&s)
    }
}
