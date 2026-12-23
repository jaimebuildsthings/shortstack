// Reads the shortcuts file: which keys run which action, and what is wrong with it.

import Carbon.HIToolbox
import Foundation

enum Action {
  /// Open the app with this bundle identifier or path, or switch to it
  case app(String)
  case cascade
  /// Make the window in use as large as its display allows
  case fill
  /// Move the window in use to the display on that side, or to the next one
  case display(String)
  /// Go back or forward in the app under the pointer
  case back
  case forward
  case missionControl
  /// Press these keys in the app in use
  case press(keyCode: Int, modifiers: Int)
  /// Do nothing, in an app where the button would otherwise do something
  case nothing
  /// Bring this window of the cascade to the front
  case window(Int)
  /// A key for a menu item. The install script sets it, and macOS handles it.
  case menu
}

enum Trigger: Hashable {
  /// A key, by its position
  case key(Int)
  /// A mouse button, by the number that macOS gives it: 0 is the left one
  case button(Int)
}

struct Shortcut {
  let trigger: Trigger
  let modifiers: Int
  let action: Action
  /// The bundle identifier of the only app where this counts, or nil for all
  let app: String?
  /// As written in the shortcuts file, for messages
  let line: String
}

let modifierKeys: [Character: Int] = [
  "^": controlKey, "~": optionKey, "@": cmdKey, "$": shiftKey,
]

// Key positions of the US layout
let keyCodes: [String: Int] = [
  "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D, "e": kVK_ANSI_E,
  "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H, "i": kVK_ANSI_I, "j": kVK_ANSI_J,
  "k": kVK_ANSI_K, "l": kVK_ANSI_L, "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O,
  "p": kVK_ANSI_P, "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
  "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X, "y": kVK_ANSI_Y,
  "z": kVK_ANSI_Z, "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
  "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8,
  "9": kVK_ANSI_9, "return": kVK_Return, "space": kVK_Space, "left": kVK_LeftArrow,
  "right": kVK_RightArrow, "up": kVK_UpArrow, "down": kVK_DownArrow,
  "[": kVK_ANSI_LeftBracket, "]": kVK_ANSI_RightBracket, "tab": kVK_Tab, "escape": kVK_Escape,
]

/// Splits "^~a" into the key and its modifiers
func combination(_ text: String) -> (key: String, modifiers: Int) {
  let key = text.drop { modifierKeys[$0] != nil }
  return (key.lowercased(), text.dropLast(key.count).reduce(0) { $0 | modifierKeys[$1]! })
}

func action(_ text: String) -> Action? {
  let words = text.split(separator: " ").map(String.init)
  switch words.first {
  case "cascade" where words.count == 1: return .cascade
  case "fill" where words.count == 1: return .fill
  case "press":
    guard words.count == 2 else { return nil }
    let (key, modifiers) = combination(words[1])
    return keyCodes[key].map { .press(keyCode: $0, modifiers: modifiers) }
  case "nothing" where words.count == 1: return .nothing
  case "back" where words.count == 1: return .back
  case "forward" where words.count == 1: return .forward
  case "mission" where words == ["mission", "control"]: return .missionControl
  case "next" where words == ["next", "display"]: return .display("next")
  case "display":
    guard words.count == 2, ["left", "right", "up", "down"].contains(words[1]) else { return nil }
    return .display(words[1])
  case "window":
    guard words.count == 2, let number = Int(words[1]), number > 0 else { return nil }
    return .window(number)
  case "menu": return words.count > 1 ? .menu : nil
  default:
    // A path, or a bundle identifier such as com.apple.Safari. Anything else is
    // a mistyped action.
    let identifier = words.count == 1 && text.contains(".")
    return text.contains("/") || identifier ? .app(text) : nil
  }
}

func trigger(_ key: String, _ modifiers: Int) -> Trigger? {
  // Not the left and the right button: every click would run the action
  if let button = (2...31).first(where: { key == "mouse\($0)" }) { return .button(button) }
  // A key without control, option or command would no longer type its letter
  guard modifiers & (controlKey | optionKey | cmdKey) != 0 else { return nil }
  return keyCodes[key].map(Trigger.key)
}

