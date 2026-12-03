import AppKit

// Draws the 1024x1024 app icon: lavender Real Book cover with a magnifying glass.
let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()

// macOS icon grid: content inset ~10% with large corner radius
let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
let shape = NSBezierPath(roundedRect: rect, xRadius: 185, yRadius: 185)
NSGraphicsContext.current?.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -10)
shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
shadow.set()
NSGradient(starting: NSColor(calibratedRed: 0.89, green: 0.84, blue: 0.98, alpha: 1),
           ending: NSColor(calibratedRed: 0.76, green: 0.68, blue: 0.93, alpha: 1))!.draw(in: shape, angle: -90)
NSGraphicsContext.current?.restoreGraphicsState()

// Cover frame line
let frame = NSBezierPath(roundedRect: rect.insetBy(dx: 52, dy: 52), xRadius: 120, yRadius: 120)
frame.lineWidth = 10
NSColor.black.withAlphaComponent(0.85).setStroke()
frame.stroke()

// Title text
func draw(_ s: String, size fs: CGFloat, at p: NSPoint, rotate: CGFloat = 0) {
    let font = NSFont(name: "MarkerFelt-Wide", size: fs) ?? NSFont.boldSystemFont(ofSize: fs)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.black]
    let str = NSAttributedString(string: s, attributes: attrs)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.translateBy(x: p.x, y: p.y)
    ctx.rotate(by: rotate * .pi / 180)
    str.draw(at: .zero)
    ctx.restoreGState()
}
draw("THE", size: 110, at: NSPoint(x: 230, y: 640), rotate: -6)
draw("REAL", size: 190, at: NSPoint(x: 215, y: 455), rotate: -6)
draw("BOOK", size: 190, at: NSPoint(x: 225, y: 270), rotate: -6)

// Magnifying glass
let lens = NSRect(x: 555, y: 215, width: 230, height: 230)
NSColor.white.withAlphaComponent(0.55).setFill()
NSBezierPath(ovalIn: lens).fill()
let ring = NSBezierPath(ovalIn: lens)
ring.lineWidth = 34
NSColor(calibratedRed: 0.32, green: 0.15, blue: 0.55, alpha: 1).setStroke()
ring.stroke()
let handle = NSBezierPath()
handle.move(to: NSPoint(x: 755, y: 240))
handle.line(to: NSPoint(x: 845, y: 150))
handle.lineWidth = 58
handle.lineCapStyle = .round
handle.stroke()

img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
