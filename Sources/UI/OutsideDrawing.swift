import SwiftUI

extension OutsideCanvas {
    func draw(_ d: Ink,_ r: OutsideRun,_ sample: TelemetryPacket) {
        let faint = tint.opacity(0.29)
        let white = Color.white.opacity(0.9)
        let t = r.time
        switch id {
        case "heartbeat":
            let heart = d.at(0,0,0,r.pulse ? 1.1 : 0.87)
            for sign in [-1.0,1] {
                heart.thread(0,-42,sign*55,-108,sign*82,-49,nil,3)
                heart.thread(sign*82,-49,sign*121,4,0,88,nil,3)
            }
            d.light(0,0,r.pulse ? 25 : 7,r.echoing ? .white : tint)
            for j in 0..<min(r.step,7) { d.light(Double(j)*18-45,116,4) }
        case "kite":
            for y in [-67.0,-23] {
                for side in [-1.0,1] {
                    d.thread(side*46,y,side*74,y-21,side*105,y,faint,3)
                }
            }
            let y = 109-r.value*210
            d.thread(0,128,-30,y+48,0,y)
            d.line([-22,y,0,y-29,22,y,0,y+31,-22,y],nil,2,fill:0.36)
            d.light(0,y,6)
        case "keyhole":
            d.oval(0,0,89,89,faint)
            d.box(0,-90,48,14,6)
            let k = d.at(0,0,r.pressed ? -abs(sample.roll) : 0)
            k.line([18,0,95,0,95,13,78,13,78,6],nil,5)
            k.oval(0,0,19,19,white,r.pressed ? 1 : 0.1,3)
            if r.seen { d.light(0,-90,7) }
        case "paper-plane":
            let x: Double = r.step == 1 ? min(-116,-167+(t-r.mark)*80) : Double(finger?.x ?? -49)
            let p = d.at(x,r.step == 1 ? 0 : Double(finger?.y ?? 0))
            p.line([-27,-22,34,0,-27,22,-13,0],nil,2,fill:0.27)
            p.line([-13,0,34,0],white)
            for i in 0...5 { d.light(58+Double(i)*17,0,Double(i)*0.55+1,faint) }
        case "sundial":
            d.rays(12,94,105,nil,3)
            d.light(0,-105,6,white)
            d.oval(0,0,74,74,faint)
            d.at(0,0,r.latched ? r.value : t*0.34).line([0,0,0,-89],nil,4)
            d.light(0,0,13)
        case "blackout":
            d.light(0,0,55)
            d.oval(r.dark ? 16 : 99,-14,55,55,.black,1)
            for i in 0...3 { d.at(0,0,Double(i)*Double.pi/2).line([-99,-71,-99,-99,-71,-99],white) }
        case "incline":
            let angle = r.latched ? min(1.4,max(-0.45,sample.pitch-r.mark)) : 0
            d.line([-107,61,107,61],faint)
            d.line([-107,61,70,-41,108,16],white)
            d.at(-107,61,-angle).line([0,0,204,0],nil,4)
            d.light(70,-41,9)
        case "port":
            let x = finger?.x ?? 0, y = finger?.y ?? 0
            d.thread(85,65,x+77,y+74,x,y,faint,3)
            d.light(x,y,16)
            for i in 1...6 { let j = Double(i); d.light(-j*18,-j*23,4-j/2,white) }
        case "keystone":
            d.line([0,-110,83,0,0,110,-83,0,0,-110],nil,2,fill:0.1)
            d.oval(0,-12,16,16,white)
            d.line([0,4,0,31],white,6)
            d.at(0,0,0,0.76).line([0,-110,83,0,0,110,-83,0,0,-110],faint)
        case "switch-horizon":
            let f = d.at(0,0,-sample.roll)
            f.line([-120,0,120,0],nil,3)
            f.light(29,-20,17)
            d.box(0,0,120,218,20,white,0)
            d.light(r.step == 0 ? -60 : 60,0,6)
        case "pendulum":
            let x = 100*sin(t*2)
            d.line([0,-110,x,42])
            d.light(x,42,17)
            for sign in [-1.0,1] { d.oval(sign*100,42,24,24,r.mark*sign<0 ? white : faint) }
        case "coin-flip":
            for i in 1...2 {
                let x = i == 1 ? -59.0 : 59
                d.oval(x,0,42,42,i == r.choice ? white : tint,i == 1 ? 0.87 : 0.04,3)
                d.oval(x,0,35,35,faint)
                if r.choice == i { d.light(x,63,5) }
            }
        case "gravity-well":
            let y = max(0,finger?.y ?? 0)
            d.at(0,y).light(0,0,37)
            for i in 0...3 { d.oval(0,98+Double(i)*10,103-Double(i)*18,13,faint) }
        case "rudder","flux-sweep","return-path","north-star":
            drawMap(d,r)
        case "solo-stillness":
            let f = d.at(0,65*r.value,-0.6)
            f.line([0,69,0,-72],white)
            for i in 0...13 {
                let y = Double(i)*8-42
                let span = 27*sqrt(max(0,1-pow(y/66,2)))
                f.thread(-span,y-14,0,y+21,span,y-14)
            }
            d.line([-71,136,71,136],faint)
        case "hourglass":
            let f = d.at(0,0,sample.pitch<0 ? .pi : 0)
            f.line([-60,-90,60,-90,-60,90,60,90,-60,-90],nil,2)
            for i in 0..<32 {
                let n = Double(i)
                let y = n<r.value*10 ? 82-floor(n/8)*7 : -82+floor(n/8)*7
                f.light(Double(i%8)*9-32,y,2.5)
            }
        case "switch-twilight":
            d.light(0,r.revealed ? -40 : 6,35)
            d.box(0,62,228,116,0,.black,1)
            d.line([-104,4,104,4],white)
            d.at(0,0,Double(Calendar.current.component(.second,from:Date())) * .pi/30).light(0,-98,4)
        case "umbra":
            d.light(0,0,44)
            d.oval(0,0,58,58,white)
            d.oval(0,0,112*scale,112*scale,.black,1)
            d.oval(0,0,112*scale,112*scale,tint)
            for side in [-1.0,1] {
                d.line([side*100,0,side*71,0,side*81,-9,side*71,0,side*81,9],white)
            }
        case "power-cycle":
            d.oval(0,0,69,69,nil,0,5)
            d.box(0,-70,52,41,1,.black,1)
            d.line([0,-91,0,-14],white,5)
            for i in 0...1 { d.oval(Double(i)*26-13,110,6,6,nil,i < engine.skyMemory.exits ? 1 : 0) }
        case "kinetic-jolt":
            d.box(0,0,226,194,12,faint)
            if ink.count<2 { d.line([-54,24,35,-65,51,-49,-37,40,-62,46,-54,24],nil,2,fill:0.2) }
            for (a,b) in zip(ink,ink.dropFirst()) { d.line([a.x,a.y,b.x,b.y],nil,3) }
        case "covert-ops":
            d.thread(-100,0,0,89,100,0,nil,3)
            if autoCues {
                d.thread(-100,0,0,-89,100,0,nil,3)
                d.light(0,0,21)
            }
        case "seesaw-key":
            let f = finger.map { min(1,max(0,($0.x+110)/220)) } ?? r.value
            let lever = d.at(0,0,(f-Double(sample.batteryLevel))*0.46)
            d.line([-20,36,0,0,20,36],white)
            lever.line([-110,0,110,0],nil,3)
            lever.box(-83,-22,38,24,4,white)
            lever.line([-61,-25,-61,-19],white,3)
            lever.light(f*220-110,-9,10,.orange)
        case "metronome":
            let angle = Date().timeIntervalSince1970.truncatingRemainder(dividingBy:1)*2*Double.pi
            d.rays(12,81,86,faint)
            d.at(0,0,angle).line([0,0,0,-80],nil,2)
            d.light(0,0,angle<0.7 ? 16 : 7)
            for i in 0...2 { d.oval(Double(i-1)*26,115,5,5,nil,i<r.step ? 1 : 0) }
        case "umbilical":
            d.line([-122,0,122,0],faint,5)
            d.line([-15,0,65,0],white,6)
            d.box(-120,0,24,41,5)
            d.light(r.value*244-122,0,sample.isCharging ? 12 : 5)
        case "pinhole":
            d.oval(0,0,93,93,faint)
            d.oval(0,0,15*scale,15*scale,white)
            for i in 0..<8 { d.at(0,0,Double(i)*Double.pi/4).line([15*scale,0,71,-59]) }
            for i in 0..<r.step { d.light(Double(i)*17-36,120,4) }
        case "firefly":
            let p = fly(r)
            let x = p.x+((finger?.x ?? 0)-p.x)*r.value
            let y = p.y+((finger?.y ?? 0)-p.y)*r.value
            d.oval(x-10,y-7,10,6,faint)
            d.oval(x+10,y-7,10,6,faint)
            d.light(x,y,7,.yellow)
            if let f = finger { d.oval(f.x,f.y,22,22,white) }
        case "echo-clap":
            let beat = t.truncatingRemainder(dividingBy:5)
            for i in 0...1 {
                let x = Double(i)*116-58
                let dist = abs(beat-Double(i)-0.7)
                d.oval(x,0,45,45,faint)
                d.light(x,0,dist<0.23 ? 20 : 4)
                if dist>0.3 && dist<2.3 { d.oval(x,0,dist*22,dist*22,white) }
            }
        default: break
        }
    }

    private func drawMap(_ d: Ink,_ r: OutsideRun) {
        let faint = tint.opacity(0.4)
        switch id {
        case "north-star":
            for i in -5...5 { d.light(Double(i)*19,-110,i == 0 ? 6 : 2) }
            d.line([0,85,0,-58,-17,-41,0,-58,17,-41],nil,2)
        case "return-path":
            d.thread(-98,0,0,-140,98,0)
            d.thread(98,0,0,140,-98,0,faint)
            d.line([-75,0,-98,0,-98,23],nil,3)
            d.light(98,0,9); d.light(-98,0,6)
        case "flux-sweep":
            for i in 0...4 {
                let radius = 18+Double(i)*23
                d.oval(0,0,radius,0.64*radius,i == 0 || i == 4 ? tint : faint)
            }
            d.line([-110,0,-10,0,-28,-14,-10,0,-28,14])
        default:
            d.oval(0,0,89,89,faint)
            d.line([-8,4,73,-73,9,-9,-64,64,-8,4],nil,2,fill:0.55)
            d.line([69,69,107,107],nil,6)
            d.line([-36,0,36,0],.white,3)
        }
    }
}
