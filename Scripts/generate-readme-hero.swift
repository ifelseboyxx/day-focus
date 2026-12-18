#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

struct HeroCopy {
    let dateHeader: String
    let focusingBadge: String
    let big3FocusText: String
    let big3DoneText: String
    let filterAll: String
    let filterTasks: String
    let filterNotes: String
    let clearDone: String
    let inboxDoneText: String
    let inboxTodoText: String
    let inboxNoteText: String
    let capturePlaceholder: String
    let leftCaptionTitle: String
    let leftCaptionSub: String
    let collapsedFocusSnippet: String
    let rightCaptionTitle: String
    let rightCaptionSub: String
    let mdTitle: String
    let mdBig3One: String
    let mdBig3Two: String
    let mdTaskDone: String
    let mdTaskOne: String
    let mdNoteOne: String
}

let enCopy = HeroCopy(
    dateHeader: "Tue · Dec 15", focusingBadge: "Focusing",
    big3FocusText: "Ship DayFocus release", big3DoneText: "Polish spring bezel physics",
    filterAll: "All", filterTasks: "Tasks", filterNotes: "Notes", clearDone: "3",
    inboxDoneText: "Update obsidian DMG installer", inboxTodoText: "Record launch clip",
    inboxNoteText: "Calm tools stay quiet.",
    capturePlaceholder: "Add a task… Tab for note",
    leftCaptionTitle: "Notch-Flush Strip", leftCaptionSub: "Left-shoulder focus · Zero tray overlap",
    collapsedFocusSnippet: "Ship DayFo…",
    rightCaptionTitle: "Single Markdown File", rightCaptionSub: "Two-way sync · Vault ready",
    mdTitle: "# DayFocus · 2026-12-15", mdBig3One: "- [ ] Ship DayFocus release",
    mdBig3Two: "- [x] Polish spring bezel physics",
    mdTaskDone: "- [x] Update obsidian DMG installer",
    mdTaskOne: "- [ ] Record launch clip `10:15`", mdNoteOne: "- `10:22` Calm tools stay quiet."
)

let zhCopy = HeroCopy(
    dateHeader: "12月15日 · 周二", focusingBadge: "专注中",
    big3FocusText: "发布 DayFocus 新版", big3DoneText: "打磨顶栏非线性弹簧动效",
    filterAll: "全部", filterTasks: "待办", filterNotes: "闪念", clearDone: "3",
    inboxDoneText: "更新黑曜石 DMG 安装页", inboxTodoText: "录制产品演示视频",
    inboxNoteText: "好工具平时隐身，需要时一秒到位。",
    capturePlaceholder: "记一条待办… 按 Tab 切闪念",
    leftCaptionTitle: "不对称贴合顶栏", leftCaptionSub: "焦点左置 · 右侧系统图标零遮挡",
    collapsedFocusSnippet: "发布 DayFo…",
    rightCaptionTitle: "纯 Markdown 唯一源文件", rightCaptionSub: "双向同步 · 自动识别 Vault",
    mdTitle: "# DayFocus · 2026-12-15", mdBig3One: "- [ ] 发布 DayFocus 新版",
    mdBig3Two: "- [x] 打磨顶栏非线性弹簧动效",
    mdTaskDone: "- [x] 更新黑曜石 DMG 安装页",
    mdTaskOne: "- [ ] 录制产品演示视频 `10:15`", mdNoteOne: "- `10:22` 好工具平时隐身。"
)

