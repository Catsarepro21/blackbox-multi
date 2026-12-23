import Foundation
import MultipeerConnectivity

enum ConnectionState: Equatable, Sendable {
    case idle
    case searching
    case peerDetected
    case connecting
    case connected
}

/// Transfers non-Sendable Objective-C delegate arguments safely into `@MainActor` tasks.
private struct UncheckedSendableBox<Value>: @unchecked Sendable {
    let value: Value
}

@MainActor
final class MultipeerManager: NSObject {
    static let serviceType = "bbmulti"

    var remoteID: String? { connectedRemotePeerID?.displayName }
    var onReadiness: ((SensorCapability, UUID?) -> Void)?
    func sendReadiness(_ missing: SensorCapability, previous: UUID?) {
        send(.readiness(missing, previous), mode: .reliable)
    }

    var onDiscoveryFailure: ((String) -> Void)?
    private var radio: OrbitRadio?
    private var fallback: Task<Void, Never>?
    private var bonjourFailed = false
    private var bluetoothIssue: String?
    var onCapabilities: ((Bool) -> Void)?
    private var visible = Set<MCPeerID>()
    private var selected: MCPeerID?
    private var settleTask: Task<Void, Never>?
    private var retryTask: Task<Void, Never>?
    private static let protocolTag = "orbit102b"

    let localPeerIDString: String
    private(set) var connectionState: ConnectionState = .idle
    private(set) var assignedRole: PlayerRole?

    var onConnectionStateChanged: (@MainActor (ConnectionState, PlayerRole?) -> Void)?
    var onDiscoveryTokenReceived: (@MainActor (Data) -> Void)?
    var onTelemetryReceived: (@MainActor (TelemetryPacket) -> Void)?
    var onSyncReceived: (@MainActor (SyncPacket) -> Void)?
    var onSelectPuzzleReceived: (@MainActor (String?, UUID) -> Void)?
    var onHoverPuzzleReceived: (@MainActor (String?) -> Void)?

    private let localPeerID: MCPeerID
    private var session: MCSession?
    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?
    private var connectedRemotePeerID: MCPeerID?
    private var inviteTimeoutTask: Task<Void, Never>?

    private var lastTelemetrySentUptime: TimeInterval = 0
    private let telemetryMinInterval: TimeInterval = 1.0 / 15.0
    private var lastSentActivePuzzleID: String?
    private var lastSentIsSolved = false

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(localPeerIDString: String? = nil) {
        let resolvedID = localPeerIDString ?? UUID().uuidString
        self.localPeerIDString = resolvedID
        self.localPeerID = MCPeerID(displayName: resolvedID)
        super.init()
    }

