import AVFoundation
import CoreMotion
import Foundation
import UIKit

@MainActor
final class SensorHub {
    var onIssue: ((String) -> Void)?
    private(set) var activeCapabilities: SensorCapability = []

    private var referenceCounts: [SensorCapability.RawValue: Int] = [:]

    // CoreMotion
    private let motionManager = CMMotionManager()
    private let altimeter = CMAltimeter()
    private let motionQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "com.blackboxmulti.motion"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    private let barometerQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "com.blackboxmulti.barometer"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()

    // Audio / Microphone
    private var audioEngine: AVAudioEngine?
    private(set) var microphoneReady = false
    private var micStartTask: Task<Void, Never>?
    private var micFilter = EMAFilter(alpha: 0.3)
    private var audioPeak: Float = -120

    // Observers
    private var proximityObserver: NSObjectProtocol?
    private var batteryObservers: [NSObjectProtocol] = []
    private var brightnessObserver: NSObjectProtocol?
    private var volumeObservation: NSKeyValueObservation?
    private var systemEventObservers: [NSObjectProtocol] = []
    private var audioSessionObservers: [NSObjectProtocol] = []
    private var foregroundRefreshObserver: NSObjectProtocol?
    private var screenshotResetTask: Task<Void, Never>?

    // Telemetry state
    private var pitch: Double = 0
    private var roll: Double = 0
    private var yaw: Double = 0
    private var userAccelerationMagnitude: Double = 0
    private var gravityZ: Double = -1.0
    private var magneticFieldMicroTesla: Double = 0
    private var relativeAltitudeMeters: Double = 0
    private var pressureKPa: Double = 101.325
    private var micDecibels: Float = -120.0
    private var isProximityCovered = false
    private var batteryLevel: Float = 1.0
    private var isCharging = false
    private var isLowPowerMode = false
    private var screenBrightness: Float = 0.5
    private var outputVolume: Float = 0.5
    private var didTakeScreenshot = false
    private var isScreenCaptured = false
    private var isLockedOrBackgrounded = false

    lazy var missingHardware: SensorCapability = {
        var missing: SensorCapability = []
        if !motionManager.isDeviceMotionAvailable { missing.insert(.motion) }
        if !motionManager.isMagnetometerAvailable { missing.insert(.magnetometer) }
        if !CMAltimeter.isRelativeAltitudeAvailable() { missing.insert(.barometer) }
        return missing
    }()

    // Sample already-delivered motion for drawing. Do not drain short audio peaks,
    // refresh system settings or send extra packets on each display frame.
    func visualPose(_ sample: TelemetryPacket) -> TelemetryPacket {
        guard activeCapabilities.contains(.motion) else { return sample }
        var pose = sample
        pose.pitch = pitch
        pose.roll = roll
        pose.yaw = yaw
        pose.gravityZ = gravityZ
        pose.userAccelerationMagnitude = userAccelerationMagnitude
        return pose
    }

    func activate(_ capabilities: SensorCapability) {
        for capability in capabilities.individualCapabilities {
            let previous = referenceCounts[capability.rawValue, default: 0]
            referenceCounts[capability.rawValue] = previous + 1

            if previous == 0 {
                activeCapabilities.insert(capability)
                startSensor(for: capability)
            }
        }
    }

    func deactivate(_ capabilities: SensorCapability) {
        for capability in capabilities.individualCapabilities {
            guard let current = referenceCounts[capability.rawValue], current > 0 else { continue }
            let next = current - 1
            if next == 0 {
                referenceCounts.removeValue(forKey: capability.rawValue)
                activeCapabilities.remove(capability)
                stopSensor(for: capability)
            } else {
                referenceCounts[capability.rawValue] = next
            }
        }
    }

    func deactivateAll() {
        let currentCapabilities = activeCapabilities.individualCapabilities
        referenceCounts.removeAll()
        activeCapabilities = []

        for capability in currentCapabilities {
            stopSensor(for: capability)
        }
    }

