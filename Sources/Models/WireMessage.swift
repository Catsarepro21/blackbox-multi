import Foundation

enum WireMessage: Codable, Sendable {
    case discoveryToken(Data)
    case telemetry(TelemetryPacket)
    case sync(SyncPacket)
    case selectPuzzle(String?, UUID)
    case readiness(SensorCapability, UUID?)
    case capabilities(Bool)
    case hoverPuzzle(String?)
}
