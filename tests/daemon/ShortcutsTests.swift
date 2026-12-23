import Carbon.HIToolbox
import Testing

@testable import Daemon

/// The action of each shortcut, as text
private func actions(_ text: String) -> [String] {
  parse(text).shortcuts.map { "\($0.action)" }
}

@Test func readsKeysAndModifiers() throws {
  let (shortcuts, problems) = parse("^~s | com.apple.Safari\n@$Return | fill")
  #expect(problems == [])
  try #require(shortcuts.count == 2)
  #expect(shortcuts[0].keyCode == kVK_ANSI_S)
  #expect(shortcuts[0].modifiers == controlKey | optionKey)
  #expect(shortcuts[1].keyCode == kVK_Return)
  #expect(shortcuts[1].modifiers == cmdKey | shiftKey)
}

@Test(arguments: [
  ("cascade", "cascade"),
  ("fill", "fill"),
  ("window 2", "window(2)"),
  ("display left", "display(\"left\")"),
  ("next display", "display(\"next\")"),
  ("com.apple.Safari", "app(\"com.apple.Safari\")"),
  ("~/Applications/My App.app", "app(\"~/Applications/My App.app\")"),
])
func readsAction(written: String, action: String) {
  #expect(actions("^a | \(written)") == [action])
}

@Test(arguments: [
  "cascad", "cascade now", "window", "window 0", "window two", "display", "display north",
  "next", "menu", "",
])
func reportsMistypedAction(written: String) {
  let (shortcuts, problems) = parse("^a | \(written)")
  #expect(shortcuts.isEmpty)
  #expect(problems.count == 1)
}

@Test(arguments: ["a", "$a", "^", "^f1", "a^"])
func reportsKeysThatCannotBeAShortcut(keys: String) {
  let (shortcuts, problems) = parse("\(keys) | fill")
  #expect(shortcuts.isEmpty)
  #expect(problems == ["unknown keys \"\(keys)\": \(keys) | fill"])
}

@Test func reportsKeysUsedTwiceWhateverTheirOrder() {
  let (shortcuts, problems) = parse("^~a | fill\n~^A | cascade")
  #expect(shortcuts.map(\.line) == ["^~a | fill"])
  #expect(problems == ["keys \"~^A\" are used twice: ~^A | cascade"])
}

@Test func skipsCommentsAndEmptyLines() {
  let (shortcuts, problems) = parse("# ^a | fill\n\n   \n  ^b | fill  \n")
  #expect(shortcuts.map(\.line) == ["^b | fill"])
  #expect(problems == [])
}

@Test func readsWindowsLineEndings() {
  #expect(actions("^a | fill\r\n^b | cascade\r\n") == ["fill", "cascade"])
}

@Test func leavesMenuKeysToTheInstallScript() {
  let (shortcuts, problems) = parse("^~m | menu Zoom")
  #expect(shortcuts.isEmpty)
  #expect(problems == [])
}