    func currentTelemetry(
        senderID: String,
        uwb: UWBState,
        hoveredPuzzleID: String?
    ) -> TelemetryPacket {
        if activeCapabilities.contains(.batteryAndPower) {
            refreshBatteryAndPower()
        ensureForegroundRefreshObserver()
        }
        if activeCapabilities.contains(.screenAndVolume) {
            refreshScreenAndVolume()
        ensureForegroundRefreshObserver()
        }
        if activeCapabilities.contains(.systemEvents) {
            isScreenCaptured = currentScreen()?.isCaptured ?? false
        }

        // Keep short transients between evaluation ticks. Never retain audio buffers.
        let sound = max(micDecibels, audioPeak)
        audioPeak = -120
        return TelemetryPacket(
            senderID: senderID,
            timestamp: Date().timeIntervalSince1970,
            uwbDistanceMeters: uwb.distanceMeters,
            uwbDirection: uwb.direction,
            isUWBOccluded: uwb.isOccluded,
            pitch: pitch,
            roll: roll,
            yaw: yaw,
            userAccelerationMagnitude: userAccelerationMagnitude,
            gravityZ: gravityZ,
            magneticFieldMicroTesla: magneticFieldMicroTesla,
            relativeAltitudeMeters: relativeAltitudeMeters,
            pressureKPa: pressureKPa,
            micDecibels: sound,
            isProximityCovered: isProximityCovered,
            batteryLevel: batteryLevel,
            isCharging: isCharging,
            isLowPowerMode: isLowPowerMode,
            screenBrightness: screenBrightness,
            outputVolume: outputVolume,
            didTakeScreenshot: didTakeScreenshot,
            isScreenCaptured: isScreenCaptured,
            isLockedOrBackgrounded: isLockedOrBackgrounded,
            hoveredPuzzleID: hoveredPuzzleID
        )
    }

    // MARK: - Capability Routing

    private func startSensor(for capability: SensorCapability) {
        switch capability {
        case .uwb:
            // Managed by UWBManager.
            break
        case .motion, .magnetometer:
            updateMotionAndMagnetometer()
        case .barometer:
            startBarometer()
        case .microphone:
            startMicrophone()
        case .proximity:
            startProximity()
        case .batteryAndPower:
            startBatteryAndPower()
        case .screenAndVolume:
            startScreenAndVolume()
        case .systemEvents:
            startSystemEvents()
        default:
            break
        }
    }

    private func stopSensor(for capability: SensorCapability) {
        switch capability {
        case .uwb:
            break
        case .motion:
            pitch = 0
            roll = 0
            yaw = 0
            userAccelerationMagnitude = 0
            gravityZ = -1.0
            updateMotionAndMagnetometer()
        case .magnetometer:
            magneticFieldMicroTesla = 0
            updateMotionAndMagnetometer()
        case .barometer:
            stopBarometer()
        case .microphone:
            stopMicrophone()
        case .proximity:
            stopProximity()
        case .batteryAndPower:
            stopBatteryAndPower()
        case .screenAndVolume:
            stopScreenAndVolume()
        case .systemEvents:
            stopSystemEvents()
        default:
            break
        }
    }

    // MARK: - Motion & Magnetometer

