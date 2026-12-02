#!/usr/bin/env swift
// Draws HumbleDown's art: a cardboard bundle box with a download arrow, set in a yellow marquee frame with
// lights, on a cobalt field (Big Shame family "Library and Utilities", shelf "Utilities, File Management"; D-0014).
// Writes:
//   Packaging/HumbleDown.icon/Assets/hero.png      the framed box alone, on transparency (Icon Composer layer)
//   Sources/HumbleApp/Assets.xcassets/EmptyBundle.imageset/empty-bundle.png   the box alone, for empty states
//   docs/images/icon-512.png                       the full icon with background, for the README and docs
// The cobalt background and the dark appearance come from Packaging/HumbleDown.icon/icon.json; the system makes
// the tinted look. 16 and 32 px previews go to the temporary folder for the small-size check.
// Run from anywhere: swift Scripts/make-icon.swift
import AppKit

func color(_ hex: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}
let plum = color(0x2A0B1E), cream = color(0xFFF4DE), beige = color(0xEAD2A8), yellow = color(0xFFD43B)
let cobalt = color(0x0057C8), deepCobalt = color(0x00449E), dust = color(0x8A7560)

enum Layer { case fullIcon, framedHero, boxOnly }

func draw(_ pixels: Int, _ layer: Layer) -> Data {
    let context = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    context.translateBy(x: 0, y: 1024)
    context.scaleBy(x: 1, y: -1)   // top-down from here on
    let small = pixels <= 64

    func path(_ points: [CGPoint]) -> CGPath {
        let p = CGMutablePath(); p.addLines(between: points); p.closeSubpath(); return p
    }
    func shape(_ p: CGPath, fill: CGColor, stroke: CGColor = plum, width: CGFloat) {
        context.setLineJoin(.round)
        context.addPath(p); context.setFillColor(fill); context.fillPath()
        context.addPath(p); context.setStrokeColor(stroke); context.setLineWidth(width); context.strokePath()
    }
    func roundBox(_ rect: CGRect, radius: CGFloat, fill: CGColor, width: CGFloat) {
        shape(CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil), fill: fill, width: width)
    }

    if layer == .fullIcon {
        context.saveGState()
        context.addPath(CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
                               cornerWidth: 185, cornerHeight: 185, transform: nil))
        context.clip()
        let gradient = CGGradient(colorsSpace: nil, colors: [cobalt, deepCobalt] as CFArray, locations: [0, 1])!
        context.drawLinearGradient(gradient, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])
        context.restoreGState()
    }

    // The marquee frame: about 70% of the icon's width; yellow with a plum outline and a row of lights.
    let frame = CGRect(x: 152, y: 172, width: 720, height: 680)
    if layer != .boxOnly {
        roundBox(frame, radius: 44, fill: yellow, width: small ? 40 : 18)
        if !small {
            let inset: CGFloat = 36
            let left = frame.minX + inset, right = frame.maxX - inset, top = frame.minY + inset, bottom = frame.maxY - inset
            var bulbs: [CGPoint] = []
            let across = 9, down = 9
            for i in 0..<across {
                let x = left + (right - left) * CGFloat(i) / CGFloat(across - 1)
                bulbs.append(CGPoint(x: x, y: top)); bulbs.append(CGPoint(x: x, y: bottom))
            }
            for i in 1..<(down - 1) {
                let y = top + (bottom - top) * CGFloat(i) / CGFloat(down - 1)
                bulbs.append(CGPoint(x: left, y: y)); bulbs.append(CGPoint(x: right, y: y))
            }
            for bulb in bulbs {
                let rect = CGRect(x: bulb.x - 14, y: bulb.y - 14, width: 28, height: 28)
                context.setFillColor(cream); context.fillEllipse(in: rect)
                context.setStrokeColor(plum); context.setLineWidth(7); context.strokeEllipse(in: rect)
            }
        }
    }

    // The bundle: an open cardboard box (beige), flaps up, with a cobalt download arrow dropping into it.
    let scale: CGFloat = layer == .boxOnly ? 1.35 : 1
    context.saveGState()
    context.translateBy(x: 512, y: 512)
    context.scaleBy(x: scale, y: scale)
    context.translateBy(x: -512, y: -512)
    let line: CGFloat = small ? 30 : 16
    let body = CGRect(x: 312, y: 540, width: 400, height: 230)
    // Back flaps
    shape(path([CGPoint(x: body.minX, y: body.minY), CGPoint(x: body.minX + 60, y: body.minY - 90),
                CGPoint(x: body.maxX - 60, y: body.minY - 90), CGPoint(x: body.maxX, y: body.minY)]),
          fill: dust, width: line)
    // Arrow (behind the front, so it drops into the box)
    let arrowWidth: CGFloat = small ? 120 : 100
    shape(path([CGPoint(x: 512 - arrowWidth / 2, y: 300), CGPoint(x: 512 + arrowWidth / 2, y: 300),
                CGPoint(x: 512 + arrowWidth / 2, y: 470), CGPoint(x: 512 + arrowWidth * 1.15, y: 470),
                CGPoint(x: 512, y: 620), CGPoint(x: 512 - arrowWidth * 1.15, y: 470),
                CGPoint(x: 512 - arrowWidth / 2, y: 470)]),
          fill: cobalt, width: line)
    // Front of the box and its open front flaps
    roundBox(body, radius: 14, fill: beige, width: line)
    shape(path([CGPoint(x: body.minX, y: body.minY), CGPoint(x: body.minX - 70, y: body.minY + 60),
                CGPoint(x: body.minX - 20, y: body.minY + 100), CGPoint(x: body.minX + 40, y: body.minY + 40)]),
          fill: beige, width: line)
    shape(path([CGPoint(x: body.maxX, y: body.minY), CGPoint(x: body.maxX + 70, y: body.minY + 60),
                CGPoint(x: body.maxX + 20, y: body.minY + 100), CGPoint(x: body.maxX - 40, y: body.minY + 40)]),
          fill: beige, width: line)
    if !small {
        // A packing label and tape: details that drop out at small sizes.
        roundBox(CGRect(x: body.minX + 40, y: body.minY + 70, width: 150, height: 90), radius: 8, fill: cream, width: 9)
        context.setStrokeColor(plum); context.setLineWidth(9); context.setLineCap(.round)
        for (i, length) in [CGFloat(100), 70].enumerated() {
            let y = body.minY + 100 + CGFloat(i) * 30
            context.move(to: CGPoint(x: body.minX + 64, y: y)); context.addLine(to: CGPoint(x: body.minX + 64 + length, y: y))
        }
        context.strokePath()
    }
    context.restoreGState()

    // One cream highlight, top left of the frame.
    if layer != .boxOnly && !small {
        context.setStrokeColor(cream); context.setLineWidth(11); context.setLineCap(.round)
        context.move(to: CGPoint(x: frame.minX + 12, y: frame.minY + 170))
        context.addLine(to: CGPoint(x: frame.minX + 12, y: frame.minY + 70))
        context.addQuadCurve(to: CGPoint(x: frame.minX + 70, y: frame.minY + 12),
                             control: CGPoint(x: frame.minX + 12, y: frame.minY + 12))
        context.addLine(to: CGPoint(x: frame.minX + 190, y: frame.minY + 12))
        context.strokePath()
    }
    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let fm = FileManager.default
let iconAssets = root.appending(path: "Packaging/HumbleDown.icon/Assets")
let emptyAsset = root.appending(path: "Sources/HumbleApp/Assets.xcassets/EmptyBundle.imageset")
let docs = root.appending(path: "docs/images")
for folder in [iconAssets, emptyAsset, docs] { try fm.createDirectory(at: folder, withIntermediateDirectories: true) }
try draw(1024, .framedHero).write(to: iconAssets.appending(path: "hero.png"))
try draw(512, .boxOnly).write(to: emptyAsset.appending(path: "empty-bundle.png"))
try draw(512, .fullIcon).write(to: docs.appending(path: "icon-512.png"))
for size in [16, 32] {
    try draw(size, .fullIcon).write(to: URL(filePath: NSTemporaryDirectory()).appending(path: "HumbleDown-icon-\(size).png"))
}
print("wrote hero.png, empty-bundle.png and docs/images/icon-512.png")