/// Whether the action works with this trigger. Many apps go back and forward by
/// themselves on these two buttons, and Shortstack only helps the others: with another
/// trigger, nothing would happen in the first.
func fits(_ action: Action, _ trigger: Trigger) -> Bool {
  switch action {
  case .back: return trigger == .button(3)
  case .forward: return trigger == .button(4)
  default: return true
  }
}

/// Splits "cascade | in com.apple.Safari" into the action and the app
func splitApp(_ text: String) -> (action: String, app: String?) {
  guard let bar = text.lastIndex(of: "|") else { return (text, nil) }
  let words = text[text.index(after: bar)...].split(separator: " ")
  guard words.count == 2, words[0] == "in", words[1].contains(".") else { return (text, nil) }
  return (text[..<bar].trimmingCharacters(in: .whitespaces), words[1].lowercased())
}

/// The shortcut for a mouse button that is pressed over this app. One for that app
/// goes before one for all apps.
func shortcut(
  for button: Int, _ modifiers: Int, over app: String?, in shortcuts: [Shortcut]
) -> Shortcut? {
  let matches = shortcuts.filter { $0.trigger == .button(button) && $0.modifiers == modifiers }
  return matches.first { $0.app != nil && $0.app == app?.lowercased() }
    ?? matches.first { $0.app == nil }
}

/// Whether a menu item can have this key. The install script gives macOS the characters
/// as they are written, so the name of a key would not work.
func fitsMenu(_ key: String) -> Bool {
  !key.hasPrefix("mouse") && !["tab", "escape", "left", "right", "up", "down"].contains(key)
}

func parse(_ text: String) -> (shortcuts: [Shortcut], problems: [String]) {
  var shortcuts: [Shortcut] = []
  var problems: [String] = []
  var used: [Trigger: Set<String>] = [:]
  // Not split(separator: "\n"): a Windows line ending is a character of its own
  for line in text.split(whereSeparator: \.isNewline) {
    let line = line.trimmingCharacters(in: .whitespacesAndNewlines)
    if line.isEmpty || line.hasPrefix("#") { continue }
    let fields = line.split(separator: "|", maxSplits: 1)
      .map { $0.trimmingCharacters(in: .whitespaces) }
    let (written, app) = splitApp(fields.count == 2 ? fields[1] : "")
    guard let action = action(written), !written.contains("|") else {
      problems.append("unknown action, or not \"keys | action\" or \"keys | action | in app\": \(line)")
      continue
    }
    if case .menu = action {
      if app != nil {
        problems.append("only a mouse button can depend on the app: \(line)")
      } else if !fitsMenu(combination(fields[0]).key) {
        problems.append("a menu item cannot have the keys \"\(fields[0])\": \(line)")
      }
      continue
    }
    let (key, modifiers) = combination(fields[0])
    guard let trigger = trigger(key, modifiers) else {
      problems.append("unknown keys \"\(fields[0])\": \(line)")
      continue
    }
    if case .key = trigger, app != nil {
      problems.append("only a mouse button can depend on the app: \(line)")
      continue
    }
    guard fits(action, trigger) else {
      problems.append("back only works with mouse3, and forward with mouse4: \(line)")
      continue
    }
    // macOS gives a key to the first shortcut that asks for it
    guard used[trigger, default: []].insert("\(modifiers) \(app ?? "")").inserted else {
      problems.append("keys \"\(fields[0])\" are used twice: \(line)")
      continue
    }
    shortcuts.append(
      Shortcut(trigger: trigger, modifiers: modifiers, action: action, app: app, line: line))
  }
  // Pressing the keys of a shortcut runs it, which could go on forever
  for shortcut in shortcuts {
    if case .press(let keyCode, let modifiers) = shortcut.action,
      shortcuts.contains(where: { $0.trigger == .key(keyCode) && $0.modifiers == modifiers })
    {
      problems.append("presses the keys of a shortcut: \(shortcut.line)")
    }
  }
  return (shortcuts, problems)
}