    func start() {
        guard connectionState == .idle else { return }
        retryTask?.cancel()
        retryTask = nil

        let newSession = MCSession(
            peer: localPeerID,
            securityIdentity: nil,
            encryptionPreference: .required
        )
        newSession.delegate = self

        let newAdvertiser = MCNearbyServiceAdvertiser(
            peer: localPeerID,
            discoveryInfo: ["v": Self.protocolTag],
            serviceType: Self.serviceType
        )
        newAdvertiser.delegate = self

        let newBrowser = MCNearbyServiceBrowser(
            peer: localPeerID,
            serviceType: Self.serviceType
        )
        newBrowser.delegate = self

        session = newSession
        advertiser = newAdvertiser
        browser = newBrowser

        updateState(.searching, role: nil)
        newAdvertiser.startAdvertisingPeer()
        newBrowser.startBrowsingForPeers()
        // A host may silently filter an undeclared Bonjour service.
        fallback = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: .seconds(5)) } catch { return }
            self?.startRadio()
        }
    }

    private func stopBonjour() {
        settleTask?.cancel()
        settleTask = nil
        visible.removeAll()
        advertiser?.delegate = nil
        advertiser?.stopAdvertisingPeer()
        advertiser = nil
        browser?.delegate = nil
        browser?.stopBrowsingForPeers()
        browser = nil
    }

    private func stopRadio() {
        fallback?.cancel()
        fallback = nil
        radio?.stop()
        radio = nil
    }

    private func discoveryFailed() {
        guard selected == nil else { return }
        bonjourFailed = true
        stopBonjour()
        if let bluetoothIssue { reportFailure(bluetoothIssue) }
        else { startRadio() }
    }

    private func reportFailure(_ reason: String) {
        stop()
        onDiscoveryFailure?(reason)
    }

    private func startRadio() {
        guard let session, selected == nil, radio == nil, visible.isEmpty else { return }
        let link = OrbitRadio(session: session)
        radio = link
        link.detected = { [weak self] in
            guard let self, self.selected == nil, self.visible.isEmpty else { return }
            self.updateState(.connecting, role: nil)
            self.startInviteTimeout()
        }
        link.ready = { [weak self] peer, data in
            guard let self, self.selected == nil, self.visible.isEmpty, let current = self.session else { return }
            self.stopBonjour()
            self.select(peer)
            current.connectPeer(peer, withNearbyConnectionData: data)
        }
        link.retry = { [weak self] in self?.restart() }
        link.failed = { [weak self] reason in
            guard let self else { return }
            self.stopRadio()
            self.bluetoothIssue = reason
            if self.bonjourFailed { self.reportFailure(reason) }
            else if self.selected == nil && self.visible.isEmpty {
                self.cancelInviteTimeout()
                self.updateState(.searching, role: nil)
                self.onDiscoveryFailure?(reason + " Local network discovery is still active.")
            }
        }
        link.start()
    }

    func stop() {
        stopRadio()
        stopBonjour()
        bonjourFailed = false
        bluetoothIssue = nil
        retryTask?.cancel()
        retryTask = nil
        selected = nil
        cancelInviteTimeout()

        session?.disconnect()
        session?.delegate = nil
        session = nil

        connectedRemotePeerID = nil
        lastTelemetrySentUptime = 0
        lastSentActivePuzzleID = nil
        lastSentIsSolved = false

        updateState(.idle, role: nil)
    }

    func sendDiscoveryToken(_ data: Data) {
        send(.discoveryToken(data), mode: .reliable)
    }

    func sendTelemetry(_ packet: TelemetryPacket) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastTelemetrySentUptime >= telemetryMinInterval else { return }
        lastTelemetrySentUptime = now
        send(.telemetry(packet), mode: .unreliable)
    }

    func sendSync(_ packet: SyncPacket) {
        let stateChanged =
            (packet.isSolved != lastSentIsSolved) ||
            (packet.activePuzzleID != lastSentActivePuzzleID)
        lastSentActivePuzzleID = packet.activePuzzleID
        lastSentIsSolved = packet.isSolved
        send(.sync(packet), mode: stateChanged ? .reliable : .unreliable)
    }

    func sendCapabilities(_ uwb: Bool) {
        send(.capabilities(uwb), mode: .reliable)
    }

    func sendSelectPuzzle(_ puzzleID: String?, round: UUID) {
        send(.selectPuzzle(puzzleID, round), mode: .reliable)
    }

    func sendHoverPuzzle(_ puzzleID: String?) {
        send(.hoverPuzzle(puzzleID), mode: .unreliable)
    }

    // MARK: - Private Helpers

    private func send(_ message: WireMessage, mode: MCSessionSendDataMode) {
        guard let session else { return }
        guard let peer = connectedRemotePeerID, session.connectedPeers.contains(peer) else { return }

        do {
            let payload = try encoder.encode(message)
            try session.send(payload, toPeers: [peer], with: mode)
        } catch {
            // Transient transport errors are expected during link transitions; ignore cleanly.
        }
    }

    private func updateState(_ newState: ConnectionState, role: PlayerRole?) {
        guard newState != connectionState || role != assignedRole else { return }
        connectionState = newState
        assignedRole = role
        onConnectionStateChanged?(newState, role)
    }

    private func startInviteTimeout() {
        cancelInviteTimeout()
        inviteTimeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard !Task.isCancelled, let self, self.connectionState == .connecting else { return }
            self.restart()
        }
    }

    private func cancelInviteTimeout() {
        inviteTimeoutTask?.cancel()
        inviteTimeoutTask = nil
    }

    private func restart() {
        stop()
        retryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(850))
            guard !Task.isCancelled else { return }
            self?.start()
        }
    }

    // Only a single reciprocal candidate can link. Give discovery a moment to settle.
    private func considerPeers() {
        guard selected == nil, session != nil else { return }
        settleTask?.cancel()
        if !visible.isEmpty {
            stopRadio()
            cancelInviteTimeout()
        } else if fallback == nil && bluetoothIssue == nil {
            startRadio()
        }
        updateState(visible.isEmpty ? .searching : .peerDetected, role: nil)
        guard visible.count == 1, let candidate = visible.first else { return }
        settleTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(1100))
            guard !Task.isCancelled, let self, let session = self.session,
                  self.selected == nil, let browser = self.browser,
                  self.match(candidate) == .alpha else { return }
            self.select(candidate)
            browser.invitePeer(candidate, to: session, withContext: Data(Self.protocolTag.utf8), timeout: 8)
        }
    }

    private func match(_ peer: MCPeerID) -> PlayerRole? {
        guard visible.count == 1, visible.contains(peer) else { return nil }
        return HostElection.match(localID: localPeerIDString, remoteID: peer.displayName,
                                  candidates: visible.map(\.displayName))
    }

    private func select(_ peer: MCPeerID) {
        settleTask?.cancel()
        selected = peer
        updateState(.connecting, role: nil)
        startInviteTimeout()
    }

    private func handleInvitation(from peerID: MCPeerID, handler: @escaping (Bool, MCSession?) -> Void) {
        guard let session, selected == nil, match(peerID) == .beta else {
            handler(false, nil)
            return
        }
        select(peerID)
        handler(true, session)
    }

    private func handlePeerStateChange(_ peerID: MCPeerID, state: MCSessionState) {
        guard session != nil, selected == peerID else { return }
        switch state {
        case .connecting:
            if connectionState != .connected {
                updateState(.connecting, role: nil)
            }

        case .connected:
            cancelInviteTimeout()
            connectedRemotePeerID = peerID
            let role = HostElection.role(localID: localPeerIDString, remoteID: peerID.displayName)
            stopRadio()
            stopBonjour()
            updateState(.connected, role: role)

        case .notConnected:
            restart()

        @unknown default:
            break
        }
    }

    private func handleReceivedData(_ data: Data) {
        guard let message = try? decoder.decode(WireMessage.self, from: data) else { return }

        switch message {
        case .discoveryToken(let tokenData):
            onDiscoveryTokenReceived?(tokenData)
        case .telemetry(let packet):
            onTelemetryReceived?(packet)
        case .sync(let packet):
            onSyncReceived?(packet)
        case .selectPuzzle(let puzzleID, let round):
            onSelectPuzzleReceived?(puzzleID, round)
        case .readiness(let missing, let previous):
            onReadiness?(missing, previous)
        case .capabilities(let uwb):
            onCapabilities?(uwb)
        case .hoverPuzzle(let puzzleID):
            onHoverPuzzleReceived?(puzzleID)
        }
    }
}

