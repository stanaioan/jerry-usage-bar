import AppKit
// sheet <out.png> <columns> <pictures...>
let a = CommandLine.arguments, columns = Int(a[2])!, images = a.dropFirst(3).map { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: $0)))! }
let w = images[0].pixelsWide, h = images[0].pixelsHigh, rows = (images.count + columns - 1) / columns
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w * columns + 10 * (columns - 1), pixelsHigh: h * rows + 10 * (rows - 1), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); NSColor.systemTeal.setFill(); NSRect(x: 0, y: 0, width: rep.pixelsWide, height: rep.pixelsHigh).fill()
for (i, image) in images.enumerated() { image.draw(in: NSRect(x: (i % columns) * (w + 10), y: rep.pixelsHigh - (i / columns + 1) * h - i / columns * 10, width: w, height: h)) }
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[1]))
