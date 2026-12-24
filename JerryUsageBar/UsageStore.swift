import AppKit
import Observation

/// Holds the current numbers and the current time, and keeps both fresh.
@Observable
final class UsageStore {
    private(set) var usage = UsageSnapshot()
    /// The time that countdowns are measured from.
    private(set) var now = Date.now

    @ObservationIgnored private let folder: URL
    @ObservationIgnored private let retryDelay: TimeInterval
    @ObservationIgnored private var watcher: FolderWatcher?
    @ObservationIgnored private var timer: Task<Void, Never>?
    @ObservationIgnored private var wakeObserver: NSObjectProtocol?

    /// `retryDelay`: how often to look for the folder while it does not exist.
    init(folder: URL, retryDelay: TimeInterval = 5) {
        self.folder = folder
        self.retryDelay = retryDelay
    }

    func start() {
        guard wakeObserver == nil else { return }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        refresh()
    }

    func stop() {
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
        wakeObserver = nil
        timer?.cancel()
        stopWatching()
    }

    /// Reads the file again and updates the clock.
    func refresh() {
        // Watch first, then read, so a change in between is not missed.
        if watcher == nil {
            watcher = FolderWatcher(
                folder: folder,
                onChange: { [weak self] in self?.refresh() },
                onFolderGone: { [weak self] in
                    self?.stopWatching()
                    self?.refresh()
                })
        }
        // An unusable file gives nil, and then the last good numbers stay.
        if var fresh = UsageReader.read(folder.appendingPathComponent(UsageReader.fileName)) {
            // Claude Code leaves a limit out once it has reset. The old one stays until there is a new one.
            fresh.session = fresh.session ?? usage.session
            fresh.week = fresh.week ?? usage.week
            if fresh != usage { usage = fresh }
        }
        now = .now
        scheduleNextRefresh()
    }

    private func stopWatching() {
        watcher?.stop()
        watcher = nil
    }

    /// Every minute, or sooner: right when a limit resets, or to look for a missing folder.
    private func scheduleNextRefresh() {
        var delay = watcher == nil ? retryDelay : 60
        for reset in [usage.session?.resetsAt, usage.week?.resetsAt].compactMap({ $0 }) where reset > now {
            delay = min(delay, reset.timeIntervalSince(now) + 0.1)
        }
        timer?.cancel()
        timer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            if !Task.isCancelled { self?.refresh() }
        }
    }
}
