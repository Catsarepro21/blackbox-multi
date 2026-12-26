import SwiftUI

extension Tableau {
    func bridge() {
        for side in [-1.0,1] {
            let tone = side < 0 ? c : partner
            let lift = side < 0 ? pitch : clamp(b.pitch)
            let base = d.at(side*105,40)
            base.box(0,28,21,66,2,tone,0.28)
            let deck = base.at(0,0,side*lift*1.44)
            deck.line([0,0,-side*102,0],tone,6)
            deck.line([0,-22,-side*98,-22,-side*98,0],tone)
            for n in 0..<4 {
                let x = -side*Double(n)*24
                deck.line([x,0,x,-22,x-side*24,0],tone.opacity(0.6))
            }
            base.light(0,0,6,white)
        }
        d.thread(-124,118,0,97,124,118,dim)
    }

    func scissors() {
        for side in [-1.0,1] {
            let blade = d.at(0,0,side < 0 ? roll*0.86-0.23 : clamp(b.pitch)*0.86+0.23)
            let tone = side < 0 ? c : partner
            blade.oval(0,84,18,27,tone,0.1,4)
            blade.line([0,57,-8,0,0,-116,8,0],tone,2,fill:0.52)
        }
        d.light(0,0,6,white)
    }

    func dock() {
        let port = d.at(0,29,stage == 2 ? 0 : 1-clamp(b.pitch))
        port.line([-82,-54,-82,54,-27,87,27,87,82,54,82,-54],partner,4)
        port.line([-51,-21,-51,38,51,38,51,-21],partner.opacity(0.5),2)
        let ship = d.at(stage == 2 ? 0 : roll*78,stage == 2 ? -40+54*a.gravityZ : -57)
        ship.line([0,41,30,-25,0,-8,-30,-25],c,2,fill:0.44)
        ship.light(0,-15,4)
        port.light(stage == 0 ? -82 : 82,-54,5,partner)
    }

    func telegraph() {
        for x in [-92.0,92] {
            let left = x < 0
            let t = left ? a : b
            let tone = left ? c : partner
            d.line([x,71,x,-72],tone,4)
            d.line([x-26,-52,x+26,-52],tone,4)
            let y = t.isProximityCovered ? 48.0 : 21
            d.line([x-21,48,x+20,y],white,4)
            d.light(x+20,y,4+voice(t)*10,tone)
        }
        d.thread(-92,-52,0,13,92,-52,white)
        let t = time.truncatingRemainder(dividingBy: 1)
        d.light((stage == 2 ? -1 : 1)*(t*184-92),-52+130*t*(1-t),3+near*4)
    }

    func conductor() {
        let angle = stage == 2 ? roll : 0.75-pitch
        let wand = d.at(-51,75,angle)
        wand.line([-5,0,0,-118,5,0],c,1.6,fill:0.7)
        wand.light(0,-118,5,white)
        let amplitude = voice(b)
        let x = -51+118*sin(angle)
        let y = 75-118*cos(angle)
        let end = 50+13*sin(time*2)
        for i in 0..<5 {
            let spread = Double(i-2)*amplitude*18
            let ribbon = partner.opacity(i == 2 ? 0.92 : 0.32)
            d.thread(x,y,44+spread,-102-amplitude*26,97,-2,ribbon)
            d.thread(97,-2,129+spread*0.5,80,end,66,ribbon)
        }
        d.light(end,66,4+amplitude*18,partner)
    }

    func flash() {
        let covered = stage == 0 ? b.isProximityCovered : a.isProximityCovered
        let tone = stage == 0 ? c : partner
        d.box(0,26,169,112,16,tone,0.15)
        d.box(-40,-42,43,19,4,partner,0.26)
        d.oval(0,26,40,40,tone,0.15,4)
        d.oval(0,26,27,27,white,0.22)
        let bulb = d.at(45,-62)
        bulb.rays(9,20,covered ? 61 : 32,covered ? white : dim,2)
        bulb.light(0,0,covered ? 16 : 5,stage == 0 ? partner : c)
    }

