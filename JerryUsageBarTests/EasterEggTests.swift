import Testing

struct EasterEggTests {
    /// Clicks at these times, in seconds, without any pictures in between.
    private func egg(clicks times: [Double]) -> EasterEgg {
        var egg = EasterEgg()
        for time in times { egg.click(at: time) }
        return egg
    }

    @Test func fiveQuickClicksStartTheScene() {
        #expect(!egg(clicks: [10, 10.2, 10.4, 10.6]).isPlaying)
        #expect(egg(clicks: [10, 10.2, 10.4, 10.6, 10.8]).scenePicture == 0)
    }

    @Test func allFiveMustBeWithinThreeSeconds() {
        #expect(egg(clicks: [10, 11, 12, 12.5, 13]).isPlaying)
        #expect(!egg(clicks: [10, 11, 12, 12.5, 13.01]).isPlaying)
        #expect(!egg(clicks: [10, 11, 12, 13, 14, 15, 16, 17]).isPlaying)
    }

    @Test func anOldClickIsForgottenButTheLaterOnesCount() {
        #expect(!egg(clicks: [10, 14, 14.5, 15, 15.5]).isPlaying)
        #expect(egg(clicks: [10, 14, 14.5, 15, 15.5, 16]).isPlaying)
    }

    @Test func everyEarlyClickMakesHimHopForAMoment() {
        var egg = egg(clicks: [10])
        #expect(egg.hop > 0)
        for _ in 0..<3 { egg.nextPicture(of: 100) }
        #expect(egg.hop == 0)
        egg.click(at: 11)
        #expect(egg.hop > 0)
        #expect(!egg.isPlaying)
    }

    @Test func clicksDuringTheSceneDoNothing() {
        var egg = egg(clicks: [10, 10.1, 10.2, 10.3, 10.4])
        egg.nextPicture(of: 100)
        for time in [10.5, 10.6, 10.7, 10.8, 10.9, 11] { egg.click(at: time) }
        #expect(egg.scenePicture == 1)
        #expect(egg.hop == 0)
    }

    @Test func theScenePlaysOnceAndCanBeFoundAgain() {
        var egg = egg(clicks: [10, 10.1, 10.2, 10.3, 10.4])
        for picture in 1..<4 {
            egg.nextPicture(of: 4)
            #expect(egg.scenePicture == (picture < 4 ? picture : nil))
        }
        egg.nextPicture(of: 4)
        #expect(!egg.isPlaying)

        // The clicks that started it do not count again.
        for time in [11, 11.1, 11.2, 11.3] { egg.click(at: time) }
        #expect(!egg.isPlaying)
        egg.click(at: 11.4)
        #expect(egg.isPlaying)
    }
}
