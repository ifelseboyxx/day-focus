#!/usr/bin/env swift
import AppKit
import CoreGraphics
import Foundation

struct HeroCopy {
    let dateHeader, focusingBadge, big3FocusText, big3DoneText: String
    let filterAll, filterTasks, filterNotes, clearDone: String
    let inboxDoneText, inboxTodoText, inboxNoteText, todoBadge, capturePlaceholder: String
    let stagePillLabel, stripTitle, stripSub, collapsedFocusSnippet: String
    let mdCardTitle, mdCardSub, mdTitle, mdBig3One, mdBig3Two, mdTaskDone, mdTaskOne, mdNoteOne: String
    let flowTitle, flowSub, chip1Label, chip2Label, chip3Label: String
}

let enCopy = HeroCopy(
    dateHeader: "Tue · Dec 15", focusingBadge: "Focusing",
    big3FocusText: "Ship DayFocus release", big3DoneText: "Polish spring bezel physics",
    filterAll: "All", filterTasks: "Tasks", filterNotes: "Notes", clearDone: "3",
    inboxDoneText: "Polish iris Liquid Glass icon", inboxTodoText: "Record launch clip",
    inboxNoteText: "Calm tools stay quiet.", todoBadge: "Todo",
    capturePlaceholder: "Add a task… Tab for note",
    stagePillLabel: "DayFocus  ·  Obsidian Top-Bezel Drawer",
    stripTitle: "Notch-Flush Strip", stripSub: "Left-shoulder focus · Zero right-tray overlap",
    collapsedFocusSnippet: "Ship DayFo…",
    mdCardTitle: "Single Markdown File", mdCardSub: "Two-way sync · Local-first · Vault ready",
    mdTitle: "# DayFocus · 2026-12-15", mdBig3One: "- [ ] Ship DayFocus release",
    mdBig3Two: "- [x] Polish spring bezel physics", mdTaskDone: "- [x] Polish iris Liquid Glass icon",
    mdTaskOne: "- [ ] Record launch clip `10:15`", mdNoteOne: "- `10:22` Calm tools stay quiet.",
    flowTitle: "Keyboard-First & Safe", flowSub: "Global summon, instant undo, and inline reminders",
    chip1Label: "Instant Bezel", chip2Label: "Safe Undo", chip3Label: "Reminders"
)

let zhCopy = HeroCopy(
    dateHeader: "12月15日 · 周二", focusingBadge: "专注中",
    big3FocusText: "发布 DayFocus 新版", big3DoneText: "打磨顶栏非线性弹簧动效",
    filterAll: "全部", filterTasks: "待办", filterNotes: "闪念", clearDone: "3",
    inboxDoneText: "打磨鸢尾紫液态玻璃图标", inboxTodoText: "录制产品演示视频",
    inboxNoteText: "好工具平时隐身，需要时一秒到位。", todoBadge: "Todo",
    capturePlaceholder: "记一条待办… 按 Tab 切闪念",
    stagePillLabel: "DayFocus  ·  顶栏原生黑曜石抽屉",
    stripTitle: "不对称贴合顶栏", stripSub: "焦点左置 · 右侧系统图标零遮挡",
    collapsedFocusSnippet: "发布 DayFo…",
    mdCardTitle: "纯 Markdown 唯一源文件", mdCardSub: "双向实时同步 · 纯本地 · 自动识别 Vault",
    mdTitle: "# DayFocus · 2026-12-15", mdBig3One: "- [ ] 发布 DayFocus 新版",
    mdBig3Two: "- [x] 打磨顶栏非线性弹簧动效", mdTaskDone: "- [x] 打磨鸢尾紫液态玻璃图标",
    mdTaskOne: "- [ ] 录制产品演示视频 `10:15`", mdNoteOne: "- `10:22` 好工具平时隐身，需要时一秒到位。",
    flowTitle: "键盘优先 · 安全无打扰", flowSub: "全局秒速唤出、误删撤销与行内提醒，全程不离键盘",
    chip1Label: "秒速唤出", chip2Label: "误删撤销", chip3Label: "轻量提醒"
)

