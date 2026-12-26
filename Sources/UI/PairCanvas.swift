import SwiftUI

struct PairCanvas: View {
    let engine: PuzzleEngine
    let puzzle: OutsidePuzzle
    let tint: Color
    @State private var lastAngle: Double?
    @State private var turn = 0.0
    @State var finger: CGPoint?
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var scene
    var id: String { puzzle.id }
    var host: Bool { engine.localRole == .alpha }
    var key: PairKey { PairKey(engine.roundID) }
    var stage: Int { engine.sessionState.stage }
    var mine: Int { engine.outside.choice }
    var other: Int { min(9999,max(0,engine.remoteTelemetry.playControl ?? 0)) }
    static let tones: [Color] = [.gray,.red,.green,.blue]
    static let icons = ["","moon","sparkle","leaf","drop","flame","snowflake"]
    static let arrows = ["","arrow.up","arrow.right","arrow.down","arrow.left"]
    func choose(_ n: Int) {
        guard !engine.waitingForPeer && !engine.isSolved && engine.activePuzzleID == id else { return }
        engine.outside.choice = n
    }
    var body: some View {
        Group {
            switch id {
            case "twins","transducer","prism-lock","see-saw","parallax","night-watch","crescendo","light-wave","volume-chorus": comparison
            case "flashbulb" where !host: switches
            case "equivalent-exchange": cargo
            case "bookends": pages
            case "mirror": panes
            case "flip-flop": reverse
            default: surface
            }
        }
        .foregroundStyle(tint)
        .buttonStyle(.plain)
        .allowsHitTesting(!engine.waitingForPeer && !engine.isSolved)
    }

    private var pages: some View {
        let letters = host ? ["M","S","L"] : ["F","N","R"]
        let fragment = host ? "·" + String(key.word.dropFirst().prefix(1)) : String(key.word.dropLast().suffix(1)) + "·"
        return VStack(spacing:32) {
            Image(systemName:key.picture).font(.system(size:62,weight:.thin))
            Text(fragment).font(.system(size:52,weight:.light,design:.monospaced))
                .frame(maxWidth:.infinity,alignment:host ? .trailing : .leading).padding(.horizontal,12)
            HStack {
                ForEach(0..<3,id:\.self) { i in
                    let value = host ? i+1 : (i+2)%3+1
                    Button { choose(value) } label: {
                        Text(letters[i]).font(.title).frame(width:54,height:54)
                            .background(Circle().fill(tint.opacity(mine == value ? 0.45 : 0.12)))
                    }
                }
            }
        }
    }

    private var panes: some View {
        VStack(spacing:28) {
            let source = host ? mine : other
            HStack {
                ForEach([100,10,1],id:\.self) { place in
                    let digit = (source/place)%10
                    let icon = ["circle.dotted","arrow.left","circle","arrow.right"][min(3,digit)]
                    Image(systemName:icon).font(.title2).frame(width:52,height:48)
                }
            }
            HStack(spacing:14) {
                ForEach(1...3,id:\.self) { pane in
                    Button {
                        let base = mine >= 100 ? 0 : mine
                        if !String(base).contains(String(pane)) { choose(base*10+pane) }
                    } label: {
                        Capsule().stroke(tint,lineWidth:2).frame(width:52,height:132)
                            .overlay { if mine%10 == pane { Circle().fill(tint).frame(width:17,height:17) } }
                    }
                }
            }
        }
    }

    @ViewBuilder private var reverse: some View {
        if host && stage == 1 {
            HStack {
                ForEach(1...3,id:\.self) { i in
                    Button { choose(i) } label: {
                        Image(systemName:Self.icons[i]).font(.largeTitle).frame(width:68,height:72)
                            .foregroundStyle(i == mine ? Color.white : tint)
                    }
                }
            }
        } else if !host && stage == 1 && engine.visualAlpha.gravityZ > 0.7 {
            Image(systemName:Self.icons[key.colors]).font(.system(size:86,weight:.thin))
        } else {
            Image(systemName:"iphone").font(.system(size:96,weight:.thin))
                .rotation3DEffect(.degrees(stage == 2 ? 0 : 53),axis:(x:0,y:1,z:0))
        }
    }

