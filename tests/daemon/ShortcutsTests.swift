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
  #expect(shortcuts[0].trigger == .key(kVK_ANSI_S))
  #expect(shortcuts[0].modifiers == controlKey | optionKey)
  #expect(shortcuts[1].trigger == .key(kVK_Return))
  #expect(shortcuts[1].modifiers == cmdKey | shiftKey)
}

@Test(arguments: [
  ("cascade", "cascade"),
  ("fill", "fill"),
  ("window 2", "window(2)"),
  ("display left", "display(\"left\")"),
  ("next display", "display(\"next\")"),
  ("mission control", "missionControl"),
  ("com.apple.Safari", "app(\"com.apple.Safari\")"),
  ("~/Applications/My App.app", "app(\"~/Applications/My App.app\")"),
])
func readsAction(written: String, action: String) {
  #expect(actions("^a | \(written)") == [action])
}

@Test(arguments: [
  "cascad", "cascade now", "window", "window 0", "window two", "display", "display north",
  "next", "menu", "mission", "press", "press @", "press @f1", "press mouse3", "back now", "",
])
func reportsMistypedAction(written: String) {
  let (shortcuts, problems) = parse("^a | \(written)")
  #expect(shortcuts.isEmpty)
  #expect(problems.count == 1)
}

@Test(arguments: ["a", "$a", "^", "^f1", "a^", "mouse0", "^mouse1", "mouse", "mouse32"])
func reportsKeysThatCannotBeAShortcut(keys: String) {
  let (shortcuts, problems) = parse("\(keys) | fill")
  #expect(shortcuts.isEmpty)
  #expect(problems == ["unknown keys \"\(keys)\": \(keys) | fill"])
}

@Test func readsMouseButtonsWithAndWithoutModifiers() {
  let (shortcuts, problems) = parse(
    "mouse3 | back\nmouse4 | forward\n^Mouse3 | cascade")
  #expect(problems == [])
  #expect(shortcuts.map(\.trigger) == [.button(3), .button(4), .button(3)])
  #expect(shortcuts.map(\.modifiers) == [0, 0, controlKey])
  #expect(shortcuts.map { "\($0.action)" } == ["back", "forward", "cascade"])
}

@Test(arguments: ["mouse4 | back", "mouse3 | forward", "^~b | back"])
func reportsBackAndForwardOnATriggerThatAppsDoNotKnow(line: String) {
  let (shortcuts, problems) = parse(line)
  #expect(shortcuts.isEmpty)
  #expect(problems == ["back only works with mouse3, and forward with mouse4: \(line)"])
}

@Test func readsKeysToPressInOneApp() {
  let (shortcuts, problems) = parse("mouse3 | press @$[ | in com.example.App")
  #expect(problems == [])
  #expect(
    shortcuts.map { "\($0.action)" }
      == ["press(keyCode: \(kVK_ANSI_LeftBracket), modifiers: \(cmdKey | shiftKey))"])
  #expect(shortcuts.map(\.app) == ["com.example.app"])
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

@Test func buttonForOneAppGoesBeforeTheOneForAllApps() {
  let (shortcuts, problems) = parse(
    "mouse3 | back\nmouse3 | cascade | in com.apple.Finder\n^mouse3 | fill")
  #expect(problems == [])
  func line(_ modifiers: Int, _ app: String?) -> String? {
    shortcut(for: 3, modifiers, over: app, in: shortcuts)?.line
  }
  #expect(line(0, "com.apple.finder") == "mouse3 | cascade | in com.apple.Finder")
  #expect(line(0, "com.apple.Safari") == "mouse3 | back")
  #expect(line(0, nil) == "mouse3 | back")
  #expect(line(controlKey, "com.apple.finder") == "^mouse3 | fill")
}

@Test func buttonForOneAppDoesNothingInOthers() {
  let shortcuts = parse("mouse5 | fill | in com.apple.finder").shortcuts
  #expect(shortcut(for: 5, 0, over: "com.apple.Safari", in: shortcuts) == nil)
  #expect(shortcut(for: 5, 0, over: nil, in: shortcuts) == nil)
}

@Test(arguments: ["^a | fill | in com.apple.finder", "^a | menu Zoom | in com.apple.finder"])
func reportsKeysThatDependOnTheApp(line: String) {
  let (shortcuts, problems) = parse(line)
  #expect(shortcuts.isEmpty)
  #expect(problems == ["only a mouse button can depend on the app: \(line)"])
}

@Test(arguments: ["mouse3 | fill | in Finder", "mouse3 | fill | com.apple.finder", "mouse3 | fill |"])
func reportsMistypedApp(line: String) {
  let (shortcuts, problems) = parse(line)
  #expect(shortcuts.isEmpty)
  #expect(problems.count == 1)
}

@Test func reportsAButtonUsedTwiceInTheSameApp() {
  let (shortcuts, problems) = parse(
    "mouse3 | fill | in com.apple.finder\nmouse3 | cascade | in com.apple.Finder")
  #expect(shortcuts.count == 1)
  #expect(problems.count == 1)
}

@Test(arguments: ["mouse3 | menu Zoom", "^tab | menu Zoom", "^~left | menu Zoom"])
func reportsKeysThatAMenuItemCannotHave(line: String) {
  #expect(parse(line).problems.count == 1)
}

@Test func reportsPressingTheKeysOfAShortcut() {
  #expect(
    parse("^~a | press ^~b\n^~b | press @c").problems
      == ["presses the keys of a shortcut: ^~a | press ^~b"])
  #expect(parse("^~a | press ^~a").problems.count == 1)
}
