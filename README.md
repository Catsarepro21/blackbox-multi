# Field Atlas · Blackbox Multi

An iOS 17+ game with 36 solo and 30 two-phone puzzles. Move your phone or change its settings to bring each signal into range. Keep the signals aligned until the hold bar fills. Tap the lightbulb for a clue, the × to exit or the checkmark to return to the constellation. A check mark records a solve on this phone. Opening a completed puzzle starts a fresh attempt.

The first three solo stars introduce tilt and banking. The six settings sequences are interleaved with motion and sound puzzles. Solid markers follow your inputs. After 20 seconds a hollow marker demonstrates a direction, after 60 seconds a second symbol appears, and after 120 seconds the optional hint lights up. The new kinetic puzzles include timing, screenshot, altitude and sound challenges. Small marks beneath a puzzle track its stages. Use the same 66-level build on both phones. Older builds use a different discovery version.

## Together

Open the two-person constellation on both phones with the same build. Allow Local Network access if iOS asks. The lights converge and the stars brighten when the phones connect. Either person can choose a star. Both players can exit. Switching to solo or backgrounding stops discovery and ends the connection.

Discovery waits for a single compatible peer on each side. It cannot tell which player is your friend or measure who is closest. If several players are visible, the others can switch to solo. If a connection drops, the current round ends and discovery restarts. For sound puzzles, tap the microphone on the listening phone to enable it for that round.

Tether, Accord and Orbit need two compatible Nearby Interaction devices. Sound levels use the microphone only after a local tap. Co-op shares loudness readings, never recorded audio. The two phones exchange puzzle sensor values and progress directly. Keep media paused and headphones disconnected for volume puzzles. Use Control Center for brightness, volume and Low Power Mode.

## Build

Install Xcode and XcodeGen on macOS. Run `xcodegen generate` from the repository root and open `BlackboxMulti.xcodeproj`. Choose the BlackboxMulti scheme and a simulator, then use Product → Test. Set a development signing team for physical phones. The Actions IPA is unsigned and needs signing before installation.

Debug builds expose a simulator panel with a three-finger downward swipe. Sensor overrides can save real puzzle progress, so use a separate test installation.

## Device validation

Two physical iPhones are needed to check live pairing, radio direction, microphone input, proximity blanking and haptics. Test in light and dark appearance with large text. Confirm that opening the map on three phones, losing the link mid-hold and reopening a completed puzzle all work. Check that the microphone indicator turns off on solve and exit. Verify that only the current co-op result is awarded to B. Record phone models, OS versions, puzzle names and reproduction steps for any failures.
