import Foundation
import Testing

/// All sample settings here are made up.
struct ClaudeSettingsTests {
    nonisolated static let samples = [
        "{\n  \"theme\": \"dark\",\n  \"model\": \"sample\"\n}\n",
        "{\n    \"theme\": \"dark\",\n    \"list\": [1, 2.50, {\"a\": null}]\n}",
        "{\n\t\"env\": {\n\t\t\"KEY\": \"made-up\"\n\t}\n}\n",
        "{\r\n  \"theme\": \"dark\"\r\n}\r\n",
        #"{"theme":"dark","big":12345678901234567890,"small":1.0}"#,
        #"{ "text": "quote \" brace } comma , slash \/ \\", "emoji": "⛽ é", "yes": true }"#,
        #"{"hooks": {"statusLine": "not the real one"}, "note": "\"statusLine\": {}"}"#,
    ]

    private func settings(_ text: String) throws -> ClaudeSettings { try #require(ClaudeSettings(Data(text.utf8))) }

    @Test(arguments: samples)
    func addingAndRemovingGivesTheSameFile(text: String) throws {
        let before = try settings(text)
        #expect(before.entry == nil)
        let after = try #require(ClaudeSettings(before.settingCommand("run \"me\"")))
        #expect(after.command == "run \"me\"")
        #expect(after.hasSameOtherSettings(as: before))
        #expect(after.removingEntry() == Data(text.utf8))
    }

    @Test func looksLikeTheRestOfTheFile() throws {
        let new = try settings("{\n  \"theme\": \"dark\"\n}\n").settingCommand("/bin/sh x")
        #expect(String(decoding: new, as: UTF8.self) == """
            {
              "theme": "dark",
              "statusLine": {
                "type": "command",
                "command": "/bin/sh x"
              }
            }

            """)
    }

    @Test(arguments: ["{}", "{ }", "{\n}\n"])
    func emptyObject(text: String) throws {
        let after = try #require(ClaudeSettings(settings(text).settingCommand("x")))
        #expect(after.command == "x")
        #expect(try settings(String(decoding: after.removingEntry(), as: UTF8.self)).entry == nil)
    }

    @Test(arguments: [
        #"{"statusLine": {"type": "command", "command": "x"}, "a": 1, "b": 2}"#,
        #"{"a": 1, "statusLine": {"type": "command", "command": "x"}, "b": 2}"#,
        #"{"a": 1, "b": 2, "statusLine": {"type": "command", "command": "x"}}"#,
    ])
    func removesFromAnyPosition(text: String) throws {
        #expect(String(decoding: try settings(text).removingEntry(), as: UTF8.self) == #"{"a": 1, "b": 2}"#)
    }

    @Test func keepsExtrasOfAnExistingEntry() throws {
        let before = try settings(#"{"statusLine": {"type": "command", "padding": 0, "command": "old", "refreshInterval": 5}, "a": 1}"#)
        #expect(String(decoding: before.settingCommand("new"), as: UTF8.self)
            == #"{"statusLine": {"type": "command", "padding": 0, "command": "new", "refreshInterval": 5}, "a": 1}"#)
    }

    @Test(arguments: [
        "", "{", "[]", "null", "\"text\"", "{\"a\": 1,, }", "{\"a\": 1,\n}", "{\"a\": [1, ]}", "{\"a\": {\"b\": 1,}, \"c\": 2}", "\u{FEFF}{}", "{\"a\": 1} extra", "// note\n{}",
        #"{"statusLine": 1, "statusLine": 2}"#, #"{"statusLine": 1, "status\u004cine": 2}"#,
    ])
    func refusesWhatItCannotChangeSafely(text: String) {
        #expect(ClaudeSettings(Data(text.utf8)) == nil)
    }

    @Test func noticesAnyOtherDifference() throws {
        let one = try settings(#"{"a": 1, "b": 2}"#)
        for other in [#"{"a": 1, "b": 3}"#, #"{"a": 1}"#, #"{"b": 2, "a": 1}"#, #"{"a": 1, "b": 2, "c": 3}"#, #"{"a": 1, "b": 2.0}"#, #"{"a": true, "b": 2}"#] {
            #expect(!one.hasSameOtherSettings(as: try settings(other)))
        }
        #expect(one.hasSameOtherSettings(as: try settings(#"{"a": 1, "statusLine": {}, "b": 2}"#)))
    }

    @Test(arguments: [
        (#"{"disableAllHooks": true}"#, true), ("{\n  \"disableAllHooks\" :\ttrue\n}", true),
        (#"{"disableAllHooks": false}"#, false),
        ("{}", false), (#"{"theme": "dark"}"#, false),
        (#"{"env": {"disableAllHooks": true}, "note": "\"disableAllHooks\": true"}"#, false), // not at the top level
        (#"{"disableAllHooks": "true"}"#, false), (#"{"disableAllHooks": 1}"#, false), (#"{"disableAllHooks": null}"#, false),
        (#"{"disableAllHooks": [true]}"#, false),
        (#"{"disableAllHooks": true, "disableAllHooks": false}"#, false), // Claude Code takes the last one
    ])
    func onlyARealTrueDisablesAllHooks(text: String, expected: Bool) throws {
        #expect(try settings(text).disablesAllHooks == expected)
    }

    @Test func sameEntryInAnotherStyle() throws {
        let one = try settings(#"{"statusLine": {"type": "command", "command": "a/b"}}"#)
        #expect(one.hasSameEntry(as: try settings("{\"x\": 1, \"statusLine\": {\n  \"command\": \"a\\/b\",\n  \"type\": \"command\"}}")))
        for other in [#"{"statusLine": {"type": "command", "command": "c"}}"#, #"{"statusLine": null}"#, "{}"] {
            #expect(!one.hasSameEntry(as: try settings(other)))
        }
        #expect(try settings("{}").hasSameEntry(as: try settings(#"{"a": 1}"#)))
    }
}
