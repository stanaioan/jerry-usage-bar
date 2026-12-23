/// Jerry's Santa hat. It is drawn only once, and every frame knows where it goes, so it follows
/// his head wherever he goes. It hides his handle and ends before the spout with his orange cap.
enum SantaHat {
    static let picture = PixelGrid("""
        .....RRR...
        .WWRRRRRR..
        WWWrRRRRRR.
        .WWrRRRRRR.
        ...RRRRRRR.
        ..WWWWWWWWW
        ..WWWWWWWWW
        """)
    /// For frames with the spout on the left. The tip always hangs down on the other side.
    static let mirrored = PixelGrid(picture.lines.map { String($0.reversed()) }.joined(separator: "\n"))

    /// The top left corner of the hat in a frame, in Jerry's pixels.
    struct Place: Equatable {
        let column: Int, row: Int
        var isMirrored = false

        var picture: PixelGrid { isMirrored ? SantaHat.mirrored : SantaHat.picture }
    }

    /// Finds the top of the handle, five dark pixels, and the can below it, where the hat stands.
    /// Nil if this is not a picture of Jerry.
    static func place(in frame: [String]) -> Place? {
        guard let top = frame.firstIndex(where: { $0.contains("DDDDD") }),
              let handle = frame[top].firstRange(of: "DDDDD") else { return nil }
        let before = frame[top][..<handle.lowerBound], middle = before.count + 2
        guard let can = frame[top...].firstIndex(where: { $0.dropFirst(middle).first == "G" }) else { return nil }
        let isMirrored = before.contains("O")
        return Place(column: middle - (isMirrored ? 4 : 6), row: can - 7, isMirrored: isMirrored)
    }
}
