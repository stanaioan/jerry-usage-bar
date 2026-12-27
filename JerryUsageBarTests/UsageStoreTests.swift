import Foundation
import Testing

/// Runs the store on a temporary folder, never on the real one.
@Suite(.serialized)
final class UsageStoreTests {
    private let root = FileManager.default.temporaryDirectory.appendingPathComponent("JerryUsageBarTests-\(UUID().uuidString)")
    private var folder: URL { root.appendingPathComponent("JerryUsageBar") }
    private var file: URL { folder.appendingPathComponent("usage.json") }

    init() throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    private func makeFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    private func sample(_ percent: Int, resetsIn seconds: Double = 3600) -> String {
        #"{"rate_limits": {"five_hour": {"used_percentage": \#(percent), "resets_at": \#(Date.now.timeIntervalSince1970 + seconds)}}}"#
    }

    /// Saves the way the script does: a temporary file in the folder, then an atomic rename.
    private func save(_ text: String) throws {
        let temporary = folder.appendingPathComponent(".usage.json.\(UUID().uuidString)")
        try Data(text.utf8).write(to: temporary)
        try #require(rename(temporary.path, file.path) == 0)
    }

    private func withStore(_ test: (UsageStore) async throws -> Void) async throws {
        let store = UsageStore(folder: folder, retryDelay: 0.1)
        store.start()
        defer {
            store.stop()
            try? FileManager.default.removeItem(at: root)
        }
        try await test(store)
    }

    /// Waits until it is true, for 5 seconds at most.
    private func soon(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<250 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }

    @Test func seesEveryReplacedFile() async throws {
        try makeFolder()
        try save(sample(10))
        try await withStore { store in
            #expect(store.usage.session?.percent == 10)
            for percent in [20, 30, 40] {
                try save(sample(percent))
                #expect(await soon { store.usage.session?.percent == percent })
            }
        }
    }

    @Test func folderAndFileCanAppearLater() async throws {
        try await withStore { store in
            #expect(store.usage.hasNoData)
            try makeFolder()
            try await Task.sleep(for: .milliseconds(300))
            #expect(store.usage.hasNoData)
            try save(sample(55))
            #expect(await soon { store.usage.session?.percent == 55 })
        }
    }

    @Test func folderCanBeReplaced() async throws {
        try makeFolder()
        try save(sample(10))
        try await withStore { store in
            try FileManager.default.removeItem(at: folder)
            try await Task.sleep(for: .milliseconds(300))
            #expect(store.usage.session?.percent == 10)
            try makeFolder()
            try save(sample(66))
            #expect(await soon { store.usage.session?.percent == 66 })
        }
    }

    @Test func keepsLastGoodNumbers() async throws {
        try makeFolder()
        try save(sample(33))
        try await withStore { store in
            let good = store.usage
            for bad in ["", "{", #"{"session_id": "sample"}"#] {
                try save(bad)
                store.refresh()
                #expect(store.usage == good)
            }
            try FileManager.default.removeItem(at: file)
            store.refresh()
            #expect(store.usage == good)
        }
    }

    /// Claude Code leaves a limit out once its reset time has passed.
    @Test func keepsALimitThatANewFileLacks() async throws {
        let now = Date.now.timeIntervalSince1970
        func week(_ percent: Int) -> String { #""seven_day": {"used_percentage": \#(percent), "resets_at": \#(now + 3600)}"# }
        try makeFolder()
        try save(#"{"rate_limits": {"five_hour": {"used_percentage": 95, "resets_at": \#(now - 1)}, \#(week(30))}}"#)
        try await withStore { store in
            try save(#"{"rate_limits": {\#(week(31))}}"#)
            store.refresh()
            #expect(store.usage.week?.percent == 31)
            let session = try #require(store.usage.session)
            #expect(UsageText.resets(at: session.resetsAt, now: store.now) == "Reset, waiting for new data")
            #expect(Mood(usage: store.usage, now: store.now) == .refueled)

            try save(sample(5))
            store.refresh()
            #expect(store.usage.session?.percent == 5)
            #expect(store.usage.week?.percent == 31)
        }
    }

    /// Some accounts have no session limit at all.
    @Test func aFileWithOnlyTheWeekShowsTheWeek() async throws {
        try makeFolder()
        try save(#"{"rate_limits": {"seven_day": {"used_percentage": 30, "resets_at": \#(Date.now.timeIntervalSince1970 + 3600)}}}"#)
        try await withStore { store in
            #expect(store.usage.session == nil)
            #expect(UsageText.menuBar(store.usage, setting: .closest, now: store.now) == "30%")
            #expect(Mood(usage: store.usage, now: store.now) == .calm)
        }
    }

    @Test func updatedTimeIsTheFileDate() async throws {
        try makeFolder()
        try save(sample(33))
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: file.path)
        try await withStore { store in
            #expect(store.usage.updatedAt == date)
        }
    }

    @Test func noticesTheResetByItself() async throws {
        try makeFolder()
        try save(sample(33, resetsIn: 1))
        try await withStore { store in
            #expect(UsageText.menuBar(store.usage, setting: .closest, now: store.now) == "33%")
            #expect(await soon { UsageText.menuBar(store.usage, setting: .closest, now: store.now) == "–" })
        }
    }
}
