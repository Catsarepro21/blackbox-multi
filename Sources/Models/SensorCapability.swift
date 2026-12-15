import Foundation

struct SensorCapability: OptionSet, Hashable, Codable, Sendable {
    let rawValue: UInt16

    init(rawValue: UInt16) {
        self.rawValue = rawValue
    }

    static let uwb = SensorCapability(rawValue: 1 << 0)
    static let motion = SensorCapability(rawValue: 1 << 1)
    static let magnetometer = SensorCapability(rawValue: 1 << 2)
    static let barometer = SensorCapability(rawValue: 1 << 3)
    static let microphone = SensorCapability(rawValue: 1 << 4)
    static let proximity = SensorCapability(rawValue: 1 << 5)
    static let batteryAndPower = SensorCapability(rawValue: 1 << 6)
    static let screenAndVolume = SensorCapability(rawValue: 1 << 7)
    static let systemEvents = SensorCapability(rawValue: 1 << 8)

    static let all: SensorCapability = [
        .uwb,
        .motion,
        .magnetometer,
        .barometer,
        .microphone,
        .proximity,
        .batteryAndPower,
        .screenAndVolume,
        .systemEvents
    ]

    private static let allFlags: [SensorCapability] = [
        .uwb,
        .motion,
        .magnetometer,
        .barometer,
        .microphone,
        .proximity,
        .batteryAndPower,
        .screenAndVolume,
        .systemEvents
    ]

    var requiresUWB: Bool {
        contains(.uwb)
    }

    var individualCapabilities: [SensorCapability] {
        Self.allFlags.filter { contains($0) }
    }
}
