import Foundation
import SwiftUI
import Observation

@MainActor
@Observable
final class PuzzleEngine {
    // MARK: - Observable State

    var connectionState: ConnectionState = .idle
    var localRole: PlayerRole = .alpha
    var isHost: Bool { localRole == .alpha }

    var activePuzzleID: String? = nil
    var activePuzzle: (any CoopPuzzle)? {
        activePuzzleID.flatMap(PuzzleRegistry.puzzle(for:))
    }

    var progress: Double = 0.0
    var closeness: Double = 0.0
    var sessionState: PuzzleSessionState = PuzzleSessionState()
    var isSolved: Bool = false
    var isOccluded: Bool = false
    var solvedIDs: Set<String> = []
    var hintLedger: HintSparkleLedger = HintSparkleLedger()
    private static let hintLedgerKey = "orbit.hint.sparkles.v1" 
    var isOnboarded: Bool = false
    var hasShownExitHint: Bool = false

    var partnerHoveredPuzzleID: String? = nil
    var localHoveredPuzzleID: String? = nil

    var localTelemetry: TelemetryPacket = TelemetryPacket()
    var remoteTelemetry: TelemetryPacket = TelemetryPacket()
    var uwbState: UWBState = .empty

    var supportsUWB: Bool

    // MARK: - Simulator Override State

    var isSimulatorOverrideEnabled: Bool = false
    var simulatedAlphaTelemetry: TelemetryPacket = TelemetryPacket()
    var simulatedBetaTelemetry: TelemetryPacket = TelemetryPacket()
    var simulatedUWBState: UWBState = .empty

    // MARK: - Effective State

    var visualLocal: TelemetryPacket {
        isSimulatorOverrideEnabled ? simulatedAlphaTelemetry : sensorHub.visualPose(localTelemetry)
    }

    var visualAlpha: TelemetryPacket {
        localRole == .alpha && !isSimulatorOverrideEnabled ? visualLocal : effectiveAlphaTelemetry
    }

    var visualBeta: TelemetryPacket {
        localRole == .beta && !isSimulatorOverrideEnabled ? visualLocal : effectiveBetaTelemetry
    }

    var effectiveAlphaTelemetry: TelemetryPacket {
        if isSimulatorOverrideEnabled {
            return simulatedAlphaTelemetry
        }
        return localRole == .alpha ? localTelemetry : remoteTelemetry
    }

    var effectiveBetaTelemetry: TelemetryPacket {
        if isSimulatorOverrideEnabled {
            return simulatedBetaTelemetry
        }
        return localRole == .beta ? localTelemetry : remoteTelemetry
    }

    var effectiveUWBState: UWBState {
        if isSimulatorOverrideEnabled {
            return simulatedUWBState
        }
        return uwbState
    }

    // MARK: - Dependencies

    @ObservationIgnored private let multipeer: MultipeerManager
    @ObservationIgnored private let uwbManager: UWBManager
    @ObservationIgnored private let sensorHub: SensorHub
    @ObservationIgnored private let hapticEngine: HapticEngine
    @ObservationIgnored private let userDefaults: UserDefaults
    @ObservationIgnored private let startHardwareLoop: Bool

    @ObservationIgnored private var holdTimer = HoldTimer(holdDuration: 1.5)
    @ObservationIgnored private var loopTask: Task<Void, Never>?
    @ObservationIgnored private var lastTickDate: Date?

    private static let zenithKey = "orbit.zenith"
    private(set) var zenithComplete = false
    var knownSolveCount: Int { solvedIDs.intersection(PuzzleRegistry.all.map(\.id)).count }
    var canOpenZenith: Bool { Zenith.unlocked(solvedIDs) }
    var discoveryIssue: String?

    @ObservationIgnored private var coverGuide = CoverGuide()

    var usesCoverGuide: Bool {
        guard let puzzle = activePuzzle else { return false }
        let role: PlayerRole = puzzle.mode == .solo ? .alpha : localRole
        return puzzle.requiredCapabilities(for:role).contains(.proximity)
    }

    func previewCover(_ cue: CoverCue) {
        guard activePuzzle == nil else { return }
        hapticEngine.playCover(cue)
    }

    private func updateCoverGuide(_ puzzle: any CoopPuzzle, dt: Double) {
        guard usesCoverGuide, startHardwareLoop, !isSimulatorOverrideEnabled else { return }
        guard !isSolved, !waitingForPeer, !needsMicrophone, sensorNotice == nil else {
            coverGuide = CoverGuide()
            hapticEngine.stopCover()
            return
        }
        let role: PlayerRole = puzzle.mode == .solo ? .alpha : localRole
        if let cue = coverGuide.sample(id:puzzle.id,role:role,near:localTelemetry.isProximityCovered,
                                       state:sessionState,dt:dt) {
            hapticEngine.playCover(cue)
        }
    }

    func markAlignment() {
        hapticEngine.playStageTick()
        playTone(.nudge)
    }

    func previewSolveTone() {
        guard userDefaults.object(forKey: "orbit.sound") as? Bool != false else { return }
        tone.play(cue: .solve(streak: solveStreak, crown: true))
    }

    func playStarTap() {
        hapticEngine.playStarSelect()
        if startHardwareLoop, !isSimulatorOverrideEnabled,
           userDefaults.object(forKey: "orbit.sound") as? Bool != false {
            tone.play(cue: .tap)
        }
    }

