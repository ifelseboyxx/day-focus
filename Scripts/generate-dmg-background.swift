#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

let widthPt: CGFloat = 660
let heightPt: CGFloat = 400
let scale: CGFloat = 2
let widthPx = Int(widthPt * scale)
let heightPx = Int(heightPt * scale)

let outputPath = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : "Resources/DMGBackground.png"

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: widthPx, pixelsHigh: heightPx,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
) else {
    fputs("Failed to create bitmap representation\n", stderr)
    exit(1)
}

// Logical point size ensures Finder renders @2x at exact 660x400pt (144 DPI).
rep.size = NSSize(width: widthPt, height: heightPt)

NSGraphicsContext.saveGraphicsState()
guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
    fputs("Failed to create graphics context\n", stderr)
    exit(1)
}
NSGraphicsContext.current = nsCtx
let ctx = nsCtx.cgContext

ctx.saveGState()
ctx.translateBy(x: 0, y: heightPt)
ctx.scaleBy(x: 1, y: -1)

let colorSpace = CGColorSpaceCreateDeviceRGB()

// 1. Airy pearl-lavender studio canvas
let bgGradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        CGColor(red: 0.980, green: 0.976, blue: 1.000, alpha: 1.0),
        CGColor(red: 0.945, green: 0.929, blue: 0.984, alpha: 1.0),
        CGColor(red: 0.914, green: 0.890, blue: 0.976, alpha: 1.0)
    ] as CFArray,
    locations: [0.0, 0.55, 1.0]
)!
ctx.drawLinearGradient(
    bgGradient,
    start: CGPoint(x: widthPt / 2, y: 0),
    end: CGPoint(x: widthPt / 2, y: heightPt),
    options: []
)

let glowGradient = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.10),
        CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.0)
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawRadialGradient(
    glowGradient,
    startCenter: CGPoint(x: widthPt / 2, y: 204),
    startRadius: 0,
    endCenter: CGPoint(x: widthPt / 2, y: 204),
    endRadius: 270,
    options: [.drawsBeforeStartLocation]
)

let topLight = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.72),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawRadialGradient(
    topLight,
    startCenter: CGPoint(x: widthPt / 2, y: 20),
    startRadius: 0,
    endCenter: CGPoint(x: widthPt / 2, y: 20),
    endRadius: 240,
    options: [.drawsBeforeStartLocation]
)

// 2. Signature DayFocus asymmetric left-hugging top bezel emblem at top center
let notchW: CGFloat = 114
let leftEarW: CGFloat = 44
let rightEarW: CGFloat = 8
let islandW: CGFloat = leftEarW + notchW + rightEarW
let islandH: CGFloat = 24
let earR: CGFloat = 8
let botR: CGFloat = 9
let notchLeft = (widthPt - notchW) / 2
let islandX = notchLeft - leftEarW

let islandPath = CGMutablePath()
islandPath.move(to: CGPoint(x: islandX, y: 0))
islandPath.addQuadCurve(to: CGPoint(x: islandX + earR, y: earR), control: CGPoint(x: islandX + earR, y: 0))
islandPath.addLine(to: CGPoint(x: islandX + earR, y: islandH - botR))
islandPath.addQuadCurve(to: CGPoint(x: islandX + earR + botR, y: islandH), control: CGPoint(x: islandX + earR, y: islandH))
islandPath.addLine(to: CGPoint(x: islandX + islandW - earR - botR, y: islandH))
islandPath.addQuadCurve(to: CGPoint(x: islandX + islandW - earR, y: islandH - botR), control: CGPoint(x: islandX + islandW - earR, y: islandH))
islandPath.addLine(to: CGPoint(x: islandX + islandW - earR, y: earR))
islandPath.addQuadCurve(to: CGPoint(x: islandX + islandW, y: 0), control: CGPoint(x: islandX + islandW - earR, y: 0))
islandPath.closeSubpath()

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 4), blur: 12, color: CGColor(red: 0.145, green: 0.078, blue: 0.290, alpha: 0.16))
ctx.setFillColor(CGColor(red: 0.024, green: 0.022, blue: 0.036, alpha: 1.0))
ctx.addPath(islandPath)
ctx.fillPath()
ctx.restoreGState()

