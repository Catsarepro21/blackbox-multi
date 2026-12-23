import SwiftUI

extension Tableau {
    func fold() {
        let w = 78 * clamp(-a.gravityZ)
        let page = d.at(0,0,-0.16)
        page.line([0,-94,-78,-72,-78,94,0,72],dim,1.8,fill:0.2)
        page.line([0,-94,w,-72,w,94,0,72],c,2,fill:0.12+light*0.72)
        page.line([0,-94,0,72],white)
        page.line([w,-72,w*0.66,-42,w,-48],white,1,fill:0.6)
        page.line([-60,22,-42,4,-26,22,-41,38,-60,22],white)
    }

    func lantern() {
        let gap = a.isLowPowerMode ? 0.0 : 27
        d.thread(-26,-85-gap,0,-146-gap,26,-85-gap,white,2)
        d.box(0,-79-gap,76,12,5,c,0.55)
        d.box(0,82,75,12,4,c,0.55)
        for i in [-1.0,1] {
            d.thread(i*30,-70,i*107,0,i*30,74,c,2)
            d.thread(i*11,-70,i*54,0,i*11,74,dim)
        }
        d.light(0,6+sin(time*3)*4,6+light*28,.orange)
        d.line([0,89,0,111],white)
        d.light(0,113,3)
    }

    func umbra() {
        let x = a.isProximityCovered ? 0.0 : 64
        d.light(-16,0,26+light*45)
        d.line([x-16,-35,x+109,-78,x+109,78,x-16,35],dim,0,fill:0.42)
        d.oval(x-16,0,39,39,.black,1)
        d.oval(x-16,0,39,39,white.opacity(0.53))
        for i in -3...3 { d.line([-127,Double(i)*14,-105,Double(i)*14],dim) }
    }

    func breath() {
        let amount = voice(a)
        let swell = stage == 2 ? 1-phase : phase
        let balloon = d.at(0,30-54*swell,0,0.44+amount*0.48+swell*0.28)
        balloon.oval(0,0,73,85,c,0.1+amount*0.6,2.5)
        balloon.thread(-53,-21,-45,-53,-15,-62,white,4)
        balloon.line([0,85,-9,97,9,97],c,2,fill:0.7)
        balloon.thread(0,97,34,115,0,152,dim,2)
        if stage == 1 { d.thread(-64,-73,0,-132,64,-73,white.opacity(0.55),2) }
    }

    func puppet() {
        let open = voice(a)*36
        let y = -gain*41
        d.line([-91,-115,91,-115],white,3)
        for i in [-1.0,1] {
            d.line([i*81,-114,i*50,y-49],dim)
            d.line([i*38,-114,i*35,40+open],dim)
        }
        d.box(0,y-12,112,86,24,c,0.15)
        for i in [-1.0,1] { d.light(i*23,y-16,6) }
        d.box(0,47+open,103,19,7,c,0.52)
        d.line([-26,15+y,26,15+y],white,2)
    }

    func storm() {
        let cloud = d.at(0,-45*pitch)
        for i in -2...2 {
            let x = Double(i)
            cloud.oval(x*36,-31+10*abs(x),35,37,dim,0.6)
        }
        cloud.line([-108,18,108,18],c,3)
        if stage > 0 {
            cloud.line([6,18,-22,66,3,64,-7,112,35,48,14,49,26,18],white,1,fill:0.2+voice(a)*0.8)
        }
        for i in 0..<19 {
            let y = (Double(i)*29+time*57).truncatingRemainder(dividingBy: 89)+28
            let x = Double(i*37%197)-98
            cloud.line([x,y,x-4,y+9],c.opacity(0.35+voice(a)*0.6))
        }
    }

    func ratchet() {
        let angle = gain * 2 * .pi
        let gear = d.at(0,0,angle)
        for i in 0..<16 {
            let tooth = gear.at(0,0,Double(i) * .pi/8)
            tooth.line([-14,-75,-9,-94,13,-94,14,-75],c,1.5,fill:0.25)
        }
        gear.oval(0,0,76,76,c,0.12)
        gear.rays(4,17,71,c,5)
        gear.light(0,-84,6,white)
        gear.oval(0,0,16,16,white,0.1)
        let target = [0.0,2,1,4][min(stage,3)] * .pi/8
        d.at(0,0,target).line([-10,-120,0,-99,10,-120],white,2,fill:0.8)
    }

    func balance() {
        let beam = d.at(0,0,roll*0.76)
        d.line([-25,51,0,0,25,51],c,2,fill:0.2)
        beam.line([-114,0,114,0],white,3)
        beam.oval(-82,-18,17,17,c,0.7)
        let radius = 8+gain*45
        beam.box(79,-radius,radius*2,radius*2,3,c,0.34)
        d.light(0,0,4)
    }

    func silhouette() {
        for i in [0,1] {
            let x = (i == 0 ? light : gain)*142 - 62
            let ink = i == 0 ? c : white
            let figure = d.at(x,0)
            figure.oval(0,-44,31,31,ink,0.24)
            figure.line([-10,-14,-51,69,51,69,10,-14],ink,1.7,fill:0.14)
        }
        d.line([-121,78,121,78],dim)
    }

    func cable() {
        let offset = a.isCharging ? 0.0 : 32
        let top = d.at(0,-offset)
        top.thread(-82,-98,0,-116,0,-39,c,5)
        top.box(0,-20,58,37,8,c,0.3+light*0.6)
        for x in [-13.0,13] { top.line([x,0,x,22],white,5) }
        let base = d.at(0,offset)
        base.box(0,32,65,52,9,c,0.19)
        base.thread(0,58,0,103,97,83,c,5)
        if a.isCharging { base.light(0,32,3+light*12) }
    }

    func globe() {
        d.oval(0,-8,95,95,c,0.08,2)
        d.thread(-73,-41,-59,-74,-24,-83,white,2)
        let fall = stage == 2 ? phase : 0.0
        let shake = clamp(a.userAccelerationMagnitude*4)
        for i in 0..<62 {
            let x = Double(i*57%161)-80
            let r = sqrt(86*86-x*x)
            let seed = Double(i*19%67)/67
            let loose = sin(time*(0.6+shake)+Double(i))*r*0.9
            let y = stage == 0 ? a.gravityZ*r*(0.5+seed*0.45) : loose*(1-fall)+fall*r*(0.55+seed*0.4)
            d.oval(x,y-8,1+seed,1+seed,white,1,0)
        }
        d.line([-48,76,48,76,65,103,-65,103],c,2,fill:0.34)
    }

    func pinhole() {
        let r = a.isLowPowerMode ? 3.0 : 23
        d.box(0,0,182,140,15,c,0.06)
        for i in [1.0,-1] {
            d.line([0,69*i,0,r*i],white,4)
            d.line([-78,52*i,0,0,78,-52*i],dim,2)
        }
        d.light(0,0,r,white)
        d.line([-78,-52,-78,52],c.opacity(0.25+0.75*light),6)
        if stage > 1 { d.line([78,-52,78,52],white,6) }
    }
}