    func setWelcomeMotionActive(_ active: Bool) {
        guard activePuzzleID == nil, startHardwareLoop else { return }
        if active {
            hapticEngine.prepare()
            sensorHub.activate(.motion)
        } else {
            sensorHub.deactivateAll()
        }
    }

    func playWelcomeChime(stage: Int = 1) {
        hapticEngine.playWarmthDetent(level: min(3, max(1, stage + 2)))
        playTourCue(.stage(stage))
    }

    func playWelcomeComplete() {
        hapticEngine.playCrownBurst()
        playTourCue(.solve(streak: 0, crown: true))
    }

    private func playTourCue(_ cue: OrbitTone.Cue) {
        guard activePuzzleID == nil, !isOnboarded, startHardwareLoop,
              !isSimulatorOverrideEnabled, userDefaults.object(forKey:"orbit.sound") as? Bool != false else { return }
        tone.play(cue:cue)
    }

    func leaveWelcome(_ beat: OrbitWelcomeBeat, skipped: Bool = false) {
        guard !isOnboarded, activePuzzleID == nil else { return }
        if exploringTogether { stopPairing() }
        setWelcomeMotionActive(false)
        completeOnboarding(skipped:true)
        guard !skipped, beat == .pinchToSky else { return }
        // Both sockets were earned during the tour. No second playthrough.
        if solvedIDs.insert(FirstLight.id).inserted {
            solveStreak += 1
            persistSolvedIDs()
        }
        welcomeStar = !solvedIDs.contains("paper-plane")
    }

    static func warmthBucket(for closeness: Double) -> Int {
        if closeness >= 0.90 { return 3 }
        if closeness >= 0.75 { return 2 }
        if closeness >= 0.50 { return 1 }
        return 0
    }

    func finishZenith() {
        guard canOpenZenith else { return }
        zenithComplete = true
        userDefaults.set(true, forKey: Self.zenithKey)
        hapticEngine.playSolveSnap()
    }

    private static let mapKey = "orbit.unifiedMap.v1"
    private var inheritedGroups = [4, 4]
    func unlockedFloor(duo: Bool) -> Int { inheritedGroups[duo ? 1 : 0] }

    static let solvedIDsKey = "blackbox_multi_solved_ids"
    static let firstLightKey = "orbit.firstLight.v1"
    private(set) var isOpening = false
    var welcomeStar = false
    static let onboardedKey = "blackbox_multi_onboarded"
    static let exitHintShownKey = "blackbox_multi_exit_hint_shown"
    private static let tickIntervalNanoseconds: UInt64 = 66_666_667 // ~15 Hz

    // MARK: - Init

    init(
        userDefaults: UserDefaults = .standard,
        supportsUWB: Bool = UWBManager.supportsPreciseDistanceMeasurement,
        startHardwareLoop: Bool = true
    ) {
        self.userDefaults = userDefaults
        self.supportsUWB = supportsUWB
        self.startHardwareLoop = startHardwareLoop

        self.multipeer = MultipeerManager()
        self.uwbManager = UWBManager()
        self.sensorHub = SensorHub()
        self.hapticEngine = HapticEngine()

        if let saved = userDefaults.stringArray(forKey: Self.solvedIDsKey) {
            self.solvedIDs = Set(saved)
        }
        if let groups = userDefaults.array(forKey: Self.mapKey) as? [Int], groups.count == 2 {
            inheritedGroups = groups
        } else {
            let saved = self.solvedIDs
            inheritedGroups = [false, true].map { OrbitProgress.inheritedOpen(duo: $0, saved: saved) }
            userDefaults.set(inheritedGroups, forKey: Self.mapKey)
        }
        self.zenithComplete = userDefaults.bool(forKey: Self.zenithKey)
        self.isOnboarded = userDefaults.bool(forKey: Self.firstLightKey)
            || userDefaults.bool(forKey: Self.onboardedKey) || !self.solvedIDs.isEmpty
        self.hasShownExitHint = userDefaults.bool(forKey: Self.exitHintShownKey)

        configureCallbacks()
    }

    // MARK: - Pairing & Lifecycle

    private static let letterKey = "orbit.fold.letter.v2"
    var letter = StarLetter(round:UUID())
    var outside = OutsideRun()
    var gravity = GravityRun()
    var skyMemory = SkyMemory()
    private(set) var loosePlane: PaperFlight?

    func throwPlane(from point: CGPoint, dx: Double, edge: Double, projected: Double) {
        guard activePuzzleID == "paper-plane", !isSolved, !outside.done,
              PaperFlight.launched(from:point,dx:dx,edge:edge,projected:projected) else { return }
        let flight = PaperFlight(start:ProcessInfo.processInfo.systemUptime)
        markAlignment()
        exitPuzzle()
        loosePlane = flight
    }

    func catchPlane(_ flight: PaperFlight) {
        guard loosePlane == flight, activePuzzleID == nil, !exploringTogether else { return }
        enterPuzzle("paper-plane")
        // Let the ordinary hold, save and completion paths own the award.
        if activePuzzleID == "paper-plane" { outside.done = true }
    }

