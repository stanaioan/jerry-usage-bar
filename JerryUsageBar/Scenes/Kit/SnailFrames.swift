/// The snail. It overtakes Jerry in the empty scene, and marks the time on the usage bars.
enum SnailFrames {
    /// Long, short.
    static let crawl = [
        PixelGrid("""
            .........A..A
            ..aaaa...A.A.
            .aAAAAa..AAA.
            aAAaaAAa.AKA.
            aAaAaAAaAAAA.
            .aAAaAAaAAA..
            AAAAAAAAAA...
            """),
        PixelGrid("""
            ........A..A.
            ..aaaa..A.A..
            .aAAAAa.AAA..
            aAAaaAAaAKA..
            aAaAaAAaAAA..
            .aAAaAAaAA...
            .AAAAAAAAA...
            """),
    ]
}
