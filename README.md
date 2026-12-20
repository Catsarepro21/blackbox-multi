# Field Atlas · Blackbox Multi

An iOS 17+ game with 18 solo and 12 two-phone puzzles. Move your phone or change its settings to bring each signal into range. Keep the signals aligned until the hold bar fills. Tap the lightbulb for a clue, the × to exit or the checkmark to return to the constellation. A check mark records a solve on this phone. Opening a completed puzzle starts a fresh attempt.

## Together

Open the two-person constellation on both phones with the same build. Allow Local Network access if iOS asks. The lights converge and the stars brighten when the phones connect. Either person can choose a star. Both players can exit. Switching to solo or backgrounding stops discovery and ends the connection.

Discovery waits for a single compatible peer on each side. It cannot tell which player is your friend or measure who is closest. If several players are visible, the others can switch to solo. If a connection drops, the current round ends and discovery restarts. For sound puzzles, tap the microphone on the listening phone to enable it for that round.

Tether needs two compatible Nearby Interaction devices. Blind and Loud uses the microphone on B only and shares a level reading, never recorded audio. The two phones exchange puzzle sensor values and progress directly. Keep media paused and headphones disconnected for volume puzzles. Use Control Center for brightness, volume and Low Power Mode.

## Build

Install Xcode and XcodeGen on macOS. Run `xcodegen generate` from the repository root and open `BlackboxMulti.xcodeproj`. Choose the BlackboxMulti scheme and a simulator, then use Product → Test. Set a development signing team for physical phones. The Actions IPA is unsigned and needs signing before installation.

Debug builds expose a simulator panel with a three-finger downward swipe. Sensor overrides can save real puzzle progress, so use a separate test installation.

## Device validation

Two physical iPhones are needed to check live pairing, radio direction, microphone input, proximity blanking and haptics. Test in light and dark appearance with large text. Confirm that opening the map on three phones, losing the link mid-hold and reopening a completed puzzle all work. Check that the microphone indicator turns off on solve and exit. Verify that only the current co-op result is awarded to B. Record phone models, OS versions, puzzle names and reproduction steps for any failures.
