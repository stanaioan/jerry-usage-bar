import SwiftUI
// Draws the background of the DMG window with the app's own scene code.
//   draw <out.png> <scale> [ruler]
let args = CommandLine.arguments
NSApplication.shared.setActivationPolicy(.prohibited)

/// All in points from the top left corner of the window's content.
enum Layout {
    /// The window is 640 x 420 with its title bar, which leaves 388 on macOS 27. Older ones have
    /// a lower title bar, so the picture goes on below that.
    static let size = CGSize(width: 640, height: 420)
    static let icon: CGFloat = 128
    static let iconY: CGFloat = 204
    /// The icons stand on it.
    static let ground = iconY + 54
    static let appX: CGFloat = 140, applicationsX: CGFloat = 500
    /// Where Finder puts the names, measured in a real window. Wide enough for "JerryUsageBar.app".
    static let plate = CGSize(width: 136, height: 22)
    static let plateY = iconY + 84
    static let jerryX: CGFloat = 268
    static let titleY: CGFloat = 34
    static let hintY: CGFloat = 352
    /// How far Jerry has come: decides which mountains and trees are in the picture.
    static let distance = Double(CommandLine.arguments.count > 3 ? CommandLine.arguments[3] : "") ?? 100
}

/// Capital letters, 5 x 7 dots.
let letters: [Character: [String]] = [
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".###."],
    "J": ["..###", "...#.", "...#.", "...#.", "...#.", "#..#.", ".##.."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    "Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
]

extension GraphicsContext {
    func dots(of layer: DotLayer) {
        for (step, path) in layer.dots { fill(path, with: .color(.white.opacity(Double(step) / 10))) }
    }
}

struct Backdrop: View {
    var hasRuler = false

    var body: some View {
        Canvas { context, size in
            // The app's strip, moved down so that its ground is where the icons stand.
            let top = Layout.ground - SceneStage.ground
            var strip = context
            strip.translateBy(x: 0, y: top)
            let sky = Landscape.sky()
            strip.fill(Path(CGRect(x: 0, y: -top, width: size.width, height: size.height)), with: sky)

            // More of the same stars for the higher sky. The layer is not wide enough, so its end
            // is upside down: nobody sees the same stars twice.
            let stars = Landscape.layers[0], width = CGFloat(stars.width)
            for (row, shift) in [(1, 205.0), (2, 60), (3, 330)] {
                let y = CGFloat(-72 * row)
                for x in [-shift, width - shift, 2 * width - shift] where x < size.width {
                    var part = strip
                    part.translateBy(x: x, y: y)
                    if x + shift > 0 { part.translateBy(x: 0, y: 77); part.scaleBy(x: 1, y: -1) }
                    part.dots(of: stars)
                }
            }
            // The app's far mountains once more, twice as big and dimmer: this sky is higher than the strip.
            var range = strip
            range.translateBy(x: -44, y: -SceneStage.ground)
            range.scaleBy(x: 2, y: 2)
            // The same sky as around it, measured in its own points.
            let sameSky = Landscape.sky(top: SceneStage.ground / 2, height: SceneStage.height / 2)
            range.fill(Landscape.layers[1].cover, with: sameSky)
            range.opacity = 0.62
            range.dots(of: Landscape.layers[1])
            let stage = SceneStage(context: strip, size: CGSize(width: size.width, height: SceneStage.height), time: 0)
            // Its sky would hide the mountains, so only what stands on the ground is drawn on top.
            for layer in Landscape.layers.dropFirst(2) {
                var part = strip
                part.translateBy(x: -(Layout.distance * layer.speed).rounded().truncatingRemainder(dividingBy: CGFloat(layer.width)), y: 0)
                for _ in 0..<2 {
                    part.fill(layer.cover, with: sky)
                    part.dots(of: layer)
                    part.translateBy(x: CGFloat(layer.width), y: 0)
                }
            }

            // Nothing behind the icons and right around them. The shapes are the ones Finder draws.
            var clear = Path(roundedRect: CGRect(x: Layout.appX - 60, y: Layout.iconY - 60, width: 120, height: 114), cornerRadius: 30)
            clear.addRoundedRect(in: CGRect(x: Layout.applicationsX - 67, y: Layout.iconY - 57, width: 134, height: 111), cornerSize: CGSize(width: 12, height: 12))
            strip.fill(clear.offsetBy(dx: 0, dy: -top), with: sky)

            stage.jerry(JerryFrames.skate[0], x: Layout.jerryX)
            arrow(in: context, sky: sky)
            title(in: context)
            for x in [Layout.appX, Layout.applicationsX] { plate(in: context, x: x) }
            context.draw(
                Text(verbatim: "Blocked on first launch? System Settings > Privacy & Security > Open Anyway")
                    .font(.system(size: 11)).foregroundStyle(Theme.secondaryText),
                at: CGPoint(x: size.width / 2, y: Layout.hintY))
            if hasRuler { ruler(in: context, size: size) }
        }
        .frame(width: Layout.size.width, height: Layout.size.height)
    }

