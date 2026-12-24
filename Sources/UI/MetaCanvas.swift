import SwiftUI

struct MetaCanvas: View {
    let engine: PuzzleEngine
    let puzzle: MetaPuzzle
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        VStack(spacing: 18) {
            switch puzzle {
            case .dispatch: comet
            case .lookingGlass: glass
            case .dormancy: seed
            }
        }
        .foregroundStyle(tint)
        .animation(reduced ? nil : Animation.easeOut(duration:0.22),value:engine.metaRun.entered)
    }

    private var cometArt: some View {
        Canvas { ctx, size in
            paintComet(ctx,size)
        }
        .frame(width:190,height:136)
        .overlay(alignment:.topTrailing) { Image(systemName:"square.and.arrow.up") }
        .contentShape(Rectangle())
    }

    private var sendComet: some View {
        ShareLink(item: engine.metaRun.token) { cometArt }
            .accessibilityLabel("Share comet")
            .buttonStyle(.plain)
    }

    private var receiveComet: some View {
        let round = engine.roundID
        return PasteButton(payloadType: String.self) { items in
            guard engine.roundID == round, engine.activePuzzleID == puzzle.id else { return }
            engine.metaRun.receive(items.first ?? "")
        }
        .labelStyle(.iconOnly)
        .tint(tint)
    }

    @ViewBuilder private var comet: some View {
        sendComet
        ZStack {
            Ellipse().stroke(engine.metaRun.result == .wrong ? Color.orange : tint,style:StrokeStyle(lineWidth:1.5,dash:[6,5]))
                .frame(width:142,height:70)
                .rotationEffect(.degrees(-12))
            receiveComet
        }
    }

    private var reflectedLabel: String {
        let digits: [String] = engine.metaRun.code.map { digit in String(digit) }
        return "Reflected digits " + digits.joined(separator:" ")
    }

    private var reflection: some View {
        HStack(spacing: 8) {
            ForEach(engine.metaRun.code,id: \.self) { (digit: Int) in
                Text(String(digit))
                    .font(Font.system(size:46,weight:.ultraLight,design:.rounded))
                    .frame(width:42,height:70)
                    .background(Capsule().fill(tint.opacity(0.09)))
            }
        }
        .scaleEffect(x:-1,y:1)
        .accessibilityElement(children:.ignore)
        .accessibilityLabel(Text(reflectedLabel))
    }

    private func key(_ digit: Int, round: UUID) -> some View {
        Button {
            guard engine.roundID == round, engine.activePuzzleID == puzzle.id else { return }
            engine.metaRun.press(digit)
        } label: {
            Text(String(digit))
                .font(Font.system(size:24,weight:.light,design:.rounded))
                .frame(width:48,height:48)
                .background(Circle().fill(Color.white.opacity(0.09)))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var glass: some View {
        reflection
        HStack(spacing: 16) {
            ForEach(0..<4,id: \.self) { (i: Int) in
                Circle().fill(i < engine.metaRun.entered ? tint : Color.white.opacity(0.2))
                    .frame(width:7,height:7)
            }
        }
        HStack(spacing: 10) {
            ForEach(MetaRun.keys,id: \.self) { (digit: Int) in
                key(digit,round:engine.roundID)
            }
        }
        .sensoryFeedback(.error,trigger:engine.metaRun.result == MetaRun.Result.wrong) { _, wrong in wrong }
    }

    private var seed: some View {
        let progress = engine.metaRun.growth
        return NightGarden(growth:progress,tint:tint)
            .frame(width:284,height:352)
            .animation(reduced ? nil : .easeOut(duration:0.55),value:progress)
            .accessibilityElement(children:.ignore)
            .accessibilityLabel("A seed that grows when you leave Orbit")
            .accessibilityValue(progress.formatted(.percent))
    }

    private func paintComet(_ ctx: GraphicsContext, _ size: CGSize) {
        let d = Ink(ctx:ctx,color:tint).at(Double(size.width)/2,Double(size.height)/2,-0.68)
        for i in -2...2 {
            let y: Double = Double(i)*9
            d.thread(-81+abs(y),y*1.6,-34,y,40,0,tint.opacity(0.7),2)
        }
        d.light(40,0,17)
        d.light(40,0,8,.white)
    }
}

/// Redraw only while new growth unfurls on return from the background.
private struct NightGarden: View, Animatable {
    var growth: Double
    let tint: Color
    var animatableData: Double {
        get { growth }
        set { growth = newValue }
    }

    var body: some View {
        Canvas { ctx,size in
            let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2)
            let gold = OrbitPalette.solarAmber
            let green = OrbitPalette.auroraMint
            let g = max(0,min(1,growth))
            // A crescent and a reflection mark the ground before the first trip.
            d.oval(78,-105,20,20,gold,0.68,0)
            d.oval(70,-112,20,20,.black,1,0)
            for i in 0..<17 {
                let x = Double((i*97)%217)-108
                let y = -128.0+Double((i*47)%115)
                guard hypot(x-78,y+105)>24 else { continue }
                d.oval(x,y,1.3,1.3,.white,0.3+0.45*g,0)
            }
            d.thread(-111,68,0,84,111,68,green.opacity(0.52))
            d.thread(-64,84,0,92,64,84,green.opacity(0.23))
            for side in [-1.0,1.0] {
                let shell = d.at(side*(6+8*g),70,side*(0.63+0.67*g))
                shell.oval(0,0,6,12,gold,0.3)
                shell.line([0,-7,0,7],gold.opacity(0.65))
            }
            let height = 13+156*g
            let top = d.at(0,74-height)
            d.line([0,74,0,74-height],green,2.6)
            for i in 0..<5 {
                let k = min(1,max(0,g*5-Double(i)))
                guard k > 0 else { continue }
                let side = i.isMultiple(of:2) ? -1.0 : 1.0
                let leaf = d.at(0,54-Double(i)*30,side*k*0.24,k*(1-Double(i)*0.075))
                leaf.thread(0,0,side*56,8,side*57,-32,green,1.8)
                leaf.thread(0,0,side*12,-44,side*57,-32,green,1.8)
                leaf.line([0,0,side*41,-22],green.opacity(0.58))
            }
            let bloom = max(0,(g-0.75)*4)
            if bloom > 0 {
                for i in 0..<8 {
                    let petal = top.at(0,0,Double(i)*Double.pi/4,bloom)
                    petal.oval(0,-19,7,17,gold,0.42)
                }
            }
            top.light(0,0,6+7*bloom,gold)
            if g < 1 {
                // Repeat the phone's home indicator and show a sprout escaping it.
                let home = d.at(0,134)
                home.line([-43,12,43,12],.white.opacity(0.68),4)
                home.line([-11,-8,0,-18,11,-8,11,3,-11,3,-11,-8],.white.opacity(0.8),1.6)
                home.line([-3,3,-3,-4,3,-4,3,3],.white.opacity(0.6))
            }
        }
    }
}
