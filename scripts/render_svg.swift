// Renders an SVG to a transparent PNG: swift scripts/render_svg.swift in.svg out.png <width> [height]
import AppKit
let a = CommandLine.arguments
guard a.count >= 4, let img = NSImage(contentsOfFile: a[1]), let size = Int(a[3]) else {
    FileHandle.standardError.write("usage: render_svg in.svg out.png size\n".data(using: .utf8)!); exit(1)
}
let height = a.count >= 5 ? Int(a[4]) ?? size : size
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: height, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
img.draw(in: NSRect(x: 0, y: 0, width: size, height: height))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
