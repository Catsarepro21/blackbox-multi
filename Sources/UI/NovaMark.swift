import SwiftUI

/// Miniature line drawings on a five-by-five grid, shared by the sky and puzzle.
enum NovaMark {
    private static let drawings: [String: [[Int]]] = [
        "dispatch": [[11,2,13],[2,17],[10,20,24,14]],
        "looking-glass": [[2,22],[6,10,16],[8,14,18]],
        "dormancy": [[22,12,5,6,12,8,9,12],[20,24]],
        "kite": [[2,9,17,5,2],[2,17,23,24],[5,9]],
        "keyhole": [[2,8,13,18,23,21,16,11,6,2],[11,13]],
        "paper-plane": [[5,4,19,12,16,11,4],[11,12]],
        "negative": [[0,4,24,20,0],[4,20],[6,11,7,6]],
        "spectrum": [[2,24,20,2],[5,13,9],[13,14]],
        "afterimage": [[0,13,20,0],[2,14,22]],
        "rudder": [[2,22],[5,11,13,9],[15,22,19]],
        "return-path": [[10,1,3,14,23,21,15],[10,0],[10,12]],
        "sunprint": [[0,2],[0,10],[24,14],[24,22],[7,13,17,11,7]],
        "hourglass": [[0,4,20,24,0],[16,18]],
        "firefly": [[12,5,0,12,4,9,12,22],[15,19]],
        "exposure": [[2,9,19,22,15,5,2],[5,18],[9,11],[22,8]],
        "fold": [[0,3,9,24,20,0],[3,8,9],[10,24]],
        "lantern": [[1,3],[2,7],[7,10,21,23,14,7],[12,17]],
        "umbra": [[3,6,11,17,19,23,21,15,5,1,3]],
        "breath": [[5,7,3,9,12,10],[15,18,24,22]],
        "ventriloquist": [[10,11,3,23,16,15,10],[9,19]],
        "thunderhead": [[10,6,7,3,9,14,13,22,17,11,10]],
        "ratchet": [[20,15,16,11,12,7,8,3,4],[24,20]],
        "seesaw-key": [[15,9],[21,12,23,21],[5,6]],
        "silhouette": [[2,8,13,17,24,20,17,11,6,2],[2,17]],
        "umbilical": [[1,11,17,13,3],[6,8],[17,22,24]],
        "snowglobe": [[2,9,18,16,5,2],[20,24],[11,13]],
        "pinhole": [[2,14,22,10,2],[7,17]],
        "drawbridge": [[0,20],[4,24],[15,7,19],[20,24]],
        "scissors": [[0,18,24,23,18],[4,16,20,21,16]],
        "dock": [[0,15,19,4],[2,12],[6,12,8]],
        "telegraph": [[0,4],[2,22],[15,19],[10,14]],
        "conductor": [[20,8],[1,6],[9,14],[16,24]],
        "flashbulb": [[2,9,19,22,15,5,2],[3,11,13,21]],
        "transducer": [[0,20],[5,12,15],[4,24],[9,12,19]],
        "parallax": [[0,14,20,0],[4,10,24,4]],
        "darkroom": [[0,4,24,20,0],[10,14],[17,19]],
        "capacitor": [[2,7],[5,9],[15,19],[17,22]],
        "earthquake": [[10,11,2,22,13,14]],
        "umbrellas": [[10,1,8,10],[6,16],[14,23,16,14],[18,8]]
    ]

    static func path(_ id: String, center: CGPoint, radius: CGFloat) -> Path? {
        guard let strokes = drawings[id] else { return nil }
        var result = Path()
        for stroke in strokes {
            for (index, point) in stroke.enumerated() {
                let x = center.x + CGFloat(point % 5 - 2) * radius * 0.44
                let y = center.y + CGFloat(point / 5 - 2) * radius * 0.44
                let p = CGPoint(x: x, y: y)
                if index == 0 { result.move(to: p) } else { result.addLine(to: p) }
            }
        }
        return result
    }
}
