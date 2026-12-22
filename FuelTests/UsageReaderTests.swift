import Foundation
import Testing

/// All sample data here is made up.
struct UsageReaderTests {
    private let modified = Date(timeIntervalSince1970: 1_900_000_000)

    private func decode(_ json: String) -> UsageSnapshot? {
        UsageReader.decode(Data(json.utf8), modifiedAt: modified)
    }

    @Test func fullData() throws {
        let usage = try #require(decode("""
            {"session_id": "sample", "cost": {"total": 1}, "rate_limits": {
                "five_hour": {"used_percentage": 42, "resets_at": 1900010000},
                "seven_day": {"used_percentage": 7, "resets_at": 1900400000}}}
            """))
        #expect(usage.session == UsageWindow(percent: 42, resetsAt: Date(timeIntervalSince1970: 1_900_010_000)))
        #expect(usage.week == UsageWindow(percent: 7, resetsAt: Date(timeIntervalSince1970: 1_900_400_000)))
        #expect(usage.updatedAt == modified)
    }

    @Test func weekMissing() throws {
        let usage = try #require(decode(#"{"rate_limits": {"five_hour": {"used_percentage": 42, "resets_at": 1900010000}}}"#))
        #expect(usage.session?.percent == 42)
        #expect(usage.week == nil)
    }

    @Test func sessionMissing() throws {
        let usage = try #require(decode(#"{"rate_limits": {"five_hour": null, "seven_day": {"used_percentage": 7, "resets_at": 1900400000}}}"#))
        #expect(usage.session == nil)
        #expect(usage.week?.percent == 7)
    }

    @Test(arguments: [
        #"{"used_percentage": "lots", "resets_at": 1900010000}"#,
        #"{"used_percentage": 42}"#,
        #"{"used_percentage": 42, "resets_at": 1e300}"#,
        #"{"used_percentage": 42, "resets_at": 1900010000000}"#,
    ])
    func oneUnusableWindowDoesNotHideTheOther(window: String) throws {
        let usage = try #require(decode(#"{"rate_limits": {"five_hour": \#(window), "seven_day": {"used_percentage": 7, "resets_at": 1900400000}}}"#))
        #expect(usage.session == nil)
        #expect(usage.week?.percent == 7)
    }

    @Test(arguments: [
        #"{"session_id": "sample"}"#,
        #"{"rate_limits": null}"#,
        #"{"rate_limits": {}}"#,
    ])
    func noLimits(json: String) {
        #expect(decode(json) == nil)
    }

    @Test(arguments: ["", " ", "{", "not json", "[]", "null", #"{"rate_limits": {"five_hour": {"used_perc"#])
    func brokenFile(json: String) {
        #expect(decode(json) == nil)
    }

    @Test(arguments: [(0.4, 0), (23.4, 23), (23.5, 24), (89.4, 89), (99.9, 100), (-5, 0), (250, 100), (1e300, 100)])
    func decimals(sent: Double, shown: Int) throws {
        let usage = try #require(decode(#"{"rate_limits": {"five_hour": {"used_percentage": \#(sent), "resets_at": 1900010000.5}}}"#))
        #expect(usage.session?.percent == shown)
    }

    @Test func realFolderIsNotTheContainer() {
        let path = UsageReader.realFolder.path
        #expect(path.hasSuffix("/Library/Application Support/Fuel"))
        #expect(!path.contains("/Containers/"))
    }
}
