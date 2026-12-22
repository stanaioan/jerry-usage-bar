import SwiftUI

/// Jerry, the app's own mascot: a small green fuel can with a face.
/// Drawn in code on a 32 x 32 grid, so it is sharp at any size.
struct Mascot: View {
    var size: CGFloat = 32
    /// 0 is both eyes open, 1 is a full wink.
    var wink = 0.0

    /// How far Jerry leans when he winks, in degrees.
    static let winkTilt = 12.0

    private let green = Color(red: 0.35, green: 0.56, blue: 0.44)
    private let darkGreen = Color(red: 0.27, green: 0.44, blue: 0.35)
    private let blush = Color(red: 0.93, green: 0.66, blue: 0.55)

    var body: some View {
        Canvas { context, canvas in
            context.scaleBy(x: canvas.width / 32, y: canvas.height / 32)

            // Handle, then the tilted spout with its cap.
            context.stroke(
                Path(roundedRect: CGRect(x: 7, y: 4, width: 11, height: 9), cornerRadius: 3),
                with: .color(darkGreen), lineWidth: 2.5)
            var spout = context
            spout.translateBy(x: 24, y: 8)
            spout.rotate(by: .degrees(35))
            spout.fill(Path(CGRect(x: -2.5, y: -4, width: 5, height: 8)), with: .color(darkGreen))
            spout.fill(
                Path(roundedRect: CGRect(x: -3.5, y: -6.5, width: 7, height: 3.5), cornerRadius: 1.2),
                with: .color(Theme.bar))

            // Can.
            context.fill(
                Path(roundedRect: CGRect(x: 3, y: 9, width: 26, height: 22), cornerRadius: 5.5),
                with: .color(green))

            // Face: eyes with a glint, cheeks, smile.
            let closed = min(max(wink, 0), 1)
            for (x, open) in [(10.5, 1.0), (21.5, 1 - closed)] {
                var eye = context
                eye.translateBy(x: x, y: 17.4)
                eye.scaleBy(x: 1, y: open)
                eye.fill(Path(ellipseIn: CGRect(x: -2.4, y: -2.9, width: 4.8, height: 5.8)), with: .color(.white))
                eye.fill(Path(ellipseIn: CGRect(x: -1.3, y: -1.4, width: 2.8, height: 3.6)), with: .color(.black))
            }
            if closed > 0.6 {
                var lid = Path()
                lid.move(to: CGPoint(x: 18.8, y: 18.4))
                lid.addQuadCurve(to: CGPoint(x: 24.2, y: 18.4), control: CGPoint(x: 21.5, y: 14.6))
                context.stroke(
                    lid, with: .color(.white.opacity((closed - 0.6) / 0.4)),
                    style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }
            for x in [7.5, 24.5] {
                context.fill(Path(ellipseIn: CGRect(x: x - 1.6, y: 21.5, width: 3.2, height: 2.2)), with: .color(blush))
            }
            var smile = Path()
            smile.move(to: CGPoint(x: 12.5, y: 23))
            smile.addQuadCurve(to: CGPoint(x: 19.5, y: 23), control: CGPoint(x: 16, y: 27.5))
            context.stroke(smile, with: .color(.white), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true) // decoration only
    }
}
