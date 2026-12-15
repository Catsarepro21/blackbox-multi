import Foundation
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
    var isSolved: Bool = false
    var isOccluded: Bool = false
    var solvedIDs: Set<String> = []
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

    static let solvedIDsKey = "blackbox_multi_solved_ids"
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
        self.isOnboarded = userDefaults.bool(forKey: Self.onboardedKey)
        self.hasShownExitHint = userDefaults.bool(forKey: Self.exitHintShownKey)

        configureCallbacks()
    }

    // MARK: - Pairing & Lifecycle

    func startPairing() {
        multipeer.start()

        guard startHardwareLoop else { return }
        startEvaluationLoop()
    }

    func stopPairing() {
        loopTask?.cancel()
        loopTask = nil
        lastTickDate = nil

        exitPuzzle(broadcast: false)
        multipeer.stop()
        connectionState = .idle
        partnerHoveredPuzzleID = nil
    }

    func canPlay(_ puzzle: any CoopPuzzle) -> Bool {
        let hardwareAvailable = !puzzle.requiredCapabilities.requiresUWB || supportsUWB || isSimulatorOverrideEnabled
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

    // MARK: - Onboarding & Exit Hint

    func beginOnboardingMotion() {
        sensorHub.activate(.motion)
        hapticEngine.prepare()
    }

    func endOnboardingMotion() {
        sensorHub.deactivate(.motion)
        hapticEngine.stopContinuous()
    }

    func updateOnboardingHaptic(_ progress: Double) {
        hapticEngine.updateProgress(progress)
    }

    func completeOnboarding() {
        isOnboarded = true
        userDefaults.set(true, forKey: Self.onboardedKey)
        sensorHub.deactivate(.motion)
        hapticEngine.playSolveSnap()
    }

    func resetOnboarding() {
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

    func enterPuzzle(_ id: String, broadcast: Bool = true) {
        guard let puzzle = PuzzleRegistry.puzzle(for: id), canPlay(puzzle) else {
            return
        }

        activePuzzleID = id
        holdTimer = HoldTimer(holdDuration: puzzle.holdDuration)
        progress = 0.0
        closeness = 0.0
        isSolved = solvedIDs.contains(id)
        isOccluded = false

        sensorHub.deactivateAll()
        if !isSimulatorOverrideEnabled {
            sensorHub.activate(puzzle.requiredCapabilities)
        }

        if puzzle.requiredCapabilities.requiresUWB && supportsUWB && !isSimulatorOverrideEnabled {
            uwbManager.startSession()
        } else {
            uwbManager.stopSession()
        }

        hapticEngine.prepare()

        if broadcast && puzzle.mode == .coop {
            multipeer.sendSelectPuzzle(id)
        }
    }

    func exitPuzzle(broadcast: Bool = true) {
        let previousMode = activePuzzle?.mode
        activePuzzleID = nil
        progress = 0.0
        closeness = 0.0
        isOccluded = false
        isSolved = false
        holdTimer.reset()

        sensorHub.deactivateAll()
        uwbManager.stopSession()
        hapticEngine.stopContinuous()

        if broadcast && previousMode == .coop {
            multipeer.sendSelectPuzzle(nil)
        }
    }

    func hoverPuzzle(_ id: String?) {
        localHoveredPuzzleID = id
        multipeer.sendHoverPuzzle(id)
    }

    // MARK: - Evaluation Loop

    func tick(deltaTime: TimeInterval) {
        if !isSimulatorOverrideEnabled {
            localTelemetry = sensorHub.currentTelemetry(
                senderID: multipeer.localPeerIDString,
                uwb: uwbState,
                hoveredPuzzleID: localHoveredPuzzleID
            )
        }

        // Solo puzzles evaluate entirely locally without requiring a peer or broadcasting SyncPacket.
        if let puzzle = activePuzzle, puzzle.mode == .solo {
            let soloTelemetry = isSimulatorOverrideEnabled ? simulatedAlphaTelemetry : localTelemetry
            let evaluation = puzzle.evaluate(
                alpha: soloTelemetry,
                beta: soloTelemetry,
                uwb: effectiveUWBState
            )
            applyEvaluationStep(puzzle: puzzle, evaluation: evaluation, deltaTime: deltaTime)
            return
        }

        if connectionState == .connected {
            multipeer.sendTelemetry(localTelemetry)
        }

        guard isHost || isSimulatorOverrideEnabled else {
            return
        }

        if let puzzle = activePuzzle {
            let evaluation = puzzle.evaluate(
                alpha: effectiveAlphaTelemetry,
                beta: effectiveBetaTelemetry,
                uwb: effectiveUWBState
            )
            applyEvaluationStep(puzzle: puzzle, evaluation: evaluation, deltaTime: deltaTime)
        }

        if connectionState == .connected {
            let syncPacket = SyncPacket(
                activePuzzleID: activePuzzleID,
                progress: progress,
                isSolved: isSolved,
                solvedIDs: solvedIDs,
                isOccluded: isOccluded,
                hostHoveredPuzzleID: localHoveredPuzzleID,
                timestamp: Date().timeIntervalSince1970
            )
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
            solvedIDs.insert(puzzle.id)
            persistSolvedIDs()
            hapticEngine.playSolveSnap()
        } else if stepResult.didEnterOcclusion {
            hapticEngine.playOcclusionTremor()
        } else if !nowSolved {
            hapticEngine.updateProgress(progress)
        }
    }

    // MARK: - Guest Synchronization

    func applySync(_ packet: SyncPacket) {
        if packet.activePuzzleID != activePuzzleID {
            if let newID = packet.activePuzzleID {
                enterPuzzle(newID, broadcast: false)
            } else {
                exitPuzzle(broadcast: false)
            }
        }

        let wasSolved = isSolved
        let wasOccluded = isOccluded

        progress = packet.progress
        isOccluded = packet.isOccluded
        isSolved = packet.isSolved

        if !packet.solvedIDs.isSubset(of: solvedIDs) {
            solvedIDs.formUnion(packet.solvedIDs)
            persistSolvedIDs()
        }

        partnerHoveredPuzzleID = packet.hostHoveredPuzzleID

        if !wasSolved && packet.isSolved {
            hapticEngine.playSolveSnap()
        } else if !wasOccluded && packet.isOccluded {
            hapticEngine.playOcclusionTremor()
        } else if !packet.isSolved {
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
        solvedIDs.removeAll()
        isSolved = false
        progress = 0.0
        closeness = 0.0
        holdTimer.reset()
        userDefaults.removeObject(forKey: Self.solvedIDsKey)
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
                self.tick(deltaTime: max(delta, 1.0 / 60.0))
            }
        }
    }

    private func configureCallbacks() {
        multipeer.onConnectionStateChanged = { [weak self] state, role in
            guard let self else { return }
            let wasConnected = (self.connectionState == .connected)
            self.connectionState = state
            if let role {
                self.localRole = role
            } else if state == .idle {
                self.localRole = .alpha
            }
            if state != .connected {
                self.partnerHoveredPuzzleID = nil
                if wasConnected {
                    self.uwbManager.stopSession()
                }
            }
        }

        multipeer.onDiscoveryTokenReceived = { [weak self] tokenData in
            self?.uwbManager.receiveRemoteToken(tokenData)
        }

        multipeer.onTelemetryReceived = { [weak self] packet in
            guard let self else { return }
            self.remoteTelemetry = packet
            self.partnerHoveredPuzzleID = packet.hoveredPuzzleID
            self.updateDeterministicRole(
                localPeerID: self.multipeer.localPeerIDString,
                remotePeerID: packet.senderID
            )
        }

        multipeer.onSyncReceived = { [weak self] packet in
            guard let self else { return }
            if !self.isHost && !self.isSimulatorOverrideEnabled {
                self.applySync(packet)
            }
        }

        multipeer.onSelectPuzzleReceived = { [weak self] puzzleID in
            guard let self else { return }
            if let puzzleID {
                self.enterPuzzle(puzzleID, broadcast: false)
            } else {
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