func renderHero(copy: HeroCopy, outputPath: String) throws {
    let widthPt: CGFloat = 1200
    let heightPt: CGFloat = 680
    let scale: CGFloat = 2
    let widthPx = Int(widthPt * scale)
    let heightPx = Int(heightPt * scale)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: widthPx,
        pixelsHigh: heightPx,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        fatalError("Bitmap creation failed")
    }
    rep.size = NSSize(width: widthPt, height: heightPt)

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("Context creation failed")
    }
    NSGraphicsContext.current = nsCtx
    let ctx = nsCtx.cgContext
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    func drawText(
        _ str: String,
        x: CGFloat,
        topY: CGFloat,
        width: CGFloat,
        height: CGFloat = 26,
        font: NSFont,
        color: NSColor,
        align: NSTextAlignment = .left,
        strikethrough: Bool = false
    ) {
        let para = NSMutableParagraphStyle()
        para.alignment = align
        para.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: para
        ]
        let rect = CGRect(x: x, y: heightPt - topY - height, width: width, height: height)
        (str as NSString).draw(in: rect, withAttributes: attrs)
        if strikethrough {
            let textW = min(width, (str as NSString).size(withAttributes: [.font: font]).width)
            let strikeY = heightPt - topY - font.pointSize * 0.64
            color.setStroke()
            let line = NSBezierPath()
            line.lineWidth = 0.95
            line.move(to: CGPoint(x: x, y: strikeY))
            line.line(to: CGPoint(x: x + textW, y: strikeY))
            line.stroke()
        }
    }

    func drawSFSymbol(_ name: String, x: CGFloat, topY: CGFloat, pointSize: CGFloat, weight: NSFont.Weight = .medium, color: NSColor) {
        guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil) else { return }
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: weight)
        let img = base.withSymbolConfiguration(config) ?? base
        let size = img.size
        let rect = CGRect(x: x, y: heightPt - topY - size.height, width: size.width, height: size.height)
        let tinted = NSImage(size: size)
        tinted.lockFocus()
        color.set()
        CGRect(origin: .zero, size: size).fill()
        img.draw(in: CGRect(origin: .zero, size: size), from: .zero, operation: .destinationIn, fraction: 1.0)
        tinted.unlockFocus()
        tinted.draw(in: rect)
    }

    func drawVectors(_ block: (CGContext) -> Void) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: heightPt)
        ctx.scaleBy(x: 1, y: -1)
        block(ctx)
        ctx.restoreGState()
    }

    func conciergeBezelPath(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, earR: CGFloat, botR: CGFloat) -> CGMutablePath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: x, y: y))
        p.addQuadCurve(to: CGPoint(x: x + earR, y: y + earR), control: CGPoint(x: x + earR, y: y))
        p.addLine(to: CGPoint(x: x + earR, y: y + h - botR))
        p.addQuadCurve(to: CGPoint(x: x + earR + botR, y: y + h), control: CGPoint(x: x + earR, y: y + h))
        p.addLine(to: CGPoint(x: x + w - earR - botR, y: y + h))
        p.addQuadCurve(to: CGPoint(x: x + w - earR, y: y + h - botR), control: CGPoint(x: x + w - earR, y: y + h))
        p.addLine(to: CGPoint(x: x + w - earR, y: y + earR))
        p.addQuadCurve(to: CGPoint(x: x + w, y: y), control: CGPoint(x: x + w - earR, y: y))
        p.closeSubpath()
        return p
    }

    func drawRoundBox(
        _ c: CGContext,
        rect: CGRect,
        radius: CGFloat,
        fill: CGColor? = nil,
        stroke: CGColor? = nil,
        lineWidth: CGFloat = 0.75,
        shadowAlpha: CGFloat = 0
    ) {
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        if let fill {
            c.saveGState()
            if shadowAlpha > 0 {
                c.setShadow(offset: CGSize(width: 0, height: 14), blur: 28, color: CGColor(red: 0, green: 0, blue: 0, alpha: shadowAlpha))
            }
            c.setFillColor(fill)
            c.addPath(path)
            c.fillPath()
            c.restoreGState()
        }
        if let stroke {
            c.setStrokeColor(stroke)
            c.setLineWidth(lineWidth)
            c.addPath(path)
            c.strokePath()
        }
    }

    func drawRadialGlow(_ c: CGContext, center: CGPoint, endRadius: CGFloat, color: CGColor) {
        let grad = CGGradient(
            colorsSpace: colorSpace,
            colors: [color, color.copy(alpha: 0)!] as CFArray,
            locations: [0, 1]
        )!
        c.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: endRadius, options: [.drawsBeforeStartLocation])
    }

    func drawGlowDot(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, color: CGColor, glowAlpha: CGFloat) {
        if glowAlpha > 0 {
            drawRadialGlow(c, center: CGPoint(x: cx, y: cy), endRadius: r * 3.6, color: color.copy(alpha: glowAlpha)!)
        }
        c.setFillColor(color)
        c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    }

    func drawCheckmark(_ c: CGContext, x: CGFloat, y: CGFloat, size: CGFloat, color: CGColor, lineWidth: CGFloat) {
        c.setFillColor(color)
        c.fillEllipse(in: CGRect(x: x, y: y, width: size, height: size))
        c.setStrokeColor(CGColor(red: 0.02, green: 0.02, blue: 0.02, alpha: 1.0))
        c.setLineWidth(lineWidth)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.move(to: CGPoint(x: x + size * 0.26, y: y + size * 0.51))
        c.addLine(to: CGPoint(x: x + size * 0.43, y: y + size * 0.69))
        c.addLine(to: CGPoint(x: x + size * 0.75, y: y + size * 0.33))
        c.strokePath()
    }

    // Neutral geometric vault mark drawn via CoreGraphics (zero external brand assets).
    func drawVaultMark(_ c: CGContext, x: CGFloat, y: CGFloat, size: CGFloat) {
        let cx = x + size * 0.5
        let cy = y + size * 0.5
        let rx = size * 0.44
        let ry = size * 0.48
        let outer = CGMutablePath()
        outer.move(to: CGPoint(x: cx, y: cy - ry))
        outer.addLine(to: CGPoint(x: cx + rx, y: cy - ry * 0.42))
        outer.addLine(to: CGPoint(x: cx + rx, y: cy + ry * 0.42))
        outer.addLine(to: CGPoint(x: cx, y: cy + ry))
        outer.addLine(to: CGPoint(x: cx - rx, y: cy + ry * 0.42))
        outer.addLine(to: CGPoint(x: cx - rx, y: cy - ry * 0.42))
        outer.closeSubpath()

        c.setFillColor(CGColor(red: 0.52, green: 0.62, blue: 0.80, alpha: 0.22))
        c.addPath(outer)
        c.fillPath()
        c.setStrokeColor(CGColor(red: 0.68, green: 0.78, blue: 0.94, alpha: 0.85))
        c.setLineWidth(1.0)
        c.addPath(outer)
        c.strokePath()

        let inner = CGMutablePath()
        inner.move(to: CGPoint(x: cx, y: cy - ry * 0.46))
        inner.addLine(to: CGPoint(x: cx + rx * 0.46, y: cy))
        inner.addLine(to: CGPoint(x: cx, y: cy + ry * 0.46))
        inner.addLine(to: CGPoint(x: cx - rx * 0.46, y: cy))
        inner.closeSubpath()
        c.setFillColor(CGColor(red: 0.96, green: 0.76, blue: 0.42, alpha: 0.78))
        c.addPath(inner)
        c.fillPath()
    }

    let goldCG = CGColor(red: 0.96, green: 0.76, blue: 0.42, alpha: 1.0)
    let greenCG = CGColor(red: 0.20, green: 0.83, blue: 0.60, alpha: 1.0)
    let goldNS = NSColor(calibratedRed: 0.96, green: 0.76, blue: 0.42, alpha: 1.0)
    let greenNS = NSColor(calibratedRed: 0.20, green: 0.83, blue: 0.60, alpha: 1.0)
    let blueNS = NSColor(calibratedRed: 0.58, green: 0.77, blue: 0.99, alpha: 1.0)

    drawVectors { c in
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: widthPt, height: heightPt), cornerWidth: 22, cornerHeight: 22, transform: nil))
        c.clip()

        let bgGrad = CGGradient(
            colorsSpace: colorSpace,
            colors: [
                CGColor(red: 0.085, green: 0.100, blue: 0.148, alpha: 1.0),
                CGColor(red: 0.130, green: 0.150, blue: 0.215, alpha: 1.0),
                CGColor(red: 0.075, green: 0.088, blue: 0.128, alpha: 1.0)
            ] as CFArray,
            locations: [0.0, 0.55, 1.0]
        )!
        c.drawLinearGradient(bgGrad, start: .zero, end: CGPoint(x: widthPt, y: heightPt), options: [])
        drawRadialGlow(c, center: CGPoint(x: 260, y: 500), endRadius: 340, color: CGColor(red: 0.96, green: 0.72, blue: 0.36, alpha: 0.14))
        drawRadialGlow(c, center: CGPoint(x: 980, y: 200), endRadius: 380, color: CGColor(red: 0.38, green: 0.52, blue: 0.96, alpha: 0.18))

        c.setFillColor(CGColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 0.42))
        c.fill(CGRect(x: 0, y: 0, width: widthPt, height: 32))
        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.07))
        c.fill(CGRect(x: 0, y: 31.5, width: widthPt, height: 0.5))

        drawGlowDot(c, cx: 1094, cy: 16, r: 2.5, color: greenCG, glowAlpha: 0.4)
        drawGlowDot(c, cx: 1104, cy: 16, r: 2.5, color: goldCG, glowAlpha: 0.45)
        drawGlowDot(c, cx: 1114, cy: 16, r: 2.3, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.4), glowAlpha: 0)
    }

    drawText("Finder    File    Edit    View", x: 28, topY: 7, width: 260, font: .systemFont(ofSize: 12, weight: .medium), color: NSColor(white: 0.88, alpha: 0.72))
    drawText("10:24", x: 1134, topY: 7, width: 52, font: .monospacedDigitSystemFont(ofSize: 12, weight: .medium), color: NSColor(white: 0.90, alpha: 0.78), align: .right)

    let drawerW: CGFloat = 440
    let earW: CGFloat = 14
    let shellW = drawerW + earW * 2
    let shellX = (widthPt - shellW) / 2
    let shellH: CGFloat = 524
    let innerX = shellX + earW + 16
    let innerW = drawerW - 32

    drawVectors { c in
        let shellShadow = conciergeBezelPath(x: shellX, y: 0, w: shellW, h: shellH, earR: earW, botR: 22)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: 22), blur: 48, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.55))
        c.setFillColor(CGColor(red: 0.02, green: 0.02, blue: 0.026, alpha: 1.0))
        c.addPath(shellShadow)
        c.fillPath()
        c.restoreGState()
        c.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.11))
        c.setLineWidth(0.75)
        c.addPath(shellShadow)
        c.strokePath()

        drawRoundBox(c, rect: CGRect(x: innerX, y: 74, width: innerW, height: 44), radius: 10, fill: CGColor(red: 0.96, green: 0.76, blue: 0.42, alpha: 0.085), stroke: CGColor(red: 0.96, green: 0.76, blue: 0.42, alpha: 0.42), lineWidth: 0.9)
        c.setStrokeColor(CGColor(red: 0.96, green: 0.76, blue: 0.42, alpha: 0.78))
        c.setLineWidth(1.5)
        c.strokeEllipse(in: CGRect(x: innerX + 34, y: 88, width: 16, height: 16))

        drawRoundBox(c, rect: CGRect(x: innerX + innerW - 76, y: 85, width: 66, height: 22), radius: 11, fill: CGColor(red: 0.96, green: 0.76, blue: 0.42, alpha: 0.15))
        drawGlowDot(c, cx: innerX + innerW - 64, cy: 96, r: 2.8, color: goldCG, glowAlpha: 0.65)

        drawRoundBox(c, rect: CGRect(x: innerX, y: 124, width: innerW, height: 42), radius: 10, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.045), stroke: CGColor(red: 1, green: 1, blue: 1, alpha: 0.055), lineWidth: 0.5)
        drawCheckmark(c, x: innerX + 34, y: 137, size: 16, color: greenCG, lineWidth: 1.8)

        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.09))
        c.fill(CGRect(x: innerX, y: 184, width: innerW, height: 0.6))
        drawRoundBox(c, rect: CGRect(x: innerX, y: 198, width: 42, height: 22), radius: 11, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.11))

        drawCheckmark(c, x: innerX + 8, y: 242, size: 15, color: greenCG, lineWidth: 1.7)
        drawRoundBox(c, rect: CGRect(x: innerX, y: 274, width: innerW, height: 36), radius: 8, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.055))
        c.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.44))
        c.setLineWidth(1.4)
        c.strokeEllipse(in: CGRect(x: innerX + 8, y: 284.5, width: 15, height: 15))
        drawRoundBox(c, rect: CGRect(x: innerX + 14, y: 326, width: 2.5, height: 14), radius: 1.25, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.28))

        drawRoundBox(c, rect: CGRect(x: innerX, y: 438, width: innerW, height: 38), radius: 10, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.068), stroke: CGColor(red: 1, green: 1, blue: 1, alpha: 0.22), lineWidth: 0.7)
        drawRoundBox(c, rect: CGRect(x: innerX + 10, y: 447, width: 40, height: 20), radius: 5, fill: CGColor(red: 0.20, green: 0.52, blue: 0.98, alpha: 0.24))
        drawVaultMark(c, x: innerX, y: 492, size: 12)

        // Header action icons and inbox completed toggle use real SF Symbols (drawn below after drawVectors).
    }

    drawSFSymbol("calendar", x: innerX, topY: 13.5, pointSize: 10.5, weight: .semibold, color: NSColor(white: 0.72, alpha: 1))
    drawSFSymbol("archivebox", x: innerX + innerW - 56, topY: 13.5, pointSize: 10.5, weight: .medium, color: NSColor(white: 0.58, alpha: 1))
    drawSFSymbol("pin", x: innerX + innerW - 34, topY: 13.5, pointSize: 10.5, weight: .medium, color: NSColor(white: 0.58, alpha: 1))
    drawSFSymbol("gearshape", x: innerX + innerW - 14, topY: 13.5, pointSize: 10.5, weight: .medium, color: NSColor(white: 0.58, alpha: 1))
    drawSFSymbol("eye.slash", x: innerX + innerW - 16, topY: 202.5, pointSize: 10, weight: .medium, color: NSColor(white: 0.52, alpha: 1))

    drawText(copy.dateHeader, x: innerX + 16, topY: 11, width: 180, font: .systemFont(ofSize: 12, weight: .medium), color: NSColor(white: 0.76, alpha: 1))
    drawText("BIG 3", x: innerX, topY: 48, width: 46, font: .systemFont(ofSize: 10.5, weight: .bold), color: goldNS.withAlphaComponent(0.92))
    drawText("1 / 2", x: innerX + 46, topY: 48, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium), color: NSColor(white: 0.46, alpha: 1))

    drawText("01", x: innerX + 10, topY: 88, width: 22, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold), color: goldNS.withAlphaComponent(0.72))
    drawText(copy.big3FocusText, x: innerX + 58, topY: 86, width: innerW - 140, font: .systemFont(ofSize: 13.5, weight: .medium), color: goldNS)
    drawText(copy.focusingBadge, x: innerX + innerW - 56, topY: 88, width: 44, font: .systemFont(ofSize: 10, weight: .medium), color: goldNS)

    drawText("02", x: innerX + 10, topY: 137, width: 22, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold), color: goldNS.withAlphaComponent(0.48))
    drawText(copy.big3DoneText, x: innerX + 58, topY: 135, width: innerW - 76, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.46, alpha: 1), strikethrough: true)

    drawText(copy.filterAll, x: innerX, topY: 201, width: 42, font: .systemFont(ofSize: 11, weight: .medium), color: NSColor(white: 0.94, alpha: 1), align: .center)
    drawText(copy.filterTasks, x: innerX + 50, topY: 201, width: 44, font: .systemFont(ofSize: 11, weight: .regular), color: NSColor(white: 0.50, alpha: 1))
    drawText(copy.filterNotes, x: innerX + 98, topY: 201, width: 44, font: .systemFont(ofSize: 11, weight: .regular), color: NSColor(white: 0.50, alpha: 1))
    drawText(copy.clearDone, x: innerX + innerW - 50, topY: 201, width: 24, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium), color: NSColor(white: 0.46, alpha: 1), align: .right)

    drawText(copy.inboxDoneText, x: innerX + 34, topY: 240, width: innerW - 86, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.46, alpha: 1), strikethrough: true)
    drawText("09:42", x: innerX + innerW - 44, topY: 242, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular), color: NSColor(white: 0.30, alpha: 1), align: .right)
    drawText(copy.inboxTodoText, x: innerX + 34, topY: 283, width: innerW - 86, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.92, alpha: 1))
    drawText("10:15", x: innerX + innerW - 44, topY: 285, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular), color: NSColor(white: 0.34, alpha: 1), align: .right)
    drawText(copy.inboxNoteText, x: innerX + 34, topY: 324, width: innerW - 86, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.86, alpha: 1))
    drawText("10:22", x: innerX + innerW - 44, topY: 326, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular), color: NSColor(white: 0.30, alpha: 1), align: .right)

    drawText("Todo", x: innerX + 10, topY: 449, width: 40, font: .systemFont(ofSize: 10, weight: .semibold), color: blueNS, align: .center)
    drawText(copy.capturePlaceholder, x: innerX + 60, topY: 448, width: innerW - 72, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.36, alpha: 1))
    drawText("2026-12-15.md", x: innerX + 18, topY: 490, width: 140, font: .systemFont(ofSize: 11, weight: .regular), color: NSColor(white: 0.42, alpha: 1))

    let leftCardX: CGFloat = 46
    let leftCardY: CGFloat = 178
    let leftCardW: CGFloat = 266
    let leftCardH: CGFloat = 138
    drawVectors { c in
        drawRoundBox(c, rect: CGRect(x: leftCardX, y: leftCardY, width: leftCardW, height: leftCardH), radius: 16, fill: CGColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 0.78), stroke: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), lineWidth: 0.75, shadowAlpha: 0.34)
        // Subtle simulated menu bar band showing clear right tray icons beside the notch
        let barY = leftCardY + 18
        let barH: CGFloat = 30
        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.045))
        c.fill(CGRect(x: leftCardX + 14, y: barY, width: leftCardW - 28, height: barH))

        let stripLeftW: CGFloat = 128
        let hardwareNotchW: CGFloat = 54
        let stripRightW: CGFloat = 8
        let stripW = stripLeftW + hardwareNotchW + stripRightW
        let stripX = leftCardX + 16
        let stripPath = conciergeBezelPath(x: stripX, y: barY, w: stripW, h: barH, earR: 7, botR: 9)
        c.setFillColor(CGColor(red: 0.015, green: 0.015, blue: 0.02, alpha: 1.0))
        c.addPath(stripPath)
        c.fillPath()
        c.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.12))
        c.setLineWidth(0.6)
        c.addPath(stripPath)
        c.strokePath()

        drawGlowDot(c, cx: stripX + 16, cy: barY + 15, r: 2.3, color: greenCG, glowAlpha: 0.55)
        drawGlowDot(c, cx: stripX + 25, cy: barY + 15, r: 2.3, color: goldCG, glowAlpha: 0.65)
        drawGlowDot(c, cx: stripX + 34, cy: barY + 15, r: 2.1, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.32), glowAlpha: 0)

        // Subtle camera-lens glint centered inside the physical notch bay
        let lensX = stripX + stripLeftW + hardwareNotchW / 2
        let lensY = barY + barH / 2
        c.setFillColor(CGColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 0.95))
        c.fillEllipse(in: CGRect(x: lensX - 3.6, y: lensY - 3.6, width: 7.2, height: 7.2))
        c.setFillColor(CGColor(red: 0.05, green: 0.08, blue: 0.16, alpha: 1.0))
        c.fillEllipse(in: CGRect(x: lensX - 2.0, y: lensY - 2.0, width: 4.0, height: 4.0))
        c.setFillColor(CGColor(red: 0.48, green: 0.68, blue: 0.98, alpha: 0.45))
        c.fillEllipse(in: CGRect(x: lensX - 0.8, y: lensY - 1.0, width: 1.2, height: 1.2))
    }

    drawSFSymbol("wifi", x: leftCardX + 16 + 190 + 10, topY: leftCardY + 26, pointSize: 9.5, weight: .medium, color: NSColor(white: 0.82, alpha: 0.42))
    drawSFSymbol("battery.100", x: leftCardX + 16 + 190 + 27, topY: leftCardY + 26, pointSize: 9.5, weight: .medium, color: NSColor(white: 0.82, alpha: 0.42))

    drawText(copy.collapsedFocusSnippet, x: leftCardX + 60, topY: leftCardY + 25, width: 82, font: .systemFont(ofSize: 10.5, weight: .medium), color: goldNS)
    drawText(copy.leftCaptionTitle, x: leftCardX + 20, topY: leftCardY + 76, width: leftCardW - 40, font: .systemFont(ofSize: 13, weight: .semibold), color: NSColor(white: 0.92, alpha: 1))
    drawText(copy.leftCaptionSub, x: leftCardX + 20, topY: leftCardY + 98, width: leftCardW - 40, font: .systemFont(ofSize: 11.5, weight: .regular), color: NSColor(white: 0.56, alpha: 1))

    let rightCardX: CGFloat = 886
    let rightCardY: CGFloat = 178
    let rightCardW: CGFloat = 268
    let rightCardH: CGFloat = 256
    drawVectors { c in
        drawRoundBox(c, rect: CGRect(x: rightCardX, y: rightCardY, width: rightCardW, height: rightCardH), radius: 16, fill: CGColor(red: 0.06, green: 0.07, blue: 0.10, alpha: 0.80), stroke: CGColor(red: 1, green: 1, blue: 1, alpha: 0.10), lineWidth: 0.75, shadowAlpha: 0.34)
        drawRoundBox(c, rect: CGRect(x: rightCardX + 14, y: rightCardY + 14, width: rightCardW - 28, height: 174), radius: 10, fill: CGColor(red: 0.02, green: 0.024, blue: 0.036, alpha: 0.92), stroke: CGColor(red: 1, green: 1, blue: 1, alpha: 0.07), lineWidth: 0.6)
        drawVaultMark(c, x: rightCardX + rightCardW - 30, y: rightCardY + 200, size: 13)
    }

    let monoSmall = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .regular)
    let monoBold = NSFont.monospacedSystemFont(ofSize: 10.5, weight: .semibold)
    let codeX = rightCardX + 24
    let codeW = rightCardW - 48
    drawText(copy.mdTitle, x: codeX, topY: rightCardY + 22, width: codeW, font: monoBold, color: NSColor(white: 0.88, alpha: 1))
    drawText("## Big 3", x: codeX, topY: rightCardY + 42, width: codeW, font: monoBold, color: goldNS.withAlphaComponent(0.9))
    drawText(copy.mdBig3One, x: codeX, topY: rightCardY + 58, width: codeW, font: monoSmall, color: NSColor(white: 0.78, alpha: 1))
    drawText(copy.mdBig3Two, x: codeX, topY: rightCardY + 74, width: codeW, font: monoSmall, color: greenNS.withAlphaComponent(0.85))
    drawText("## Tasks", x: codeX, topY: rightCardY + 94, width: codeW, font: monoBold, color: blueNS.withAlphaComponent(0.9))
    drawText(copy.mdTaskDone, x: codeX, topY: rightCardY + 110, width: codeW, font: monoSmall, color: greenNS.withAlphaComponent(0.75))
    drawText(copy.mdTaskOne, x: codeX, topY: rightCardY + 126, width: codeW, font: monoSmall, color: NSColor(white: 0.76, alpha: 1))
    drawText("## Notes", x: codeX, topY: rightCardY + 146, width: codeW, font: monoBold, color: NSColor(white: 0.68, alpha: 1))
    drawText(copy.mdNoteOne, x: codeX, topY: rightCardY + 162, width: codeW, font: monoSmall, color: NSColor(white: 0.64, alpha: 1))

    drawText(copy.rightCaptionTitle, x: rightCardX + 20, topY: rightCardY + 198, width: rightCardW - 56, font: .systemFont(ofSize: 13, weight: .semibold), color: NSColor(white: 0.92, alpha: 1))
    drawText(copy.rightCaptionSub, x: rightCardX + 20, topY: rightCardY + 220, width: rightCardW - 40, font: .systemFont(ofSize: 11.5, weight: .regular), color: NSColor(white: 0.56, alpha: 1))

    NSGraphicsContext.restoreGraphicsState()

    let url = URL(fileURLWithPath: outputPath)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        fatalError("PNG encoding failed")
    }
    try pngData.write(to: url)
    print("Generated hero: \(outputPath) (\(widthPx)x\(heightPx))")
}

try renderHero(copy: enCopy, outputPath: "docs/hero-en.png")
try renderHero(copy: zhCopy, outputPath: "docs/hero-zh.png")