    func outsideScene(_ phase: ScenePhase) {
        guard let puzzle = activePuzzle as? OutsidePuzzle, puzzle.mode == .solo, !isSolved else { return }
        if phase != .active && puzzle.id == FirstLight.id { outside.lock.release() }
        if puzzle.id == "afterimage" {
            outside.revealed = phase != .active
            if outside.revealed { outside.seen = true }
        }
        guard startHardwareLoop else { return }
        if phase != .active {
            stopLoop()
            sensorHub.deactivateAll()
        } else if loopTask == nil {
            var inputs = puzzle.requiredCapabilities
            if needsMicrophone { inputs.remove(.microphone) }
            sensorHub.activate(inputs)
            startEvaluationLoop()
        }
    }

    var metaRun = MetaRun(round: UUID())

    func metaPhase(_ phase: ScenePhase, now: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        guard let meta = activePuzzle as? MetaPuzzle, !isSolved else { return }
        if meta == .dormancy {
            let before = metaRun.growth
            metaRun.phase(phase, at: now)
            if startHardwareLoop && metaRun.result == .early && metaRun.growth > before {
                hapticEngine.playStageTick()
            }
        }
        guard startHardwareLoop else { return }
        if phase != .active { stopLoop() }
        else if loopTask == nil { startEvaluationLoop() }
    }

    private var preferenceRun: PreferenceRun?

    func cues(for puzzle: any CoopPuzzle) -> [DiscoveryCue] {
        let solo = puzzle.mode == .solo
        var alpha = solo && !isSimulatorOverrideEnabled ? localTelemetry : effectiveAlphaTelemetry
        if solo { alpha.settingsStep = localTelemetry.settingsStep }
        let current = appearanceSample.map {
            PreferenceSample(dark: $0.dark, type: $0.type, power: alpha.isLowPowerMode,
                             light: alpha.screenBrightness, volume: alpha.outputVolume)
        }
        return DiscoveryInput(a: alpha, b: effectiveBetaTelemetry,
                              role: solo ? .alpha : localRole, state: sessionState,
                              uwb: effectiveUWBState, origin: preferenceRun?.origin,
                              appearance: current).cues(for: puzzle)
    }
    var appearanceSample: (dark: Bool, type: DynamicTypeSize)?

    func suspendSettings(_ paused: Bool) {
        guard let puzzle = activePuzzle as? SettingsPuzzle, !isSolved, startHardwareLoop else { return }
        if paused {
            stopLoop()
            sensorHub.deactivateAll()
        } else if loopTask == nil {
            sensorHub.activate(puzzle.requiredCapabilities)
            startEvaluationLoop()
        }
    }

    private(set) var exploringTogether = false
    private(set) var needsMicrophone = false
    private var peerMissing: SensorCapability = []
    private var lastPeer: String?
    private var interrupted: InterruptedRound?
    private var peerPrevious: UUID?
    @ObservationIgnored private let tone = OrbitTone()
    @ObservationIgnored private var guidance = OrbitGuidance()
    private(set) var guidanceBonus = 0
    private(set) var solveStreak = 0
    @ObservationIgnored private var lastWarmthBucket = 0
    var peerUWB: Bool?
    var sensorNotice: String?
    var waitingForPeer = false
    @ObservationIgnored private var pendingTouch: (id: String, stage: Int, round: UUID)?

    func submitTouch(id: String, stage: Int) {
        guard id == activePuzzleID, (activePuzzle as? NovaPuzzle)?.handsOn == true,
              !isSolved, sessionState.stage == stage else { return }
        pendingTouch = (id, stage, roundID)
    }

    private(set) var roundID = UUID()
    private var lastRemoteTime: TimeInterval = 0
    private var lastSyncTime: TimeInterval = 0

    func exploreTogether() {
        discoveryIssue = nil
        exploringTogether = true
        if startHardwareLoop && !isSimulatorOverrideEnabled {
            if multipeer.connectionState == .searching { multipeer.stop() }
            multipeer.start()
        }
    }

    func chooseStar(_ id: String) {
        guard activePuzzle == nil, let puzzle = PuzzleRegistry.puzzle(for: id), canPlay(puzzle) else { return }
        if puzzle.mode == .coop && !isHost && !isSimulatorOverrideEnabled {
            multipeer.sendSelectPuzzle(id, round: UUID())
        } else {
            enterPuzzle(id)
        }
    }

    func listenLocally() {
        guard needsMicrophone, activePuzzle != nil, !isSolved else { return }
        needsMicrophone = false
        sensorHub.activate(.microphone)
    }

    private func stopLoop() {
        loopTask?.cancel()
        loopTask = nil
        lastTickDate = nil
    }

    func stopPairing() {
        interrupted = nil
        discoveryIssue = nil
        exploringTogether = false
        loopTask?.cancel()
        loopTask = nil
        lastTickDate = nil

        exitPuzzle(broadcast: false)
        multipeer.stop()
        connectionState = .idle
        partnerHoveredPuzzleID = nil
    }

    func canPlay(_ puzzle: any CoopPuzzle) -> Bool {
        // The key also responds to drag and VoiceOver without Core Motion.
        if puzzle.id == FirstLight.id { return true }
        if startHardwareLoop && !isSimulatorOverrideEnabled {
            let role: PlayerRole = puzzle.mode == .solo ? .alpha : localRole
            guard sensorHub.missingHardware.isDisjoint(with: puzzle.requiredCapabilities(for: role)) else { return false }
            if puzzle.mode == .coop {
                let other: PlayerRole = role == .alpha ? .beta : .alpha
                guard peerMissing.isDisjoint(with: puzzle.requiredCapabilities(for: other)) else { return false }
            }
        }
        let hardwareAvailable = !puzzle.requiredCapabilities.requiresUWB || (supportsUWB && (peerUWB == true || (!startHardwareLoop && peerUWB == nil))) || isSimulatorOverrideEnabled
        switch puzzle.mode {
        case .solo:
            return hardwareAvailable
        case .coop:
            let peerReady = (connectionState == .connected || isSimulatorOverrideEnabled)
            return peerReady && hardwareAvailable
        }
    }

