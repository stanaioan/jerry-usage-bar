import Foundation

/// Tells when something in a folder changes. The script replaces usage.json with a
/// new file each time, so watching the file itself would miss every later update.
final class FolderWatcher {
    private let source: DispatchSourceFileSystemObject

    /// Nil when the folder does not exist (yet).
    init?(folder: URL, onChange: @escaping () -> Void, onFolderGone: @escaping () -> Void) {
        let folderHandle = open(folder.path, O_EVTONLY | O_DIRECTORY)
        guard folderHandle >= 0 else { return nil }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: folderHandle, eventMask: [.write, .delete, .rename], queue: .main)
        source.setEventHandler { [weak source] in
            guard let source else { return }
            if source.data.isDisjoint(with: [.delete, .rename]) { onChange() } else { onFolderGone() }
        }
        source.setCancelHandler { close(folderHandle) }
        source.activate()
        self.source = source
    }

    func stop() { source.cancel() }
}
