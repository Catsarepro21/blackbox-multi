import Foundation
import NearbyInteraction
import simd

@MainActor
final class UWBManager: NSObject {
    static var supportsPreciseDistanceMeasurement: Bool {
        NISession.deviceCapabilities.supportsPreciseDistanceMeasurement
    }

    private(set) var state: UWBState

    var onStateUpdated: (@MainActor (UWBState) -> Void)?
    var onNeedsTokenExchange: (@MainActor (Data) -> Void)?

    private var session: NISession?
    private var isSessionActive = false
    private var pendingRemoteTokenData: Data?
    private var distanceFilter = EMAFilter(alpha: 0.25)
    private var directionFilter = EMAVector3DFilter(alpha: 0.25)

    override init() {
        self.state = UWBState(
            distanceMeters: nil,
            direction: nil,
            isOccluded: false,
            isSupported: Self.supportsPreciseDistanceMeasurement
        )
        super.init()
    }

    func startSession() {
        guard Self.supportsPreciseDistanceMeasurement else {
            state = UWBState(
                distanceMeters: nil,
                direction: nil,
                isOccluded: false,
                isSupported: false
            )
            onStateUpdated?(state)
            return
        }

        isSessionActive = true
        if session == nil {
            let newSession = NISession()
            newSession.delegate = self
            session = newSession
        }

        publishLocalDiscoveryToken()

        if let pendingRemoteTokenData {
            runSession(with: pendingRemoteTokenData)
        }
    }

    func receiveRemoteToken(_ data: Data) {
        guard Self.supportsPreciseDistanceMeasurement else { return }
        pendingRemoteTokenData = data

        if session == nil {
            startSession()
            return
        }

        runSession(with: data)
    }

    func stopSession() {
        isSessionActive = false
        session?.invalidate()
        session?.delegate = nil
        session = nil
        pendingRemoteTokenData = nil
        distanceFilter.reset()
        directionFilter.reset()

        state = UWBState(
            distanceMeters: nil,
            direction: nil,
            isOccluded: false,
            isSupported: Self.supportsPreciseDistanceMeasurement
        )
        onStateUpdated?(state)
    }

    // MARK: - Private Helpers

    private func publishLocalDiscoveryToken() {
        guard let token = session?.discoveryToken else { return }
        guard let archived = try? NSKeyedArchiver.archivedData(
            withRootObject: token,
            requiringSecureCoding: true
        ) else {
            return
        }
        onNeedsTokenExchange?(archived)
    }

    private func runSession(with tokenData: Data) {
        guard let session else { return }
        guard let peerToken = try? NSKeyedUnarchiver.unarchivedObject(
            ofClass: NIDiscoveryToken.self,
            from: tokenData
        ) else {
            return
        }

        let configuration = NINearbyPeerConfiguration(peerToken: peerToken)
        session.run(configuration)
    }

    private func handleObjectUpdate(
        distance: Float?,
        direction: Vector3D?,
        isOccluded: Bool
    ) {
        let smoothedDistance: Float?
        if let distance {
            smoothedDistance = distanceFilter.update(with: distance)
        } else {
            smoothedDistance = distanceFilter.value
        }

        let smoothedDirection: Vector3D?
        if let direction {
            smoothedDirection = directionFilter.update(with: direction)
        } else {
            smoothedDirection = nil
        }

        state = UWBState(
            distanceMeters: smoothedDistance,
            direction: smoothedDirection,
            isOccluded: isOccluded,
            isSupported: true
        )
        onStateUpdated?(state)
    }

    private func handleSessionSuspended() {
        pendingRemoteTokenData = nil
        state = UWBState(
            distanceMeters: state.distanceMeters,
            direction: nil,
            isOccluded: true,
            isSupported: state.isSupported
        )
        onStateUpdated?(state)
    }

    private func handleSessionSuspensionEnded() {
        guard Self.supportsPreciseDistanceMeasurement else { return }

        if session == nil || session?.discoveryToken == nil {
            session?.invalidate()
            session?.delegate = nil
            let refreshedSession = NISession()
            refreshedSession.delegate = self
            session = refreshedSession
        }

        publishLocalDiscoveryToken()

        if let pendingRemoteTokenData {
            runSession(with: pendingRemoteTokenData)
        }
    }

    private func handleSessionInvalidated() {
        let wasActive = isSessionActive
        pendingRemoteTokenData = nil
        session?.delegate = nil
        session = nil
        state = UWBState(
            distanceMeters: state.distanceMeters,
            direction: nil,
            isOccluded: true,
            isSupported: Self.supportsPreciseDistanceMeasurement
        )
        onStateUpdated?(state)

        if wasActive && Self.supportsPreciseDistanceMeasurement {
            let recoveredSession = NISession()
            recoveredSession.delegate = self
            session = recoveredSession
            publishLocalDiscoveryToken()
        }
    }
}

// MARK: - NISessionDelegate

extension UWBManager: NISessionDelegate {
    nonisolated func session(
        _ session: NISession,
        didUpdate nearbyObjects: [NINearbyObject]
    ) {
        guard let object = nearbyObjects.first else { return }
        let rawDistance = object.distance
        let rawDirection = object.direction.map { Vector3D($0) }
        let isOccluded = (object.direction == nil)

        let identity = ObjectIdentifier(session)
        Task { @MainActor [weak self] in
            guard let current = self?.session, ObjectIdentifier(current) == identity else { return }
            self?.handleObjectUpdate(
                distance: rawDistance,
                direction: rawDirection,
                isOccluded: isOccluded
            )
        }
    }

    nonisolated func sessionWasSuspended(_ session: NISession) {
        let identity = ObjectIdentifier(session)
        Task { @MainActor [weak self] in
            guard let current = self?.session, ObjectIdentifier(current) == identity else { return }
            self?.handleSessionSuspended()
        }
    }

    nonisolated func sessionSuspensionEnded(_ session: NISession) {
        let identity = ObjectIdentifier(session)
        Task { @MainActor [weak self] in
            guard let current = self?.session, ObjectIdentifier(current) == identity else { return }
            self?.handleSessionSuspensionEnded()
        }
    }

    nonisolated func session(
        _ session: NISession,
        didInvalidateWith error: Error
    ) {
        let identity = ObjectIdentifier(session)
        Task { @MainActor [weak self] in
            guard let current = self?.session, ObjectIdentifier(current) == identity else { return }
            self?.handleSessionInvalidated()
        }
    }
}
