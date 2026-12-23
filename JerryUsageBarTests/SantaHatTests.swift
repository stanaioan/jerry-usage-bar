import Testing

struct SantaHatTests {
    private static let frames = [JerryFrames.stand, JerryFrames.blink, JerryFrames.wink, JerryFrames.skateBlink]
        + JerryFrames.run + JerryFrames.skate + JerryFrames.push + JerryFrames.tired + JerryFrames.sleep + JerryFrames.dance

    private func mirrored(_ frame: PixelGrid) -> PixelGrid {
        PixelGrid(frame.lines.map { String($0.reversed()) }.joined(separator: "\n"))
    }

    /// The letters of the frame that are under the hat, and the ones just below it.
    private func pixels(of frame: PixelGrid, at place: SantaHat.Place) -> (covered: String, below: String) {
        var covered = ""
        for (y, line) in place.picture.lines.enumerated() {
            for (x, letter) in line.enumerated() where letter != "." {
                covered.append(Array(frame.lines[place.row + y])[place.column + x])
            }
        }
        let below = frame.lines[place.row + place.picture.lines.count].dropFirst(place.column).prefix(place.picture.columns)
        return (covered, String(below))
    }

    /// It stands on the can, hides the whole handle (two rows of five and seven, two with two
    /// legs of two) and leaves the orange cap alone. The same for frames that look the other way.
    @Test func itSitsOnHisHeadInEveryFrame() throws {
        for frame in Self.frames + Self.frames.map(mirrored) {
            let place = try #require(frame.hat)
            let (covered, below) = pixels(of: frame, at: place)
            #expect(covered.filter { $0 == "D" }.count == 5 + 7 + 4 + 4)
            #expect(!covered.contains("O"))
            #expect(below.filter { $0 == "G" }.count >= 8)
        }
    }

    @Test func itFollowsHisHead() throws {
        let stand = try #require(JerryFrames.stand.hat)
        #expect(JerryFrames.tired[1].hat == SantaHat.Place(column: stand.column, row: stand.row + 2)) // he sinks down
        #expect(JerryFrames.dance[0].hat == SantaHat.Place(column: stand.column - 2, row: stand.row)) // to the left
        #expect(mirrored(JerryFrames.stand).hat?.isMirrored == true)
    }

    @Test func onlyJerryGetsOne() {
        #expect(PixelGrid("AAAAA\n...A.\n..A..").hat == nil)
        #expect(SantaHat.picture.hat == nil)
        #expect(Set(SantaHat.picture.lines.map(\.count)) == [11])
        #expect(SantaHat.picture.lines.joined().allSatisfy { $0 == "." || PixelGrid.inks[$0] != nil })
    }
}
