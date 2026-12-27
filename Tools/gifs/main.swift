import SwiftUI
// Draws the app's own views, one picture after the other, without the holiday look.
//   frames <hero|mood> <folder>   raw RGBA pictures of one loop (pictures.rgba, info.txt)
//   search <mood> <period>        where a loop can close with the smallest change
let args = CommandLine.arguments, app = NSApplication.shared; app.setActivationPolicy(.prohibited)

struct Picture { let width: Int, height: Int; var data: [UInt8] }
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!
func picture(_ image: CGImage) -> Picture {
    var data = [UInt8](repeating: 0, count: image.width * image.height * 4)
    let context = CGContext(data: &data, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.setBlendMode(.copy); context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return Picture(width: image.width, height: image.height, data: data)
}

/// Only the scene strip, at picture `n` (12 a second).
func strip(_ mood: Mood, _ n: Int, scale: CGFloat = 2) -> Picture {
    let renderer = ImageRenderer(content: SceneView(scene: Scenes.scene(for: mood), time: Double(n) / SceneStrip.picturesPerSecond, isHoliday: false).frame(width: 400).background(Theme.background))
    renderer.scale = scale
    return picture(renderer.cgImage!)
}

/// The whole popover with made-up numbers. The strip in it runs on a timer, so the same strip is put on top at the right time.
let now = Date.now
let usage = UsageSnapshot(
    session: UsageWindow(percent: 92, resetsAt: now + 84 * 60 - 10), week: UsageWindow(percent: 46, resetsAt: now + (3 * 24 + 4) * 3600 - 10), updatedAt: now - 70)
let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
func hero(_ n: Int?) -> Picture {
    var popover = picture(popover(n, in: window))
    // The small snails change every 6 pictures, half a second, in step with the big one.
    if let n, n / 6 % 2 == 1 { popover.data.replaceSubrange(belowStrip..., with: secondCrawl[belowStrip...]) }
    return popover
}

/// The app moves the small snails only while its window can be seen. This one always says so, but never is on screen.
final class SeenWindow: NSWindow { override var occlusionState: NSWindow.OcclusionState { .visible } }
let belowStrip = Int(SceneStage.height) * 2 * 800 * 4
/// The popover after the app's own timer has moved both small snails for the first time.
let secondCrawl: [UInt8] = {
    let host = popover(nil, in: SeenWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false))
    let first = picture(host).data[belowStrip...], end = Date.now + 3
    while picture(host).data[belowStrip...] == first {
        guard Date.now < end else { fatalError("the small snails do not move. Is Reduce Motion on?") }
        RunLoop.main.run(until: .now + 0.02)
    }
    RunLoop.main.run(until: .now + 0.1) // so that both have moved
    return picture(host).data
}()

func popover(_ n: Int?, in window: NSWindow) -> NSView {
    let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
    let view = UsagePopover(usage: usage, now: now, isHoliday: false)
        .overlay(alignment: .top) { if let n { SceneView(scene: Scenes.scene(for: .empty), time: Double(n) / SceneStrip.picturesPerSecond, isHoliday: false) } }
        .clipShape(shape).overlay(shape.strokeBorder(.white.opacity(0.25), lineWidth: 1))
    let host = NSHostingView(rootView: view)
    window.isOpaque = false; window.backgroundColor = .clear; window.contentView = host; window.setContentSize(host.fittingSize)
    host.layoutSubtreeIfNeeded()
    return host
}
func picture(_ host: NSView) -> Picture {
    let size = host.bounds.size
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0)!.retagging(with: .sRGB)!
    rep.size = size; host.cacheDisplay(in: host.bounds, to: rep)
    return picture(rep.cgImage!)
}

func difference(_ a: Picture, _ b: Picture) -> (gray: Int, colored: Int) {
    var gray = 0, colored = 0
    for i in stride(from: 0, to: a.data.count, by: 4) {
        let d = abs(Int(a.data[i]) - Int(b.data[i])) + abs(Int(a.data[i + 1]) - Int(b.data[i + 1])) + abs(Int(a.data[i + 2]) - Int(b.data[i + 2]))
        guard d > 0 else { continue }
        gray += d
        // Only Jerry has colors, so this tells whether he is the same in both.
        func isColored(_ p: Picture) -> Bool { abs(Int(p.data[i]) - Int(p.data[i + 1])) > 6 || abs(Int(p.data[i + 1]) - Int(p.data[i + 2])) > 6 }
        if isColored(a) || isColored(b) { colored += 1 }
    }
    return (gray / 3, colored)
}
func mood(_ name: String) -> Mood { Mood.allCases.first { "\($0)" == name }! }