    func transducer() {
        let y = 50-Double(b.screenBrightness)*141
        let v = 50-gain*141
        d.line([-119,v-23,-88,v-23,-51,v-50,-51,v+50,-88,v+23,-119,v+23],c,2,fill:0.33)
        for i in 0..<3 {
            let x = Double(i)*13-42
            d.thread(x,v-22,x+16,v,x,v+22,c)
        }
        d.at(83,y).rays(10,28,41,partner,2)
        d.light(83,y,20,partner)
        d.line([6,y,44,y],abs(y-v)<9 ? white : partner.opacity(0.4),2)
    }

    func parallax() {
        for i in [0,1] {
            let t = i == 0 ? a : b
            let col = i == 0 ? c : partner
            let layer = d.at(i == 0 ? -29 : 29,25-min(t.userAccelerationMagnitude,1)*54)
            layer.line([-92,43,-33,-48,0,8,32,-27,89,43],col,1.5,fill:0.1+(t.isProximityCovered ? 1.0 : 0.0)*0.51)
            layer.oval(7,-56,16,16,col,(t.isProximityCovered ? 1.0 : 0.0))
        }
    }

    func darkroom() {
        let lightB = b.isProximityCovered ? 1.0 : 0.0
        let light = stage == 2 ? voice(a) : near
        d.line([-126,-106,126,-106],dim)
        let photo = d.at(0,0,-0.09)
        photo.box(0,0,142,177,2,white,0.12+light*0.62)
        photo.box(0,-11,117,131,2,Color.black,0.92)
        for x in [-44.0,44] { photo.box(x,-95,9,34,2,c,0.78) }
        let ink = partner.opacity(stage == 2 ? 1 : lightB*0.85+0.12)
        photo.line([-57,46,-7,-18,34,19,58,2,58,53,-57,53],ink,1,fill:0.6)
        photo.oval(21,-42,15,15,ink,0.9)
        photo.light(0,71,3+light*7)
    }

    func capacitor() {
        let gap = b.isLowPowerMode ? 16.0 : 49
        for side in [-1.0,1] {
            let tone = side < 0 ? c : partner
            let plate = d.at(side*gap,0)
            plate.box(0,0,11,149,5,tone,0.57)
            plate.line([0,0,side*54,0,side*54,-48],tone,2)
            plate.light(side*54,-48,side < 0 ? (a.isCharging ? 12 : 4) : 4+12*min(b.userAccelerationMagnitude,1),tone)
        }
        if stage > 0 || a.isCharging {
            for i in 0..<17 {
                let f = (time*0.63+Double(i)*0.31).truncatingRemainder(dividingBy:1)
                d.oval((2*f-1)*gap,Double(i*23%124)-62,2,2,white,1)
            }
        }
    }

    func quake() {
        for side in [-1.0,1] {
            let tone = side < 0 ? c : partner
            let force = clamp((side < 0 ? a : b).userAccelerationMagnitude*4)
            for i in 0..<6 {
                let h = Double(i)
                let x = side*47 + force*(h+1)*5*sin(time*16+h)
                let block = d.at(x,75-h*31,force*0.28*cos(time*11+h))
                block.box(0,0,81,27,3,tone,0.08+0.06*h)
                block.line([-33,-6,-19,-6],white.opacity(0.5))
            }
        }
    }

    func umbrellas() {
        for side in [-1.0,1] {
            let t = side < 0 ? a : b
            let ink = side < 0 ? c : partner
            let u = d.at(side*67,side*27,t.gravityZ > 0 ? .pi : 0)
            let w = t.isProximityCovered ? 16.0 : 65
            u.thread(-w,-13,0,-111,w,-13,ink,3)
            for i in 0..<3 {
                let x = -w+Double(i)*2*w/3
                u.thread(x,-13,x+w/3,-34,x+2*w/3,-13,ink,2)
            }
            u.line([0,-67,0,48],ink,2)
            u.thread(0,48,-12,70,-22,48,ink,3)
            u.light(0,-63,4)
        }
    }
}
