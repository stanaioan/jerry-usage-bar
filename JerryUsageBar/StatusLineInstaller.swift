import Foundation

/// What JerryUsageBar found when it looked at Claude Code's settings.
nonisolated enum SetupStatus: Equatable, Sendable {
    enum Before: Equatable, Sendable { case noFile, noStatusLine, otherStatusLine }

    case notInstalled(Before)
    case installed
    /// The entry is fine, only the script is older or missing. Can be fixed without asking.
    case scriptOutdated
    /// Installed by hand. The entry must change too before a new script can run.
    case updateAvailable
    /// Someone built JerryUsageBar's script into their own command. It works, so it is left alone.
    case customized
    case unavailable(SetupProblem)
}

/// Everything that can go wrong. The messages never contain anything from the settings file.
nonisolated enum SetupProblem: Error, Equatable, Sendable {
    case claudeFolderMissing, notJSON, isLink, notAFile, cannotRead, cannotWrite
    case cannotWriteFolder, scriptDoesNotRun, changedMeanwhile, changedAfterwards
    case notOurs, savedEntryBroken, hasHardLink, doubledKey, onlyEntryUpdated, loginItemStays, hooksAreOff
    /// With the name of the file in JerryUsageBar's folder that holds the other version.
    case olderVersionKept(String), restoreFailed(String)

    var message: String {
        switch self {
        case .claudeFolderMissing: "The folder ~/.claude does not exist. Start Claude Code once, then try again."
        case .notJSON: "~/.claude/settings.json is not valid JSON, so JerryUsageBar did not change it. Please fix the file first."
        case .isLink: "~/.claude/settings.json is a link to another file, so JerryUsageBar did not change it."
        case .notAFile: "~/.claude/settings.json is not a normal file, so JerryUsageBar did not change it."
        case .cannotRead: "JerryUsageBar is not allowed to read ~/.claude/settings.json."
        case .cannotWrite: "JerryUsageBar could not write ~/.claude/settings.json. Nothing in it was changed."
        case .cannotWriteFolder: "JerryUsageBar could not write to its own folder. Your settings were not changed."
        case .scriptDoesNotRun: "The status line script did not run on this Mac. Your settings were not changed."
        case .changedMeanwhile: "The settings changed at the same moment, so JerryUsageBar left them as they are. Please try again."
        case .changedAfterwards: "Something else changed or removed ~/.claude/settings.json right after JerryUsageBar wrote it. JerryUsageBar left it that way, so its own change is not in place. Please try again."
        case .notOurs: "The statusLine entry is no longer JerryUsageBar's, so it was left alone."
        case .savedEntryBroken: "JerryUsageBar's copy of your earlier status line is damaged, so your settings were not changed."
        case .hasHardLink: "~/.claude/settings.json has a second name somewhere else (a hard link), so JerryUsageBar did not change it."
        case .doubledKey: "The statusLine entry in ~/.claude/settings.json has the same key twice, so JerryUsageBar did not change it. Please remove one of them first."
        case .onlyEntryUpdated: "The statusLine entry was updated, but the new script could not be put in place. JerryUsageBar tries again the next time it starts."
        case .loginItemStays: "The status line is removed, but macOS still has JerryUsageBar in its login items. Please remove it in System Settings > General > Login Items."
        case .hooksAreOff: "Claude Code's disableAllHooks setting is on, so Jerry gets no new numbers. Remove it from ~/.claude/settings.json to bring him back."
        case .olderVersionKept(let name): "~/.claude/settings.json was changed several times at the same moment. The newest version is in place. An earlier one is \(name) in ~/Library/Application Support/JerryUsageBar, in case something is missing."
        case .restoreFailed(let name): "~/.claude/settings.json was changed at the same moment, and JerryUsageBar could not put that version back. It is \(name) in ~/Library/Application Support/JerryUsageBar."
        }
    }
}

