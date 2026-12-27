import Foundation

/// The text of Claude Code's settings.json. It can change the statusLine entry
/// and leaves every other character as it is. Never print or log this: the file
/// can contain secrets.
nonisolated struct ClaudeSettings {
    static let key = "statusLine"

    let data: Data
    private let bytes: [UInt8]
    private let layout: JSONLayout

    /// Nil when it is not a JSON object, or has more than one statusLine.
    init?(_ data: Data) {
        guard (try? JSONSerialization.jsonObject(with: data)) is [String: Any],
              String(data: data, encoding: .utf8) != nil,
              let layout = JSONLayout([UInt8](data)),
              layout.members.filter({ $0.key == Self.key }).count <= 1 else { return nil }
        self.data = data
        self.bytes = [UInt8](data)
        self.layout = layout
    }

    // MARK: - Reading

    private var entryIndex: Int? { layout.members.firstIndex { $0.key == Self.key } }

    /// The statusLine value exactly as written in the file.
    var entry: Data? { entryIndex.map { Data(bytes[layout.members[$0].value]) } }

    var command: String? { entry.flatMap(Self.command(in:)) }

    static func command(in entry: Data) -> String? {
        let object = try? JSONSerialization.jsonObject(with: entry, options: .fragmentsAllowed) as? [String: Any]
        guard object?["type"] as? String == "command" else { return nil }
        return object?["command"] as? String
    }

    /// Only for a real `true`. Apple's reader would also take the number 1 for it.
    var disablesAllHooks: Bool {
        guard let member = layout.members.last(where: { $0.key == "disableAllHooks" }) else { return false }
        return bytes[member.value].elementsEqual("true".utf8)
    }

    /// Apple's reader takes the first of two equal keys and Claude Code the last one, so they would disagree.
    var entryHasDoubledKey: Bool {
        let keys = entry.flatMap { JSONLayout([UInt8]($0)) }?.members.map(\.key) ?? []
        return Set(keys).count < keys.count
    }

    /// True when both have the same statusLine, even if it is formatted differently.
    func hasSameEntry(as other: ClaudeSettings) -> Bool {
        let values = [self, other].map {
            $0.entry.flatMap { try? JSONSerialization.jsonObject(with: $0, options: .fragmentsAllowed) } as? NSObject
        }
        return values[0] == values[1]
    }

    /// True when everything except statusLine is written exactly the same, in the same order.
    func hasSameOtherSettings(as other: ClaudeSettings) -> Bool { others == other.others }

    private var others: [[UInt8]] {
        layout.members.filter { $0.key != Self.key }.flatMap { [Array($0.key.utf8), Array(bytes[$0.value])] }
    }

    // MARK: - Changing

    /// Replaces the statusLine value, or adds it at the end.
    func settingEntry(_ value: Data) -> Data {
        if let index = entryIndex {
            return replacing(layout.members[index].value, with: [UInt8](value))
        }
        let member = Array("\"\(Self.key)\": ".utf8) + [UInt8](value)
        guard let last = layout.members.last else {
            return replacing(layout.open + 1..<layout.close, with: Array("\n  ".utf8) + member + Array("\n".utf8))
        }
        return replacing(last.value.upperBound..<last.value.upperBound, with: Array(",".utf8) + spaceBeforeLastKey + member)
    }

    /// Adds or replaces the entry with one that runs `command`, in the style of the file.
    func settingCommand(_ command: String) -> Data {
        if let entry, let changed = Self.replacingCommand(in: entry, with: command) { return settingEntry(changed) }

        let space = layout.members.isEmpty ? "\n  " : String(decoding: spaceBeforeLastKey, as: UTF8.self)
        guard let lineBreak = space.lastIndex(where: \.isNewline) else {
            return settingEntry(Data(#"{"type": "command", "command": \#(Self.quoted(command))}"#.utf8))
        }
        let inner = space + space[space.index(after: lineBreak)...]
        return settingEntry(Data(
            #"{\#(inner)"type": "command",\#(inner)"command": \#(Self.quoted(command))\#(space)}"#.utf8))
    }

    func removingEntry() -> Data {
        guard let index = entryIndex else { return data }
        let members = layout.members
        if members.count == 1 { return replacing(layout.open + 1..<layout.close, with: []) }
        if index == members.count - 1 {
            return replacing(members[index - 1].value.upperBound..<members[index].value.upperBound, with: [])
        }
        return replacing(members[index].start..<members[index + 1].start, with: [])
    }

    /// Changes only the command, so that extras such as padding stay. Nil when there is none.
    private static func replacingCommand(in entry: Data, with command: String) -> Data? {
        let bytes = [UInt8](entry)
        guard Self.command(in: entry) != nil, let layout = JSONLayout(bytes),
              let member = layout.members.last(where: { $0.key == "command" }) else { return nil }
        return Data(bytes[..<member.value.lowerBound] + Array(quoted(command).utf8) + bytes[member.value.upperBound...])
    }

    private var spaceBeforeLastKey: [UInt8] {
        guard let start = layout.members.last?.start else { return [] }
        return bytes[..<start].reversed().prefix(while: JSONLayout.isSpace).reversed()
    }

    private func replacing(_ range: Range<Int>, with new: [UInt8]) -> Data {
        Data(bytes[..<range.lowerBound] + new + bytes[range.upperBound...])
    }

    private static func quoted(_ text: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        return (try? encoder.encode(text)).map { String(decoding: $0, as: UTF8.self) } ?? "\"\""
    }
}

/// Finds where each entry of a JSON object starts and ends. Expects JSON that Apple's
/// reader accepts, and refuses the one mistake which that reader lets through: a comma
/// before a closing bracket.
nonisolated struct JSONLayout {
    struct Member {
        let key: String
        /// Where the key's opening quote is.
        let start: Int
        let value: Range<Int>
    }

    /// Positions of the outer { and }.
    let open: Int
    let close: Int
    let members: [Member]

    static func isSpace(_ byte: UInt8) -> Bool { byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D }

    init?(_ bytes: [UInt8]) {
        let quote = UInt8(ascii: "\""), backslash = UInt8(ascii: "\\"), comma = UInt8(ascii: ",")
        var position = 0
        var found: [Member] = []

        func current() -> UInt8? { position < bytes.count ? bytes[position] : nil }
        func skipSpace() { while let byte = current(), Self.isSpace(byte) { position += 1 } }
        func take(_ character: Unicode.Scalar) -> Bool {
            guard current() == UInt8(ascii: character) else { return false }
            position += 1
            return true
        }
        func string() -> Range<Int>? {
            let start = position
            guard take("\"") else { return nil }
            while let byte = current() {
                position += byte == backslash ? 2 : 1
                if byte == quote { return start..<position }
            }
            return nil
        }
        func value() -> Range<Int>? {
            let start = position
            var depth = 0
            while let byte = current() {
                switch byte {
                case quote:
                    guard string() != nil else { return nil }
                    if depth == 0 { return start..<position }
                case UInt8(ascii: "{"), UInt8(ascii: "["):
                    depth += 1
                    position += 1
                case UInt8(ascii: "}"), UInt8(ascii: "]"):
                    if depth == 0 { return start < position ? start..<position : nil }
                    if bytes[..<position].last(where: { !Self.isSpace($0) }) == comma { return nil }
                    depth -= 1
                    position += 1
                    if depth == 0 { return start..<position }
                case _ where depth == 0 && (byte == comma || Self.isSpace(byte)):
                    return start < position ? start..<position : nil
                default:
                    position += 1
                }
            }
            return nil
        }

        skipSpace()
        let open = position
        guard take("{") else { return nil }
        skipSpace()
        while current() != UInt8(ascii: "}") {
            guard let keyRange = string(),
                  let key = try? JSONSerialization.jsonObject(
                    with: Data(bytes[keyRange]), options: .fragmentsAllowed) as? String else { return nil }
            skipSpace()
            guard take(":") else { return nil }
            skipSpace()
            guard let valueRange = value() else { return nil }
            found.append(Member(key: key, start: keyRange.lowerBound, value: valueRange))
            skipSpace()
            let more = take(",")
            skipSpace()
            // After a comma there must be another entry, and without one the end.
            guard more != (current() == UInt8(ascii: "}")) else { return nil }
        }
        self.open = open
        self.close = position
        self.members = found
    }
}