    func triggerLockedFeedback() {
        hapticEngine.playLockedThud()
    }

    func playTapRecoil() {
        hapticEngine.playTapRecoil()
        playTone(.tapRecoil)
    }

    func playLightLock(index: Int) {
        hapticEngine.playLightLock(index: index)
        playTone(.lightLock(index: index))
    }

    func playConstellationChord() {
        hapticEngine.playCrownBurst()
        if startHardwareLoop, !isSimulatorOverrideEnabled,
           userDefaults.object(forKey: "orbit.sound") as? Bool != false {
            tone.play(cue: .constellationCrown)
        }
    }

    @discardableResult
    func unlockHint(_ tier: HintTier, for puzzleID: String) -> HintUnlockResult {
        let result = hintLedger.unlock(tier, for: puzzleID)
        if case .spentSparkles = result {
            persistHintLedger()
            hapticEngine.playLightLock(index: tier.rawValue - 1)
        } else if case .freeFallbackHold = result {
            persistHintLedger()
            hapticEngine.playStageTick()
        }
        return result
    }

    private func loadHintLedger() {
        if let data = userDefaults.data(forKey: Self.hintLedgerKey),
           let decoded = try? JSONDecoder().decode(HintSparkleLedger.self, from: data) {
            hintLedger = decoded
        }
    }

    private func persistHintLedger() {
        if let data = try? JSONEncoder().encode(hintLedger) {
            userDefaults.set(data, forKey: Self.hintLedgerKey)
        }
    }

    // MARK: - Onboarding & Exit Hint

    func beginFirstLight(replay: Bool = false) {
        guard activePuzzleID == nil, !isOnboarded || replay else { return }
        if exploringTogether { stopPairing() }
        // Opening the real level is enough. Leaving early always goes to the map.
        completeOnboarding(skipped:true)
        enterPuzzle(FirstLight.id)
        isOpening = activePuzzleID == FirstLight.id && !replay
    }

    func completeOnboarding(skipped: Bool = false) {
        welcomeStar = !skipped && solvedIDs.isEmpty
        isOnboarded = true
        userDefaults.set(true, forKey: Self.onboardedKey)
        userDefaults.set(true, forKey: Self.firstLightKey)
    }

    func resetOnboarding() {
        if activePuzzleID != nil { exitPuzzle() }
        welcomeStar = false
        userDefaults.removeObject(forKey: Self.firstLightKey)
        isOnboarded = false
        hasShownExitHint = false
        userDefaults.removeObject(forKey: Self.onboardedKey)
        userDefaults.removeObject(forKey: Self.exitHintShownKey)
    }

    func markExitHintShown() {
        guard !hasShownExitHint else { return }
        hasShownExitHint = true
        userDefaults.set(true, forKey: Self.exitHintShownKey)
    }

    func enterPuzzle(_ id: String, broadcast: Bool = true, round: UUID = UUID()) {
        guard let puzzle = PuzzleRegistry.puzzle(for: id), canPlay(puzzle) else {
            return
        }

        if puzzle.mode == .solo && connectionState != .idle { stopPairing() }
        if puzzle.mode == .coop && broadcast && !isHost && !isSimulatorOverrideEnabled { return }
        loosePlane = nil
        welcomeStar = false
        isOpening = false
        tone.stop()
        interrupted = nil
        guidance = OrbitGuidance()
        guidanceBonus = 0
        lastWarmthBucket = 0
        pendingTouch = nil
        roundID = round
        outside = OutsideRun()
        gravity = GravityRun()
        if id == "fold" {
            // Files may briefly suspend the guest or the player may open the
            // letter tomorrow. A new visit must not invalidate their export.
            let saved = userDefaults.string(forKey:Self.letterKey).flatMap(UUID.init(uuidString:))
            let seal = saved ?? round
            letter = StarLetter(round:seal)
            userDefaults.set(seal.uuidString,forKey:Self.letterKey)
        }
        if puzzle.mode == .solo {
            outside.done = skyMemory.visit(id)
            if id == "keystone" {
                outside.done = skyMemory.foundSeal
                skyMemory.seekingSeal = !outside.done
                skyMemory.foundSeal = false
            }
        }
        if puzzle is MetaPuzzle { metaRun = MetaRun(round: round) }
        lastRemoteTime = 0
        lastSyncTime = 0
        remoteTelemetry = TelemetryPacket()
        waitingForPeer = false
        sensorNotice = nil
        needsMicrophone = false
        preferenceRun = nil
        appearanceSample = nil
        localTelemetry.settingsStep = 0
        coverGuide = CoverGuide()
        hapticEngine.stopCover()
        activePuzzleID = id
        holdTimer = HoldTimer(holdDuration: puzzle.holdDuration)
        sessionState = PuzzleSessionState(stageCount: puzzle.stageCount)
        progress = 0.0
        closeness = 0.0
        isSolved = false
        isOccluded = false

        sensorHub.deactivateAll()
        if !isSimulatorOverrideEnabled && startHardwareLoop {
            let role: PlayerRole = puzzle.mode == .solo ? .alpha : localRole
            var sensors = puzzle.requiredCapabilities(for: role)
            if sensors.contains(.microphone) {
                sensors.remove(.microphone)
                needsMicrophone = true
            }
            sensorHub.activate(sensors)
        }

        if broadcast && puzzle.mode == .coop {
            multipeer.sendSelectPuzzle(id, round: roundID)
        }
        if startHardwareLoop { startEvaluationLoop() }
        if startHardwareLoop && puzzle.requiredCapabilities.requiresUWB && supportsUWB && !isSimulatorOverrideEnabled {
            uwbManager.startSession()
        } else {
            uwbManager.stopSession()
        }

        hapticEngine.prepare()
    }

