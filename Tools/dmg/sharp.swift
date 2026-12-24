import AppKit
// sharp <1x.png> <2x.png>: every 1x pixel must be exactly a 2 x 2 block at 2x, apart from the line of real text
func load(_ p: String) -> (Int, Int, [UInt8]) { let i = NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: p)))!.cgImage!; var d = [UInt8](repeating: 0, count: i.width * i.height * 4)
    CGContext(data: &d, width: i.width, height: i.height, bitsPerComponent: 8, bytesPerRow: i.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!.draw(i, in: CGRect(x: 0, y: 0, width: i.width, height: i.height)); return (i.width, i.height, d) }
let (w, h, a) = load(CommandLine.arguments[1]), (w2, _, b) = load(CommandLine.arguments[2]); var off = 0, inText = 0
for y in 0..<h { for x in 0..<w { var worst = 0
    for (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1)] { for c in 0..<3 { worst = max(worst, abs(Int(a[(y * w + x) * 4 + c]) - Int(b[((y * 2 + dy) * w2 + x * 2 + dx) * 4 + c]))) } }
    if worst > 3 { if (340...364).contains(y) { inText += 1 } else { off += 1 } } } }
print("blurred pixels outside the text line:", off, "| in the text line, where smooth letters are normal:", inText)
func light(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
let p = (Int(288) * w + 80) * 4, plate = light(Double(a[p]) / 255)
print("plate color", a[p], a[p + 1], a[p + 2], String(format: "| black name %.2f : 1, white name %.2f : 1", (plate + 0.05) / 0.05, 1.05 / (plate + 0.05)))
