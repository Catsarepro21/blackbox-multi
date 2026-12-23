import SwiftUI

extension PairCanvas {
    func draw(_ d: Ink,_ s: PuzzleSessionState,_ a: TelemetryPacket,_ b: TelemetryPacket) {
        let x = Double(host ? mine : other)
        let y = Double(host ? other : mine)
        let faint = tint.opacity(0.25)
        let partner = Color.orange
        let i = s.stage
        switch id {
        case "drawbridge":
            for side in [-1.0,1] {
                let pivot = d.at(side*99,0,(x == 1 ? 0.0 : side*1.04))
                pivot.line([0,0,-side*99,0],nil,6)
                d.line([side*99,0,side*99,79],faint,5)
            }
            if host {
                d.at(0,86,x).rays(8,8,30,.white,4)
                d.oval(0,86,40,40,i == 2 ? .white : tint,i == 2 ? 0 : 0.25)
                if i>0 { d.light(-112+min(100,y)*2.24,-17,9,partner) }
            }
            else {
                let ship = d.at(-112+min(100,y)*2.24,-17)
                ship.line([-28,-8,28,-8,15,12,-19,12],partner,2,fill:0.48)
                ship.line([0,-8,0,-48,18,-17,0,-17],partner)
            }
        case "scissors":
            for j in 0..<12 {
                let offset = Double(j)*20-110
                let slope: Double = host ? -1 : 1
                d.line([offset,slope*offset,offset+10,slope*(offset+10)],faint,3)
            }
            let fx: Double = finger.map { Double($0.x) } ?? -80
            let fy: Double = finger.map { Double($0.y) } ?? (host ? 80 : -80)
            let blade = d.at(fx,fy,host ? -0.79 : 0.79)
            for side in [-1.0,1] {
                blade.oval(-25,side*11,11,11)
                blade.line([-14,side*9,38,-side*12],nil,3)
            }
        case "dock":
            d.box(0,0,78,98,14,tint)
            for sign in [-1.0,1] { d.light(sign*39,-49,4) }
            d.line([-145,0,145,0],faint)
            if (i == 0) == host {
                let jetX: Double = finger.map { Double($0.x) } ?? (host ? 0 : -124)
                let jet = d.at(jetX,0)
                jet.line([-24,-17,24,0,-24,17,-13,0],nil,2,fill:0.4)
                jet.light(-12,0,5)
            }
        case "conductor":
            d.at(0,62,x-0.6).line([0,0,0,-157],nil,4)
            d.light(0,62,9)
            d.oval(0,62,34+32*s.phase,34+32*s.phase,partner)
        case "crossfade":
            let n = host ? x : y
            let goal = host ? 8-key.phase : key.phase
            d.oval(0,-28,66,66,faint)
            d.light(0,-28,56)
            d.oval(n*14,-28,56,56,.black,1)
            for j in 1...7 { d.light(Double(j)*30-120,87,j == goal ? 6 : 2,j == goal ? partner : tint) }
            d.oval(n*30-120,87,13,13,.white)
        case "domino":
            for j in 0...4 {
                let tilt = i == 2 || (host && j == 0 && i == 0) ? -1.2 : 0
                d.at(Double(j)*47-105,48,tilt).box(0,-44,18,88,4,j == 4 ? partner : tint,0.3)
            }
        case "sync-pulse":
            let side = host ? -1.0 : 1
            let heart = d.at(0,0,0,0.8+s.phase*0.25)
            heart.thread(0,-47,side*60,-115,side*94,-49,nil,4)
            heart.thread(side*94,-49,side*130,-5,0,89,nil,4)
            if mine == 1 { heart.light(side*50,-8,17) }
            if other == 1 { heart.light(-side*50,-8,12,partner) }
        case "counter-spin":
            let ring = d.at(0,0,Double(mine)*0.06283*(host ? 1 : -1))
            ring.rays(16,79,98,nil,8)
            ring.oval(0,0,74,74)
            ring.light(0,-96,8)
            let side = host ? 1.0 : -1.0
            ring.line([0,-96,side*29,-92,side*21,-103,side*29,-92,side*17,-86],.white,3)
            for j in 0..<12 where Double(j) < Double(mine)*0.12 {
                d.at(0,0,side*Double(j)*Double.pi/6).oval(0,-117,3,3,.white,1)
            }
            d.at(0,0,Double(other)*0.06283).rays(9,26,43,partner,5)
        case "darkroom":
            for j in 0...5 {
                let f = d.at(0,0,Double(j)*Double.pi/3)
                f.line([0,-91,77,-46,0,-y*32],nil,1.7,fill:0.16)
            }
            if host {
                for j in 0...3 {
                    let corner = d.at(0,0,Double(j) * .pi/2)
                    corner.line([-106,-80,-106,-106,-80,-106],y == 1 ? .white : faint,3)
                }
            } else {
                d.oval(0,0,34,34,.white,y == 1 ? 0.8 : 0.1,3)
            }
            if i>0 { d.light(0,0,31,.white) }
        case "power-handoff":
            let plug = host ? a.isCharging : b.isCharging
            let cable = d.at(0,plug ? 0 : 39)
            cable.line([0,110,0,24],nil,5)
            cable.box(0,12,48,25,4,nil,0.4)
            for sign in [-1.0,1] { cable.line([sign*11,0,sign*11,-17],.white,4) }
            d.box(0,-43,74,78,14)
            d.light(0,-44,plug ? 17 : 4,i == 1 ? partner : tint)
        case "duet-echo":
            for j in 0..<3 {
                let radius = Double(j)*31+24
                d.oval(0,0,radius,radius,j*2<i ? tint : faint,j*2<i ? 0.15 : 0)
            }
            d.light(0,0,i%2 == 1 ? 15 : 5,partner)
        case "equilibrium":
            d.box(0,0,268,268,22,tint.opacity(0.6),0.04)
            for side in [-1.0,1] {
                let g = d.at(side*72,side*72)
                g.oval(0,0,22,22,tint)
                g.oval(0,0,29,29,faint)
            }
            d.line([-108,0,108,0],faint)
            if other>0 { d.oval(135-Double(other/100)*3,Double(other%100)*3-135,17,17,partner) }
            if let finger { d.light(finger.x,finger.y,10) }
        case "capacitor":
            for j in 0...3 {
                let offset = Double(j)*46-69
                d.box(offset,0,24,147,9,j%2 == 0 ? tint : partner,0)
                let local = (j%2 == 0) == host
                if i == j {
                    let direction: Double = j<2 ? 1 : -1
                    let arrow = d.at(offset,-102,direction>0 ? 0 : .pi)
                    arrow.line([0,-14,0,12,-9,2,0,12,9,2],local ? .white : partner,2)
                }
                let h = 140*(i>j ? 1.0 : (i == j ? s.phase : 0))
                if h>0 { d.box(offset,70-h/2,18,h,7,nil,0.6) }
            }
        case "earthquake":
            let shake = min(1,(host ? a : b).userAccelerationMagnitude*14)
            for j in -2...2 {
                let y = Double(j)*33
                d.line([-120,y,-15,y-8,0,y+7,114,y-47*shake],nil,3)
            }
            d.light(0,0,4+18*shake)
        case "relay":
            for j in 0...3 {
                let f = d.at(Double(j)*66-99,0,Double(key.arrow(j)-1)*Double.pi/2)
                if (j%2 == 0) == host {
                    f.line([0,22,0,-22,-14,-7,0,-22,14,-7],i == j ? .white : tint,3)
                } else { f.oval(0,0,20,20,i == j ? partner : faint) }
                if i>j { f.light(0,0,5) }
            }
        case "waltz":
            let lead = (i%2 == 0) == host
            let left = Self.beatWindow.lowerBound*240-120
            let right = Self.beatWindow.upperBound*240-120
            let lit = lead && Self.beatWindow.contains(s.phase)
            d.line([-120,0,120,0],faint)
            d.box((left+right)/2,0,right-left,58,28,lit ? .white : (lead ? tint : faint),lit ? 0.25 : 0)
            d.light(s.phase*240-120,0,lead ? 18 : 6,lead ? tint : partner)
            for j in 0...2 {
                let x = Double(j-1)*40
                let mine = (j%2 == 0) == host
                d.oval(x,mine ? -73 : -95,j == i ? 10 : 6,j == i ? 10 : 6,mine ? tint : partner,j<i ? 1 : 0)
            }
        case "flashbulb":
            d.light(0,54,x == 1 ? 30 : 10)
            if i == 2 { d.oval(0,54,45,45,.white) }
            for j in 0...2 {
                let bit = 4 >> j
                let lit = x == 1 && (key.pattern & bit) != 0
                d.box(Double(j-1)*60,-50,34,73,17,lit ? .white : faint,lit ? 1 : 0)
            }
        default: break
        }
    }
}
