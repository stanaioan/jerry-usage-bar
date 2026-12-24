import AppKit
// mock <version> <background.tiff> <app> <aqua|darkAqua> <black|white names> <out.png> [show]
// A window of our own with the background, the real icons and names where Finder puts them.
// With "show" a real window is put behind all others for a moment, for the real title bar.
let version = CommandLine.arguments[1], a = [""] + CommandLine.arguments.dropFirst(2), app = NSApplication.shared
app.setActivationPolicy(.accessory)
let look = NSAppearance(named: a[3] == "aqua" ? .aqua : .darkAqua)!
app.appearance = look // only this program, not the system
final class Content: NSView {
    override var isFlipped: Bool { true }
    let picture = NSImage(contentsOfFile: a[1])!
    override func draw(_ dirty: NSRect) {
        picture.draw(in: NSRect(origin: .zero, size: picture.size), from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        let style = NSMutableParagraphStyle(); style.alignment = .center
        for (x, path, name) in [(140.0, a[2], "JerryUsageBar"), (500.0, FileManager.default.currentDirectoryPath + "/app/Applications", "Applications")] {
            let icon = NSWorkspace.shared.icon(forFile: path)
            icon.draw(in: NSRect(x: x - 64, y: 204 - 64, width: 128, height: 128), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            let text = NSAttributedString(string: name, attributes: [.font: NSFont.systemFont(ofSize: 13), .foregroundColor: a[4] == "black" ? NSColor.black.withAlphaComponent(0.85) : NSColor.white, .paragraphStyle: style])
            text.draw(in: NSRect(x: x - 70, y: 204 + 75.5, width: 140, height: 18))
        }
    }
}
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 640, height: 388), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
window.appearance = look; window.title = "JerryUsageBar \(version)"; window.contentView = Content(frame: NSRect(x: 0, y: 0, width: 640, height: 388))
window.representedURL = URL(fileURLWithPath: a[2]); window.standardWindowButton(.documentIconButton)?.image = NSWorkspace.shared.icon(forFile: FileManager.default.currentDirectoryPath + "/out/ruler.dmg")
window.isReleasedWhenClosed = false
window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.normalWindow)) - 1)
window.orderBack(nil)
DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
    let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    p.arguments = ["-x", "-o", "-l\(window.windowNumber)", a[5]]; try! p.run(); p.waitUntilExit()
    print(a[5], window.frame.size); exit(0)
}
app.run()