ctx.setStrokeColor(CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.24))
ctx.setLineWidth(0.75)
ctx.addPath(islandPath)
ctx.strokePath()

func drawGlowingDot(center: CGPoint, radius: CGFloat, color: CGColor, glowAlpha: CGFloat) {
    if glowAlpha > 0 {
        let g = CGGradient(
            colorsSpace: colorSpace,
            colors: [color.copy(alpha: glowAlpha)!, color.copy(alpha: 0.0)!] as CFArray,
            locations: [0.0, 1.0]
        )!
        ctx.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius * 3.2, options: [])
    }
    ctx.setFillColor(color)
    ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
}

let dotY: CGFloat = 11.5
let dotBaseX = islandX + 18
drawGlowingDot(center: CGPoint(x: dotBaseX, y: dotY), radius: 2.8, color: CGColor(red: 0.533, green: 0.486, blue: 0.690, alpha: 1.0), glowAlpha: 0.22)
drawGlowingDot(center: CGPoint(x: dotBaseX + 10.5, y: dotY), radius: 2.8, color: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 1.0), glowAlpha: 0.62)
drawGlowingDot(center: CGPoint(x: dotBaseX + 21.0, y: dotY), radius: 2.6, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.30), glowAlpha: 0.0)

let lensCenter = CGPoint(x: widthPt / 2, y: dotY)
ctx.setFillColor(CGColor(red: 0.16, green: 0.15, blue: 0.24, alpha: 0.95))
ctx.fillEllipse(in: CGRect(x: lensCenter.x - 4.2, y: lensCenter.y - 4.2, width: 8.4, height: 8.4))
ctx.setFillColor(CGColor(red: 0.05, green: 0.05, blue: 0.14, alpha: 1.0))
ctx.fillEllipse(in: CGRect(x: lensCenter.x - 2.3, y: lensCenter.y - 2.3, width: 4.6, height: 4.6))
ctx.setFillColor(CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.52))
ctx.fillEllipse(in: CGRect(x: lensCenter.x - 1.0, y: lensCenter.y - 1.2, width: 1.4, height: 1.4))

// 3. Frosted studio icon wells (matching Finder icon coordinates: x=185 and x=475, y=198)
let stageY: CGFloat = 198
let leftX: CGFloat = 185
let rightX: CGFloat = 475
let wellWidth: CGFloat = 152
let wellHeight: CGFloat = 166
let wellTopY: CGFloat = 128
let wellRadius: CGFloat = 28

func drawWell(centerX: CGFloat, fill: CGColor, stroke: CGColor, dashed: Bool) {
    let rect = CGRect(x: centerX - wellWidth / 2, y: wellTopY, width: wellWidth, height: wellHeight)
    let path = CGPath(roundedRect: rect, cornerWidth: wellRadius, cornerHeight: wellRadius, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 8), blur: 20, color: CGColor(red: 0.165, green: 0.086, blue: 0.345, alpha: 0.08))
    ctx.setFillColor(fill)
    ctx.addPath(path)
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(dashed ? 1.2 : 1.0)
    if dashed { ctx.setLineDash(phase: 0, lengths: [5, 5]) }
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()

    // Mid-luminance iris-slate capsule (~4.5:1 contrast for both Light-mode black and Dark-mode white Finder labels)
    let pillW: CGFloat = 128
    let pillH: CGFloat = 22
    let pillRect = CGRect(x: centerX - pillW / 2, y: 256, width: pillW, height: pillH)
    let pillPath = CGPath(roundedRect: pillRect, cornerWidth: 11, cornerHeight: 11, transform: nil)
    ctx.saveGState()
    ctx.addPath(pillPath)
    ctx.clip()
    let pillGrad = CGGradient(
        colorsSpace: colorSpace,
        colors: [
            CGColor(red: 0.48, green: 0.45, blue: 0.56, alpha: 0.90),
            CGColor(red: 0.43, green: 0.40, blue: 0.51, alpha: 0.90)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(
        pillGrad,
        start: CGPoint(x: centerX, y: pillRect.minY),
        end: CGPoint(x: centerX, y: pillRect.maxY),
        options: []
    )
    ctx.restoreGState()
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.24))
    ctx.setLineWidth(0.75)
    ctx.addPath(pillPath)
    ctx.strokePath()
}