    func exitPuzzle(broadcast: Bool = true) {
        stopLoop()
        waitingForPeer = false
        sensorNotice = nil
        needsMicrophone = false
        if activePuzzleID == "power-cycle" && !outside.closeTapped { skyMemory.exits = 0 }
        if isOpening {
            welcomeStar = isSolved && !solvedIDs.contains("pendulum")
            isOpening = false
        }
        let previousMode = activePuzzle?.mode
        pendingTouch = nil
        coverGuide = CoverGuide()
        hapticEngine.stopCover()
        activePuzzleID = nil
        progress = 0.0
        closeness = 0.0
        sessionState = PuzzleSessionState()
        isOccluded = false
        isSolved = false
        holdTimer.reset()

        sensorHub.deactivateAll()
        uwbManager.stopSession()
        hapticEngine.stopContinuous()

        if broadcast && previousMode == .coop {
            multipeer.sendSelectPuzzle(nil, round: roundID)
        }
    }

    func hoverPuzzle(_ id: String?) {
        localHoveredPuzzleID = id
        multipeer.sendHoverPuzzle(id)
    }

    // MARK: - Evaluation Loop

    func tick(deltaTime: TimeInterval) {
        if isSolved { return }
        defer {
            if let puzzle = activePuzzle { updateCoverGuide(puzzle, dt:deltaTime) }
            if let puzzle = activePuzzle, startHardwareLoop, !isSolved, !waitingForPeer,
               !isOccluded, !needsMicrophone, sensorNotice == nil, !isSimulatorOverrideEnabled {
                let values = cues(for: puzzle).map { $0.value }
                let tick = guidance.sample(values, stage: sessionState.stage, closeness: closeness,
                                           holding: progress > 0, dt: deltaTime)
                if guidanceBonus != guidance.bonus { guidanceBonus = guidance.bonus }
                if tick && !usesCoverGuide { hapticEngine.playStageTick(); playTone(.nudge) }
            }
        }
        if !isSimulatorOverrideEnabled {
            localTelemetry = sensorHub.currentTelemetry(
                senderID: multipeer.localPeerIDString,
                uwb: uwbState,
                hoveredPuzzleID: localHoveredPuzzleID
            )
        }

        // Solo puzzles evaluate entirely locally without requiring a peer or broadcasting SyncPacket.
        if let puzzle = activePuzzle, puzzle.mode == .solo {
            guard !isSolved, sensorNotice == nil else { return }
            if startHardwareLoop && !isSimulatorOverrideEnabled && puzzle.requiredCapabilities.contains(.microphone)
                && !sensorHub.microphoneReady { return }
            var soloTelemetry = isSimulatorOverrideEnabled ? simulatedAlphaTelemetry : localTelemetry
            if puzzle is OutsidePuzzle {
                let priorPulse = outside.pulse
                let wasAligned = outside.aligned(puzzle.id)
                outside.advance(puzzle.id,soloTelemetry,dt:min(0.15,deltaTime))
                if puzzle.id == FirstLight.id && outside.step != outside.lock.feedback {
                    outside.step = outside.lock.feedback
                    if startHardwareLoop && !outside.done { hapticEngine.playStageTick() }
                }
                if startHardwareLoop && !outside.done &&
                    ((outside.pulse && !priorPulse) || (!wasAligned && outside.aligned(puzzle.id))) {
                    hapticEngine.playStageTick()
                }
                soloTelemetry.localGesture = outside.done
            }
            if puzzle is MetaPuzzle { soloTelemetry.localGesture = metaRun.result == .complete }
            if let event = pendingTouch {
                pendingTouch = nil
                if event.id == puzzle.id && event.stage == sessionState.stage && event.round == roundID {
                    soloTelemetry.localGesture = true
                }
            }
            if let setting = puzzle as? SettingsPuzzle, let appearance = appearanceSample {
                let sample = PreferenceSample(dark: appearance.dark, type: appearance.type,
                                              power: soloTelemetry.isLowPowerMode,
                                              light: soloTelemetry.screenBrightness, volume: soloTelemetry.outputVolume)
                if preferenceRun == nil { preferenceRun = PreferenceRun(origin: sample) }
                preferenceRun?.sample(sample, for: setting, dt: deltaTime)
                soloTelemetry.settingsStep = preferenceRun?.step ?? 0
                localTelemetry.settingsStep = soloTelemetry.settingsStep
                if sessionState.stage < soloTelemetry.settingsStep {
                    sessionState.stage = soloTelemetry.settingsStep
                    hapticEngine.playStageTick()
                    playTone(.stage(sessionState.stage))
                }
            }
            let previousStage = sessionState.stage
            var nextState = sessionState
            let evaluation = puzzle.step(
                alpha: soloTelemetry,
                beta: soloTelemetry,
                uwb: effectiveUWBState,
                deltaTime: deltaTime,
                state: &nextState
            )
            sessionState = nextState
            if nextState.stage > previousStage && !usesCoverGuide {
                hapticEngine.playStageTick()
                playTone(.stage(nextState.stage))
            }
            applyEvaluationStep(puzzle: puzzle, evaluation: evaluation, deltaTime: deltaTime)
            return
        }

        if connectionState == .connected {
            if let puzzle = activePuzzle, startHardwareLoop && !isSimulatorOverrideEnabled {
                localTelemetry.inputReady = sensorNotice == nil && (!puzzle.requiredCapabilities(for: localRole).contains(.microphone)
                    || sensorHub.microphoneReady)
            }
            localTelemetry.roundID = roundID
            localTelemetry.timestamp = ProcessInfo.processInfo.systemUptime
            if let activePuzzle {
                var packet = localTelemetry.shared(for: activePuzzle.requiredCapabilities(for: localRole))
                if activePuzzle is OutsidePuzzle {
                    localTelemetry.playControl = outside.choice
                    packet.playControl = outside.choice
                }
                multipeer.sendTelemetry(packet)
            }
            waitingForPeer = !isSimulatorOverrideEnabled && (!localTelemetry.inputReady || !remoteTelemetry.inputReady || lastRemoteTime == 0 ||
                ProcessInfo.processInfo.systemUptime - lastRemoteTime > 0.65)
        }

        guard isHost || isSimulatorOverrideEnabled else {
            return
        }

        guard isSimulatorOverrideEnabled || connectionState == .connected else { return }
        if waitingForPeer && !isSolved {
            if activePuzzle is FieldPuzzle || activePuzzle is NovaPuzzle { sessionState.stageElapsed = 0 }
            if activePuzzle is OutsidePuzzle {
                sessionState = PuzzleSessionState(stageCount: activePuzzle?.stageCount ?? 1)
                outside.choice = 0
            }
            holdTimer.reset()
            progress = 0
            closeness = 0
            hapticEngine.stopContinuous()
        } else if let puzzle = activePuzzle, !isSolved {
            let previousStage = sessionState.stage
            var nextState = sessionState
            let evaluation = puzzle.step(
                alpha: effectiveAlphaTelemetry,
                beta: effectiveBetaTelemetry,
                uwb: effectiveUWBState,
                deltaTime: deltaTime,
                state: &nextState
            )
            sessionState = nextState
            if nextState.stage > previousStage && !usesCoverGuide {
                hapticEngine.playStageTick()
                playTone(.stage(nextState.stage))
            }
            applyEvaluationStep(puzzle: puzzle, evaluation: evaluation, deltaTime: deltaTime)
        }

        if connectionState == .connected {
            var syncPacket = SyncPacket(
                activePuzzleID: activePuzzleID,
                progress: progress,
                isSolved: isSolved,
                solvedIDs: [],
                isOccluded: isOccluded,
                hostHoveredPuzzleID: localHoveredPuzzleID,
                timestamp: ProcessInfo.processInfo.systemUptime,
                stage: sessionState.stage,
                stageCount: sessionState.stageCount,
                phase: sessionState.phase,
                counter: sessionState.counter,
                flagA: sessionState.flagA,
                flagB: sessionState.flagB
            )
            syncPacket.markerA = sessionState.markerA
            syncPacket.markerB = sessionState.markerB
            syncPacket.roundID = roundID
            syncPacket.closeness = closeness
            multipeer.sendSync(syncPacket)
        }
    }

