# Orbit

An iOS 17+ game with 69 solo and 42 two-phone puzzles. Move your phone or change a setting to interact with the scene. Hum to fly a kite, take a picture of a stamp or uncover a path between stars. Tap the question mark once for visual guidance and again for the solution or pinch inward to leave a puzzle. Solved stars glow on this phone. Opening a completed puzzle starts a fresh attempt.

On the first visit, tilt or drag to light both sockets and pinch inward to return to the sky. This earns the Keyhole star immediately. Skip with the close button to leave it unsolved. In the Observatory, Welcome Tour replays the introduction and Replay First Light opens Keyhole directly.

The last two solo constellations also have six shortcuts in the Observatory, below the replay buttons. Try the keyboard, the clue panel, three clocks, a constellation drawn in one stroke, a rotating eclipse and a search by touch. These stars use the same saves as their map counterparts.

Paper Plane can leave its level. Flick it right and catch it on the map. It keeps flying until you catch it or enter another puzzle. Reduce Motion gives it a fixed landing spot. Gravity Well can pull light from both top buttons. In Horizon the reflection in the water controls the sky. A direct touch stirs the water, and a second tick marks alignment. New constellations light up on the trail without moving your camera.

Solo and Together each have one continuous map. Five solo and four shared constellations start open, including the first two former Nova groups. Existing solves, completed trios and prior unlocks carry over. Solve one puzzle to reveal another constellation, then two more for each additional group. Complete a trio to earn a gold orbit. Tap the trail at the top to find an open puzzle.

The second solo trio explores sharing, reflection and time away from Orbit. The comet can be copied locally without sending it. Dormancy grows across visits to the Home Screen while the puzzle stays open. A long absence still counts. Orbit accepts only a deliberate paste and never needs camera access for the mirror. Look beyond the canvas. A map gesture, a system control or a friend’s screen may be the missing piece. With automatic clues on, small input icons appear after eight seconds. Direction hints follow and the question mark lights up after two minutes. The new kinetic puzzles include timing, screenshot, altitude and sound challenges. Tap the question mark once to see stage markers. Use the same 111-level build on both phones. Older builds use a different discovery version.

## Together

Open the two-person constellation on both phones with the same build. Allow Local Network and Bluetooth if iOS asks. If Bonjour fails to start or sees nobody for five seconds, both phones can discover each other over Bluetooth. Stay on the Together map with Wi-Fi and Bluetooth on. The fallback exchanges a random peer ID and encrypted session setup data, then stops scanning. Gameplay still uses encrypted Multipeer Connectivity and may require Local Network access. Automatic discovery cannot verify who owns the other phone. The lights converge and the stars brighten when the phones connect. Either person can choose a star. Both players can exit. Switching to solo or backgrounding stops discovery and ends the connection.

Discovery waits for a single compatible peer on each side. It cannot tell which player is your friend or measure who is closest. If several players are visible, the others can switch to solo. If a connection drops, the current round ends and discovery restarts. For sound puzzles, tap the microphone on the listening phone to enable it for that round.

Tether, Accord and Orbit need two compatible Nearby Interaction devices. Sound levels use the microphone only after a local tap. Co-op shares loudness readings, never recorded audio. The two phones exchange puzzle sensor values and progress directly. Keep media paused and headphones disconnected for volume puzzles. Use Control Center for brightness, volume and Low Power Mode.

## Build

Install Xcode and XcodeGen on macOS. Run `xcodegen generate` from the repository root and open `BlackboxMulti.xcodeproj`. Choose the BlackboxMulti scheme and a simulator, then use Product → Test. Set a development signing team for physical phones. The Actions IPA is unsigned and needs signing before installation.

Open the top-right constellation button or swipe down with three fingers on the map to view progress, adjust clues, sound or haptics and reset saved progress. Solve any 18 distinct stars to unlock Zenith. This four-part finale works solo. It remembers the starting brightness and rewards returning to it. The crown records a completed finale.

In simulator debug builds, swipe down with three fingers during a puzzle to open the sensor test panel. Use a separate test installation because simulated solves persist.

## Device validation

Two physical iPhones are needed to check live pairing, radio direction, microphone input, proximity blanking and haptics. Test in light and dark appearance with large text. Confirm that opening the map on three phones, losing the link mid-hold and reopening a completed puzzle all work. Check that the microphone indicator turns off on solve and exit. Verify that only the current co-op result is awarded to B. Record phone models, OS versions, puzzle names and reproduction steps for any failures.

## LiveContainer updates

In LiveContainer open Sources, tap + and add this URL once.

https://raw.githubusercontent.com/Catsarepro21/blackbox-multi/orbit-feed/source.json

Refresh the source and install Orbit over the existing app, choosing its original data container if prompted. Back up important progress first. Builds before 1.1 need that first update manually. Use the same version on both phones.

The solo map checks GitHub on entry or foregrounding, at most once every six hours after success. A mint arrow appears for newer builds. The check reads a public JSON file without sending sensor readings, progress or a device identifier. GitHub receives ordinary request metadata. Orbit never downloads or installs a build without a tap.

Pushes to feat/orbit-updates publish only after both the iOS build and simulator tests pass. The orbit-feed branch contains the unsigned IPA and source. Each download URL points to an immutable commit, so cached source files still reference the correct version. The workflow run number supplies the build and the final component of the 1.1.x version. Other branches and pull requests do not publish.

### Beyond the screen

The first trio uses wind, a physical turn and the edges of the display. Some puzzles use the map itself, including the trail, camera zoom, a previous solve or the last two stars visited in the current session. Pinch inward or use the close button to return to the map. The shrinking moon uses the pinch itself, so use the close button there.

For photo puzzles, only the selected image is decoded. The screenshot stamp contains a random round ID, not a link. The letter puzzle exports a small text file. Orbit remembers the current seal until the puzzle is solved or progress is reset. Typed answers, photo content, documents and navigation history stay local. The co-op puzzles send only their numerical game controls alongside the existing capability-filtered sensor readings. Both players should update together.

Save with the down arrow and select the letter using the folder. If tapping a file does nothing in LiveContainer, long-press Orbit in LiveContainer and enable **Settings → Fix File Picker**. You can also hold the wax seal or slide it up to see the five shapes. Tap them in order to solve the puzzle entirely in Orbit.

The map uses display timestamps for glides and camera travel. Active motion scenes can read the latest motion sample between 15 Hz puzzle checks without sending extra network packets. Test the photo and file pickers, reduced transparency, app switching, haptics and both sides of a real nearby session on device.

### Playing with the screen covered

iOS may blank the display when your hand is near the top sensor. Hover without pressing. A soft tap means the sensor detected your hand. Two quick taps mean uncover or change position. A sharp tick confirms a step and a low buzz means retry. Night Watch and Blind and Loud need a sustained cover through the finish. Open the observatory and expand **Preview sensor taps** to try the patterns. Physical feedback requires a haptics-capable iPhone with Haptics enabled.

### Discovering actions

A colored ring around the close button means that the edge of the scene or the map matters. Some stars leave a matching symbol above the map controls. Tap it to locate a related star without changing zoom. A gold return arrow means there is something to take back. The Observatory can also contain part of a puzzle.

Pendulum uses the two sockets directly. Hourglass, Kite and the charging cable give a tactile tick upon entering the highlighted interval. A blinking hand at the top points to the proximity sensor. The eye and the polarizing filter have in-scene solutions that leave your preferences alone. All of these details remain when automatic clues are off.