drawWell(
    centerX: leftX,
    fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.80),
    stroke: CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.15),
    dashed: false
)

drawWell(
    centerX: rightX,
    fill: CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.06),
    stroke: CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.36),
    dashed: true
)

// 4. Crisp iris-violet directional arrow
let arrowStartX: CGFloat = 290
let arrowEndX: CGFloat = 370
ctx.saveGState()
let shaftRect = CGRect(x: arrowStartX, y: stageY - 1.15, width: arrowEndX - arrowStartX - 6, height: 2.3)
let shaftPath = CGPath(roundedRect: shaftRect, cornerWidth: 1.15, cornerHeight: 1.15, transform: nil)
ctx.addPath(shaftPath)
ctx.clip()
let arrowGrad = CGGradient(
    colorsSpace: colorSpace,
    colors: [
        CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.18),
        CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.92)
    ] as CFArray,
    locations: [0.0, 1.0]
)!
ctx.drawLinearGradient(arrowGrad, start: CGPoint(x: arrowStartX, y: stageY), end: CGPoint(x: arrowEndX, y: stageY), options: [])
ctx.restoreGState()

ctx.saveGState()
ctx.setStrokeColor(CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.94))
ctx.setLineWidth(2.3)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
ctx.move(to: CGPoint(x: arrowEndX - 11, y: stageY - 7.5))
ctx.addLine(to: CGPoint(x: arrowEndX - 2, y: stageY))
ctx.addLine(to: CGPoint(x: arrowEndX - 11, y: stageY + 7.5))
ctx.strokePath()
ctx.restoreGState()

// 5. Crisp studio typography (unflipped NSGraphicsContext coordinates)
ctx.restoreGState()
func drawCenteredText(_ string: String, topY: CGFloat, font: NSFont, color: NSColor, kern: CGFloat = 0) {
    let para = NSMutableParagraphStyle()
    para.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: para, .kern: kern]
    let boxHeight: CGFloat = 32
    let rect = CGRect(x: 40, y: heightPt - topY - boxHeight, width: widthPt - 80, height: boxHeight)
    (string as NSString).draw(in: rect, withAttributes: attrs)
}

drawCenteredText(
    "DayFocus",
    topY: 48,
    font: NSFont.systemFont(ofSize: 21, weight: .semibold),
    color: NSColor(calibratedRed: 0.118, green: 0.106, blue: 0.180, alpha: 1.0),
    kern: -0.3
)

drawCenteredText(
    "Drag to Applications   ·   拖入应用程序即可安装",
    topY: 80,
    font: NSFont.systemFont(ofSize: 12, weight: .regular),
    color: NSColor(calibratedRed: 0.369, green: 0.337, blue: 0.455, alpha: 1.0),
    kern: 0.1
)

drawCenteredText(
    "macOS 14+  ·  Apple Silicon  ·  Pure Markdown",
    topY: 360,
    font: NSFont.systemFont(ofSize: 10.5, weight: .medium),
    color: NSColor(calibratedRed: 0.459, green: 0.427, blue: 0.549, alpha: 1.0),
    kern: 0.4
)

NSGraphicsContext.restoreGraphicsState()

let outputURL = URL(fileURLWithPath: outputPath)
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
guard let pngData = rep.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode PNG\n", stderr)
    exit(1)
}
try pngData.write(to: outputURL)
print("Generated DMG background: \(outputPath) (\(widthPx)x\(heightPx) @2x)")