    private func applyEvaluationStep(
        puzzle: any CoopPuzzle,
        evaluation: PuzzleEvaluation,
        deltaTime: TimeInterval
    ) {
        let stepResult = holdTimer.step(evaluation: evaluation, deltaTime: deltaTime)

        closeness = evaluation.closeness
        progress = stepResult.progress
        isOccluded = evaluation.isOccluded

        let wasSolved = isSolved
        let nowSolved = wasSolved || stepResult.isSolved
        isSolved = nowSolved

        if !wasSolved && stepResult.isSolved {
            if puzzle.id == "fold" { userDefaults.removeObject(forKey:Self.letterKey) }
            if puzzle.id == "silhouette" { skyMemory.finishedRoute = true }
            if puzzle.id == "keyhole" && skyMemory.seekingSeal { skyMemory.foundSeal = true }
            let isNewSolve = solvedIDs.insert(puzzle.id).inserted
            if isNewSolve {
                solveStreak += 1
                hintLedger.awardStarSolve(puzzle.id)
            }
            persistSolvedIDs()
            let crown = isNewSolve && completedConstellation(containing: puzzle)
            if crown {
                let ids = Orbit.levels(puzzle.mode == .coop).map(\.id)
                if let idx = ids.firstIndex(of: puzzle.id) {
                    let key = "\(puzzle.mode.rawValue)-\(idx / 3)"
                    hintLedger.awardConstellationCrown(key)
                }
            }
            if isNewSolve { persistHintLedger() }
            finishCapture(completedCrown: crown)
            if crown {
                hapticEngine.playCrownBurst()
            } else {
                hapticEngine.playSolveSnap()
            }
        } else if stepResult.didEnterOcclusion {
            hapticEngine.playOcclusionTremor()
        } else if !nowSolved && !usesCoverGuide {
            let bucket = Self.warmthBucket(for: closeness)
            if progress <= 0.01 {
                if bucket > lastWarmthBucket {
                    hapticEngine.playWarmthDetent(level: bucket)
                    lastWarmthBucket = bucket
                } else if closeness < 0.40 {
                    lastWarmthBucket = 0
                }
            }
            hapticEngine.updateProgress(progress)
        }
    }

