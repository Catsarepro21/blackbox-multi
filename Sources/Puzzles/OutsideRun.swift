import SwiftUI

/// Only in-memory breadcrumbs. Visiting a puzzle never awards a solve by itself.
struct SkyMemory {
    var trail = [String]()
    var zoom = 1.0
    var swept = 0
    var followed = false
    var exits = 0
    var seekingSeal = false
    var foundSeal = false
    var observatory = false
    var petals = Int.random(in:4...7)
    var finishedRoute = false

    // A sign carried back to the sky. Its destination changes as the player
    // experiments. Never replace the normal map controls or start a level.
    struct Trace: Equatable {
        let star: String
        let symbol: String
        let returnReady: Bool
    }

    var trace: Trace? {
        guard let last = trail.last else { return nil }
        if last == "keyhole" && seekingSeal && foundSeal {
            return Trace(star:"keystone",symbol:"key.fill",returnReady:true)
        }
        if trail.first == "return-path" && trail.count == 2 && last != "return-path" {
            return Trace(star:"return-path",symbol:"arrow.uturn.backward",returnReady:true)
        }
        guard !finishedRoute else { return nil }
        switch last {
        case "keystone":
            return Trace(star:foundSeal ? last : "keyhole",symbol:"key",returnReady:foundSeal)
        case "rudder":
            return Trace(star:last,symbol:"minus.magnifyingglass",returnReady:zoom<=0.46)
        case "flux-sweep":
            return Trace(star:last,symbol:swept == 0 ? "minus.magnifyingglass" : "plus.magnifyingglass",returnReady:swept == 2)
        case "north-star":
            return Trace(star:last,symbol:"ellipsis",returnReady:followed)
        case "return-path":
            return Trace(star:last,symbol:"arrow.triangle.2.circlepath",returnReady:false)
        case "power-cycle":
            return Trace(star:last,symbol:"power",returnReady:exits>0)
        case "silhouette":
            return Trace(star:last,symbol:"circle.hexagongrid",returnReady:observatory)
        default: return nil
        }
    }

    mutating func visit(_ id: String) -> Bool {
        let goal: Bool
        switch id {
        case "return-path": goal = trail.count == 2 && trail.first == id && trail.last != id
        case "rudder": goal = zoom <= 0.46 && trail.contains(id)
        case "flux-sweep": goal = swept == 2; swept = 0
        case "north-star": goal = followed; followed = false
        case "power-cycle": goal = exits == 2; if goal { exits = 0 }
        default: goal = false
        }
        if id != "power-cycle" { exits = 0 }
        if id != "flux-sweep" { swept = 0 }
        if id != "north-star" { followed = false }
        if id == "silhouette" && trail.last != id {
            observatory = false
            petals = Int.random(in:4...7)
        }
        finishedRoute = goal || (id == "keystone" && foundSeal)
        trail = Array((trail + [id]).suffix(2))
        return goal
    }
    mutating func magnify(_ value: Double) {
        zoom = value
        guard trail.last == "flux-sweep" else { return }
        if value < 0.46 { swept = 1 }
        if value > 1.80 && swept == 1 { swept = 2 }
    }
}

/// Local ephemeral inputs. No clock, photo, file, keypress or history is encoded.
struct OutsideRun {
    var done = false
    var step = 0
    var value = 0.0
    var time = 0.0
    var sampledAt = 0.0
    static let animated: Set<String> = [
        "kite","keyhole","paper-plane","sundial","incline","switch-horizon",
        "pendulum","solo-stillness","hourglass","switch-twilight","metronome","umbilical","firefly","echo-clap"
    ]

    // Only project drawing coordinates. The authoritative rules still consume
    // one real sample per tick, including one-shot camera and microphone events.
    func projected(_ id: String, now: Double, sample: TelemetryPacket) -> OutsideRun {
        guard sampledAt > 0, !done else { return self }
        var copy = self
        let delta = min(0.08, max(0,now-sampledAt))
        copy.time += delta
        switch id {
        case "kite":
            if sample.micDecibels > -36 { copy.value = min(1,value+delta*0.55) }
            else if !Self.kiteWindow.contains(value) { copy.value = max(0,value-delta*0.35) }
        case "firefly": if pressed { copy.value = min(1,value+delta/1.6) }
        case "hourglass": if latched { copy.value += delta }
        case "solo-stillness": if latched { copy.value = min(1,value+delta/8) }
        case "umbilical": if latched { copy.value = (value+delta/6).truncatingRemainder(dividingBy:1) }
        default: break
        }
        return copy
    }
    // The same windows drive the artwork, tactile cues and scoring.
    static let flipWindow = 2.65...4.25
    static let kiteWindow = 0.55...0.85
    static let plugWindow = 0.44...0.77
    static let swingEdge = 0.74
    var swing: Double { sin(time*2) }
    var swingSide: Int { abs(swing) < Self.swingEdge ? 0 : (swing < 0 ? -1 : 1) }
    var echoTime: Double { time.truncatingRemainder(dividingBy:5) }
    func echoOpen(_ index: Int) -> Bool { abs(echoTime-2.7-Double(index)) < 0.42 }