    private func arrow(in context: GraphicsContext, sky: GraphicsContext.Shading) {
        let y = Int(Layout.ground) - 46, tip = 416
        var dots: [(x: Int, y: Int, light: Double)] = []
        for (index, x) in stride(from: 320, through: tip - 8, by: 8).enumerated() { dots.append((x, y, min(1, 0.4 + Double(index) * 0.07))) }
        dots.append((tip, y, 1))
        for step in 1...3 { dots += [(tip - step * 6, y - step * 6, 1), (tip - step * 6, y + step * 6, 1)] }
        for dot in dots { context.fill(Path(CGRect(x: dot.x - 3, y: dot.y - 3, width: 10, height: 10)), with: .color(Color(white: 0.02))) }
        for dot in dots { context.fill(Path(CGRect(x: dot.x, y: dot.y, width: 4, height: 4)), with: .color(.white.opacity(dot.light))) }
    }

    private func title(in context: GraphicsContext) {
        let text = "DRAG JERRY HOME", spacing: CGFloat = 3, dot: CGFloat = 2
        let width = text.reduce(CGFloat(0)) { $0 + ($1 == " " ? 4 : 6) } * spacing - spacing
        var x = ((Layout.size.width - width) / 2).rounded(), path = Path()
        let y = Layout.titleY
        context.fill(Path(CGRect(x: x - 10, y: y - 8, width: width + 20, height: 7 * spacing + 16)), with: .color(Color(white: 0.045)))
        for letter in text {
            guard let rows = letters[letter] else { x += 4 * spacing; continue }
            for (row, line) in rows.enumerated() {
                for (column, mark) in line.enumerated() where mark == "#" {
                    path.addRect(CGRect(x: x + CGFloat(column) * spacing, y: y + CGFloat(row) * spacing, width: dot, height: dot))
                }
            }
            x += 6 * spacing
        }
        context.fill(path, with: .color(Theme.text))
    }

    /// Black and white text are equally easy to read on this gray: 4.6 : 1 each.
    private func plate(in context: GraphicsContext, x: CGFloat) {
        let area = CGRect(x: x - Layout.plate.width / 2, y: Layout.plateY - Layout.plate.height / 2, width: Layout.plate.width, height: Layout.plate.height)
        var path = Path(area.insetBy(dx: 3, dy: 0))
        path.addRect(area.insetBy(dx: 0, dy: 3))
        context.fill(path, with: .color(Color(red: 117 / 255, green: 117 / 255, blue: 117 / 255)))
    }

    private func ruler(in context: GraphicsContext, size: CGSize) {
        for y in stride(from: CGFloat(0), to: size.height, by: 10) {
            let isBig = Int(y) % 50 == 0
            context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(isBig ? .red : .cyan.opacity(0.5)))
            if isBig { context.draw(Text("\(Int(y))").font(.system(size: 9)).foregroundStyle(.yellow), at: CGPoint(x: 320, y: y + 6)) }
        }
        for x in stride(from: CGFloat(0), to: size.width, by: 10) {
            context.fill(Path(CGRect(x: x, y: 0, width: 1, height: size.height)), with: .color(Int(x) % 50 == 0 ? .red : .cyan.opacity(0.5)))
        }
    }
}

let renderer = ImageRenderer(content: Backdrop(hasRuler: args.contains("ruler")))
renderer.scale = CGFloat(Int(args[2])!)
let image = renderer.cgImage!
let rep = NSBitmapImageRep(cgImage: image)
rep.size = Layout.size // 72 or 144 dots per inch
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[1]))
print(args[1], image.width, image.height)