    private func playTone(_ cue: OrbitTone.Cue) {
        guard let puzzle = activePuzzle, startHardwareLoop, !isSimulatorOverrideEnabled,
              userDefaults.object(forKey: "orbit.sound") as? Bool != false,
              puzzle.requiredCapabilities.isDisjoint(with: [.screenAndVolume, .microphone]) else {
            return
        }
        tone.play(cue: cue)
    }

    private func completedConstellation(containing puzzle: any CoopPuzzle) -> Bool {
        let ids = Orbit.levels(puzzle.mode == .coop).map(\.id)
        guard let idx = ids.firstIndex(of: puzzle.id) else { return false }
        let start = (idx / 3) * 3
        let trio = ids.dropFirst(start).prefix(3)
        return trio.count == 3 && trio.allSatisfy { solvedIDs.contains($0) }
    }

    private func finishCapture(completedCrown: Bool = false) {
        playTone(.solve(streak: max(0, solveStreak - 1), crown: completedCrown))
        stopLoop()
        sensorHub.deactivateAll()
        uwbManager.stopSession()
        waitingForPeer = false
        hapticEngine.stopContinuous()
    }

    // MARK: - Guest Synchronization

    func applySync(_ packet: SyncPacket) {
        guard activePuzzle?.mode != .solo else { return }
        if activePuzzle == nil {
            if packet.activePuzzleID == nil { partnerHoveredPuzzleID = packet.hostHoveredPuzzleID }
            return
        }
        guard packet.activePuzzleID == activePuzzleID, packet.roundID == roundID,
              packet.timestamp > lastSyncTime, !isSolved else { return }
        lastSyncTime = packet.timestamp
        closeness = packet.closeness
        let previousStage = sessionState.stage
        sessionState.stage = packet.stage
        sessionState.stageCount = max(1, packet.stageCount)
        sessionState.phase = packet.phase
        sessionState.counter = packet.counter
        sessionState.markerA = packet.markerA
        sessionState.markerB = packet.markerB
        sessionState.flagA = packet.flagA
        sessionState.flagB = packet.flagB

        let wasSolved = isSolved
        let wasOccluded = isOccluded

        progress = packet.progress
        isOccluded = packet.isOccluded
        isSolved = packet.isSolved

        if packet.isSolved, let id = activePuzzleID, solvedIDs.insert(id).inserted {
            persistSolvedIDs()
        }

        partnerHoveredPuzzleID = packet.hostHoveredPuzzleID

        if !wasSolved && packet.isSolved {
            let crown = activePuzzle.map { completedConstellation(containing: $0) } ?? false
            solveStreak += 1
            finishCapture(completedCrown: crown)
            if crown {
                hapticEngine.playCrownBurst()
            } else {
                hapticEngine.playSolveSnap()
            }
        } else if packet.stage > previousStage && !usesCoverGuide {
            hapticEngine.playStageTick()
            playTone(.stage(packet.stage))
        } else if !wasOccluded && packet.isOccluded {
            hapticEngine.playOcclusionTremor()
        } else if !packet.isSolved && !usesCoverGuide {
            hapticEngine.updateProgress(packet.progress)
        }
    }

    // MARK: - Simulator & Progress Controls

    func applySimulatorOverride(
        enabled: Bool,
        alpha: TelemetryPacket? = nil,
        beta: TelemetryPacket? = nil,
        uwb: UWBState? = nil
    ) {
        isSimulatorOverrideEnabled = enabled
        if let alpha {
            simulatedAlphaTelemetry = alpha
        }
        if let beta {
            simulatedBetaTelemetry = beta
        }
        if let uwb {
            simulatedUWBState = uwb
        }
    }

    func resetSolvedProgress() {
        if activePuzzle != nil { exitPuzzle() }
        inheritedGroups = [4, 4]
        userDefaults.set(inheritedGroups, forKey: Self.mapKey)
        skyMemory = SkyMemory()
        loosePlane = nil
        solvedIDs.removeAll()
        solveStreak = 0
        lastWarmthBucket = 0
        zenithComplete = false
        userDefaults.removeObject(forKey: Self.zenithKey)
        isSolved = false
        progress = 0.0
        closeness = 0.0
        sessionState = PuzzleSessionState()
        holdTimer.reset()
        userDefaults.removeObject(forKey: Self.solvedIDsKey)
        userDefaults.removeObject(forKey: Self.letterKey)
    }

    func updateDeterministicRole(localPeerID: String, remotePeerID: String) {
        guard !localPeerID.isEmpty, !remotePeerID.isEmpty else { return }
        localRole = HostElection.role(localID: localPeerID, remoteID: remotePeerID)
    }

    // MARK: - Private Helpers

    private func startEvaluationLoop() {
        loopTask?.cancel()
        lastTickDate = Date()

        loopTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: Self.tickIntervalNanoseconds)
                guard !Task.isCancelled, let self else { break }

