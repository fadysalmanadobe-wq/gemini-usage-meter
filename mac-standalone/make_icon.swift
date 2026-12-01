import Cocoa

let size: CGFloat = 1024
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size),
    pixelsHigh: Int(size),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let ctx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = ctx
let cg = ctx.cgContext

cg.clear(CGRect(x: 0, y: 0, width: size, height: size))

// Standard macOS icon squircle inset
let inset: CGFloat = 96
let box = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
let radius: CGFloat = 186
let squircle = CGPath(roundedRect: box, cornerWidth: radius, cornerHeight: radius, transform: nil)

// Soft drop shadow
cg.saveGState()
cg.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: NSColor(calibratedWhite: 0, alpha: 0.55).cgColor)
cg.addPath(squircle)
cg.setFillColor(NSColor(calibratedRed: 0.04, green: 0.06, blue: 0.13, alpha: 1.0).cgColor)
cg.fillPath()
cg.restoreGState()

// Clip to squircle and draw obsidian gradient
cg.saveGState()
cg.addPath(squircle)
cg.clip()

let bgColors = [
    NSColor(calibratedRed: 0.08, green: 0.12, blue: 0.24, alpha: 1.0).cgColor,
    NSColor(calibratedRed: 0.03, green: 0.05, blue: 0.11, alpha: 1.0).cgColor
] as CFArray
let bgGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0.0, 1.0])!
cg.drawLinearGradient(bgGrad, start: CGPoint(x: box.minX, y: box.maxY), end: CGPoint(x: box.maxX, y: box.minY), options: [])

// Subtle top-left cyan glow
let glowColors = [
    NSColor(calibratedRed: 0.13, green: 0.83, blue: 0.93, alpha: 0.22).cgColor,
    NSColor(calibratedRed: 0.13, green: 0.83, blue: 0.93, alpha: 0.0).cgColor
] as CFArray
let glowGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0.0, 1.0])!
cg.drawRadialGradient(glowGrad, startCenter: CGPoint(x: box.minX + 140, y: box.maxY - 140), startRadius: 10, endCenter: CGPoint(x: box.minX + 140, y: box.maxY - 140), endRadius: 520, options: [])

// Subtle bottom-right violet glow
let vGlowColors = [
    NSColor(calibratedRed: 0.66, green: 0.33, blue: 0.97, alpha: 0.22).cgColor,
    NSColor(calibratedRed: 0.66, green: 0.33, blue: 0.97, alpha: 0.0).cgColor
] as CFArray
let vGlowGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: vGlowColors, locations: [0.0, 1.0])!
cg.drawRadialGradient(vGlowGrad, startCenter: CGPoint(x: box.maxX - 140, y: box.minY + 140), startRadius: 10, endCenter: CGPoint(x: box.maxX - 140, y: box.minY + 140), endRadius: 500, options: [])

cg.restoreGState()

// Luminous cyan-to-violet border stroke
cg.saveGState()
let borderBox = box.insetBy(dx: 8, dy: 8)
let borderPath = CGPath(roundedRect: borderBox, cornerWidth: radius - 6, cornerHeight: radius - 6, transform: nil)
cg.addPath(borderPath)
cg.setLineWidth(14)
cg.replacePathWithStrokedPath()
cg.clip()
let rimColors = [
    NSColor(calibratedRed: 0.13, green: 0.83, blue: 0.93, alpha: 0.95).cgColor,
    NSColor(calibratedRed: 0.66, green: 0.33, blue: 0.97, alpha: 0.95).cgColor
] as CFArray
let rimGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: rimColors, locations: [0.0, 1.0])!
cg.drawLinearGradient(rimGrad, start: CGPoint(x: box.minX, y: box.maxY), end: CGPoint(x: box.maxX, y: box.minY), options: [])
cg.restoreGState()

let center = CGPoint(x: size / 2, y: size / 2)

// Outer dotted HUD tick ring
cg.saveGState()
cg.setStrokeColor(NSColor(calibratedRed: 0.58, green: 0.64, blue: 0.72, alpha: 0.38).cgColor)
cg.setLineWidth(10)
cg.setLineDash(phase: 0, lengths: [4, 22])
cg.addArc(center: center, radius: 292, startAngle: 0, endAngle: .pi * 2, clockwise: false)
cg.strokePath()
cg.restoreGState()

// Inner gauge track
cg.saveGState()
cg.setStrokeColor(NSColor(calibratedRed: 0.58, green: 0.64, blue: 0.72, alpha: 0.18).cgColor)
cg.setLineWidth(34)
cg.addArc(center: center, radius: 236, startAngle: 0, endAngle: .pi * 2, clockwise: false)
cg.strokePath()
cg.restoreGState()

// Active glowing emerald-cyan gauge arc
cg.saveGState()
cg.setShadow(offset: .zero, blur: 24, color: NSColor(calibratedRed: 0.18, green: 0.83, blue: 0.75, alpha: 0.7).cgColor)
cg.setLineWidth(34)
cg.setLineCap(.round)
let startA = CGFloat.pi * 0.5
let endA = startA - CGFloat.pi * 1.35
cg.addArc(center: center, radius: 236, startAngle: startA, endAngle: endA, clockwise: true)
cg.replacePathWithStrokedPath()
cg.clip()
let arcColors = [
    NSColor(calibratedRed: 0.18, green: 0.83, blue: 0.75, alpha: 1.0).cgColor,
    NSColor(calibratedRed: 0.13, green: 0.83, blue: 0.93, alpha: 1.0).cgColor
] as CFArray
let arcGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: arcColors, locations: [0.0, 1.0])!
cg.drawLinearGradient(arcGrad, start: CGPoint(x: center.x, y: center.y + 250), end: CGPoint(x: center.x, y: center.y - 250), options: [])
cg.restoreGState()

// Center 4-point Gemini star
let starPath = CGMutablePath()
let outerR: CGFloat = 124
let innerR: CGFloat = 34
starPath.move(to: CGPoint(x: center.x, y: center.y + outerR))
starPath.addQuadCurve(to: CGPoint(x: center.x + outerR, y: center.y), control: CGPoint(x: center.x + innerR, y: center.y + innerR))
starPath.addQuadCurve(to: CGPoint(x: center.x, y: center.y - outerR), control: CGPoint(x: center.x + innerR, y: center.y - innerR))
starPath.addQuadCurve(to: CGPoint(x: center.x - outerR, y: center.y), control: CGPoint(x: center.x - innerR, y: center.y - innerR))
starPath.addQuadCurve(to: CGPoint(x: center.x, y: center.y + outerR), control: CGPoint(x: center.x - innerR, y: center.y + innerR))
starPath.closeSubpath()

cg.saveGState()
cg.setShadow(offset: .zero, blur: 28, color: NSColor(calibratedRed: 0.13, green: 0.83, blue: 0.93, alpha: 0.75).cgColor)
cg.addPath(starPath)
cg.clip()
cg.drawLinearGradient(rimGrad, start: CGPoint(x: center.x - outerR, y: center.y + outerR), end: CGPoint(x: center.x + outerR, y: center.y - outerR), options: [])
cg.restoreGState()

NSGraphicsContext.restoreGraphicsState()

let pngData = rep.representation(using: .png, properties: [:])!
try! pngData.write(to: URL(fileURLWithPath: "/Users/fady/Documents/plugins/GeminiUsage-Standalone-Src/AppIcon-1024.png"))
