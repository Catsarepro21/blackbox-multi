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

    @ViewBuilder private var seed: some View {
        let run = engine.metaRun
        Canvas { ctx,size in
            paintSeed(ctx,size,run)
        }
        .frame(width:256,height:230)
        HStack(spacing:12) {
            Image(systemName:"house")
            Image(systemName:"clock")
            Image(systemName:"arrow.uturn.backward")
        }.foregroundStyle(tint.opacity(0.8))
            .accessibilityLabel("Leave Orbit for six seconds")
    }

    private func paintSeed(_ ctx: GraphicsContext, _ size: CGSize, _ run: MetaRun) {
        let d = Ink(ctx:ctx,color:tint).at(Double(size.width)/2,Double(size.height)/2)
        let height: Double = run.result == .early ? 34 : (run.result == .waiting ? 0 : 94)
        d.thread(-91,45,0,62,91,45,tint.opacity(0.45))
        if height > 0 {
            let droop: Double = run.result == .late ? 55 : 0
            d.thread(0,48,-12,32-height,14,48-height+droop,nil,3)
            let bud = d.at(14,48-height+droop,droop*0.04)
            bud.thread(0,0,-36,0,-38,-28)
            bud.thread(-38,-28,-8,-30,0,0)
            bud.thread(0,0,30,0,38,-28)
            bud.thread(38,-28,8,-30,0,0)
            if run.result == .complete { bud.light(0,-12,14,.white) }
        }
        d.light(0,48,10)
        if let elapsed = run.elapsedAway {
            let index = min(10,max(0,elapsed))-1
            d.at(0,20,(index-4.5)*0.29).light(0,-94,6,elapsed>10 ? .orange : .white)
        }
        for i in 0..<10 {
            let mark = d.at(0,20,(Double(i)-4.5)*0.29)
            let radius: Double = i >= 4 ? 4 : 2
            let color: Color = i >= 4 ? tint : Color.white.opacity(0.38)
            mark.oval(0,-119,radius,radius,color,i>=4 ? 1 : 0)
            if let elapsed = run.elapsedAway, Double(i+1)<=elapsed {
                mark.oval(0,-106,3,3,run.result == .late ? .orange : .white,1)
            }
        }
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
