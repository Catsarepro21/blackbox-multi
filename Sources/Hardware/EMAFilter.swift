import Foundation

/// Exponential Moving Average (EMA) low-pass filter for scalar sensor readings.
struct EMAFilter: Sendable {
    let alpha: Float
    private(set) var value: Float?

    init(alpha: Float = 0.25) {
        self.alpha = min(max(alpha, 0), 1)
    }

    @discardableResult
    mutating func update(with sample: Float) -> Float {
        if let previous = value {
            let smoothed = alpha * sample + (1 - alpha) * previous
            value = smoothed
            return smoothed
        } else {
            value = sample
            return sample
        }
    }

    mutating func reset() {
        value = nil
    }
}

/// Exponential Moving Average (EMA) low-pass filter for 3D direction vectors.
struct EMAVector3DFilter: Sendable {
    let alpha: Float
    private var xFilter: EMAFilter
    private var yFilter: EMAFilter
    private var zFilter: EMAFilter
    private(set) var value: Vector3D?

    init(alpha: Float = 0.25) {
        let clampedAlpha = min(max(alpha, 0), 1)
        self.alpha = clampedAlpha
        self.xFilter = EMAFilter(alpha: clampedAlpha)
        self.yFilter = EMAFilter(alpha: clampedAlpha)
        self.zFilter = EMAFilter(alpha: clampedAlpha)
    }

    @discardableResult
    mutating func update(with sample: Vector3D) -> Vector3D {
        let smoothed = Vector3D(
            x: xFilter.update(with: sample.x),
            y: yFilter.update(with: sample.y),
            z: zFilter.update(with: sample.z)
        )
        value = smoothed
        return smoothed
    }

    mutating func reset() {
        xFilter.reset()
        yFilter.reset()
        zFilter.reset()
        value = nil
    }
}
