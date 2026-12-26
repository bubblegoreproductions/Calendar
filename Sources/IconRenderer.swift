import AppKit
import CoreText

/// Draws the Dock icon: a black rounded tile with a bold white number.
enum IconRenderer {
    // Apple's icon grid: an 824-point tile centred on a 1024-point canvas.
    private static let canvas: CGFloat = 1024
    private static let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    private static let cornerRadius: CGFloat = 186

    /// Pass `nil` for the undated icon that shows while the app is not running.
    static func bitmap(day: Int?, pixels: Int = 1024) -> NSBitmapImageRep {
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: rep)!
        let cg = context.cgContext
        cg.scaleBy(x: CGFloat(pixels) / canvas, y: CGFloat(pixels) / canvas)

        cg.addPath(CGPath(roundedRect: tile, cornerWidth: cornerRadius,
                          cornerHeight: cornerRadius, transform: nil))
        cg.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        cg.fillPath()

        // A faint edge keeps the tile visible on a dark Dock.
        let edge = tile.insetBy(dx: 4, dy: 4)
        cg.addPath(CGPath(roundedRect: edge, cornerWidth: cornerRadius - 4,
                          cornerHeight: cornerRadius - 4, transform: nil))
        cg.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
        cg.setLineWidth(8)
        cg.strokePath()

        if let day = day {
            drawNumber(day, in: cg)
        } else {
            drawGrid(in: cg)
        }
        context.flushGraphics()
        return rep
    }

    static func image(day: Int) -> NSImage {
        let image = NSImage(size: NSSize(width: 512, height: 512))
        image.addRepresentation(bitmap(day: day))
        return image
    }

    private static func drawNumber(_ day: Int, in cg: CGContext) {
        let font = NSFont.systemFont(ofSize: 540, weight: .heavy)
        let text = NSAttributedString(string: String(day), attributes: [
            .font: font, .foregroundColor: NSColor.white, .kern: -14,
        ])
        let line = CTLineCreateWithAttributedString(text)
        // Centre the visible ink; a "1" otherwise sits off to one side.
        let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        cg.textPosition = CGPoint(x: canvas / 2 - ink.midX,
                                  y: canvas / 2 - font.capHeight / 2)
        CTLineDraw(line, cg)
    }

    private static func drawGrid(in cg: CGContext) {
        cg.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        let size: CGFloat = 120, step: CGFloat = 180
        for row in -1...1 {
            for column in -1...1 {
                let rect = CGRect(x: canvas / 2 + CGFloat(column) * step - size / 2,
                                  y: canvas / 2 + CGFloat(row) * step - size / 2,
                                  width: size, height: size)
                cg.addPath(CGPath(roundedRect: rect, cornerWidth: 28,
                                  cornerHeight: 28, transform: nil))
            }
        }
        cg.fillPath()
    }
}
