import Foundation

/// Reads the limits from the file that the statusLine script saves.
/// Only rate_limits is decoded. Everything else in the file is ignored.
enum UsageReader {
    static let fileName = "usage.json"

    /// The real home folder. Inside the sandbox the usual lookups give the app's
    /// own container, so ask the system.
    static var realHome: URL {
        #if DEBUG
        // For trying out the installer on a temporary folder.
        if let test = ProcessInfo.processInfo.environment["JERRY_TEST_HOME"] { return URL(fileURLWithPath: test) }
        #endif
        let home = getpwuid(getuid()).flatMap { $0.pointee.pw_dir }.map { String(cString: $0) }
        return URL(fileURLWithPath: home ?? NSHomeDirectory())
    }

    /// Nil when the file is missing, empty, broken or has no limits.
    static func read(_ file: URL) -> UsageSnapshot? {
        guard let handle = try? FileHandle(forReadingFrom: file) else { return nil }
        defer { try? handle.close() }

        // Date and contents come from the same open file, even if it is replaced meanwhile.
        var info = stat()
        guard fstat(handle.fileDescriptor, &info) == 0,
              let data = try? handle.readToEnd() else { return nil }
        let modified = Double(info.st_mtimespec.tv_sec) + Double(info.st_mtimespec.tv_nsec) / 1e9
        return decode(data, modifiedAt: Date(timeIntervalSince1970: modified))
    }

    static func decode(_ data: Data, modifiedAt: Date) -> UsageSnapshot? {
        guard let limits = try? JSONDecoder().decode(File.self, from: data).rateLimits else { return nil }
        let usage = UsageSnapshot(
            session: limits.fiveHour?.usageWindow,
            week: limits.sevenDay?.usageWindow,
            updatedAt: modifiedAt)
        return usage.hasNoData ? nil : usage
    }

    // MARK: - The part of the file we look at

    private struct File: Decodable {
        let rateLimits: Limits

        enum CodingKeys: String, CodingKey { case rateLimits = "rate_limits" }
    }

    private struct Limits: Decodable {
        let fiveHour: Window?
        let sevenDay: Window?

        enum CodingKeys: String, CodingKey { case fiveHour = "five_hour", sevenDay = "seven_day" }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            // One unusable window must not hide the other one.
            fiveHour = try? values.decode(Window.self, forKey: .fiveHour)
            sevenDay = try? values.decode(Window.self, forKey: .sevenDay)
        }
    }

    private struct Window: Decodable {
        let usedPercentage: Double
        let resetsAt: Double

        enum CodingKeys: String, CodingKey { case usedPercentage = "used_percentage", resetsAt = "resets_at" }

        var usageWindow: UsageWindow? {
            // Anything outside 1970...2100 is not a real time in seconds.
            guard (0...4_102_444_800).contains(resetsAt) else { return nil }
            return UsageWindow(percent: usedPercentage, resetsAt: Date(timeIntervalSince1970: resetsAt))
        }
    }
}
