import Foundation
import simd

struct Vector3D: Codable, Equatable, Hashable, Sendable {
    var x: Float
    var y: Float
    var z: Float

    init(x: Float = 0, y: Float = 0, z: Float = 0) {
        self.x = x
        self.y = y
        self.z = z
    }

    init(_ simd: simd_float3) {
        self.x = simd.x
        self.y = simd.y
        self.z = simd.z
    }

    var simdValue: simd_float3 {
        simd_float3(x, y, z)
    }
}
