import Foundation

struct TelemetryPacket: Codable, Equatable, Sendable {
    // Set only on the temporary solo evaluation sample.
    // A small, level-specific co-op control. Only added after sensor filtering.
    var playControl: Int? = nil
    var localGesture: Bool? = nil
    var inputReady = true
    var settingsStep: Int = 0
    var roundID: UUID? = nil
    var senderID: String
    var timestamp: TimeInterval

    // UWB
    var uwbDistanceMeters: Float?
    var uwbDirection: Vector3D?
    var isUWBOccluded: Bool

    // Motion
    var pitch: Double
    var roll: Double
    var yaw: Double
    var userAccelerationMagnitude: Double
    var gravityZ: Double

    // Magnetometer
    var magneticFieldMicroTesla: Double

    // Barometer
    var relativeAltitudeMeters: Double
    var pressureKPa: Double

    // Microphone
    var micDecibels: Float

    // Proximity
    var isProximityCovered: Bool

    // Battery & Power
    var batteryLevel: Float
    var isCharging: Bool
    var isLowPowerMode: Bool

    // Screen & Volume
    var screenBrightness: Float
    var outputVolume: Float

    // System Events
    var didTakeScreenshot: Bool
    var isScreenCaptured: Bool
    var isLockedOrBackgrounded: Bool

    // Lobby Presence
    var hoveredPuzzleID: String?

    var isFaceDown: Bool {
        gravityZ >= 0.65 || abs(roll) >= 2.3
    }

    init(
        senderID: String = "",
        timestamp: TimeInterval = 0,
        uwbDistanceMeters: Float? = nil,
        uwbDirection: Vector3D? = nil,
        isUWBOccluded: Bool = false,
        pitch: Double = 0,
        roll: Double = 0,
        yaw: Double = 0,
        userAccelerationMagnitude: Double = 0,
        gravityZ: Double = -1.0,
        magneticFieldMicroTesla: Double = 0,
        relativeAltitudeMeters: Double = 0,
        pressureKPa: Double = 101.325,
        micDecibels: Float = -120.0,
        isProximityCovered: Bool = false,
        batteryLevel: Float = 1.0,
        isCharging: Bool = false,
        isLowPowerMode: Bool = false,
        screenBrightness: Float = 0.5,
        outputVolume: Float = 0.5,
        didTakeScreenshot: Bool = false,
        isScreenCaptured: Bool = false,
        isLockedOrBackgrounded: Bool = false,
        hoveredPuzzleID: String? = nil
    ) {
        self.senderID = senderID
        self.timestamp = timestamp
        self.uwbDistanceMeters = uwbDistanceMeters
        self.uwbDirection = uwbDirection
        self.isUWBOccluded = isUWBOccluded
        self.pitch = pitch
        self.roll = roll
        self.yaw = yaw
        self.userAccelerationMagnitude = userAccelerationMagnitude
        self.gravityZ = gravityZ
        self.magneticFieldMicroTesla = magneticFieldMicroTesla
        self.relativeAltitudeMeters = relativeAltitudeMeters
        self.pressureKPa = pressureKPa
        self.micDecibels = micDecibels
        self.isProximityCovered = isProximityCovered
        self.batteryLevel = batteryLevel
        self.isCharging = isCharging
        self.isLowPowerMode = isLowPowerMode
        self.screenBrightness = screenBrightness
        self.outputVolume = outputVolume
        self.didTakeScreenshot = didTakeScreenshot
        self.isScreenCaptured = isScreenCaptured
        self.isLockedOrBackgrounded = isLockedOrBackgrounded
        self.hoveredPuzzleID = hoveredPuzzleID
    }
}

extension TelemetryPacket {
    /// Construct an outbound reading from neutral defaults. Never send stale
    /// measurements from the last star or local-only device state.
    func shared(for required: SensorCapability) -> TelemetryPacket {
        var packet = TelemetryPacket(senderID: senderID, timestamp: timestamp)
        packet.roundID = roundID
        packet.inputReady = inputReady
        if required.contains(.motion) {
            packet.pitch = pitch
            packet.roll = roll
            packet.yaw = yaw
            packet.userAccelerationMagnitude = userAccelerationMagnitude
            packet.gravityZ = gravityZ
        }
        if required.contains(.barometer) { packet.relativeAltitudeMeters = relativeAltitudeMeters }
        if required.contains(.magnetometer) { packet.magneticFieldMicroTesla = magneticFieldMicroTesla }
        if required.contains(.microphone) && inputReady { packet.micDecibels = micDecibels }
        if required.contains(.proximity) { packet.isProximityCovered = isProximityCovered }
        if required.contains(.batteryAndPower) {
            packet.isCharging = isCharging
            packet.isLowPowerMode = isLowPowerMode
        }
        if required.contains(.screenAndVolume) {
            packet.screenBrightness = screenBrightness
            packet.outputVolume = outputVolume
        }
        if required.contains(.systemEvents) { packet.didTakeScreenshot = didTakeScreenshot }
        return packet
    }
}
