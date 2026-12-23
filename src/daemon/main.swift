// Listens for the keyboard shortcuts in ~/.config/shortstack/shortcuts and runs the
// action of the one that is pressed. Runs in the background from login on.
// Built into ~/Applications/Shortstack Daemon.app by the install script.
//
// It needs no permission: macOS only tells it about the keys it registers. Moving
// windows is left to Shortstack.app, which it starts when needed.
// Problems are written to ~/Library/Logs/Shortstack Daemon.log.

import AppKit
import Carbon.HIToolbox

func log(_ message: String) {
  FileHandle.standardError.write("\(Date()) \(message)\n".data(using: .utf8)!)
}

/// Opens the app, or switches to it. With arguments, starts it in the background.
func open(_ url: URL, arguments: [String]? = nil) {
  let configuration = NSWorkspace.OpenConfiguration()
  if let arguments {
    configuration.arguments = arguments
    // Arguments only reach an app that is not running yet, so a key that is pressed
    // while the last one is still at work starts a second one
    configuration.createsNewApplicationInstance = true
    // The app in use stays the one in front: the window app looks at it
    configuration.activates = false
  }
  NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
    if let error { log("could not open \(url.path): \(error.localizedDescription)") }
  }
}

func run(_ action: Action) {
  // Installed next to this app
  let windows = Bundle.main.bundleURL.deletingLastPathComponent()
    .appendingPathComponent("Shortstack.app")
  switch action {
  case .cascade: open(windows, arguments: [])
  case .fill: open(windows, arguments: ["fill"])
  case .display(let side): open(windows, arguments: ["display", side])
  case .window(let number): open(windows, arguments: [String(number)])
  case .menu: break
  case .app(let app):
    let url =
      app.contains("/")
      ? URL(fileURLWithPath: NSString(string: app).expandingTildeInPath)
      : NSWorkspace.shared.urlForApplication(withBundleIdentifier: app)
    if let url { open(url) } else { log("not installed: \(app)") }
  }
}

// "--check FILE" reads that file, reports its mistakes and quits: the install
// script uses it to refuse a file with mistakes
let arguments = CommandLine.arguments
let check = arguments.firstIndex(of: "--check")
let file =
  check.flatMap { arguments.indices.contains($0 + 1) ? arguments[$0 + 1] : nil }
  ?? NSString(string: "~/.config/shortstack/shortcuts").expandingTildeInPath
guard let text = try? String(contentsOfFile: file, encoding: .utf8) else {
  log("cannot read \(file)")
  // Without a mistake to report, macOS would start the app again and again
  exit(check != nil ? 1 : 0)
}
let (shortcuts, problems) = parse(text)
problems.forEach(log)

if check != nil {
  exit(problems.isEmpty ? 0 : 1)
}

NSApplication.shared.setActivationPolicy(.accessory)

var pressed = EventTypeSpec(
  eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
InstallEventHandler(
  GetApplicationEventTarget(),
  { _, event, _ in
    var id = EventHotKeyID()
    GetEventParameter(
      event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
      MemoryLayout<EventHotKeyID>.size, nil, &id)
    if shortcuts.indices.contains(Int(id.id)) { run(shortcuts[Int(id.id)].action) }
    return noErr
  }, 1, &pressed, nil, nil)

for (index, shortcut) in shortcuts.enumerated() {
  var reference: EventHotKeyRef?
  // "SHST", to tell these keys from those of other apps
  let id = EventHotKeyID(signature: 0x5348_5354, id: UInt32(index))
  let status = RegisterEventHotKey(
    UInt32(shortcut.keyCode), UInt32(shortcut.modifiers), id, GetApplicationEventTarget(), 0,
    &reference)
  if status != noErr { log("could not register the keys (\(status)): \(shortcut.line)") }
}

NSApplication.shared.run()
