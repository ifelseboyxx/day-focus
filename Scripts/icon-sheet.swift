import AppKit
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("Usage: icon-sheet.swift <out.png> <in.png>...\n", stderr)
    exit(1)
}

let images = args.dropFirst(2).compactMap { path -> (rep: NSBitmapImageRep, image: NSImage)? in
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
          let rep = NSBitmapImageRep(data: data) else {
        return nil
    }
    let image = NSImage(size: NSSize(width: rep.pixelsWide, height: rep.pixelsHigh))
    image.addRepresentation(rep)
    return (rep, image)
}

let gap = 48
let height = (images.map(\.rep.pixelsHigh).max() ?? 0) + gap * 2
let width = images.reduce(gap) { $0 + $1.rep.pixelsWide + gap }

guard let sheet = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: width,
    pixelsHigh: height,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
) else {
    fputs("Failed to allocate sheet bitmap\n", stderr)
    exit(1)
}

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: sheet)
NSColor(white: 0.55, alpha: 1).setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()

var x = gap
for (rep, image) in images {
    let y = (height - rep.pixelsHigh) / 2
    image.draw(
        in: NSRect(x: x, y: y, width: rep.pixelsWide, height: rep.pixelsHigh),
        from: .zero,
        operation: .sourceOver,
        fraction: 1
    )
    x += rep.pixelsWide + gap
}
NSGraphicsContext.current = nil
NSGraphicsContext.restoreGraphicsState()

guard let png = sheet.representation(using: .png, properties: [:]) else {
    fputs("Failed to encode sheet PNG\n", stderr)
    exit(1)
}
try png.write(to: URL(fileURLWithPath: args[1]))
