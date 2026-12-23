import SwiftUI

/// A small picture written as text: one letter is one pixel.
struct PixelGrid {
    /// What each letter means. The colors are the ones from Mascot.swift.
    static let inks: [Character: Color] = [
        "G": Color(red: 0.35, green: 0.56, blue: 0.44), // can
        "D": Color(red: 0.27, green: 0.44, blue: 0.35), // handle, spout, arms and legs
        "O": Theme.bar, // cap
        "P": Color(red: 0.93, green: 0.66, blue: 0.55), // cheeks
        "W": .white,
        "K": .black,
        "R": Color(red: 0.82, green: 0.14, blue: 0.17), // Santa hat
        "r": Color(red: 0.58, green: 0.08, blue: 0.11), // its fold
        "A": Color(white: 0.78), // things that are not Jerry, such as his skateboard
        "a": Color(white: 0.48),
    ]

    let lines: [String]
    let columns: Int
    /// Where the Santa hat goes, if this is a picture of Jerry.
    let hat: SantaHat.Place?
    /// One path per color, where a pixel is 1 x 1.
    private let fills: [(color: Color, path: Path)]
    /// The whole shape and a little more, to keep it apart from what is behind it.
    private let outline: Path

    init(_ text: String) {
        lines = text.split(separator: "\n").map(String.init)
        columns = lines.map(\.count).max() ?? 0
        hat = SantaHat.place(in: lines)

        var paths: [Character: Path] = [:], outline = Path()
        for (y, line) in lines.enumerated() {
            for (x, letter) in line.enumerated() where letter != "." {
                let pixel = CGRect(x: x, y: y, width: 1, height: 1)
                paths[letter, default: Path()].addRect(pixel)
                outline.addRect(pixel.insetBy(dx: -1, dy: -1))
            }
        }
        // An unknown letter is drawn in red, so a typo is easy to see.
        fills = paths.map { (Self.inks[$0.key] ?? .red, $0.value) }
        self.outline = outline
    }

    /// `origin` is the top left corner and `pixel` the size of one pixel, both in points.
    /// `outline` fills an edge of one pixel around the picture.
    func draw(
        in context: GraphicsContext, at origin: CGPoint, pixel: CGFloat, opacity: Double = 1,
        outline shading: GraphicsContext.Shading? = nil
    ) {
        var context = context
        context.opacity = opacity
        // Whole points only, so the pixels stay sharp.
        context.translateBy(x: origin.x.rounded(), y: origin.y.rounded())
        context.scaleBy(x: pixel, y: pixel)
        if let shading { context.fill(outline, with: shading) }
        for fill in fills { context.fill(fill.path, with: .color(fill.color)) }
    }
}