switch args[1] {
case "probe":
    let a = strip(.calm, 24); print("strip", a.width, a.height, "alpha min", stride(from: 3, to: a.data.count, by: 4).map { a.data[$0] }.min()!)
    let t = Date.now, h = hero(nil), h0 = hero(0); print("hero", h.width, h.height, "same with the strip on top:", difference(h, h0), "seconds", Date.now.timeIntervalSince(t))
    func has(_ p: Picture, _ c: [UInt8]) -> Int { stride(from: 0, to: p.data.count, by: 4).filter { Array(p.data[$0..<$0 + 3]) == c }.count }
    print("exact colors in the hero: bar orange", has(h, [0xD9, 0x77, 0x57]), "red", has(h, [0xF2, 0x48, 0x3D]), "| cap in strip", has(a, [0xD9, 0x77, 0x57]))
    var colors = Set<[UInt8]>(); for i in stride(from: 0, to: h0.data.count, by: 4) { colors.insert(Array(h0.data[i..<i + 4])) }; print("colors in one hero picture:", colors.count)
    colors = []; for i in stride(from: 0, to: a.data.count, by: 4) { colors.insert(Array(a.data[i..<i + 4])) }; print("colors in one strip:", colors.count)
case "loop": // how much changes from the last picture to the first, compared to two normal neighbors
    for (name, period) in [("calm", 144), ("busy", 84), ("empty", 168), ("refueled", 162), ("asleep", 240)] {
        let m = mood(name), a = strip(m, 300, scale: 1), b = strip(m, 301, scale: 1), c = strip(m, 301 + period, scale: 1)
        print("\(name): neighbors", difference(a, b), "| one loop of \(period) later", difference(b, c))
    }
case "search": // <mood> <period> <rounds> <fade>: the best pictures to end a loop with, by how much must fade
    let m = mood(args[2]), period = Int(args[3])!, rounds = Int(args[4])!, fade = Int(args[5])!, step = 3
    var cache: [Int: Picture] = [:]
    func small(_ n: Int) -> Picture { if let p = cache[n] { return p }; let p = strip(m, n, scale: 1); cache[n] = p; return p }
    var found: [(end: Int, worst: Int, sum: Int)] = []
    for end in stride(from: period + fade, to: period * rounds, by: step) {
        if args.count > 7, !(Int(args[6])!...Int(args[7])!).contains(end % period) { continue }; var worst = 0, sum = 0, isSame = true
        for n in stride(from: end - fade, to: end, by: step) {
            let d = difference(small(n), small(n - period))
            if d.colored > 0 { isSame = false; break }
            worst = max(worst, d.gray); sum += d.gray
        }
        if isSame { found.append((end, worst, sum)) }
        cache = cache.filter { $0.key > end - period - fade * 2 }
    }
    print("\(args[2]), loop of \(period):", found.count, "possible;", found.sorted { $0.sum < $1.sum }.prefix(6).map { "end \($0.end) (in round: \($0.end % period)) \($0.sum / (fade / step))" }.joined(separator: " | "), "| typical", found.map(\.sum).sorted()[safe: found.count / 2].map { $0 / (fade / step) } ?? 0)
case "make": // <hero|mood> <period> <end> <fade> <first picture in the round> <folder>
    let name = args[2], period = Int(args[3])!, end = Int(args[4])!, fade = Int(args[5])!, first = Int(args[6])!, folder = args[7]
    func draw(_ n: Int) -> Picture { name == "hero" ? hero(n) : strip(mood(name), n) }
    let start = end - period
    var loop: [Picture] = (start..<end).map { n in
        var a = draw(n)
        let step = n - (end - fade)
        if step >= 0 { // slowly over to the pictures before the start
            let b = draw(n - period), part = Double(step + 1) / Double(fade + 1), weight = part * part * (3 - 2 * part)
            for i in a.data.indices where a.data[i] != b.data[i] { a.data[i] = UInt8((Double(a.data[i]) * (1 - weight) + Double(b.data[i]) * weight).rounded()) }
        }
        return a
    }
    // Begin with the moment that also stands for this scene with Reduce Motion.
    let shift = ((first - start) % period + period) % period
    loop = Array(loop[shift...] + loop[..<shift])
    // A GIF pixel is there or not: only the round corners of the popover are see-through.
    for p in loop.indices { for i in stride(from: 0, to: loop[p].data.count, by: 4) where loop[p].data[i + 3] != 255 {
        let alpha = Int(loop[p].data[i + 3])
        for c in 0..<3 { loop[p].data[i + c] = alpha < 128 ? 0 : UInt8(min(255, Int(loop[p].data[i + c]) * 255 / alpha)) }
        loop[p].data[i + 3] = alpha < 128 ? 0 : 255
    } }
    // The palette: the most frequent colors exactly, then whatever is furthest from all of them.
    func key(_ d: [UInt8], _ i: Int) -> UInt32 { UInt32(d[i]) << 16 | UInt32(d[i + 1]) << 8 | UInt32(d[i + 2]) }
    var counts: [UInt32: Int] = [:]
    for p in loop { var last: UInt32 = 0, run = 0
        for i in stride(from: 0, to: p.data.count, by: 4) where p.data[i + 3] == 255 { let k = key(p.data, i); if k == last { run += 1 } else { counts[last, default: 0] += run; (last, run) = (k, 1) } }
        counts[last, default: 0] += run }
    func distance(_ a: UInt32, _ b: UInt32) -> Int { [16, 8, 0].map { s in let d = Int(a >> s & 255) - Int(b >> s & 255); return d * d }.reduce(0, +) }
    let all = counts.filter { $0.value > 0 }.sorted { ($0.value, $0.key) > ($1.value, $1.key) }
    var palette = all.prefix(150).map(\.key), nearest = all.map { c in palette.map { distance($0, c.key) }.min()! }
    while palette.count < 254, let next = all.indices.max(by: { Double(nearest[$0]) * Double(all[$0].value).squareRoot() < Double(nearest[$1]) * Double(all[$1].value).squareRoot() }), nearest[next] > 0 {
        palette.append(all[next].key); for i in all.indices { nearest[i] = min(nearest[i], distance(all[next].key, all[i].key)) } }
    var map: [UInt32: UInt32] = [:]
    for c in all { map[c.key] = palette.min { distance($0, c.key) < distance($1, c.key) }! }
    let worst = all.indices.max { nearest[$0] < nearest[$1] }!, off = zip(all, nearest).filter { $0.1 > 12 }.map(\.0.value).reduce(0, +)
    print("\(name): \(loop.count) pictures \(loop[0].width)x\(loop[0].height), \(all.count) colors -> \(palette.count); largest error \(Double(nearest[worst]).squareRoot().rounded()) of 441, visibly off (more than 2 steps per color): \(String(format: "%.4f", 100 * Double(off) / Double(all.map(\.value).reduce(0, +)))) %")
    try! Data("\(loop[0].width)x\(loop[0].height)".utf8).write(to: URL(fileURLWithPath: folder + "/\(name).size"))
    FileManager.default.createFile(atPath: folder + "/\(name).rgba", contents: nil)
    let file = FileHandle(forWritingAtPath: folder + "/\(name).rgba")!
    for p in loop { var d = p.data
        for i in stride(from: 0, to: d.count, by: 4) where d[i + 3] == 255 { let c = map[key(d, i)]!; d[i] = UInt8(c >> 16 & 255); d[i + 1] = UInt8(c >> 8 & 255); d[i + 2] = UInt8(c & 255) }
        for i in stride(from: 0, to: d.count, by: 4) where d[i + 3] == 0 { d.replaceSubrange(i..<i + 4, with: [255, 0, 255, 255]) }
        file.write(Data(d)) }
    var colors = [UInt8](); for i in 0..<256 { let c = i < palette.count ? palette[i] : i == 254 ? 0xFF00FF : palette[0]; colors += i == 255 ? [0, 0, 0, 0] : [UInt8(c >> 16 & 255), UInt8(c >> 8 & 255), UInt8(c & 255), 255] }
    try! Data(colors).write(to: URL(fileURLWithPath: folder + "/\(name).pal"))
case "same": // <a.rgba> <b.rgba>: compares what is visible
    let a = try! Data(contentsOf: URL(fileURLWithPath: args[2]), options: .alwaysMapped), b = try! Data(contentsOf: URL(fileURLWithPath: args[3]), options: .alwaysMapped)
    var off = 0
    a.withUnsafeBytes { x in b.withUnsafeBytes { y in for i in stride(from: 0, to: min(x.count, y.count), by: 4) { let isClear = x[i] == 255 && x[i + 1] == 0 && x[i + 2] == 255; if isClear != (y[i + 3] == 0) || (!isClear && (x[i] != y[i] || x[i + 1] != y[i + 1] || x[i + 2] != y[i + 2])) { off += 1 } } } }
    print("decoded GIF against the pictures:", a.count == b.count ? "same length," : "LENGTH DIFFERS \(a.count) \(b.count),", off, "pixels different")
case "steps": // <name> <raw> <height> <fade from> <fade to>: change from each picture to the next, around the loop
    let raw = try! Data(contentsOf: URL(fileURLWithPath: args[3]), options: .alwaysMapped), size = 800 * Int(args[4])! * 4, count = raw.count / size, from = Int(args[5])!, to = Int(args[6])!
    let change: [Int] = raw.withUnsafeBytes { x in (0..<count).map { n in let a = n * size, b = (n + 1) % count * size; var sum = 0
        for i in stride(from: 0, to: size, by: 4) { sum += abs(Int(x[a + i]) - Int(x[b + i])) }; return sum / 1000 } }
    let fading = (from..<to).map { change[$0] }.sorted(), rest = change.indices.filter { !(from..<to).contains($0) }.map { change[$0] }.sorted()
    print("\(args[2]): last to first \(change[count - 1]) | normal: middle \(rest[rest.count / 2]), most \(rest.last!) | while fading: middle \(fading.isEmpty ? 0 : fading[fading.count / 2]), most \(fading.last ?? 0)")
default: break
}
extension Array { subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }
