import AppKit
// shot <title>: number and frame of the Finder window with this title
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
for w in list where w[kCGWindowOwnerName as String] as? String == "Finder" && (w[kCGWindowName as String] as? String)?.contains(CommandLine.arguments[1]) == true {
    let b = w[kCGWindowBounds as String] as! [String: Any]
    print(w[kCGWindowNumber as String]!, b["X"]!, b["Y"]!, b["Width"]!, b["Height"]!)
}
