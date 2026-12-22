import Foundation
import Testing

/// A made-up home folder in the temporary folder. The real one is never used.
final class TemporaryHome {
    static let secret = "made-up-secret-123"
    static let sample = "{\n  \"env\": {\n    \"API_KEY\": \"\(secret)\"\n  },\n  \"theme\": \"dark\"\n}\n"
    static let otherEntry = #"{"type": "command", "command": "cat > \"$HOME/got\"; printf 'mine\\nsecond line\\n'", "padding": 0}"#

    static let newScript = try! Data(contentsOf: URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Scripts/jerryusagebar-statusline.sh"))
    static let oldScript = Data("#!/bin/sh\ncat >/dev/null\nprintf '%s\\n' '⛽ Jerry'\n".utf8)

    let url = FileManager.default.temporaryDirectory.appendingPathComponent("JerryUsageBarTests home \(UUID().uuidString)")
    var installer: StatusLineInstaller

    init(settings: String? = sample, claudeFolder: Bool = true) throws {
        installer = StatusLineInstaller(home: url, bundledScript: Self.newScript)
        try FileManager.default.createDirectory(
            at: claudeFolder ? url.appendingPathComponent(".claude") : url, withIntermediateDirectories: true)
        if let settings { try write(settings) }
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    func write(_ text: String) throws { try Data(text.utf8).write(to: installer.settingsFile) }

    func read(_ file: URL) -> String? { (try? Data(contentsOf: file)).map { String(decoding: $0, as: UTF8.self) } }

    var settings: String? { read(installer.settingsFile) }
    var command: String? { (try? parsed())?.command }

    func parsed() throws -> ClaudeSettings {
        let data = try Data(contentsOf: installer.settingsFile)
        return try #require(ClaudeSettings(data))
    }

    func mode(_ file: URL) -> Int? {
        try? FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
    }

    /// The hand-made install of step 1.
    func installByHand(script: Data = oldScript, command: String = StatusLineInstaller.manualCommand) throws {
        try FileManager.default.createDirectory(
            at: installer.script.deletingLastPathComponent(), withIntermediateDirectories: true)
        try script.write(to: installer.script)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installer.script.path)
        let sample = try #require(ClaudeSettings(Data(Self.sample.utf8)))
        try write(String(decoding: sample.settingCommand(command), as: UTF8.self))
    }

    /// Runs the statusLine command from settings.json, like Claude Code does.
    func runStatusLine(_ json: String) throws -> String {
        let process = Process(), input = Pipe(), output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        let command = try #require(self.command)
        process.arguments = ["-c", command]
        process.environment = ["HOME": url.path, "PATH": "/usr/bin:/bin"]
        process.standardInput = input
        process.standardOutput = output
        try process.run()
        try input.fileHandleForWriting.write(contentsOf: Data(json.utf8))
        try input.fileHandleForWriting.close()
        let printed = try output.fileHandleForReading.readToEnd() ?? Data()
        process.waitUntilExit()
        return String(decoding: printed, as: UTF8.self)
    }

    /// Hidden or half-finished files that should not be left behind.
    var leftovers: [String] {
        let files = (try? FileManager.default.subpathsOfDirectory(atPath: installer.folder.path)) ?? []
        let claude = (try? FileManager.default.contentsOfDirectory(atPath: url.appendingPathComponent(".claude").path)) ?? []
        return files.filter { $0.hasSuffix(".new") || $0.contains("/.") || $0.hasPrefix(".") } + claude.filter { $0 != "settings.json" }
    }
}
