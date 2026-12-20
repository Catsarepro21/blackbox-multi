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

    var onInvite: ((String?) -> Void)?
    var onCapabilities: ((Bool) -> Void)?
    private var invitation: ((Bool, MCSession?) -> Void)?
    private var room = ""
    private var hosting = false

    func respond(_ accept: Bool) {
        guard let reply = invitation else { return }
        invitation = nil
        onInvite?(nil)
        reply(accept, accept ? session : nil)
        if !accept { stop() }
    }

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

    func start(room: String, hosting: Bool) {
        guard connectionState == .idle else { return }
        self.room = room
        self.hosting = hosting

        let newSession = MCSession(
            peer: localPeerID,
            securityIdentity: nil,
            encryptionPreference: .required
        )
        newSession.delegate = self

        let newAdvertiser = MCNearbyServiceAdvertiser(
            peer: localPeerID,
            discoveryInfo: ["room2": room],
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

        if hosting { newAdvertiser.startAdvertisingPeer() }
        else { newBrowser.startBrowsingForPeers() }

        updateState(.searching, role: nil)
    }

    func stop() {
        let reject = invitation
        invitation = nil
        onInvite?(nil)
        reject?(false, nil)
        cancelInviteTimeout()
        advertiser?.stopAdvertisingPeer()
        advertiser?.delegate = nil
        advertiser = nil

        browser?.stopBrowsingForPeers()
        browser?.delegate = nil
        browser = nil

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
        let peers = session.connectedPeers
        guard !peers.isEmpty else { return }

        do {
            let payload = try encoder.encode(message)
            try session.send(payload, toPeers: peers, with: mode)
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
            try? await Task.sleep(for: .seconds(28))
            guard !Task.isCancelled, let self, self.connectionState == .connecting else { return }
            self.stop()
        }
    }

    private func cancelInviteTimeout() {
        inviteTimeoutTask?.cancel()
        inviteTimeoutTask = nil
    }

    private func handleFoundPeer(
        _ peerID: MCPeerID,
        remoteID: String,
        browser: MCNearbyServiceBrowser
    ) {
        guard let session else { return }
        guard remoteID != localPeerIDString else { return }
        guard connectionState != .connected else { return }

        guard browser === self.browser, !hosting, connectionState == .searching,
              remoteID == room else { return }
        browser.invitePeer(peerID, to: session, withContext: Data(room.utf8), timeout: 30)
        updateState(.connecting, role: nil)
        startInviteTimeout()
    }

    private func handleInvitation(from peerID: MCPeerID, handler: @escaping (Bool, MCSession?) -> Void) {
        guard hosting, session != nil, connectionState == .searching, invitation == nil else {
            handler(false, nil)
            return
        }
        invitation = handler
        updateState(.connecting, role: nil)
        onInvite?(String(peerID.displayName.prefix(6)))
        startInviteTimeout()
    }

    private func handlePeerStateChange(_ peerID: MCPeerID, state: MCSessionState) {
        guard let session else { return }

        switch state {
        case .connecting:
            if connectionState != .connected {
                updateState(.connecting, role: nil)
            }

        case .connected:
            cancelInviteTimeout()
            connectedRemotePeerID = peerID
            let role: PlayerRole = hosting ? .alpha : .beta
            advertiser?.stopAdvertisingPeer()
            browser?.stopBrowsingForPeers()
            updateState(.connected, role: role)

        case .notConnected:
            let wasTrackedPeer = connectedRemotePeerID?.displayName == peerID.displayName
            if wasTrackedPeer || session.connectedPeers.isEmpty {
                stop()
            }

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
        Task { @MainActor [weak self] in
            guard let self, self.session === session, let resolvedState = MCSessionState(rawValue: rawState) else { return }
            self.handlePeerStateChange(boxedPeer.value, state: resolvedState)
        }
    }

    nonisolated func session(
        _ session: MCSession,
        didReceive data: Data,
        fromPeer peerID: MCPeerID
    ) {
        Task { @MainActor [weak self] in
            guard let self, self.session === session, self.connectedRemotePeerID == peerID else { return }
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
        guard let remoteID = info?["room2"] else { return }
        let boxedPeer = UncheckedSendableBox(value: peerID)
        let boxedBrowser = UncheckedSendableBox(value: browser)
        Task { @MainActor [weak self] in
            self?.handleFoundPeer(boxedPeer.value, remoteID: remoteID, browser: boxedBrowser.value)
        }
    }

    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        lostPeer peerID: MCPeerID
    ) {
    }

    nonisolated func browser(
        _ browser: MCNearbyServiceBrowser,
        didNotStartBrowsingForPeers error: Error
    ) {
        Task { @MainActor [weak self] in
            if self?.browser === browser { self?.stop() }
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
        Task { @MainActor [weak self] in
            guard let self, self.advertiser === advertiser, context == Data(self.room.utf8) else {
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
        Task { @MainActor [weak self] in
            if self?.advertiser === advertiser { self?.stop() }
        }
    }
}