    private func countRow(_ n: Int) -> some View {
        HStack(spacing:9) {
            ForEach(0..<n,id:\.self) { _ in Circle().fill(OrbitPalette.solarAmber).frame(width:12,height:12) }
        }
    }
    private func numbers(_ n: Int) -> some View {
        LazyVGrid(columns:Array(repeating:GridItem(.fixed(49)),count:min(4,n)),spacing:12) {
            ForEach(1...n,id:\.self) { i in
                Button { choose(i) } label: {
                    Text(String(i)).font(.title2).frame(width:48,height:48)
                        .background(Circle().fill(tint.opacity(i == mine ? 0.48 : 0.09)))
                }
            }
        }.frame(maxWidth:260)
    }
    @ViewBuilder private var comparison: some View {
        VStack(spacing:32) {
            switch id {
            case "twins":
                ForEach(key.symbols(host),id:\.self) { i in
                    Button { choose(i) } label: {
                        Image(systemName:Self.icons[i]).font(.system(size:40,weight:.thin))
                            .frame(width:72,height:62).foregroundStyle(i == mine ? Color.white : tint)
                    }
                }
            case "see-saw":
                countRow(host ? 3 : key.total-3)
                Image(systemName:"scalemass").font(.largeTitle).rotationEffect(.degrees(Double(mine-other)*5))
                numbers(5)
            case "transducer":
                if host { countRow(key.second) }
                else {
                    HStack { ForEach([4,2,1],id:\.self) { bit in
                        Capsule().fill(tint.opacity(bit & key.first == 0 ? 0.14 : 1)).frame(width:24,height:43)
                    } }
                }
                numbers(7)
            case "prism-lock":
                let secondary = Self.tones[key.colors]
                let mix = Self.tones[1+(key.colors+(host ? 0 : 1))%3]
                ZStack {
                    Circle().fill(secondary).offset(x:-17)
                    Circle().fill(mix).blendMode(.plusLighter).offset(x:17)
                }.frame(width:116,height:116).drawingGroup()
                HStack(spacing:18) {
                    ForEach(1...3,id:\.self) { i in
                        Button { choose(i) } label: {
                            Circle().fill(Self.tones[i]).frame(width:48,height:48)
                                .overlay { if mine == i { Circle().stroke(.white,lineWidth:2) } }
                        }
                    }
                }
            case "light-wave":
                let goal = host ? 1+key.colors%3 : key.colors
                Image(systemName:"star.fill").foregroundStyle(Self.tones[goal])
                Image(systemName:"lightbulb.fill").font(.system(size:88))
                    .foregroundStyle(Self.tones[other%4])
                Button { choose(1+mine%3) } label: {
                    Image(systemName:"arrow.triangle.2.circlepath").font(.title).frame(width:60,height:60)
                }
            case "volume-chorus":
                let bars = host ? key.phase : Int(engine.visualLocal.outputVolume*8+0.5)
                Image(systemName:stage == 0 ? "speaker.slash" : "speaker.wave.2").font(.largeTitle)
                HStack(alignment:.bottom,spacing:7) {
                    ForEach(1...8,id:\.self) { i in
                        Capsule().fill(tint.opacity(i <= bars ? 1 : 0.14)).frame(width:16,height:CGFloat(i*13))
                    }
                }
            case "crescendo":
                HStack(alignment:.bottom) {
                    ForEach(1...4,id:\.self) { i in
                        Button { if (stage%2 == 0) == host && i == stage+1 { choose(i) } } label: {
                            Capsule().fill(tint.opacity(i<=stage ? 1 : (i%2 == 1) == host ? 0.5 : 0.11))
                                .frame(width:44,height:CGFloat(48*i))
                        }
                    }
                }
            default: grid
            }
        }
    }

    private var grid: some View {
        LazyVGrid(columns:Array(repeating:GridItem(.fixed(61)),count:3),spacing:12) {
            ForEach(1...9,id:\.self) { i in
                let moon = id == "night-watch"
                let visible = moon && !host && engine.visualAlpha.isProximityCovered && i == key.empty
                let lit = !moon && i != key.empty && (i%2 == 0) == host
                Button { if !moon || !host { choose(i) } } label: {
                    ZStack {
                        if moon {
                            Circle().stroke(tint.opacity(0.38))
                            if visible { Image(systemName:"moon.fill").font(.title) }
                            if host && i == 2 { Image(systemName:"hand.raised").font(.title2) }
                        } else {
                            RoundedRectangle(cornerRadius:12).fill(tint.opacity(lit ? 0.85 : 0.09))
                        }
                        if i == mine { Circle().stroke(Color.white,lineWidth:2).padding(5) }
                    }.frame(width:56,height:56)
                }
            }
        }.frame(width:230)
    }
    private var switches: some View {
        HStack(spacing:18) {
            ForEach([4,2,1],id:\.self) { bit in
                Button { choose(mine ^ bit) } label: {
                    Capsule().fill(tint.opacity(mine & bit == 0 ? 0.15 : 1)).frame(width:48,height:96)
                }
            }
        }
    }
    private var cargo: some View {
        let seeds = min(6,max(0,(host ? 5 : 1)+other-mine))
        return VStack(spacing:32) {
            countRow(seeds)
            Button { if seeds > 0 && mine < 9999 { choose(mine+1) } } label: {
                Image(systemName:host ? "arrow.right" : "arrow.left").font(.system(size:46,weight:.thin)).padding()
            }
        }
    }