    private func updateMotionAndMagnetometer() {
        let wantsMotion = activeCapabilities.contains(.motion)
        let wantsMagnetometer = activeCapabilities.contains(.magnetometer)

        motionManager.stopDeviceMotionUpdates()
        motionManager.stopMagnetometerUpdates()

        guard wantsMotion || wantsMagnetometer else { return }

        let canUseCalibratedMag =
            motionManager.isDeviceMotionAvailable &&
            CMMotionManager.availableAttitudeReferenceFrames().contains(.xMagneticNorthZVertical)

        if wantsMagnetometer && canUseCalibratedMag {
            motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
            motionManager.startDeviceMotionUpdates(
                using: .xMagneticNorthZVertical,
                to: motionQueue
            ) { [weak self] data, _ in
                guard let data else { return }
                let attitude = data.attitude
                let ua = data.userAcceleration
                let gravity = data.gravity
                let mag = data.magneticField

                let pitchVal = attitude.pitch
                let rollVal = attitude.roll
                let yawVal = attitude.yaw
                let accelMag = sqrt(ua.x * ua.x + ua.y * ua.y + ua.z * ua.z)
                let gravityZVal = gravity.z

                let magVal: Double?
                if mag.accuracy != .uncalibrated {
                    let f = mag.field
                    magVal = sqrt(f.x * f.x + f.y * f.y + f.z * f.z)
                } else {
                    magVal = nil
                }

                Task { @MainActor [weak self] in
                    guard let self else { return }
                    if self.activeCapabilities.contains(.motion) {
                        self.pitch = pitchVal
                        self.roll = rollVal
                        self.yaw = yawVal
                        self.userAccelerationMagnitude = accelMag
                        self.gravityZ = gravityZVal
                    }
                    if let magVal, self.activeCapabilities.contains(.magnetometer) {
                        self.magneticFieldMicroTesla = magVal
                    }
                }
            }
        } else {
            if wantsMotion && motionManager.isDeviceMotionAvailable {
                motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
                motionManager.startDeviceMotionUpdates(to: motionQueue) { [weak self] data, _ in
                    guard let data else { return }
                    let attitude = data.attitude
                    let ua = data.userAcceleration
                    let gravity = data.gravity

                    let pitchVal = attitude.pitch
                    let rollVal = attitude.roll
                    let yawVal = attitude.yaw
                    let accelMag = sqrt(ua.x * ua.x + ua.y * ua.y + ua.z * ua.z)
                    let gravityZVal = gravity.z

                    Task { @MainActor [weak self] in
                        guard let self, self.activeCapabilities.contains(.motion) else { return }
                        self.pitch = pitchVal
                        self.roll = rollVal
                        self.yaw = yawVal
                        self.userAccelerationMagnitude = accelMag
                        self.gravityZ = gravityZVal
                    }
                }
            }

            if wantsMagnetometer && motionManager.isMagnetometerAvailable {
                motionManager.magnetometerUpdateInterval = 1.0 / 30.0
                motionManager.startMagnetometerUpdates(to: motionQueue) { [weak self] data, _ in
                    guard let data else { return }
                    let f = data.magneticField
                    let magVal = sqrt(f.x * f.x + f.y * f.y + f.z * f.z)
                    Task { @MainActor [weak self] in
                        guard let self, self.activeCapabilities.contains(.magnetometer) else { return }
                        self.magneticFieldMicroTesla = magVal
                    }
                }
            }
        }
    }

    // MARK: - Barometer

    private func startBarometer() {
        guard CMAltimeter.isRelativeAltitudeAvailable() else {
            onIssue?("This phone can’t measure changes in altitude.")
            return
        }
        altimeter.startRelativeAltitudeUpdates(to: barometerQueue) { [weak self] data, error in
            if error != nil {
                Task { @MainActor [weak self] in
                    guard let self, self.activeCapabilities.contains(.barometer) else { return }
                    self.onIssue?("Altitude unavailable. Check Motion & Fitness access and reopen this star.")
                }
                return
            }
            guard let data else { return }
            let altitude = data.relativeAltitude.doubleValue
            let pressure = data.pressure.doubleValue
            Task { @MainActor [weak self] in
                guard let self, self.activeCapabilities.contains(.barometer) else { return }
                self.relativeAltitudeMeters = altitude
                self.pressureKPa = pressure
            }
        }
    }

    private func stopBarometer() {
        altimeter.stopRelativeAltitudeUpdates()
        relativeAltitudeMeters = 0
        pressureKPa = 101.325
    }

    // MARK: - Microphone

    private func startMicrophone() {
        microphoneReady = false
        audioPeak = -120
        micFilter.reset()
        micDecibels = -120.0

        micStartTask?.cancel()
        micStartTask = Task { @MainActor [weak self] in
            let granted = await AVAudioApplication.requestRecordPermission()
            guard let self, !Task.isCancelled else { return }
            guard self.activeCapabilities.contains(.microphone) else { return }
            guard granted else {
                self.onIssue?("Allow microphone access in Settings, then reopen the level.")
                return
            }
            self.beginAudioCapture()
        }
    }

    private func beginAudioCapture() {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(
                .playAndRecord,
                mode: .measurement,
                options: [.mixWithOthers, .defaultToSpeaker]
            )
            try audioSession.setAllowHapticsAndSystemSoundsDuringRecording(true)
            try audioSession.setActive(true)
        } catch {
            onIssue?("Audio unavailable. Close other audio apps and retry.")
            return
        }

        let engine = AVAudioEngine()
        let inputNode = engine.inputNode
        let format = inputNode.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { onIssue?("No microphone input available."); return }

