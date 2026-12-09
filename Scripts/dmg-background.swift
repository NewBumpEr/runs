import AppKit

private let width = 640
private let height = 340
private let ink = NSColor(srgbRed: 0.08, green: 0.16, blue: 0.12, alpha: 1)
private let green = NSColor(srgbRed: 0.08, green: 0.34, blue: 0.22, alpha: 1)

private func title(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, top: CGFloat) {
    let label = NSAttributedString(string: text, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color
    ])
    let bounds = label.size()
    label.draw(at: CGPoint(x: (CGFloat(width) - bounds.width) / 2, y: CGFloat(height) - top - bounds.height))
}

private func render(scale: Int, to destination: URL) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width * scale, pixelsHigh: height * scale,
                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                  colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let graphics = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = graphics
    graphics.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))

    let canvas = NSRect(x: 0, y: 0, width: width, height: height)
    let light = NSColor(srgbRed: 0.98, green: 0.99, blue: 0.97, alpha: 1)
    let mint = NSColor(srgbRed: 0.85, green: 0.93, blue: 0.86, alpha: 1)
    NSGradient(starting: light, ending: mint)?.draw(in: canvas, angle: -100)

    title("Install Runs", size: 37, weight: .bold, color: ink, top: 44)
    title("Drag Runs into Applications.", size: 16, weight: .medium, color: green, top: 98)

    for center in [177, 463] {
        let tile = NSBezierPath(roundedRect: NSRect(x: center - 89, y: 49, width: 178, height: 141),
                                xRadius: 22, yRadius: 22)
        NSColor.white.withAlphaComponent(0.65).setFill()
        tile.fill()
        green.withAlphaComponent(0.16).setStroke()
        tile.lineWidth = 1
        tile.stroke()
    }

    let arrow = NSBezierPath()
    arrow.move(to: CGPoint(x: 287, y: 135))
    arrow.line(to: CGPoint(x: 353, y: 135))
    arrow.move(to: CGPoint(x: 341, y: 146))
    arrow.line(to: CGPoint(x: 353, y: 135))
    arrow.line(to: CGPoint(x: 341, y: 124))
    arrow.lineWidth = 2.5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    green.setStroke()
    arrow.stroke()
    NSGraphicsContext.restoreGraphicsState()

    try bitmap.representation(using: .png, properties: [:])!.write(to: destination)
}

let directory = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try render(scale: 1, to: directory.appendingPathComponent("installer.png"))
try render(scale: 2, to: directory.appendingPathComponent("installer@2x.png"))
