import SwiftUI

enum FirstLightArt {
    private static let gold = OrbitPalette.solarAmber
    private static let ice = OrbitPalette.celestialCyan
    private static let blue = OrbitPalette.lunarViolet

    static func draw(_ d: Ink, state: FirstLight, time: Double, flight: Double) {
        let pulse = 0.5+0.5*sin(time*3.4)
        switch state.act {
        case .sling,.flight:
            let flying = state.act == .flight
            let reach = state.tension
            let from = 82+68*reach
            let p = flying ? flight : 0
            let y = from+(-91-from)*(1-pow(1-p,2))
            let lit = reach >= FirstLight.releaseThreshold
            moon(d.at(0,-91),cover:0,time:time)
            if !flying {
                let band = lit ? gold : ice
                for sign in [-1.0,1] {
                    let x = 65*sign
                    d.thread(x,70,x*0.45,y-5,0,y,band.opacity(0.75),1.8)
                    d.light(x,70,4,band)
                    d.oval(x,70,9,9,band.opacity(0.55))
                }
                for i in 1...7 {
                    let dot = Double(i)
                    d.oval(0,70-dot*15,1.6,1.6,band.opacity(0.22+reach*0.65),1)
                }
                if !lit {
                    let a = d.at(0,135+pulse*11)
                    a.line([-11,-8,0,2,11,-8],gold,2)
                    a.line([-8,5,0,12,8,5],gold.opacity(0.45),2)
                }
            } else {
                for i in 1...8 {
                    let u = max(0,p-Double(i)*0.028)
                    let y0 = from+(-91-from)*(1-pow(1-u,2))
                    d.oval(0,y0,1.8,3,gold.opacity(1-Double(i)/10),1)
                }
            }
            spark(d.at(0,y),radius:14+4*reach+1.5*pulse)
        case .eclipse:
            let x = state.offset*88
            let orb = d.at(0,-14)
            spark(orb,radius:24)
            moon(orb.at(x,0,0,1.35),cover:abs(state.offset),time:time)
            let phone = d.at(0,128,-0.38*cos(time*2.3))
            phone.box(0,0,23,41,5,ice,0.08)
            phone.line([-4,15,4,15],.white,1.5)
            for sign in [-1.0,1] {
                d.thread(sign*24,103,sign*46,116,sign*42,144,ice.opacity(0.6))
                d.line([sign*36,137,sign*42,144,sign*49,137],ice)
            }
        case .sky,.finished:
            let k = 1-state.collapse*0.68
            let cluster = d.at(0,0,0,k)
            let a = cluster.at(0,-12,0.24)
            a.oval(0,0,135,51,ice.opacity(0.28))
            a.oval(0,0,144,59,ice.opacity(0.12))
            let path = [-92.0,26,-6,-48,94,12]
            cluster.line(path,ice.opacity(0.66),2)
            for i in 0..<3 {
                let star = cluster.at(path[i*2],path[i*2+1])
                star.oval(0,0,21,21,ice,0.10)
                star.light(0,0,8,i == 1 ? gold : ice)
                if i == 1 { spark(star,radius:10) }
            }
            for sign in [-1.0,1] {
                let f = d.at(sign*(67-pulse*12)*k,sign*(112-pulse*14)*k,sign < 0 ? .pi : 0)
                f.oval(0,0,13,13,.white,0.08)
                f.line([0,-23,-12,-41,-13,-30,-12,-41,-1,-38],.white,2)
            }
        }
    }

    private static func spark(_ d: Ink, radius: Double) {
        d.light(0,0,radius*0.84,gold)
        let r = radius*1.8, h = radius*0.46
        d.line([0,-r,h,-h,r,0,h,h,0,r,-h,h,-r,0,-h,-h,0,-r],.white,1,fill:1)
    }

    private static func moon(_ d: Ink, cover: Double, time: Double) {
        let ring = d.at(0,0,-0.32)
        ring.oval(0,0,86,19,blue.opacity(0.46))
        ring.oval(0,0,98,26,ice.opacity(0.22))
        d.oval(0,0,47,47,.black,1)
        d.oval(0,0,47,47,ice.opacity(0.8),0.06,1.4)
        d.thread(-33,-33,3,-63,37,-29,.white,1.5)
        d.thread(-35,-26,-24,-39,-5,-39,ice.opacity(0.4),2)
        ring.thread(-86,0,-3,37,86,0,ice,1.4)
        let orbit = time*0.65
        ring.light(cos(orbit)*98,sin(orbit)*26,3.6,blue)
        for i in 0..<12 {
            let ray = d.at(0,0,Double(i)*Double.pi/6)
            ray.line([0,-53,0,-56-cover*7],gold.opacity(0.42+cover*0.5),1.4)
        }
    }
}