// MARK: - MCSessionDelegate

extension MultipeerManager: MCSessionDelegate {
    nonisolated func session(
        _ session: MCSession,
        peer peerID: MCPeerID,
        didChange state: MCSessionState
    ) {
        let boxedPeer = UncheckedSendableBox(value: peerID)
        let rawState = state.rawValue
        let identity = ObjectIdentifier(session)
        Task { @MainActor [weak self] in
            guard let self, let current = self.session, ObjectIdentifier(current) == identity, let resolvedState = MCSessionState(rawValue: rawState) else { return }
            self.handlePeerStateChange(boxedPeer.value, state: resolvedState)
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive data: Data,
        fromPeer peerID: MCPeerID
    ) {
        let identity = ObjectIdentifier(session)
        let peer = UncheckedSendableBox(value: peerID)
        Task { @MainActor [weak self] in
            guard let self, let current = self.session, ObjectIdentifier(current) == identity, self.connectedRemotePeerID == peer.value else { return }
            self.handleReceivedData(data)
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive stream: InputStream,
        withName streamName: String,
        fromPeer peerID: MCPeerID
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didStartReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        with progress: Progress
    ) {}

    nonisolated func session(
        _ session: MCSession,
        didFinishReceivingResourceWithName resourceName: String,
        fromPeer peerID: MCPeerID,
        at localURL: URL?,
        withError error: Error?
    ) {}
}

// MARK: - MCNearbyServiceBrowserDelegate

extension MultipeerManager: MCNearbyServiceBrowserDelegate {
    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        foundPeer peerID: MCPeerID,
        withDiscoveryInfo info: [String: String]?
    ) {
        let tag = info?["v"]
        let identity = ObjectIdentifier(browser)
        let peer = UncheckedSendableBox(value: peerID)
        Task { @MainActor [weak self] in
            guard let self, let current = self.browser, ObjectIdentifier(current) == identity, tag == Self.protocolTag,
                  self.selected == nil, peer.value.displayName != self.localPeerIDString,
                  UUID(uuidString: peer.value.displayName) != nil else { return }
            if self.visible.insert(peer.value).inserted { self.considerPeers() }
        }
    }

    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        lostPeer peerID: MCPeerID
    ) {
        let identity = ObjectIdentifier(browser)
        let peer = UncheckedSendableBox(value: peerID)
        Task { @MainActor [weak self] in
            guard let self, let current = self.browser, ObjectIdentifier(current) == identity else { return }
            if self.visible.remove(peer.value) != nil { self.considerPeers() }
        }
    }

    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        didNotStartBrowsingForPeers error: Error
    ) {
        let identity = ObjectIdentifier(browser)
        Task { @MainActor [weak self] in
            guard let self, let current = self.browser, ObjectIdentifier(current) == identity else { return }
            self.discoveryFailed()
        }
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension MultipeerManager: MCNearbyServiceAdvertiserDelegate {
    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didReceiveInvitationFromPeer peerID: MCPeerID,
        withContext context: Data?,
        invitationHandler: @escaping (Bool, MCSession?) -> Void
    ) {
        let boxedPeer = UncheckedSendableBox(value: peerID)
        let boxedHandler = UncheckedSendableBox(value: invitationHandler)
        let identity = ObjectIdentifier(advertiser)
        Task { @MainActor [weak self] in
            guard let self, let current = self.advertiser, ObjectIdentifier(current) == identity, context == Data(Self.protocolTag.utf8) else {
                boxedHandler.value(false, nil)
                return
            }
            self.handleInvitation(from: boxedPeer.value, handler: boxedHandler.value)
        }
    }

    nonisolated func advertiser(
        _ advertiser: MCNearbyServiceAdvertiser,
        didNotStartAdvertisingPeer error: Error
    ) {
        let identity = ObjectIdentifier(advertiser)
        Task { @MainActor [weak self] in
            guard let self, let current = self.advertiser, ObjectIdentifier(current) == identity else { return }
            self.discoveryFailed()
        }
    }
}