        Self.installAudioTap(on: inputNode, format: format) { [weak self] decibels in
            Task { @MainActor [weak self] in
                guard let self, self.activeCapabilities.contains(.microphone) else { return }
                self.audioPeak = max(self.audioPeak, decibels)
                self.micDecibels = self.micFilter.update(with: decibels)
                self.microphoneReady = true
            }
        }

        do {
            engine.prepare()
            try engine.start()
            audioEngine = engine
            installAudioRecoveryObservers(for: engine)
        } catch {
            onIssue?("Could not start the microphone.")
            inputNode.removeTap(onBus: 0)
        }
    }

    /// Installs the audio tap from a nonisolated context so the real-time audio callback
    /// never inherits `@MainActor` isolation.
    private nonisolated static func installAudioTap(
        on inputNode: AVAudioInputNode,
        format: AVAudioFormat,
        onDecibels: @escaping @Sendable (Float) -> Void
    ) {
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            guard let channelData = buffer.floatChannelData?[0] else { return }
            let frameLength = Int(buffer.frameLength)
            guard frameLength > 0 else { return }

            var sumSquares: Float = 0
            for index in 0..<frameLength {
                let sample = channelData[index]
                sumSquares += sample * sample
            }
            let rms = sqrt(sumSquares / Float(frameLength))
            let dBFS = 20 * log10(max(rms, 1e-6))
            onDecibels(dBFS)
        }
    }

    private func stopMicrophone() {
        microphoneReady = false
        micStartTask?.cancel()
        micStartTask = nil

        removeAudioRecoveryObservers()
        if let engine = audioEngine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            audioEngine = nil
        }

        if !activeCapabilities.contains(.screenAndVolume) {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }

        audioPeak = -120
        micFilter.reset()
        micDecibels = -120.0
    }

    // MARK: - Proximity

    private func startProximity() {
        UIDevice.current.isProximityMonitoringEnabled = true
        guard UIDevice.current.isProximityMonitoringEnabled else {
            missingHardware.insert(.proximity)
            onIssue?("The proximity sensor is unavailable on this device.")
            return
        }
        isProximityCovered = UIDevice.current.proximityState

        proximityObserver = NotificationCenter.default.addObserver(
            forName: UIDevice.proximityStateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.isProximityCovered = UIDevice.current.proximityState
            }
        }
    }

    private func stopProximity() {
        if let observer = proximityObserver {
            NotificationCenter.default.removeObserver(observer)
            proximityObserver = nil
        }
        UIDevice.current.isProximityMonitoringEnabled = false
        isProximityCovered = false
    }

    // MARK: - Battery & Power

    private func startBatteryAndPower() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        refreshBatteryAndPower()

        let center = NotificationCenter.default
        let names: [Notification.Name] = [
            UIDevice.batteryLevelDidChangeNotification,
            UIDevice.batteryStateDidChangeNotification,
            Notification.Name.NSProcessInfoPowerStateDidChange
        ]

        batteryObservers = names.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.refreshBatteryAndPower()
                }
            }
        }
    }

    private func refreshBatteryAndPower() {
        let device = UIDevice.current
        let level = device.batteryLevel
        batteryLevel = level >= 0 ? level : 1.0
        isCharging = (device.batteryState == .charging || device.batteryState == .full)
        isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    private func stopBatteryAndPower() {
        let center = NotificationCenter.default
        for observer in batteryObservers {
            center.removeObserver(observer)
        }
        batteryObservers.removeAll()
        UIDevice.current.isBatteryMonitoringEnabled = false
        cleanupForegroundRefreshObserverIfIdle()
    }

    // MARK: - Screen & Volume

    private func startScreenAndVolume() {
        let audioSession = AVAudioSession.sharedInstance()
        if !activeCapabilities.contains(.microphone) {
            try? audioSession.setCategory(.ambient, options: [.mixWithOthers])
        }
        try? audioSession.setActive(true)

        refreshScreenAndVolume()

        brightnessObserver = NotificationCenter.default.addObserver(
            forName: UIScreen.brightnessDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.refreshScreenAndVolume()
            }
        }

        volumeObservation = audioSession.observe(\.outputVolume, options: [.new]) { [weak self] session, change in
            let volume = change.newValue ?? session.outputVolume
            Task { @MainActor [weak self] in
                self?.outputVolume = volume
            }
        }
    }

    private func refreshScreenAndVolume() {
        screenBrightness = Float(currentScreen()?.brightness ?? 0.5)
        outputVolume = AVAudioSession.sharedInstance().outputVolume
    }

    private func stopScreenAndVolume() {
        if let observer = brightnessObserver {
            NotificationCenter.default.removeObserver(observer)
            brightnessObserver = nil
        }
        volumeObservation?.invalidate()
        volumeObservation = nil
        if !activeCapabilities.contains(.microphone) {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
        cleanupForegroundRefreshObserverIfIdle()
    }

    // MARK: - System Events

    private func startSystemEvents() {
        isScreenCaptured = currentScreen()?.isCaptured ?? false
        isLockedOrBackgrounded = (UIApplication.shared.applicationState != .active)

        let center = NotificationCenter.default

        let screenshotObs = center.addObserver(
            forName: UIApplication.userDidTakeScreenshotNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.didTakeScreenshot = true
                self.screenshotResetTask?.cancel()
                self.screenshotResetTask = Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .seconds(2))
                    guard !Task.isCancelled else { return }
                    self?.didTakeScreenshot = false
                }
            }
        }

        let capturedObs = center.addObserver(
            forName: UIScreen.capturedDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isScreenCaptured = self.currentScreen()?.isCaptured ?? false
            }
        }

        let resignObs = center.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.isLockedOrBackgrounded = true
            }
        }

        let activeObs = center.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.isLockedOrBackgrounded = false
            }
        }

        systemEventObservers = [screenshotObs, capturedObs, resignObs, activeObs]
        ensureForegroundRefreshObserver()
    }

    private func stopSystemEvents() {
        let center = NotificationCenter.default
        for observer in systemEventObservers {
            center.removeObserver(observer)
        }
        systemEventObservers.removeAll()
        screenshotResetTask?.cancel()
        screenshotResetTask = nil
        didTakeScreenshot = false
        isScreenCaptured = false
        isLockedOrBackgrounded = false
        cleanupForegroundRefreshObserverIfIdle()
    }

    // MARK: - Audio & Foreground Recovery

    private func installAudioRecoveryObservers(for engine: AVAudioEngine) {
        removeAudioRecoveryObservers()
        let center = NotificationCenter.default

        let interruptObs = center.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            let rawType = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let type = rawType.flatMap(AVAudioSession.InterruptionType.init(rawValue:))
            Task { @MainActor [weak self] in
                guard let self, self.activeCapabilities.contains(.microphone) else { return }
                if type == .ended {
                    self.restartMicrophoneCapture()
                }
            }
        }

        let configObs = center.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.activeCapabilities.contains(.microphone) else { return }
                self.restartMicrophoneCapture()
            }
        }

        audioSessionObservers = [interruptObs, configObs]
    }

    private func removeAudioRecoveryObservers() {
        let center = NotificationCenter.default
        for observer in audioSessionObservers {
            center.removeObserver(observer)
        }
        audioSessionObservers.removeAll()
    }

    private func restartMicrophoneCapture() {
        removeAudioRecoveryObservers()
        if let engine = audioEngine {
            engine.inputNode.removeTap(onBus: 0)
            engine.stop()
            audioEngine = nil
        }
        microphoneReady = false
        beginAudioCapture()
    }

    private func ensureForegroundRefreshObserver() {
        guard foregroundRefreshObserver == nil else { return }
        foregroundRefreshObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.activeCapabilities.contains(.screenAndVolume) {
                    self.refreshScreenAndVolume()
                }
                if self.activeCapabilities.contains(.batteryAndPower) {
                    self.refreshBatteryAndPower()
                }
                if self.activeCapabilities.contains(.systemEvents) {
                    self.isScreenCaptured = self.currentScreen()?.isCaptured ?? false
                }
            }
        }
    }

    private func cleanupForegroundRefreshObserverIfIdle() {
        let needsRefresh = activeCapabilities.contains(.screenAndVolume)
            || activeCapabilities.contains(.batteryAndPower)
            || activeCapabilities.contains(.systemEvents)
        if !needsRefresh, let observer = foregroundRefreshObserver {
            NotificationCenter.default.removeObserver(observer)
            foregroundRefreshObserver = nil
        }
    }

    // MARK: - Utilities

    private func currentScreen() -> UIScreen? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })?.screen
            ?? UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first?.screen
    }
}
