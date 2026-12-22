import Testing

struct JerryFramesTests {
    private static let frames = [JerryFrames.stand, JerryFrames.blink, JerryFrames.wink, JerryFrames.skateBlink]
        + JerryFrames.run + JerryFrames.skate + JerryFrames.push + JerryFrames.tired + JerryFrames.sleep + JerryFrames.dance

    /// A line that is too short or a wrong letter is easy to miss in the grids.
    @Test func everyFrameHasTheSameSizeAndOnlyKnownLetters() {
        for frame in Self.frames {
            #expect(frame.lines.count == 28)
            #expect(frame.lines.allSatisfy { $0.count == 28 })
            #expect(frame.lines.joined().allSatisfy { $0 == "." || PixelGrid.inks[$0] != nil })
        }
    }

    /// Only the jump at the end of the dance leaves the ground.
    @Test func jerryStandsOnTheLastRow() {
        let inTheAir = Self.frames.filter { $0.lines.last?.allSatisfy { $0 == "." } == true }
        #expect(inTheAir.count == 1)
        #expect(inTheAir.first?.lines == JerryFrames.dance.last?.lines)
    }
}
