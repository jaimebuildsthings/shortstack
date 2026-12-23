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
  /// Bring this window of the cascade to the front
  case window(Int)
  /// A key for a menu item. The install script sets it, and macOS handles it.
  case menu
}

struct Shortcut {
  let keyCode: Int
  let modifiers: Int
  let action: Action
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
]

func action(_ text: String) -> Action? {
  let words = text.split(separator: " ").map(String.init)
  switch words.first {
  case "cascade" where words.count == 1: return .cascade
  case "fill" where words.count == 1: return .fill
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

func parse(_ text: String) -> (shortcuts: [Shortcut], problems: [String]) {
  var shortcuts: [Shortcut] = []
  var problems: [String] = []
  var used: Set<[Int]> = []
  // Not split(separator: "\n"): a Windows line ending is a character of its own
  for line in text.split(whereSeparator: \.isNewline) {
    let line = line.trimmingCharacters(in: .whitespacesAndNewlines)
    if line.isEmpty || line.hasPrefix("#") { continue }
    let fields = line.split(separator: "|", maxSplits: 1)
      .map { $0.trimmingCharacters(in: .whitespaces) }
    guard fields.count == 2, let action = action(fields[1]) else {
      problems.append("unknown action, or not \"keys | action\": \(line)")
      continue
    }
    if case .menu = action { continue }
    let key = String(fields[0].drop { modifierKeys[$0] != nil }).lowercased()
    let modifiers = fields[0].dropLast(key.count).reduce(0) { $0 | modifierKeys[$1]! }
    // A key without control, option or command would no longer type its letter
    guard let keyCode = keyCodes[key], modifiers & (controlKey | optionKey | cmdKey) != 0 else {
      problems.append("unknown keys \"\(fields[0])\": \(line)")
      continue
    }
    // macOS gives a key to the first shortcut that asks for it
    guard used.insert([keyCode, modifiers]).inserted else {
      problems.append("keys \"\(fields[0])\" are used twice: \(line)")
      continue
    }
    shortcuts.append(
      Shortcut(keyCode: keyCode, modifiers: modifiers, action: action, line: line))
  }
  return (shortcuts, problems)
}
