import SwiftUI

struct OutsideCanvas: View {
    let engine: PuzzleEngine
    let puzzle: OutsidePuzzle
    let tint: Color
    @State private var answer = ""
    @State private var weekday = 1
    @State private var day = 1
    @State var scale = 1.0
    @State var finger: CGPoint?
    @State var ink = [CGPoint]()
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @AppStorage("orbit.haptics") var haptics = true
    @Environment(\.scenePhase) private var scene
    @Environment(\.accessibilityReduceMotion) private var reduced
    var id: String { puzzle.id }
    var run: OutsideRun { engine.outside }

    var body: some View {
        Group {
            switch id {
            case "shutter","solo-contrast","spectrum": PrintView(engine:engine,id:id)
            case "gravity-well": GravityWell(engine:engine,tint:tint)
            case "breathing-room","lost-property","counterclock","silk-road","split-eclipse","buried-light":
                DiscoveryScenes(engine:engine,id:id,tint:tint)
            case "switch-horizon": ReflectionView(engine:engine)
            case "keyhole": OnboardingView(engine:engine)
            case "fold": LetterView(engine:engine)
            case "switch-hush","whisper-shout","volume-ladder","horizon-spin": keyboard
            case "switch-reserve": carousel
            case "sunprint": calendar
            case "afterimage","silhouette": secret
            case "dimmer-sweep":
                plate
                .onAppear { engine.outside.switchOn = opaque }
                .onChange(of:opaque) { _, new in
                    if !new { engine.outside.switchOn = false }
                    if new && !run.switchOn { engine.outside.done = true }
                }
            default: plate
            }
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
        .sensoryFeedback(.error,trigger:run.wrong) { _, wrong in wrong && haptics }
    }

    private var keyboard: some View {
        VStack(spacing:22) {
            if id == "horizon-spin" {
                Image(systemName:"arrow.uturn.down").rotationEffect(.degrees(90))
                Text("07734").font(.system(size:53,weight:.medium,design:.monospaced)).tracking(3)
            } else if id == "volume-ladder" {
                HStack(alignment:.bottom,spacing:6) {
                    ForEach(0..<7,id:\.self) { i in
                        RoundedRectangle(cornerRadius:3).fill(i < answer.count ? tint : tint.opacity(0.25))
                            .frame(width:18,height:CGFloat(18+i*10))
                    }
                }
                HStack(spacing:6) {
                    ForEach(0..<7,id:\.self) { i in
                        let note = String(Array("CDEFGAB")[i])
                        let typed = answer.count > i ? String(Array(answer)[i]).uppercased() : ""
                        Text(typed.isEmpty ? (i == 0 ? "C" : "·") : typed)
                            .foregroundStyle(typed.isEmpty || typed == note ? tint : Color.orange)
                            .frame(width:18)
                    }
                }.font(.system(.body,design:.monospaced))
            } else if id == "whisper-shout" {
                Text(run.step == 0 ? "orbit" : "ORBIT").font(.system(size:run.step == 0 ? 17 : 39,weight:.thin))
            } else {
                Image(systemName:"speaker.slash").font(.largeTitle)
                Image(systemName:"face.smiling").font(.title3).foregroundStyle(.secondary)
            }
            TextField("…",text:$answer)
                .textFieldStyle(.plain).multilineTextAlignment(.center)
                .autocorrectionDisabled().textInputAutocapitalization(.never)
                .frame(width:186,height:52).background(.white.opacity(0.09),in:Capsule())
                .overlay { if run.wrong { Capsule().stroke(.orange) } }
                .onSubmit { engine.outside.type(answer,in:id); answer = "" }
                .onChange(of:answer) { _, text in
                    if text.count > 12 { answer = String(text.prefix(12)) }
                    if id == "switch-hush" && text == "🔇" { engine.outside.done = true }
                }
        }
    }

    private var carousel: some View {
        let low = engine.visualLocal.isLowPowerMode
        let index = low ? run.shape : Int(run.time*2)%4
        return VStack(spacing:36) {
            Image(systemName:Self.signs[index]).font(.system(size:69,weight:.thin)).frame(height:90)
            Image(systemName:low ? "battery.25" : "battery.100").foregroundStyle(low ? Color.yellow : tint)
            HStack {
                ForEach(0..<4,id:\.self) { i in
                    Button {
                        engine.outside.done = i == run.shape && run.seen && !low
                        engine.outside.wrong = !engine.outside.done
                    } label: { Image(systemName:Self.signs[i]).font(.title).frame(width:50,height:54) }
                }
            }
        }
    }

    private var calendar: some View {
        let days = Calendar.current.shortWeekdaySymbols
        return VStack {
            Button {
                let d = Date()
                let cal = Calendar.current
                engine.outside.done = weekday == cal.component(.weekday,from:d) && day == cal.component(.day,from:d)
                engine.outside.wrong = !engine.outside.done
            } label: { Image(systemName:"sun.max").font(.system(size:70,weight:.thin)).padding() }
            HStack {
                Picker("Weekday",selection:$weekday) {
                    ForEach(1...7,id:\.self) { i in Text(days[i-1]).tag(i) }
                }
                Picker("Day",selection:$day) {
                    ForEach(1...31,id:\.self) { i in Text(String(i)).tag(i) }
                }
            }.pickerStyle(.wheel).frame(width:238,height:154).clipped().environment(\.colorScheme,.dark)
        }
    }

    private static let signs = ["drop","flame","bolt","leaf"]
    private var secret: some View {
        VStack(spacing:36) {
            if id == "afterimage" {
                Image(systemName:run.revealed ? Self.signs[run.shape] : "eye.slash")
                    .font(.system(size:74,weight:.ultraLight)).frame(height:112)
                    .onLongPressGesture(minimumDuration:0.75) {
                        engine.outside.seen = true
                        engine.outside.revealed = true
                    }
            } else {
                Image(systemName:"circle.hexagongrid").font(.system(size:70,weight:.thin))
                    .overlay(alignment:.topTrailing) { Image(systemName:"arrow.up.right").offset(x:18,y:-18) }
            }
            HStack(spacing:6) {
                ForEach(0..<4,id:\.self) { i in
                    Button {
                        let match = id == "afterimage" ? run.seen && i == run.shape : engine.skyMemory.observatory && i+4 == engine.skyMemory.petals
                        engine.outside.done = match
                        engine.outside.wrong = !match
                    } label: {
                        if id == "afterimage" {
                            Image(systemName:Self.signs[i]).font(.title).frame(width:52,height:52)
                        } else { PetalSeal(count:i+4,tint:tint) }
                    }
                }
            }
        }
    }

    private var plate: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let unit = max(0.01,min(size.width,size.height)/320)
            let local: (CGPoint) -> CGPoint = { p in
                CGPoint(x:(p.x-size.width/2)/unit,y:(p.y-size.height/2)/unit)
            }
            let r = run
            let animate = !reduced && scene == .active && !engine.isSolved && OutsideRun.animated.contains(id)
            TimelineView(.animation(minimumInterval:OrbitPerformance.frameInterval(reduceMotion:reduced),paused:!animate)) { _ in
                let sample = engine.visualLocal
                let frame = animate ? r.projected(id,now:ProcessInfo.processInfo.systemUptime,sample:sample) : r
                Canvas { ctx,_ in
                    let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2,0,unit)
                    draw(d,frame,sample)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged { v in
                guard !engine.isSolved else { return }
                let p = local(v.location)
                if finger == nil { start(p) }
                if id == "dimmer-sweep", hypot(p.x,p.y)>25 {
                    engine.outside.value = atan2(p.x,-p.y)
                }
                finger = p
                if id == "kinetic-jolt" {
                    if ink.count < 360 { ink.append(p) }
                    if hypot(v.translation.width,v.translation.height)>48 { engine.outside.latched = true }
                }
            }.onEnded { v in
                guard !engine.isSolved else { return }
                if id == "paper-plane" {
                    let a = local(v.startLocation)
                    let b = local(v.location)
                    let end = local(v.predictedEndLocation)
                    engine.throwPlane(from:a,dx:b.x-a.x,edge:size.width-v.location.x,projected:end.x-a.x)
                } else {
                    finish(local(v.startLocation), local(v.location),v.location,size)
                }
                finger = nil
            })
            .simultaneousGesture(MagnifyGesture().onChanged { v in
                if id == "umbra" || id == "pinhole" { scale = min(3,max(0.1,v.magnification)) }
            }.onEnded { v in
                if id == "umbra" { engine.outside.done = (0.34...0.49).contains(v.magnification) }
                if id == "pinhole" && v.magnification > 1.65 { engine.outside.seen = true }
                scale = 1
            })
            .overlay {
                if id == "pinhole" && scale > 1.65 {
                    Text(String(r.number)).font(.largeTitle).allowsHitTesting(false)
                }
            }
        }
    }

    private func start(_ p: CGPoint) {
        switch id {
        case "heartbeat":
            if !run.echoing {
                engine.outside.pressed = true
                engine.outside.mark = run.time
                engine.outside.wrong = false
            }
        case "paper-plane": engine.outside.pressed = hypot(p.x+49,p.y)<52
        case "firefly":
            let bug = fly(run)
            engine.outside.pressed = hypot(p.x-bug.x,p.y-bug.y)>38
            engine.outside.mark = run.time
        case "solo-stillness":
            engine.outside.latched = true
            engine.outside.mark = run.time
        default: break
        }
    }

    private func finish(_ a: CGPoint,_ b: CGPoint,_ point: CGPoint,_ size: CGSize) {
        let dx = b.x-a.x
        switch id {
        case "heartbeat":
            if run.echoing { engine.outside.step += 1; engine.outside.last = run.time }
            else {
                engine.outside.pressed = false
                engine.outside.pulse = false
                engine.outside.echoing = run.latched
            }
        case "sundial":
            let angle = atan2(b.x,-b.y)
            let hour = Calendar.current.component(.hour,from:Date())%12
            let goal = Double(hour)*Double.pi/6
            engine.outside.value = angle
            engine.outside.latched = true
            engine.outside.done = hypot(b.x,b.y)>68 && cos(angle-goal)>0.97
        case "incline":
            guard hypot(a.x-70,a.y+41) < 52 else { return }
            engine.outside.mark = engine.visualLocal.pitch
            engine.outside.latched = true
        case "port":
            engine.outside.done = hypot(a.x,a.y)<48 && point.x < 76 && point.y < 20 && point.y > -85
        case "pendulum":
            engine.outside.catchLight(a,at:ProcessInfo.processInfo.systemUptime)
        case "coin-flip":
            engine.outside.choice = b.x<0 ? 1 : 2
            engine.outside.step = 0
            engine.outside.latched = false
        case "switch-twilight": engine.outside.done = run.revealed && hypot(b.x,b.y)<70
        case "covert-ops":
            if run.latched {
                engine.outside.done = abs(b.x)<108 && abs(b.y-32)<43
            } else if abs(a.x)<105 && (-80...12).contains(a.y) && b.y>28 {
                engine.outside.latched = true
                engine.markAlignment()
            }
        case "dimmer-sweep":
            engine.outside.done = abs(cos(run.value)) < 0.14 && hypot(dx,b.y-a.y)>25
            if !run.done { engine.outside.value = 0 }
        case "seesaw-key":
            let value = min(1,max(0,(b.x+110)/220))
            engine.outside.value = value
            engine.outside.done = abs(value-Double(engine.visualLocal.batteryLevel))<0.05 && abs(dx)>5
        case "metronome": engine.outside.strike(at:ProcessInfo.processInfo.systemUptime)
        case "pinhole":
            if run.seen && scale == 1 && hypot(b.x,b.y)<48 && hypot(b.x-a.x,b.y-a.y)<12 {
                engine.outside.step = (run.step+1)%(run.number+1)
                engine.outside.done = run.step == run.number
            }
        case "firefly":
            engine.outside.done = run.pressed && run.value >= 1
            engine.outside.pressed = false
            engine.outside.value = 0
        default: break
        }
    }
    func fly(_ r: OutsideRun) -> CGPoint {
        CGPoint(x:94*cos(r.time*1.6),y:74*sin(r.time*2.1))
    }
}


struct PetalSeal: View {
    let count: Int
    let tint: Color
    var body: some View {
        Canvas { ctx,size in
            let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2)
            d.oval(0,0,4,4)
            for i in 0..<count {
                d.at(0,0,Double(i)*2*Double.pi/Double(count)).oval(0,-15,4,4)
            }
        }
        .frame(width:52,height:52)
        .accessibilityLabel("\(count) petals")
    }
}
