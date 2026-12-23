import SwiftUI

struct MetaCanvas: View {
    let engine: PuzzleEngine
    let puzzle: MetaPuzzle
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduced

    var body: some View {
        let round = engine.roundID
        let run = engine.metaRun
        VStack(spacing: 18) {
            switch puzzle {
            case .dispatch:
                ShareLink(item: run.token) {
                    Canvas { ctx, size in
                        let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2,-0.68)
                        for i in -2...2 {
                            let y = Double(i)*9
                            d.thread(-81+abs(y),y*1.6,-34,y,40,0,tint.opacity(0.7),2)
                        }
                        d.light(40,0,17)
                        d.light(40,0,8,.white)
                    }
                    .frame(width:190,height:136)
                    .overlay(alignment:.topTrailing) { Image(systemName:puzzle.glyph) }
                    .contentShape(Rectangle())
                }
                .accessibilityLabel("Share comet")
                .buttonStyle(.plain)
                ZStack {
                    Ellipse().stroke(run.result == .wrong ? Color.orange : tint,style:StrokeStyle(lineWidth:1.5,dash:[6,5]))
                        .frame(width:142,height:70)
                        .rotationEffect(.degrees(-12))
                    PasteButton(payloadType:String.self) { items in
                        guard engine.roundID == round, engine.activePuzzleID == puzzle.id else { return }
                        engine.metaRun.receive(items.first ?? "")
                    }
                    .labelStyle(.iconOnly)
                    .buttonBorderShape(.circle)
                    .tint(tint)
                }
            case .lookingGlass:
                HStack(spacing: 8) {
                    ForEach(run.code,id:\.self) { digit in
                        Text(String(digit)).font(.system(size:46,weight:.ultraLight,design:.rounded))
                            .frame(width:42,height:70)
                            .background(tint.opacity(0.09),in:Capsule())
                    }
                }
                .scaleEffect(x:-1,y:1)
                .accessibilityElement(children:.ignore)
                .accessibilityLabel("Reflected digits " + run.code.map { String($0) }.joined(separator:" "))
                HStack(spacing: 16) {
                    ForEach(0..<4,id:\.self) { i in
                        Circle().fill(i < run.entered ? tint : .white.opacity(0.2)).frame(width:7,height:7)
                    }
                }
                HStack(spacing: 10) {
                    ForEach(MetaRun.keys,id:\.self) { digit in
                        Button {
                            guard engine.roundID == round, engine.activePuzzleID == puzzle.id else { return }
                            engine.metaRun.press(digit)
                        } label: {
                            Text(String(digit)).font(.system(size:24,weight:.light,design:.rounded))
                                .frame(width:48,height:48).background(.white.opacity(0.09),in:Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            case .dormancy:
                Canvas { ctx,size in
                    let d = Ink(ctx:ctx,color:tint).at(size.width/2,size.height/2)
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
                    for i in 0..<10 {
                        let mark = d.at(0,20,(Double(i)-4.5)*0.29)
                        mark.light(0,-119,i >= 4 ? 4 : 2,i >= 4 ? tint : .white.opacity(0.38))
                    }
                }
                .frame(width:256,height:230)
                Image(systemName:"house").foregroundStyle(tint.opacity(0.6))
                    .accessibilityLabel("Leave Orbit for six seconds")
            }
        }
        .foregroundStyle(tint)
        .animation(reduced ? nil : .easeOut(duration:0.22),value:run.entered)
        .sensoryFeedback(.error,trigger:run.result) { _, r in r == .wrong || r == .early || r == .late }
    }
}
