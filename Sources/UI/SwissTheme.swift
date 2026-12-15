import SwiftUI

/// Adaptive Swiss Drafting Grid design system (Massimo Vignelli / Bauhaus aesthetic).
/// Flat matte pigments, 1pt precision hairlines, sharp 0pt corners, zero glow or drop shadows.
struct SwissTheme: Sendable {
    let colorScheme: ColorScheme

    // MARK: - Adaptive Surfaces & Ink

    var background: Color {
        colorScheme == .dark
            ? Color(red: 0.071, green: 0.071, blue: 0.071) // #121212 Charcoal Print
            : Color(red: 0.957, green: 0.945, blue: 0.918) // #F4F1EA Bone Paper
    }

    var ink: Color {
        colorScheme == .dark
            ? Color(red: 0.937, green: 0.925, blue: 0.902) // #EFECE6
            : Color(red: 0.086, green: 0.086, blue: 0.086) // #161616
    }

    var hairline: Color {
        ink.opacity(0.14)
    }

    var cellBorder: Color {
        ink
    }

    var mutedInk: Color {
        ink.opacity(0.32)
    }

    var hatch: Color {
        ink.opacity(0.12)
    }

    // MARK: - Bauhaus Matte Accents

    static let vermilion = Color(red: 0.851, green: 0.220, blue: 0.118) // #D9381E
    static let cobalt = Color(red: 0.114, green: 0.306, blue: 0.847)    // #1D4ED8
    static let ochre = Color(red: 0.851, green: 0.467, blue: 0.024)     // #D97706
    static let pine = Color(red: 0.082, green: 0.502, blue: 0.239)      // #15803D

    static func accent(for puzzleID: String, fallback: Color) -> Color {
        switch puzzleID {
        case "tether":
            return cobalt
        case "equivalent-exchange", "solo-contrast":
            return ochre
        case "blind-and-loud", "solo-stillness":
            return vermilion
        case "solo-polarity":
            return pine
        default:
            return fallback
        }
    }

    // MARK: - Shared Drafting Primitives

    func drawDraftingGrid(
        context: inout GraphicsContext,
        rect: CGRect,
        step: CGFloat = 24
    ) {
        var grid = Path()
        var x = rect.minX + step
        while x < rect.maxX {
            grid.move(to: CGPoint(x: x, y: rect.minY))
            grid.addLine(to: CGPoint(x: x, y: rect.maxY))
            x += step
        }
        var y = rect.minY + step
        while y < rect.maxY {
            grid.move(to: CGPoint(x: rect.minX, y: y))
            grid.addLine(to: CGPoint(x: rect.maxX, y: y))
            y += step
        }
        context.stroke(grid, with: .color(hairline), style: StrokeStyle(lineWidth: 0.5))
    }

    func drawRegistrationCrosshairs(
        context: inout GraphicsContext,
        rect: CGRect,
        arm: CGFloat = 7
    ) {
        let corners = [
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.minX, y: rect.maxY),
            CGPoint(x: rect.maxX, y: rect.maxY)
        ]
        var marks = Path()
        for pt in corners {
            marks.move(to: CGPoint(x: pt.x - arm, y: pt.y))
            marks.addLine(to: CGPoint(x: pt.x + arm, y: pt.y))
            marks.move(to: CGPoint(x: pt.x, y: pt.y - arm))
            marks.addLine(to: CGPoint(x: pt.x, y: pt.y + arm))
        }
        context.stroke(marks, with: .color(ink), style: StrokeStyle(lineWidth: 1.0))
    }

    func drawDiagonalHatch(
        context: inout GraphicsContext,
        rect: CGRect,
        spacing: CGFloat = 10
    ) {
        context.drawLayer { layer in
            layer.clip(to: Path(rect))
            var hatchPath = Path()
            let totalSpan = rect.width + rect.height
            var offset: CGFloat = -rect.height
            while offset < totalSpan {
                hatchPath.move(to: CGPoint(x: rect.minX + offset, y: rect.maxY))
                hatchPath.addLine(to: CGPoint(x: rect.minX + offset + rect.height, y: rect.minY))
                offset += spacing
            }
            layer.stroke(hatchPath, with: .color(hatch), style: StrokeStyle(lineWidth: 1.0))
        }
    }
}
