import Foundation

struct UWBState: Codable, Equatable, Sendable {
    var distanceMeters: Float?
    var direction: Vector3D?
    var isOccluded: Bool
    var isSupported: Bool

    init(
        distanceMeters: Float? = nil,
        direction: Vector3D? = nil,
        isOccluded: Bool = false,
        isSupported: Bool = true
    ) {
        self.distanceMeters = distanceMeters
        self.direction = direction
        self.isOccluded = isOccluded
        self.isSupported = isSupported
    }

    static let empty = UWBState()
}