    private var surface: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let unit = max(0.01,min(size.width,size.height)/320)
            let point: (CGPoint)->CGPoint = { p in
                CGPoint(x:(p.x-size.width/2)/unit,y:(p.y-size.height/2)/unit)
            }
            let state = engine.sessionState
            let now = ProcessInfo.processInfo.systemUptime
            let ticking = id == "waltz" && !reduced && scene == .active && !engine.isSolved
            TimelineView(.animation(minimumInterval:OrbitPerformance.frameInterval(reduceMotion:reduced),paused:!ticking)) { _ in
                let a = engine.visualAlpha
                let b = engine.visualBeta
                let tick = ticking ? min(0.08,ProcessInfo.processInfo.systemUptime-now) : 0
                Canvas { ctx,_ in
                    let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2,0,unit)
                    var frame = state
                    if ticking {
                        let next = min(1,state.phase+tick/1.65)
                        if Self.beatWindow.contains(next) == Self.beatWindow.contains(state.phase) {
                            frame.phase = next
                        }
                    }
                    draw(d,frame,a,b)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance:0).onChanged { v in
                let p = point(v.location)
                move(p)
                finger = p
            }.onEnded { v in
                end(point(v.startLocation),point(v.location))
                finger = nil
                lastAngle = nil
            })
        }
    }

    static let beatWindow = 0.30...0.86

    private func move(_ p: CGPoint) {
        switch id {
        case "drawbridge":
            if host { choose(1) }
            else if stage == 1 && (mine > 0 || p.x < -78) { choose(min(100,max(1,Int((p.x+112)/2.24)))) }
        case "crossfade": choose(min(7,max(1,Int(((p.x+120)/30).rounded()))))
        case "capacitor","sync-pulse": choose(1)
        case "conductor","flashbulb": if host { choose(1) }
        case "darkroom": if !host { choose(1) }
        case "equilibrium":
            let x = min(89,max(1,Int((p.x+135)/3)))
            let y = min(89,max(1,Int((p.y+135)/3)))
            choose(100*x+y)
        case "counter-spin":
            guard hypot(p.x,p.y)>46 else { lastAngle = nil; return }
            let angle = Double(atan2(p.y,p.x))
            if let lastAngle {
                let diff = angle-lastAngle
                let delta = atan2(sin(diff),cos(diff))
                if abs(delta)<0.8 { turn = min(2 * .pi,max(0,turn+delta*(host ? 1 : -1))) }
                choose(Int(turn*100/(2 * .pi)))
            }
            lastAngle = angle
        case "waltz":
            if finger == nil && (stage%2 == 0) == host && Self.beatWindow.contains(engine.sessionState.phase) { choose(stage+1) }
        default: break
        }
    }
    private func end(_ a: CGPoint,_ b: CGPoint) {
        let x = b.x-a.x, y = b.y-a.y
        switch id {
        case "scissors": if x>106 && abs(y)>106 { choose(y<0 ? 1 : 2) }
        case "dock":
            if host && x>114 && b.x>115 { choose(1) }
            if !host && stage == 1 && a.x < -100 && abs(b.x)<54 { choose(1) }
        case "drawbridge": if host { choose(0) }
        case "conductor","capacitor","sync-pulse","flashbulb","darkroom","equilibrium": choose(0)
        case "domino": if !host && stage == 2 { choose(1) }
        case "duet-echo": if !host && stage%2 == 1 { choose(stage) }
        case "relay":
            guard (stage%2 == 1) == host && hypot(x,y)>62 else { return }
            let way = abs(x)>abs(y) ? (x>0 ? 2 : 4) : (y>0 ? 3 : 1)
            choose(stage*10+way)
        case "waltz": break
        default: break
        }
    }
}
