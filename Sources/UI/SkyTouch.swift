import SwiftUI
import UIKit

enum SkyGeometry {
    static func camera(_ center: CGPoint, viewport: CGSize, from: CGPoint, to: CGPoint,
                       oldZoom: CGFloat, newZoom: CGFloat) -> CGPoint {
        let x = viewport.width / 2, y = viewport.height / 2
        return CGPoint(x: center.x + (from.x - x) / oldZoom - (to.x - x) / newZoom,
                       y: center.y + (from.y - y) / oldZoom - (to.y - y) / newZoom)
    }

    static func nearest(_ point: CGPoint, stars: [CGPoint]) -> Int? {
        var best: Int?
        var radius: CGFloat = 26
        for (index, p) in stars.enumerated() {
            let d = hypot(point.x - p.x, point.y - p.y)
            if d <= radius { best = index; radius = d }
        }
        return best
    }
}

/// One camera owner. Rebase whenever fingers join or leave the gesture.
struct SkyTouch: UIViewRepresentable {
    var start: () -> Void
    var move: (CGPoint, CGPoint, CGFloat) -> Void
    var finish: (CGPoint) -> Void
    var tap: (CGPoint, Int) -> Void

    func makeUIView(context: Context) -> Surface {
        let view = Surface()
        view.isMultipleTouchEnabled = true
        view.actions = self
        return view
    }
    func updateUIView(_ view: Surface, context: Context) { view.actions = self }
    static func dismantleUIView(_ view: Surface, coordinator: ()) { view.actions = nil }

    final class Surface: UIView {
        var actions: SkyTouch?
        private var fingers = Set<UITouch>()
        private var last = CGPoint.zero
        private var span: CGFloat = 0
        private var stamp: TimeInterval = 0
        private var speed = CGPoint.zero
        private var moved = false
        private var multiple = false
        private var cancelled = false

        private func sample() -> (CGPoint, CGFloat) {
            guard fingers.count == 2 else { return (fingers.first?.location(in: self) ?? .zero, 0) }
            let p = fingers.map { $0.location(in: self) }
            return (CGPoint(x: (p[0].x+p[1].x)/2, y: (p[0].y+p[1].y)/2),
                    max(8, hypot(p[0].x-p[1].x, p[0].y-p[1].y)))
        }
        private func rebase(_ time: TimeInterval) {
            (last, span) = sample()
            stamp = time
            speed = .zero
        }
        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            if fingers.isEmpty {
                actions?.start()
                moved = false
                multiple = false
                cancelled = false
            }
            fingers.formUnion(touches)
            if fingers.count >= 2 { multiple = true }
            if fingers.count >= 3 { cancelled = true }
            rebase(event?.timestamp ?? 0)
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard !cancelled, !fingers.isEmpty else { return }
            let (p, distance) = sample()
            let dx = p.x - last.x, dy = p.y - last.y
            if !multiple && !moved && hypot(dx, dy) < 8 { return }
            moved = true
            let time = event?.timestamp ?? stamp
            let dt = max(0.008, time - stamp)
            speed = CGPoint(x: dx / dt, y: dy / dt)
            actions?.move(last, p, span > 0 ? distance / span : 1)
            last = p
            span = distance
            stamp = time
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            let now = event?.timestamp ?? stamp
            fingers.subtract(touches)
            guard fingers.isEmpty else { rebase(now); return }
            if !cancelled, !multiple, !moved, let touch = touches.first {
                let p = touch.location(in: self)
                if hypot(p.x-last.x, p.y-last.y) < 8 {
                    actions?.tap(p, touch.tapCount)
                    return
                }
            }
            actions?.finish(cancelled || multiple || now - stamp > 0.06 ? .zero : speed)
        }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            cancelled = true
            fingers.subtract(touches)
            if fingers.isEmpty { actions?.finish(.zero) }
        }
    }
}