    mutating func catchLight(_ point: CGPoint, at now: Double? = nil) {
        let delta = now.map { min(0.08,max(0,$0-sampledAt)) } ?? 0
        let x = sin((time+delta)*2)
        let side = abs(x) < Self.swingEdge ? 0 : (x < 0 ? -1 : 1)
        guard side != 0, hypot(point.x-Double(side)*100,point.y-42) <= 45 else {
            wrong = true
            return
        }
        wrong = false
        if choice == -side { done = true }
        else { choice = side }
    }

    func aligned(_ id: String) -> Bool {
        switch id {
        case "pendulum": return swingSide != 0 && swingSide != choice
        case "hourglass": return latched && Self.flipWindow.contains(value)
        case "keyhole": return pressed && seen && abs(abs(value)-1.57)<0.5
        case "kite": return Self.kiteWindow.contains(value)
        case "umbilical": return latched && Self.plugWindow.contains(value)
        case "firefly": return pressed && value >= 1
        default: return false
        }
    }

    var mark = 0.0
    var last = -10.0
    var pressed = false
    var latched = false
    var seen = false
    var dark = false
    var revealed = false
    var wrong = false
    var choice = 0
    var startMinute = Calendar.current.component(.minute,from:Date())
    var number = Int.random(in:2...5)
    var shape = Int.random(in:0...3)
    var switchOn = false
    var echoing = false
    var pulse = false
    var closeTapped = false

    mutating func type(_ text: String, in id: String) {
        switch id {
        case "horizon-spin": done = text.uppercased() == "HELLO"
        case "switch-hush": done = text == "🔇"
        case "volume-ladder": done = text.uppercased() == "CDEFGAB"
        case "whisper-shout":
            if step == 0 && text == "orbit" { step = 1; wrong = false; return }
            done = step == 1 && text == "ORBIT"
        default: return
        }
        wrong = !done
    }

    mutating func strike(at now: Double) {
        let gap = now-last
        last = now
        step = (0.82...1.18).contains(gap) ? step+1 : 1
        done = step >= 3
    }

    mutating func advance(_ id: String, _ a: TelemetryPacket, dt: Double, now: Date = Date()) {
        guard !done else { return }
        sampledAt = ProcessInfo.processInfo.systemUptime
        time += dt
        let shake = a.userAccelerationMagnitude
        switch id {
        case "paper-plane":
            if step == 1 && time-mark > 2.8 { step = 0 }
        case "heartbeat":
            if pressed {
                let elapsed = time-mark
                let beat = Int(elapsed/0.55)
                pulse = beat < number && elapsed.truncatingRemainder(dividingBy:0.55) < 0.2
                if beat >= number { latched = true }
            } else if echoing && step > 0 && time-last > 1 {
                done = step == number
                if !done { echoing = false; wrong = true; step = 0; latched = false }
            }
        case "switch-reserve":
            if a.isLowPowerMode { seen = true }
        case "kite":
            let wind = a.micDecibels > -36
            if wind { value = min(1,value+dt*0.55); mark = 0 }
            else {
                if Self.kiteWindow.contains(value) {
                    mark += dt
                    done = mark >= 0.32
                } else { value = max(0,value-dt*0.35) }
            }
        case "keyhole":
            value = a.roll
            if pressed && abs(a.roll) < 0.45 { latched = true }
            if pressed && latched && abs(abs(a.roll)-1.57) < 0.42 { seen = true }
            if !pressed {
                done = seen && abs(abs(a.roll)-1.57) < 0.5
                seen = false; latched = false
            }
        case "blackout": done = dark && a.didTakeScreenshot && !latched; latched = a.didTakeScreenshot
        case "incline":
            if latched {
                value = (a.pitch-mark)/0.524
                done = abs(value-1) < 0.13
            }
        case "switch-horizon":
            if abs(a.roll+1.57) < 0.33 { step = 1 }
            done = step == 1 && abs(a.roll-1.57) < 0.33
        case "coin-flip":
            guard choice != 0 else { return }
            if a.gravityZ > 0.75 { latched = true }
            if latched && a.gravityZ < -0.75 { step += 1; latched = false }
            done = step >= choice
        case "solo-stillness":
            if shake > 0.08 || a.gravityZ > -0.9 { mark = time }
            value = latched ? min(1,(time-mark)/8) : 0
            done = value >= 1
        case "hourglass":
            if a.pitch < -0.95 && !latched { latched = true; mark = time; wrong = false }
            if latched {
                value = time-mark
                if a.pitch > 0.9 {
                    done = Self.flipWindow.contains(value)
                    latched = false; wrong = !done
                }
            }
        case "switch-twilight":
            let minute = Calendar.current.component(.minute,from:now)
            if minute != startMinute { startMinute = minute; last = time }
            revealed = time-last < 10
        case "shutter": seen = seen || a.didTakeScreenshot
        case "kinetic-jolt": done = latched && shake > 0.55
        case "umbilical":
            if a.isCharging && !latched { latched = true; mark = time }
            if latched {
                value = (time-mark).truncatingRemainder(dividingBy:6)/6
                if !a.isCharging { done = Self.plugWindow.contains(value); wrong = !done; latched = false }
            }
        case "firefly":
            if pressed { value = min(1,(time-mark)/1.6) }
        case "echo-clap":
            let beat = time.truncatingRemainder(dividingBy:5)
            if beat < 0.3 { step = 0 }
            let loud = a.micDecibels > -25
            if loud && !latched {
                if echoOpen(0) { step = 1 }
                if step == 1 && echoOpen(1) { done = true }
            }
            latched = loud
        default: break
        }
    }
}