func renderHero(copy: HeroCopy, outputPath: String) throws {
    let widthPt: CGFloat = 1280
    let heightPt: CGFloat = 720
    let scale: CGFloat = 2
    let widthPx = Int(widthPt * scale)
    let heightPx = Int(heightPt * scale)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: widthPx, pixelsHigh: heightPx,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { fatalError("Bitmap creation failed") }
    rep.size = NSSize(width: widthPt, height: heightPt)

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else { fatalError("Context creation failed") }
    NSGraphicsContext.current = nsCtx
    let ctx = nsCtx.cgContext
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    func drawText(
        _ str: String, x: CGFloat, topY: CGFloat, width: CGFloat, height: CGFloat = 26,
        font: NSFont, color: NSColor, align: NSTextAlignment = .left, strikethrough: Bool = false
    ) {
        let para = NSMutableParagraphStyle()
        para.alignment = align
        para.lineBreakMode = .byTruncatingTail
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: para]
        (str as NSString).draw(in: CGRect(x: x, y: heightPt - topY - height, width: width, height: height), withAttributes: attrs)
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
        let img = base.withSymbolConfiguration(.init(pointSize: pointSize, weight: weight)) ?? base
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

    func bezelPath(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, earR: CGFloat, botR: CGFloat) -> CGMutablePath {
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
        _ c: CGContext, rect: CGRect, radius: CGFloat, fill: CGColor? = nil, stroke: CGColor? = nil,
        lineWidth: CGFloat = 0.75, shadowColor: CGColor? = nil, shadowY: CGFloat = 12, shadowBlur: CGFloat = 24
    ) {
        let path = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
        if let fill {
            c.saveGState()
            if let shadowColor { c.setShadow(offset: CGSize(width: 0, height: shadowY), blur: shadowBlur, color: shadowColor) }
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
        let grad = CGGradient(colorsSpace: colorSpace, colors: [color, color.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
        c.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: endRadius, options: [.drawsBeforeStartLocation])
    }

    func drawGlowDot(_ c: CGContext, cx: CGFloat, cy: CGFloat, r: CGFloat, color: CGColor, glowAlpha: CGFloat) {
        if glowAlpha > 0 { drawRadialGlow(c, center: CGPoint(x: cx, y: cy), endRadius: r * 3.6, color: color.copy(alpha: glowAlpha)!) }
        c.setFillColor(color)
        c.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    }

    func drawCheckmark(_ c: CGContext, x: CGFloat, y: CGFloat, size: CGFloat, color: CGColor, lineWidth: CGFloat) {
        c.setFillColor(color)
        c.fillEllipse(in: CGRect(x: x, y: y, width: size, height: size))
        c.setStrokeColor(CGColor(red: 0.02, green: 0.02, blue: 0.03, alpha: 1.0))
        c.setLineWidth(lineWidth)
        c.setLineCap(.round)
        c.setLineJoin(.round)
        c.move(to: CGPoint(x: x + size * 0.26, y: y + size * 0.51))
        c.addLine(to: CGPoint(x: x + size * 0.43, y: y + size * 0.69))
        c.addLine(to: CGPoint(x: x + size * 0.75, y: y + size * 0.33))
        c.strokePath()
    }

    func drawVaultMark(_ c: CGContext, x: CGFloat, y: CGFloat, size: CGFloat, lightSurface: Bool) {
        let cx = x + size * 0.5, cy = y + size * 0.5, rx = size * 0.44, ry = size * 0.48
        let outer = CGMutablePath()
        outer.move(to: CGPoint(x: cx, y: cy - ry))
        outer.addLine(to: CGPoint(x: cx + rx, y: cy - ry * 0.42))
        outer.addLine(to: CGPoint(x: cx + rx, y: cy + ry * 0.42))
        outer.addLine(to: CGPoint(x: cx, y: cy + ry))
        outer.addLine(to: CGPoint(x: cx - rx, y: cy + ry * 0.42))
        outer.addLine(to: CGPoint(x: cx - rx, y: cy - ry * 0.42))
        outer.closeSubpath()
        c.setFillColor(lightSurface ? CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.14) : CGColor(red: 0.67, green: 0.61, blue: 0.98, alpha: 0.22))
        c.addPath(outer); c.fillPath()
        c.setStrokeColor(lightSurface ? CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.72) : CGColor(red: 0.78, green: 0.72, blue: 0.99, alpha: 0.82))
        c.setLineWidth(1.0); c.addPath(outer); c.strokePath()

        let inner = CGMutablePath()
        inner.move(to: CGPoint(x: cx, y: cy - ry * 0.46))
        inner.addLine(to: CGPoint(x: cx + rx * 0.46, y: cy))
        inner.addLine(to: CGPoint(x: cx, y: cy + ry * 0.46))
        inner.addLine(to: CGPoint(x: cx - rx * 0.46, y: cy))
        inner.closeSubpath()
        c.setFillColor(lightSurface ? CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.88) : CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.90))
        c.addPath(inner); c.fillPath()
    }

    let violetGlowCG = CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 1.0)
    let irisBrandCG = CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 1.0)
    let doneVioletCG = CGColor(red: 0.533, green: 0.486, blue: 0.690, alpha: 1.0)
    let doneLightCG = CGColor(red: 0.431, green: 0.384, blue: 0.569, alpha: 1.0)

    let violetGlowNS = NSColor(calibratedRed: 0.72, green: 0.58, blue: 0.98, alpha: 1.0)
    let violetBrightNS = NSColor(calibratedRed: 0.87, green: 0.80, blue: 1.00, alpha: 1.0)
    let irisDeepNS = NSColor(calibratedRed: 0.357, green: 0.129, blue: 0.714, alpha: 1.0)
    let irisPrimaryNS = NSColor(calibratedRed: 0.427, green: 0.157, blue: 0.851, alpha: 1.0)
    let tasksHeadingNS = NSColor(calibratedRed: 0.486, green: 0.361, blue: 0.749, alpha: 1.0)
    let doneTextNS = NSColor(calibratedRed: 0.502, green: 0.463, blue: 0.608, alpha: 1.0)
    let inkPrimaryNS = NSColor(calibratedRed: 0.118, green: 0.106, blue: 0.180, alpha: 1.0)
    let inkSecondaryNS = NSColor(calibratedRed: 0.392, green: 0.365, blue: 0.471, alpha: 1.0)
    let todoTintNS = NSColor(calibratedRed: 0.73, green: 0.66, blue: 0.99, alpha: 1.0)

    let stageRect = CGRect(x: 36, y: 36, width: 724, height: 648)
    let drawerW: CGFloat = 446, earW: CGFloat = 14
    let shellW = drawerW + earW * 2
    let shellX = stageRect.minX + (stageRect.width - shellW) / 2
    let shellY = stageRect.minY, shellH: CGFloat = 560
    let innerX = shellX + earW + 16, innerW = drawerW - 32

    let rightX: CGFloat = 784, rightW: CGFloat = 460
    let card1Rect = CGRect(x: rightX, y: 36, width: rightW, height: 176)
    let card2Rect = CGRect(x: rightX, y: 230, width: rightW, height: 284)
    let card3Rect = CGRect(x: rightX, y: 532, width: rightW, height: 152)

    let cardFill = CGColor(red: 1, green: 1, blue: 1, alpha: 0.86)
    let cardStroke = CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.13)
    let cardShadow = CGColor(red: 0.165, green: 0.086, blue: 0.345, alpha: 0.085)

    // Measure pill widths around dot + label so EN and ZH badges keep symmetric padding.
    let pillFont = NSFont.systemFont(ofSize: 11.5, weight: .medium)
    let pillTextW = (copy.stagePillLabel as NSString).size(withAttributes: [.font: pillFont]).width
    let pillW = ceil(pillTextW) + 42
    let pillX = stageRect.minX + (stageRect.width - pillW) / 2
    let focusBadgeFont = NSFont.systemFont(ofSize: 10, weight: .medium)
    let focusBadgeTextW = (copy.focusingBadge as NSString).size(withAttributes: [.font: focusBadgeFont]).width
    let focusBadgeW = ceil(focusBadgeTextW) + 30
    let focusBadgeX = innerX + innerW - 10 - focusBadgeW

    drawVectors { c in
        let outerPath = CGPath(roundedRect: CGRect(x: 0, y: 0, width: widthPt, height: heightPt), cornerWidth: 24, cornerHeight: 24, transform: nil)
        c.addPath(outerPath); c.clip()

        let bgGrad = CGGradient(colorsSpace: colorSpace, colors: [
            CGColor(red: 0.980, green: 0.976, blue: 1.000, alpha: 1.0),
            CGColor(red: 0.945, green: 0.929, blue: 0.984, alpha: 1.0),
            CGColor(red: 0.906, green: 0.878, blue: 0.973, alpha: 1.0)
        ] as CFArray, locations: [0.0, 0.52, 1.0])!
        c.drawLinearGradient(bgGrad, start: .zero, end: CGPoint(x: widthPt, y: heightPt), options: [])
        drawRadialGlow(c, center: CGPoint(x: 180, y: 90), endRadius: 360, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.88))
        drawRadialGlow(c, center: CGPoint(x: 280, y: 580), endRadius: 420, color: CGColor(red: 0.486, green: 0.227, blue: 0.929, alpha: 0.11))
        drawRadialGlow(c, center: CGPoint(x: 1120, y: 120), endRadius: 380, color: CGColor(red: 0.545, green: 0.361, blue: 0.965, alpha: 0.10))

        drawRoundBox(c, rect: stageRect, radius: 20, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 1), shadowColor: CGColor(red: 0.145, green: 0.078, blue: 0.290, alpha: 0.13), shadowY: 16, shadowBlur: 36)
        c.saveGState()
        let stagePath = CGPath(roundedRect: stageRect, cornerWidth: 20, cornerHeight: 20, transform: nil)
        c.addPath(stagePath); c.clip()

        let deskGrad = CGGradient(colorsSpace: colorSpace, colors: [
            CGColor(red: 0.992, green: 0.990, blue: 1.000, alpha: 1.0),
            CGColor(red: 0.949, green: 0.933, blue: 0.992, alpha: 1.0),
            CGColor(red: 0.894, green: 0.859, blue: 0.980, alpha: 1.0)
        ] as CFArray, locations: [0.0, 0.55, 1.0])!
        c.drawLinearGradient(deskGrad, start: CGPoint(x: stageRect.minX, y: stageRect.minY), end: CGPoint(x: stageRect.maxX, y: stageRect.maxY), options: [])
        drawRadialGlow(c, center: CGPoint(x: stageRect.minX + 110, y: stageRect.maxY - 90), endRadius: 310, color: CGColor(red: 0.655, green: 0.545, blue: 0.980, alpha: 0.24))
        drawRadialGlow(c, center: CGPoint(x: stageRect.maxX - 90, y: stageRect.minY + 180), endRadius: 290, color: CGColor(red: 0.773, green: 0.710, blue: 0.992, alpha: 0.28))

        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.74))
        c.fill(CGRect(x: stageRect.minX, y: stageRect.minY, width: stageRect.width, height: 32))
        c.setFillColor(CGColor(red: 0.118, green: 0.106, blue: 0.180, alpha: 0.08))
        c.fill(CGRect(x: stageRect.minX, y: stageRect.minY + 31.5, width: stageRect.width, height: 0.5))

        drawGlowDot(c, cx: stageRect.maxX - 78, cy: stageRect.minY + 16, r: 2.5, color: doneLightCG, glowAlpha: 0.14)
        drawGlowDot(c, cx: stageRect.maxX - 68, cy: stageRect.minY + 16, r: 2.5, color: irisBrandCG, glowAlpha: 0.38)
        drawGlowDot(c, cx: stageRect.maxX - 58, cy: stageRect.minY + 16, r: 2.2, color: CGColor(red: 0.118, green: 0.106, blue: 0.180, alpha: 0.26), glowAlpha: 0)

        let drawerPath = bezelPath(x: shellX, y: shellY, w: shellW, h: shellH, earR: earW, botR: 22)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: 22), blur: 44, color: CGColor(red: 0.09, green: 0.04, blue: 0.20, alpha: 0.34))
        c.setFillColor(CGColor(red: 0.024, green: 0.022, blue: 0.036, alpha: 1.0))
        c.addPath(drawerPath); c.fillPath()
        c.restoreGState()
        c.setStrokeColor(CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.22))
        c.setLineWidth(0.85); c.addPath(drawerPath); c.strokePath()

        drawRoundBox(c, rect: CGRect(x: innerX, y: shellY + 78, width: innerW, height: 46), radius: 11, fill: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.11), stroke: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.46), lineWidth: 0.95)
        c.setStrokeColor(CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.85))
        c.setLineWidth(1.5); c.strokeEllipse(in: CGRect(x: innerX + 34, y: shellY + 93, width: 16, height: 16))
        drawRoundBox(c, rect: CGRect(x: focusBadgeX, y: shellY + 90, width: focusBadgeW, height: 22), radius: 11, fill: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.18))
        drawGlowDot(c, cx: focusBadgeX + 12, cy: shellY + 101, r: 2.8, color: violetGlowCG, glowAlpha: 0.70)

        drawRoundBox(c, rect: CGRect(x: innerX, y: shellY + 132, width: innerW, height: 42), radius: 11, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.045), stroke: CGColor(red: 1, green: 1, blue: 1, alpha: 0.065), lineWidth: 0.55)
        drawCheckmark(c, x: innerX + 34, y: shellY + 145, size: 16, color: doneVioletCG, lineWidth: 1.8)

        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.09))
        c.fill(CGRect(x: innerX, y: shellY + 192, width: innerW, height: 0.6))
        drawRoundBox(c, rect: CGRect(x: innerX, y: shellY + 206, width: 44, height: 22), radius: 11, fill: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.18), stroke: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.28), lineWidth: 0.6)

        drawCheckmark(c, x: innerX + 8, y: shellY + 252, size: 15, color: doneVioletCG, lineWidth: 1.7)
        drawRoundBox(c, rect: CGRect(x: innerX, y: shellY + 284, width: innerW, height: 38), radius: 9, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.055))
        c.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.45))
        c.setLineWidth(1.4); c.strokeEllipse(in: CGRect(x: innerX + 8, y: shellY + 295.5, width: 15, height: 15))
        drawRoundBox(c, rect: CGRect(x: innerX + 14, y: shellY + 338, width: 2.5, height: 14), radius: 1.25, fill: CGColor(red: 0.62, green: 0.58, blue: 0.76, alpha: 0.55))

        drawRoundBox(c, rect: CGRect(x: innerX, y: shellY + 464, width: innerW, height: 40), radius: 10, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.068), stroke: CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.28), lineWidth: 0.75)
        drawRoundBox(c, rect: CGRect(x: innerX + 10, y: shellY + 474, width: 42, height: 20), radius: 5.5, fill: CGColor(red: 0.49, green: 0.30, blue: 0.93, alpha: 0.28))
        drawVaultMark(c, x: innerX, y: shellY + 522, size: 13, lightSurface: false)

        drawRoundBox(c, rect: CGRect(x: pillX, y: stageRect.maxY - 46, width: pillW, height: 28), radius: 14, fill: CGColor(red: 1, green: 1, blue: 1, alpha: 0.80), stroke: CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.18), lineWidth: 0.8)
        drawGlowDot(c, cx: pillX + 17, cy: stageRect.maxY - 32, r: 3.0, color: irisBrandCG, glowAlpha: 0.35)

        c.restoreGState()
        c.setStrokeColor(CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.16))
        c.setLineWidth(1.0); c.addPath(stagePath); c.strokePath()

        // Right Bento Card 1: Notch-Flush Strip
        drawRoundBox(c, rect: card1Rect, radius: 20, fill: cardFill, stroke: cardStroke, lineWidth: 1.0, shadowColor: cardShadow, shadowY: 10, shadowBlur: 24)
        let barBox = CGRect(x: card1Rect.minX + 20, y: card1Rect.minY + 20, width: card1Rect.width - 40, height: 58)
        drawRoundBox(c, rect: barBox, radius: 12, fill: CGColor(red: 0.953, green: 0.937, blue: 0.992, alpha: 1.0), stroke: CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.14), lineWidth: 0.75)

        c.saveGState()
        c.addPath(CGPath(roundedRect: barBox, cornerWidth: 12, cornerHeight: 12, transform: nil)); c.clip()
        let miniBarH: CGFloat = 34
        c.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.86))
        c.fill(CGRect(x: barBox.minX, y: barBox.minY, width: barBox.width, height: miniBarH))
        c.setFillColor(CGColor(red: 0.118, green: 0.106, blue: 0.180, alpha: 0.08))
        c.fill(CGRect(x: barBox.minX, y: barBox.minY + miniBarH - 0.5, width: barBox.width, height: 0.5))

        let stripLeftW: CGFloat = 158, notchW: CGFloat = 66, stripRightW: CGFloat = 10
        let stripX = barBox.minX + 34
        let stripPath = bezelPath(x: stripX, y: barBox.minY, w: stripLeftW + notchW + stripRightW, h: miniBarH, earR: 7, botR: 10)
        c.setFillColor(CGColor(red: 0.024, green: 0.022, blue: 0.036, alpha: 1.0))
        c.addPath(stripPath); c.fillPath()
        drawGlowDot(c, cx: stripX + 18, cy: barBox.minY + 17, r: 2.5, color: doneVioletCG, glowAlpha: 0.20)
        drawGlowDot(c, cx: stripX + 27, cy: barBox.minY + 17, r: 2.5, color: violetGlowCG, glowAlpha: 0.72)
        drawGlowDot(c, cx: stripX + 36, cy: barBox.minY + 17, r: 2.2, color: CGColor(red: 1, green: 1, blue: 1, alpha: 0.34), glowAlpha: 0)

        let lensX = stripX + stripLeftW + notchW / 2, lensY = barBox.minY + 17
        c.setFillColor(CGColor(red: 0.16, green: 0.15, blue: 0.24, alpha: 0.95))
        c.fillEllipse(in: CGRect(x: lensX - 4.0, y: lensY - 4.0, width: 8.0, height: 8.0))
        c.setFillColor(CGColor(red: 0.05, green: 0.05, blue: 0.14, alpha: 1.0))
        c.fillEllipse(in: CGRect(x: lensX - 2.1, y: lensY - 2.1, width: 4.2, height: 4.2))
        c.setFillColor(CGColor(red: 0.72, green: 0.58, blue: 0.98, alpha: 0.52))
        c.fillEllipse(in: CGRect(x: lensX - 0.8, y: lensY - 1.0, width: 1.3, height: 1.3))
        c.restoreGState()

        // Right Bento Card 2: Single Markdown File
        drawRoundBox(c, rect: card2Rect, radius: 20, fill: cardFill, stroke: cardStroke, lineWidth: 1.0, shadowColor: cardShadow, shadowY: 10, shadowBlur: 24)
        let codeBox = CGRect(x: card2Rect.minX + 20, y: card2Rect.minY + 20, width: card2Rect.width - 40, height: 184)
        drawRoundBox(c, rect: codeBox, radius: 12, fill: CGColor(red: 0.973, green: 0.965, blue: 0.996, alpha: 1.0), stroke: CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.14), lineWidth: 0.75)
        drawVaultMark(c, x: card2Rect.maxX - 42, y: card2Rect.minY + 224, size: 20, lightSurface: true)

        // Right Bento Card 3: Keyboard-First & Safe
        drawRoundBox(c, rect: card3Rect, radius: 20, fill: cardFill, stroke: cardStroke, lineWidth: 1.0, shadowColor: cardShadow, shadowY: 10, shadowBlur: 24)
        let chipW: CGFloat = 132, chipGap: CGFloat = 12
        for idx in 0..<3 {
            let cx = card3Rect.minX + 20 + CGFloat(idx) * (chipW + chipGap)
            let chipRect = CGRect(x: cx, y: card3Rect.minY + 74, width: chipW, height: 58)
            drawRoundBox(c, rect: chipRect, radius: 12, fill: CGColor(red: 0.973, green: 0.965, blue: 0.996, alpha: 1.0), stroke: CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.14), lineWidth: 0.75)
            let capRect = CGRect(x: cx + (chipW - 82) / 2, y: chipRect.minY + 8, width: 82, height: 24)
            drawRoundBox(c, rect: capRect, radius: 6.5, fill: CGColor(red: 0.929, green: 0.914, blue: 0.996, alpha: 1.0), stroke: CGColor(red: 0.769, green: 0.710, blue: 0.992, alpha: 0.90), lineWidth: 0.75)
        }

        c.setStrokeColor(CGColor(red: 0.427, green: 0.157, blue: 0.851, alpha: 0.14))
        c.setLineWidth(1.2); c.addPath(outerPath); c.strokePath()
    }

    drawText("Finder   File   Edit", x: stageRect.minX + 16, topY: stageRect.minY + 8, width: 118, font: .systemFont(ofSize: 11.5, weight: .medium), color: inkPrimaryNS.withAlphaComponent(0.76))
    drawText("10:24", x: stageRect.maxX - 54, topY: stageRect.minY + 8, width: 40, font: .monospacedDigitSystemFont(ofSize: 11.5, weight: .medium), color: inkPrimaryNS.withAlphaComponent(0.78), align: .right)

    drawSFSymbol("calendar", x: innerX, topY: shellY + 12.5, pointSize: 10.5, weight: .semibold, color: NSColor(white: 0.76, alpha: 1))
    drawSFSymbol("archivebox", x: innerX + innerW - 56, topY: shellY + 12.5, pointSize: 10.5, weight: .medium, color: NSColor(white: 0.60, alpha: 1))
    drawSFSymbol("pin", x: innerX + innerW - 34, topY: shellY + 12.5, pointSize: 10.5, weight: .medium, color: NSColor(white: 0.60, alpha: 1))
    drawSFSymbol("gearshape", x: innerX + innerW - 14, topY: shellY + 12.5, pointSize: 10.5, weight: .medium, color: NSColor(white: 0.60, alpha: 1))
    drawSFSymbol("eye.slash", x: innerX + innerW - 16, topY: shellY + 209, pointSize: 10, weight: .medium, color: NSColor(white: 0.54, alpha: 1))

    drawText(copy.dateHeader, x: innerX + 16, topY: shellY + 11.5, width: 180, font: .systemFont(ofSize: 12, weight: .medium), color: NSColor(white: 0.80, alpha: 1))
    drawText("BIG 3", x: innerX, topY: shellY + 51, width: 46, font: .systemFont(ofSize: 10.5, weight: .bold), color: violetGlowNS)
    drawText("1 / 2", x: innerX + 46, topY: shellY + 51, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium), color: NSColor(white: 0.50, alpha: 1))

    drawText("01", x: innerX + 10, topY: shellY + 93, width: 22, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold), color: violetGlowNS.withAlphaComponent(0.78))
    drawText(copy.big3FocusText, x: innerX + 58, topY: shellY + 91, width: innerW - 146, font: .systemFont(ofSize: 13.5, weight: .medium), color: violetBrightNS)
    drawText(copy.focusingBadge, x: focusBadgeX + 20, topY: shellY + 93, width: focusBadgeTextW + 4, font: focusBadgeFont, color: violetBrightNS)

    drawText("02", x: innerX + 10, topY: shellY + 145, width: 22, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .semibold), color: violetGlowNS.withAlphaComponent(0.48))
    drawText(copy.big3DoneText, x: innerX + 58, topY: shellY + 143, width: innerW - 76, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.48, alpha: 1), strikethrough: true)

    drawText(copy.filterAll, x: innerX, topY: shellY + 209, width: 44, font: .systemFont(ofSize: 11, weight: .medium), color: violetBrightNS, align: .center)
    drawText(copy.filterTasks, x: innerX + 54, topY: shellY + 209, width: 44, font: .systemFont(ofSize: 11, weight: .regular), color: NSColor(white: 0.52, alpha: 1))
    drawText(copy.filterNotes, x: innerX + 102, topY: shellY + 209, width: 44, font: .systemFont(ofSize: 11, weight: .regular), color: NSColor(white: 0.52, alpha: 1))
    drawText(copy.clearDone, x: innerX + innerW - 50, topY: shellY + 209, width: 24, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium), color: NSColor(white: 0.48, alpha: 1), align: .right)

    drawText(copy.inboxDoneText, x: innerX + 34, topY: shellY + 250, width: innerW - 86, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.48, alpha: 1), strikethrough: true)
    drawText("09:42", x: innerX + innerW - 44, topY: shellY + 252, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular), color: NSColor(white: 0.34, alpha: 1), align: .right)
    drawText(copy.inboxTodoText, x: innerX + 34, topY: shellY + 294, width: innerW - 86, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.93, alpha: 1))
    drawText("10:15", x: innerX + innerW - 44, topY: shellY + 296, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular), color: NSColor(white: 0.38, alpha: 1), align: .right)
    drawText(copy.inboxNoteText, x: innerX + 34, topY: shellY + 336, width: innerW - 86, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.87, alpha: 1))
    drawText("10:22", x: innerX + innerW - 44, topY: shellY + 338, width: 40, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .regular), color: NSColor(white: 0.34, alpha: 1), align: .right)

    drawText(copy.todoBadge, x: innerX + 10, topY: shellY + 476, width: 42, font: .systemFont(ofSize: 10, weight: .semibold), color: todoTintNS, align: .center)
    drawText(copy.capturePlaceholder, x: innerX + 62, topY: shellY + 475, width: innerW - 74, font: .systemFont(ofSize: 13, weight: .regular), color: NSColor(white: 0.40, alpha: 1))
    drawText("2026-12-15.md", x: innerX + 20, topY: shellY + 520, width: 140, font: .systemFont(ofSize: 11, weight: .regular), color: NSColor(white: 0.46, alpha: 1))
    drawText("⌥ Space", x: innerX + innerW - 70, topY: shellY + 520, width: 70, font: .monospacedSystemFont(ofSize: 10.5, weight: .medium), color: violetGlowNS.withAlphaComponent(0.55), align: .right)

    drawText(copy.stagePillLabel, x: pillX + 28, topY: stageRect.maxY - 39.5, width: pillTextW + 4, font: pillFont, color: inkPrimaryNS.withAlphaComponent(0.84))

    let barBoxX = card1Rect.minX + 20, barBoxY = card1Rect.minY + 20
    drawText(copy.collapsedFocusSnippet, x: barBoxX + 82, topY: barBoxY + 9, width: 108, font: .systemFont(ofSize: 10.5, weight: .medium), color: violetBrightNS)
    drawSFSymbol("wifi", x: barBoxX + 312, topY: barBoxY + 11, pointSize: 10, weight: .medium, color: inkPrimaryNS.withAlphaComponent(0.58))
    drawSFSymbol("battery.100", x: barBoxX + 334, topY: barBoxY + 11, pointSize: 10, weight: .medium, color: inkPrimaryNS.withAlphaComponent(0.58))
    drawText("10:24", x: barBoxX + 362, topY: barBoxY + 9.5, width: 44, font: .monospacedDigitSystemFont(ofSize: 10.5, weight: .medium), color: inkPrimaryNS.withAlphaComponent(0.68), align: .right)
    drawText(copy.stripTitle, x: card1Rect.minX + 22, topY: card1Rect.minY + 100, width: rightW - 44, font: .systemFont(ofSize: 15, weight: .semibold), color: inkPrimaryNS)
    drawText(copy.stripSub, x: card1Rect.minX + 22, topY: card1Rect.minY + 126, width: rightW - 44, font: .systemFont(ofSize: 12.5, weight: .regular), color: inkSecondaryNS)

    let monoSmall = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
    let monoBold = NSFont.monospacedSystemFont(ofSize: 11, weight: .semibold)
    let codeX = card2Rect.minX + 34, codeW = card2Rect.width - 68, codeTop = card2Rect.minY + 30
    drawText(copy.mdTitle, x: codeX, topY: codeTop, width: codeW, font: monoBold, color: inkPrimaryNS)
    drawText("## Big 3", x: codeX, topY: codeTop + 21, width: codeW, font: monoBold, color: irisPrimaryNS)
    drawText(copy.mdBig3One, x: codeX, topY: codeTop + 38, width: codeW, font: monoSmall, color: inkPrimaryNS.withAlphaComponent(0.86))
    drawText(copy.mdBig3Two, x: codeX, topY: codeTop + 55, width: codeW, font: monoSmall, color: doneTextNS)
    drawText("## Tasks", x: codeX, topY: codeTop + 76, width: codeW, font: monoBold, color: tasksHeadingNS)
    drawText(copy.mdTaskDone, x: codeX, topY: codeTop + 93, width: codeW, font: monoSmall, color: doneTextNS)
    drawText(copy.mdTaskOne, x: codeX, topY: codeTop + 110, width: codeW, font: monoSmall, color: inkPrimaryNS.withAlphaComponent(0.84))
    drawText("## Notes", x: codeX, topY: codeTop + 131, width: codeW, font: monoBold, color: inkSecondaryNS)
    drawText(copy.mdNoteOne, x: codeX, topY: codeTop + 148, width: codeW, font: monoSmall, color: inkSecondaryNS)
    drawText(copy.mdCardTitle, x: card2Rect.minX + 22, topY: card2Rect.minY + 219, width: rightW - 76, font: .systemFont(ofSize: 15, weight: .semibold), color: inkPrimaryNS)
    drawText(copy.mdCardSub, x: card2Rect.minX + 22, topY: card2Rect.minY + 245, width: rightW - 44, font: .systemFont(ofSize: 12.5, weight: .regular), color: inkSecondaryNS)

    drawText(copy.flowTitle, x: card3Rect.minX + 22, topY: card3Rect.minY + 18, width: rightW - 44, font: .systemFont(ofSize: 15, weight: .semibold), color: inkPrimaryNS)
    drawText(copy.flowSub, x: card3Rect.minX + 22, topY: card3Rect.minY + 42, width: rightW - 44, font: .systemFont(ofSize: 12, weight: .regular), color: inkSecondaryNS)

    let chips: [(String, String)] = [("⌥ Space", copy.chip1Label), ("⌘ Z", copy.chip2Label), ("@10:15", copy.chip3Label)]
    for (idx, item) in chips.enumerated() {
        let cx = card3Rect.minX + 20 + CGFloat(idx) * 144
        drawText(item.0, x: cx, topY: card3Rect.minY + 85.5, width: 132, font: .monospacedSystemFont(ofSize: 10.5, weight: .semibold), color: irisDeepNS, align: .center)
        drawText(item.1, x: cx, topY: card3Rect.minY + 110.5, width: 132, font: .systemFont(ofSize: 11.5, weight: .medium), color: inkPrimaryNS.withAlphaComponent(0.84), align: .center)
    }

    NSGraphicsContext.restoreGraphicsState()

    let url = URL(fileURLWithPath: outputPath)
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let pngData = rep.representation(using: .png, properties: [:]) else { fatalError("PNG encoding failed") }
    try pngData.write(to: url)
    print("Generated hero: \(outputPath) (\(widthPx)x\(heightPx))")
}

try renderHero(copy: enCopy, outputPath: "docs/hero-en.png")
try renderHero(copy: zhCopy, outputPath: "docs/hero-zh.png")