                let now = Date()
                let delta = now.timeIntervalSince(self.lastTickDate ?? now)
                self.lastTickDate = now
                self.tick(deltaTime: min(0.15, max(delta, 0)))
            }
        }
    }

    private func advertiseReadiness() {
        multipeer.sendCapabilities(supportsUWB)
        let previous = interrupted.flatMap { saved in
            saved.matches(saved.round, peer: lastPeer, now: ProcessInfo.processInfo.systemUptime) ? saved.round : nil
        }
        multipeer.sendReadiness(sensorHub.missingHardware, previous: previous)
    }

    private func retryInterruptedPuzzle() {
        guard isHost, activePuzzle == nil, peerUWB != nil, let saved = interrupted,
              saved.matches(peerPrevious, peer: lastPeer, now: ProcessInfo.processInfo.systemUptime)
        else { return }
        // Fresh round prevents stale packets or old microphone consent carrying over.
        enterPuzzle(saved.puzzle)
    }

    private func configureCallbacks() {
        multipeer.onDiscoveryFailure = { [weak self] reason in
            guard let self, self.exploringTogether else { return }
            self.discoveryIssue = reason
        }
        multipeer.onReadiness = { [weak self] missing, previous in
            guard let self, self.connectionState == .connected else { return }
            self.peerMissing = missing
            self.peerPrevious = previous
            self.retryInterruptedPuzzle()
        }
        sensorHub.onIssue = { [weak self] message in
            guard let self, self.activePuzzle != nil, !self.isSolved else { return }
            self.sensorNotice = message
            if self.connectionState == .connected { self.advertiseReadiness() }
        }
        multipeer.onCapabilities = { [weak self] supported in
            guard let self, self.connectionState == .connected else { return }
            let first = self.peerUWB == nil
            self.peerUWB = supported
            if first { self.advertiseReadiness() }
            self.retryInterruptedPuzzle()
        }
        multipeer.onConnectionStateChanged = { [weak self] state, role in
            guard let self else { return }
            let wasConnected = (self.connectionState == .connected)
            self.connectionState = state
            if let role {
                self.localRole = role
            } else if state == .idle {
                self.localRole = .alpha
            }
            if state == .connected {
                self.lastPeer = self.multipeer.remoteID
                self.advertiseReadiness()
            } else {
                if wasConnected, self.exploringTogether, !self.isSolved,
                   let puzzle = self.activePuzzle, puzzle.mode == .coop, let peer = self.lastPeer {
                    self.interrupted = InterruptedRound(puzzle: puzzle.id, round: self.roundID,
                                                        peer: peer, time: ProcessInfo.processInfo.systemUptime)
                }
                self.peerMissing = []
                self.peerPrevious = nil
                self.lastPeer = nil
                self.peerUWB = nil
                self.remoteTelemetry = TelemetryPacket()
                if self.activePuzzle?.mode == .coop { self.exitPuzzle(broadcast: false) }
                self.partnerHoveredPuzzleID = nil
                if wasConnected {
                    self.uwbManager.stopSession()
                }
            }
        }

        multipeer.onDiscoveryTokenReceived = { [weak self] tokenData in
            guard let self, !self.isSolved, self.activePuzzle?.requiredCapabilities.requiresUWB == true else { return }
            self.uwbManager.receiveRemoteToken(tokenData)
        }

        multipeer.onTelemetryReceived = { [weak self] packet in
            guard let self else { return }
            guard self.activePuzzle?.mode == .coop, packet.roundID == self.roundID,
                  packet.timestamp > self.remoteTelemetry.timestamp else { return }
            self.lastRemoteTime = ProcessInfo.processInfo.systemUptime
            self.remoteTelemetry = packet
        }

        multipeer.onSyncReceived = { [weak self] packet in
            guard let self else { return }
            if !self.isHost && !self.isSimulatorOverrideEnabled {
                self.applySync(packet)
            }
        }

        multipeer.onSelectPuzzleReceived = { [weak self] puzzleID, round in
            guard let self, self.connectionState == .connected, self.activePuzzle?.mode != .solo else { return }
            if let puzzleID {
                guard self.activePuzzle == nil, PuzzleRegistry.puzzle(for: puzzleID)?.mode == .coop else { return }
                // A serializes simultaneous choices. B only opens the acknowledged round.
                if self.isHost { self.enterPuzzle(puzzleID) }
                else if let puzzle = PuzzleRegistry.puzzle(for: puzzleID), self.canPlay(puzzle) {
                    self.enterPuzzle(puzzleID, broadcast: false, round: round)
                } else {
                    self.multipeer.sendSelectPuzzle(nil, round: round)
                }
            } else if self.roundID == round {
                self.exitPuzzle(broadcast: false)
            }
        }

        multipeer.onHoverPuzzleReceived = { [weak self] puzzleID in
            self?.partnerHoveredPuzzleID = puzzleID
        }

        uwbManager.onStateUpdated = { [weak self] state in
            self?.uwbState = state
        }

        uwbManager.onNeedsTokenExchange = { [weak self] tokenData in
            self?.multipeer.sendDiscoveryToken(tokenData)
        }
    }

    private func persistSolvedIDs() {
        userDefaults.set(Array(solvedIDs).sorted(), forKey: Self.solvedIDsKey)
    }
}
