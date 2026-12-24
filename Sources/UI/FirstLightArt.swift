import SwiftUI

enum FirstLightArt {
    private static let amber = OrbitPalette.solarAmber
    private static let ice = OrbitPalette.celestialCyan

    static func draw(_ d: Ink, lock: FirstLight, position: Double, time: Double,
                     bump: Double, nudge: Bool, seal: Bool) {
        let pivot = d.at(0,-28)
        let drift = sin(time*2.4)
        let radius = 108.0
        let sweep = FirstLight.limit
        let angle = -position*sweep+bump

        // The two halves of the shackle lift when the corresponding bolt opens.
        let frame = pivot.at(0,0)
        for sign in [-1.0,1.0] {
            let active = sign < 0 ? lock.left : lock.right
            let best = sign < 0 ? lock.bestLeft : lock.bestRight
            let near = max(0,sign*position)
            let rim = active ? amber : ice
            let open = active ? 14.0 : 0.0
            let bolt = frame.at(sign*open,-open)
            bolt.line([sign*43,-25,sign*43,-64],rim,3)
            bolt.thread(sign*43,-64,sign*43,-108,0,-108,rim,3)
            bolt.line([sign*34,-31,sign*34,-62],rim.opacity(0.28))
            bolt.thread(sign*34,-62,sign*34,-98,0,-98,rim.opacity(0.28))
            frame.line([sign*29,-25,sign*57,-25,sign*57,25,sign*29,25],rim.opacity(0.7),1.5,fill:0.08)
            frame.light(sign*43,0,active ? 5 : 2,active ? amber : ice)
            var arc = Path()
            let start = Double.pi/2
            arc.addArc(center:.zero,radius:radius,startAngle:.radians(start),
                       endAngle:.radians(start-sign*sweep),clockwise:sign>0)
            pivot.paint(arc,rim.opacity(0.27),0,1.3)
            for i in 1...11 {
                let portion = Double(i)/12
                let tooth = pivot.at(0,0,-sign*portion*sweep)
                let lit = best >= portion
                let h = i.isMultiple(of:4) ? 9.0 : 3.0
                tooth.line([0,radius+7,0,radius+7+h],lit ? amber : ice.opacity(0.32),lit ? 2.2 : 1.1)
            }
            let end = pivot.at(0,0,-sign*sweep).at(0,radius)
            end.oval(0,0,18,18,rim,active ? 0.24 : 0.04,1.7)
            end.oval(0,0,23+drift*2,23+drift*2,rim.opacity(active ? 0.22 : 0.16+near*0.64))
            if active { end.light(0,0,8,amber) }
            else { end.oval(0,0,6,6,ice,0.14+near*0.7) }
        }

        let key = pivot.at(0,0,angle)
        key.line([0,20,0,106],.white,4)
        key.line([2,76,13,76,13,84,9,84,9,94,1,94],amber,2,fill:0.42)
        key.light(0,radius,10,amber)
        pivot.oval(0,0,29,29,.black,1)
        pivot.oval(0,0,29,29,ice,0.1,1.75)
        if lock.complete || seal {
            pivot.line([0,-17,13,0,0,17,-13,0,0,-17],amber,2,fill:0.36)
            pivot.light(0,0,6,.white)
        } else {
            pivot.oval(0,-5,7,7,amber,1)
            pivot.line([0,1,0,12],amber,5)
        }

        // The cue is tied to stalled interaction and disappears with motion.
        if nudge && !lock.complete {
            let orient = lock.left ? 0.44 : (lock.right ? -0.44 : drift*0.37)
            let phone = d.at(0,150,orient)
            phone.box(0,0,20,37,5,.white,0.05)
            phone.line([-3,13,3,13],.white,1.5)
            if !lock.left { d.thread(-19,136,-36,147,-30,165,ice) }
            if !lock.right { d.thread(19,136,36,147,30,165,ice) }
        }
    }
}