/// Puts JerryUsageBar's script and statusLine entry in place, and takes the entry out again.
nonisolated struct StatusLineInstaller: Sendable {
    /// How step 1 did it by hand. Direct, so macOS blocks it when a sandboxed app wrote the script.
    static let manualCommand = #""$HOME/Library/Application Support/JerryUsageBar/bin/jerryusagebar-statusline.sh""#
    static let command = "/bin/sh " + manualCommand

    enum Moment: Sendable { case beforeWrite, otherVersionFound, beforeSwapBack, afterWrite }

    let home: URL
    let bundledScript: Data
    /// Only for tests: lets them change the file at a bad moment.
    var atMoment: (@Sendable (Moment) -> Void)?

    var settingsFile: URL { home.appendingPathComponent(".claude/settings.json") }
    var folder: URL { home.appendingPathComponent("Library/Application Support/JerryUsageBar", isDirectory: true) }
    var script: URL { folder.appendingPathComponent("bin/jerryusagebar-statusline.sh") }
    var backup: URL { folder.appendingPathComponent("settings-backup.json") }
    var previousBackup: URL { folder.appendingPathComponent("settings-backup-previous.json") }
    /// The earlier statusLine entry as it was, and its command for the script.
    var savedEntry: URL { folder.appendingPathComponent("original-statusline.json") }
    var savedCommand: URL { folder.appendingPathComponent("original-statusline-command") }
    private var swapFile: URL { folder.appendingPathComponent(".settings-swap.json") }

    var hasSavedEntry: Bool { FileManager.default.fileExists(atPath: savedEntry.path) }

    // MARK: - Looking

    func status() -> SetupStatus {
        do {
            guard let current = try load() else { return .notInstalled(.noFile) }
            guard current.settings.entry != nil else { return .notInstalled(.noStatusLine) }
            guard let command = current.settings.command, mentionsOurScript(command) else {
                return .notInstalled(.otherStatusLine)
            }
            switch style(of: command) {
            case nil: return .customized
            case _ where installedVersion >= Self.version(of: bundledScript): return .installed
            case .throughShell: return .scriptOutdated
            case .direct: return .updateAvailable
            }
        } catch {
            return .unavailable(error as? SetupProblem ?? .cannotRead)
        }
    }

    /// Claude Code then runs no status line either. JerryUsageBar never changes that setting.
    var hooksAreOff: Bool { (try? load())?.settings.disablesAllHooks ?? false }

    private enum Style { case throughShell, direct }

    /// Nil when the command is not exactly one of JerryUsageBar's own.
    private func style(of command: String) -> Style? {
        var path = command.trimmingCharacters(in: .whitespacesAndNewlines)
        var style = Style.direct
        for shell in ["/bin/sh ", "sh "] where path.hasPrefix(shell) {
            path = String(path.dropFirst(shell.count)).trimmingCharacters(in: .whitespaces)
            style = .throughShell
        }
        let ours = "/Library/Application Support/JerryUsageBar/bin/jerryusagebar-statusline.sh"
        let known = [
            "\"$HOME\(ours)\"", "\"${HOME}\(ours)\"", "\"\(home.path)\(ours)\"", "'\(home.path)\(ours)'",
            "~" + ours.replacingOccurrences(of: " ", with: "\\ "),
        ]
        return known.contains(path) ? style : nil
    }

    private func mentionsOurScript(_ command: String) -> Bool { command.contains("/JerryUsageBar/bin/jerryusagebar-statusline.sh") }

    /// 0 when there is no script, 1 for the first one, which had no number yet.
    private var installedVersion: Int { (try? Data(contentsOf: script)).map(Self.version(of:)) ?? 0 }

    static func version(of script: Data) -> Int {
        let text = String(decoding: script, as: UTF8.self)
        guard let marker = text.range(of: "jerryusagebar-statusline-version: ") else { return 1 }
        return Int(text[marker.upperBound...].prefix(while: \.isNumber)) ?? 1
    }

    // MARK: - Doing

    func install() throws {
        let current = try load()
        if let command = current?.settings.command, mentionsOurScript(command) { throw SetupProblem.changedMeanwhile }
        guard let settings = current?.settings ?? ClaudeSettings(Data("{}".utf8)) else { throw SetupProblem.notJSON }

        try installScript()
        try rememberEntry(settings.entry)
        do {
            try replace(current, with: settings.settingCommand(Self.command) + (current == nil ? Data("\n".utf8) : Data()))
        } catch {
            // Only when settings.json surely does not need the saved entry.
            if let now = try? load(), !mentionsOurScript(now.settings.command ?? "") { try? rememberEntry(nil) }
            throw error
        }
    }

    /// For an install made by hand. The entry goes first: it also works with the old script.
    func update() throws {
        guard let current = try load(), let command = current.settings.command, style(of: command) != nil else {
            throw SetupProblem.notOurs
        }
        try replace(current, with: current.settings.settingCommand(Self.command))
        do { try installScript() } catch { throw SetupProblem.onlyEntryUpdated }
    }

    func uninstall() throws {
        guard let current = try load(), let command = current.settings.command, style(of: command) != nil else {
            throw SetupProblem.notOurs
        }
        if hasSavedEntry {
            guard let entry = try? Data(contentsOf: savedEntry),
                  (try? JSONSerialization.jsonObject(with: entry, options: .fragmentsAllowed)) != nil else {
                throw SetupProblem.savedEntryBroken
            }
            try replace(current, with: current.settings.settingEntry(entry))
        } else {
            try replace(current, with: current.settings.removingEntry())
        }
        // The saved entry stays, in case ours comes back, for example from a backup. install() replaces it.
    }

    /// Writes only in JerryUsageBar's own folder. The new script must run before it replaces the old one.
    func installScript() throws {
        let new = script.appendingPathExtension("new")
        do {
            try FileManager.default.createDirectory(
                at: script.deletingLastPathComponent(), withIntermediateDirectories: true,
                attributes: [.posixPermissions: 0o700])
        } catch { throw SetupProblem.cannotWriteFolder }
        try write(bundledScript, to: new, mode: 0o700)
        defer { unlink(new.path) }
        guard runs(new) else { throw SetupProblem.scriptDoesNotRun }
        guard rename(new.path, script.path) == 0 else { throw SetupProblem.cannotWriteFolder }
    }

    /// A test run with empty data: it must print JerryUsageBar's line and saves nothing.
    private func runs(_ script: URL) -> Bool {
        let process = Process(), input = Pipe(), output = Pipe(), ended = DispatchSemaphore(value: 0)
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = [script.path]
        process.environment = ["HOME": home.path, "PATH": "/usr/bin:/bin", "JERRY_STATUSLINE": "1"]
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { _ in ended.signal() }
        guard (try? process.run()) != nil else { return false }
        try? input.fileHandleForWriting.write(contentsOf: Data("{}\n".utf8))
        try? input.fileHandleForWriting.close()
        guard ended.wait(timeout: .now() + 5) == .success else {
            process.terminate()
            return false
        }
        let printed = (try? output.fileHandleForReading.readToEnd()) ?? Data()
        return process.terminationStatus == 0 && printed == Data("⛽ Jerry\n".utf8)
    }

    private func rememberEntry(_ entry: Data?) throws {
        unlink(savedEntry.path)
        unlink(savedCommand.path)
        guard let entry else { return }
        try write(entry, to: savedEntry, mode: 0o600)
        if let command = ClaudeSettings.command(in: entry) {
            try write(Data((command + "\n").utf8), to: savedCommand, mode: 0o600)
        }
    }

    // MARK: - Reading and replacing settings.json

    private struct Loaded {
        let settings: ClaudeSettings
        let mode: mode_t
    }

    /// Nil when the file does not exist.
    private func load(allowingDoubledKey: Bool = false) throws -> Loaded? {
        var info = stat()
        guard lstat(settingsFile.path, &info) == 0 else {
            guard errno == ENOENT else { throw SetupProblem.cannotRead }
            let claudeFolder = settingsFile.deletingLastPathComponent().path
            guard stat(claudeFolder, &info) == 0 else { throw SetupProblem.claudeFolderMissing }
            return nil
        }
        switch info.st_mode & S_IFMT {
        case S_IFREG: break
        case S_IFLNK: throw SetupProblem.isLink
        default: throw SetupProblem.notAFile
        }
        guard info.st_nlink <= 1 else { throw SetupProblem.hasHardLink }
        guard let data = contents(of: settingsFile) else { throw SetupProblem.cannotRead }
        guard let settings = ClaudeSettings(data) else { throw SetupProblem.notJSON }
        guard allowingDoubledKey || !settings.entryHasDoubledKey else { throw SetupProblem.doubledKey }
        return Loaded(settings: settings, mode: info.st_mode & 0o777)
    }

    /// The sandbox allows no temporary file next to settings.json. So the new file is made
    /// in JerryUsageBar's folder and then trades places with the old one, in a single step.
    private func replace(_ old: Loaded?, with data: Data) throws {
        // Check the new text before anything on disk changes.
        guard let new = ClaudeSettings(data),
              new.hasSameOtherSettings(as: old?.settings ?? new) else { throw SetupProblem.cannotWrite }

        if old != nil, access(settingsFile.path, W_OK) != 0 { throw SetupProblem.cannotWrite }
        clearSwapFile(ours: data) // From a crash. Before the backup changes, because it may be in there.
        if let old { try backUp(old.settings.data) }

        let newSwapFile = swapFile.appendingPathExtension("new")
        try write(data, to: newSwapFile, mode: old?.mode ?? 0o600)
        guard rename(newSwapFile.path, swapFile.path) == 0 else { throw SetupProblem.cannotWriteFolder }
        defer { clearSwapFile(ours: data) }
        guard contents(of: settingsFile) == old?.settings.data else { throw SetupProblem.changedMeanwhile }
        atMoment?(.beforeWrite)

        if let old {
            guard swap() else { throw SetupProblem.cannotWrite }
            // The old file is now in the swap file. Was it still what we had read?
            guard contents(of: swapFile) == old.settings.data else { throw putBack(ours: data) }
        } else {
            guard renamex_np(swapFile.path, settingsFile.path, UInt32(RENAME_EXCL)) == 0 else {
                throw errno == EEXIST ? SetupProblem.changedMeanwhile : .cannotWrite
            }
        }
        atMoment?(.afterWrite)
        // Whoever changed the file since then has the newer version, so it stays. Is our entry in it?
        // An earlier entry that uninstall puts back can have a doubled key.
        guard let now = try? load(allowingDoubledKey: new.entryHasDoubledKey)?.settings,
              now.hasSameEntry(as: new) else { throw SetupProblem.changedAfterwards }
    }

    /// Someone changed settings.json just before our write, and their version is in the swap file.
    /// It goes back, unless a newer one is in place already. If a newer one comes out, that one goes back.
    private func putBack(ours: Data) -> SetupProblem {
        func newestIsInPlace() -> SetupProblem {
            clearSwapFile(ours: ours).map { .olderVersionKept($0) } ?? .changedMeanwhile
        }
        var last = ours // What we put into settings.json last.
        for _ in 1...10 {
            guard let theirs = contents(of: swapFile) else { break }
            atMoment?(.otherVersionFound)
            if let now = contents(of: settingsFile), now != last { return newestIsInPlace() }
            atMoment?(.beforeSwapBack)
            guard swap() else { break }
            if contents(of: swapFile) == last { return newestIsInPlace() }
            last = theirs
        }
        return .restoreFailed(clearSwapFile(ours: ours) ?? swapFile.lastPathComponent)
    }

    private func swap() -> Bool { renamex_np(swapFile.path, settingsFile.path, UInt32(RENAME_SWAP)) == 0 }

    /// Deletes the swap file only if nothing gets lost with it: when it is what we wrote, or in the
    /// backup. Otherwise it gets a name that is still free, which is returned.
    @discardableResult
    private func clearSwapFile(ours: Data) -> String? {
        if let found = contents(of: swapFile), found == ours || found == contents(of: backup) {
            unlink(swapFile.path)
            return nil
        }
        for number in 1... {
            let name = "settings-kept-\(number).json", file = folder.appendingPathComponent(name)
            if renamex_np(swapFile.path, file.path, UInt32(RENAME_EXCL)) == 0 {
                chmod(file.path, 0o600)
                return name
            }
            if errno != EEXIST { break }
        }
        return nil
    }

    /// The old backup stays as it was until the new one is complete, and is then kept as the previous one.
    private func backUp(_ data: Data) throws {
        if contents(of: backup) == data { return }
        let new = folder.appendingPathComponent("settings-backup-new.json")
        try write(data, to: new, mode: 0o600)
        guard contents(of: new) == data,
              rename(backup.path, previousBackup.path) == 0 || errno == ENOENT,
              rename(new.path, backup.path) == 0 else {
            unlink(new.path)
            throw SetupProblem.cannotWriteFolder
        }
    }

    private func contents(of file: URL) -> Data? { try? Data(contentsOf: file) }

    private func write(_ data: Data, to file: URL, mode: mode_t) throws {
        unlink(file.path)
        let descriptor = open(file.path, O_WRONLY | O_CREAT | O_EXCL, 0o600)
        guard descriptor >= 0 else { throw SetupProblem.cannotWriteFolder }
        let handle = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        do {
            try handle.write(contentsOf: data)
            try handle.synchronize()
            guard fchmod(descriptor, mode) == 0 else { throw SetupProblem.cannotWriteFolder }
        } catch {
            unlink(file.path)
            throw SetupProblem.cannotWriteFolder
        }
    }
}
