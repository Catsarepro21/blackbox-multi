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
            d.light(0,0,r.pulse ? 25 : 7,r.echoing || r.latched ? .white : tint)
            if !r.echoing {
                d.oval(0,0,31,31,r.latched ? white : faint)
                if r.pressed && !r.latched {
                    let beat = (t-r.mark).truncatingRemainder(dividingBy:0.55)/0.55
                    d.oval(0,0,13+beat*40,13+beat*40,tint.opacity(1-beat))
                }
            } else {
                d.oval(0,0,18,18,white)
                d.oval(0,0,28,28,faint)
            }
            for j in 0..<min(r.step,7) { d.light(Double(j)*18-45,116,4) }
        case "kite":
            let wind = min(1,max(0,(Double(sample.micDecibels)+65)/40))
            for i in -1...1 {
                let x = Double(i)*14
                d.thread(x,153,x+6,150-wind*15,x,148-wind*30,faint,2)
            }
            let inCloud = r.aligned(id)
            for y in [109-210*OutsideRun.kiteWindow.upperBound,109-210*OutsideRun.kiteWindow.lowerBound] {
                for side in [-1.0,1] {
                    d.thread(side*46,y,side*74,y-21,side*105,y,inCloud ? white : tint,3)
                }
            }
            let y = 109-r.value*210
            d.thread(0,128,-30,y+48,0,y)
            d.line([-22,y,0,y-29,22,y,0,y+31,-22,y],nil,2,fill:0.36)
            d.light(0,y,6,inCloud ? white : tint)
            if inCloud { d.oval(0,-38,38,38,white) }
        case "keyhole":
            d.oval(0,0,89,89,faint)
            d.box(0,-90,48,14,6,r.aligned(id) ? white : tint,r.aligned(id) ? 1 : 0.12)
            d.oval(0,0,30,30,r.pressed ? tint : faint)
            if !r.pressed {
                d.thread(78,-20,74,-70,20,-77,white)
                d.line([31,-84,20,-77,29,-67],white)
            } else if !r.latched {
                d.box(0,119,88,10,4,white)
                d.line([-42,132,42,132],faint)
            }
            let k = d.at(0,0,r.pressed ? -abs(sample.roll) : 0)
            k.line([18,0,95,0,95,13,78,13,78,6],nil,5)
            k.oval(0,0,19,19,white,r.pressed ? 1 : 0.1,3)
            if r.aligned(id) { d.light(0,-90,7,white) }
            if engine.skyMemory.seekingSeal { d.line([0,46,13,62,0,78,-13,62,0,46],.orange,2) }
        case "paper-plane":
            let x: Double = r.step == 1 ? min(-116,-167+(t-r.mark)*80) : Double(finger?.x ?? -49)
            let p = d.at(x,r.step == 1 ? 0 : Double(finger?.y ?? 0))
            p.line([-27,-22,34,0,-27,22,-13,0],nil,2,fill:0.27)
            p.line([-13,0,34,0],white)
            if r.step == 0 {
                for i in 0...5 { d.light(58+Double(i)*17,0,Double(i)*0.55+1,faint) }
                d.line([141,-12,154,0,141,12],white)
            } else {
                d.oval(x,0,36,36,white)
                for i in 0..<10 where Double(i)*0.28 < 2.8-(t-r.mark) {
                    d.oval(-68+Double(i)*17,0,2,2,tint,1)
                }
            }
        case "sundial":
            d.rays(12,94,105,nil,3)
            d.light(0,-105,6,white)
            for i in [3,6,9] { d.at(0,0,Double(i) * .pi/6).oval(0,-100,4,4,white) }
            let minute = Double(Calendar.current.component(.minute,from:Date()))
            d.at(0,0,minute * .pi/30).line([0,0,0,-100],white,1)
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
            if !r.latched { d.oval(70,-41,18,18,white) }
            else { d.light(-107,61,6,white) }
        case "port":
            let x = finger?.x ?? 0, y = finger?.y ?? 0
            d.thread(85,65,x+77,y+74,x,y,faint,3)
            d.light(x,y,16)
            for i in 1...6 { let j = Double(i); d.light(-j*18,-j*23,4-j/2,white) }
        case "keystone":
            d.line([0,-110,83,0,0,110,-83,0,0,-110],nil,2,fill:0.1)
            d.oval(0,-12,16,16,white)
            let ghost = d.at(-28,118,0,0.55)
            ghost.oval(0,0,19,19,.orange)
            ghost.line([18,0,95,0,95,13,78,13,78,6],.orange,5)
            d.line([0,4,0,31],white,6)
            d.at(0,0,0,0.76).line([0,-110,83,0,0,110,-83,0,0,-110],faint)
        case "switch-horizon":
            let f = d.at(0,0,-sample.roll)
            f.line([-120,0,120,0],nil,3)
            f.light(29,-20,17)
            d.box(0,0,120,218,20,white,0)
            d.light(r.step == 0 ? -60 : 60,0,6)
        case "pendulum":
            let x = 100*r.swing
            d.line([0,-110,x,42])
            d.light(0,-110,4)
            for side in [-1,1] {
                let socket = d.at(Double(side)*100,42)
                let caught = r.choice == side
                let open = side == r.swingSide && !caught
                socket.oval(0,0,27,27,open ? white : tint,caught ? 0.32 : 0,open ? 3 : 1.4)
                if caught { socket.light(0,0,8,white) }
                if open { socket.oval(0,0,36,36,faint) }
            }
            d.light(x,42,16,r.aligned(id) ? white : tint)
        case "coin-flip":
            for i in 1...2 {
                let x = i == 1 ? -59.0 : 59
                d.oval(x,0,42,42,i == r.choice ? white : tint,i == 1 ? 0.87 : 0.04,3)
                d.oval(x,0,35,35,faint)
                for j in 0..<i {
                    let offset = (Double(j)-Double(i-1)/2)*19
                    let lit = r.choice == i && j<r.step
                    d.oval(x+offset,63,5,5,r.choice == i ? white : tint,lit ? 1 : 0)
                }
            }
            if r.choice != 0 {
                d.box(0,-94,39,65,7,white)
                d.line([-6,r.latched ? -69 : -119,6,r.latched ? -69 : -119],tint,3)
                d.thread(-30,-101,-62,-79,30,-89)
                d.line([19,-96,30,-89,21,-81])
            }
        case "gravity-well":
            let y = max(0,finger?.y ?? 0)
            for i in 0...3 {
                let depth = 97+Double(i)*10
                d.oval(0,depth,103-Double(i)*18,13,y>=depth ? white : faint)
            }
            d.at(0,y).light(0,0,max(3,37-max(0,y-90)*0.88))
            if y == 0 { d.line([-9,56,0,65,9,56],white) }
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
            let ready = r.aligned(id)
            let late = r.latched && r.value>OutsideRun.flipWindow.upperBound
            let tone: Color = late || r.wrong ? .orange : (ready ? white : tint)
            let f = d.at(0,0,sample.pitch<0 ? .pi : 0)
            f.line([-60,-90,60,-90,-60,90,60,90,-60,-90],tone,2)
            let grains = r.latched ? r.value*32/OutsideRun.flipWindow.lowerBound : 0
            for i in 0..<32 {
                let n = Double(i)
                let y = n<grains ? 82-floor(n/8)*7 : -82+floor(n/8)*7
                f.oval((Double(i%8)-3.5)*9,y,2.5,2.5,tone,1)
            }
            if !r.latched || ready || late {
                f.thread(84,-67,152,0,84,67,tone,2)
                f.line([86,49,84,67,102,63],tone,2)
            } else { f.light(0,0,4) }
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
            d.line([0,-47,0,-14],white,5)
            d.oval(0,-70,16,16,tint)
            d.line([-9,-79,9,-61],tint,2)
            d.line([-9,-61,9,-79],tint,2)
            for i in 0...1 { d.oval(Double(i)*26-13,110,6,6,nil,i < engine.skyMemory.exits ? 1 : 0) }
        case "kinetic-jolt":
            d.box(0,0,226,194,12,faint)
            if r.latched {
                for side in [-1.0,1] {
                    d.line([side*122,-27,side*133,-12,side*122,5,side*133,22],white,3)
                }
            }
            if ink.count<2 { d.line([-54,24,35,-65,51,-49,-37,40,-62,46,-54,24],nil,2,fill:0.2) }
            for (a,b) in zip(ink,ink.dropFirst()) { d.line([a.x,a.y,b.x,b.y],nil,3) }
        case "covert-ops":
            let pull = min(1,max(0,((finger?.y ?? -44)+44)/79))
            let lid = r.latched ? 1 : pull
            d.thread(-100,0,0,89,100,0,nil,3)
            d.thread(-100,0,0,-89+178*lid,100,0,white,3)
            if !r.latched {
                let x = min(48,max(-48,(finger?.x ?? 0)*0.45))
                d.light(x,lid*32,21*(1-lid)+1)
                d.line([-14,-57,14,-57],white,3)
                d.line([-6,-72,0,-66,6,-72],faint,2)
            } else {
                for j in -2...2 {
                    let x = Double(j)*28
                    let y = 44*(1-pow(x/100,2))
                    d.line([x,y,x*1.12,y+13],tint,2)
                }
                d.oval(0,43,19,19,white)
            }
        case "dimmer-sweep":
            let light = abs(cos(r.value))
            d.rays(20,111,112+light*20,tint.opacity(light),2)
            d.oval(0,0,96,96,light<0.14 ? white : tint)
            if light>0.14 { d.light(0,0,light*62) }
            for j in -5...5 {
                let x = Double(j)*16
                let h = sqrt(88*88-x*x)
                d.line([x,-h,x,h],faint,2)
                d.at(0,0,r.value).line([x,-h,x,h],white,1.5)
            }
            d.at(0,0,r.value).light(0,-96,10,white)
            for side in [-1.0,1] { d.oval(side*96,0,14,14,white) }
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
            d.line([-131,21,-131,39,-102,39,-102,21],tint,2)
            d.line([-116,39,-116,82],tint,3)
            d.line([-115,-68,-127,-48,-114,-48,-119,-30,-103,-54,-115,-54,-115,-68],white,2,fill:0.6)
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
            if let f = finger {
                d.oval(f.x,f.y,22,22,r.pressed ? white : .orange)
                if r.pressed { d.oval(f.x,f.y,22+34*(1-r.value),22+34*(1-r.value),tint) }
            } else {
                d.oval(0,0,22,22,faint)
                d.oval(0,0,29,29,faint)
            }
        case "echo-clap":
            for i in 0...1 {
                let x = Double(i)*116-58
                let age = r.echoTime-Double(i)-0.7
                let open = r.echoOpen(i)
                let caught = i<r.step
                d.oval(x,0,45,45,open ? white : faint,caught ? 0.3 : 0,open ? 3 : 1.6)
                d.light(x,0,abs(age)<0.23 ? 20 : (caught ? 11 : 4),caught ? white : tint)
                if age>0 && age<2.43 {
                    let radius = age*22.5
                    d.oval(x,0,radius,radius,open ? white : tint)
                }
            }
            if sample.micDecibels > -25 { d.rays(8,7,15,white,2) }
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
