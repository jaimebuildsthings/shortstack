// Listens for the keyboard shortcuts in ~/.config/shortstack/shortcuts and runs the
// action of the one that is pressed. Runs in the background from login on.
// Built into ~/Applications/Shortstack Daemon.app by the install script.
//
// It needs no permission: macOS only tells it about the keys it registers, and about
// clicks. Moving windows, going back and pressing keys are left to Shortstack.app, which
// it starts when needed.
// Problems are written to ~/Library/Logs/Shortstack Daemon.log.

import AppKit
import Carbon.HIToolbox

func log(_ message: String) {
  FileHandle.standardError.write("\(Date()) \(message)\n".data(using: .utf8)!)
}

/// Opens the app, or switches to it
func open(
  _ url: URL, _ configuration: NSWorkspace.OpenConfiguration = .init(),
  failed: @escaping () -> Void = {}
) {
  NSWorkspace.shared.openApplication(at: url, configuration: configuration) { _, error in
    guard let error else { return }
    log("could not open \(url.path): \(error.localizedDescription)")
    DispatchQueue.main.async(execute: failed)
  }
}

let server = RequestServer()

/// Starts Shortstack.app, which then asks for this request
func ask(_ request: String...) {
  let id = server.add(request)
  let configuration = NSWorkspace.OpenConfiguration()
  // Each one handles one request, so a key that is pressed while the last one is
  // still at work starts a second one
  configuration.createsNewApplicationInstance = true
  // The app in use stays the one in front: the window app looks at it
  configuration.activates = false
  // Installed next to this app
  open(
    Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Shortstack.app"),
    configuration,
    // Or the next one to start would do this instead of what it was started for
    failed: { server.remove(id) })
}

/// Runs the action. For a mouse button, the app is the one under the pointer, if known.
func run(_ action: Action, byMouse: Bool = false, over app: String? = nil) {
  switch action {
  case .cascade: ask("cascade")
  case .fill: ask("fill")
  case .back: if let app, needsSwipe(app) { ask("back") }
  case .forward: if let app, needsSwipe(app) { ask("forward") }
  case .missionControl:
    open(URL(fileURLWithPath: "/System/Applications/Mission Control.app"))
  case .display(let side): ask("display", side)
  case .window(let number): ask("window", String(number))
  case .press(let keyCode, let modifiers):
    // The keys go to the app in use. With the pointer over another one, they would do
    // something there that was not asked for.
    let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    if byMouse, app == nil || app != front { return }
    ask("press", String(keyCode), String(modifiers))
  case .menu, .nothing: break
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
server.start()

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
  guard case .key(let keyCode) = shortcut.trigger else { continue }
  var reference: EventHotKeyRef?
  // "SHST", to tell these keys from those of other apps
  let id = EventHotKeyID(signature: 0x5348_5354, id: UInt32(index))
  let status = RegisterEventHotKey(
    UInt32(keyCode), UInt32(shortcut.modifiers), id, GetApplicationEventTarget(), 0,
    &reference)
  if status != noErr { log("could not register the keys (\(status)): \(shortcut.line)") }
}

/// The modifier keys of an event, as the shortcuts have them
func modifiers(of event: NSEvent) -> Int {
  let flags: [(NSEvent.ModifierFlags, Int)] = [
    (.control, controlKey), (.option, optionKey), (.command, cmdKey), (.shift, shiftKey),
  ]
  return flags.reduce(0) { event.modifierFlags.contains($1.0) ? $0 | $1.1 : $0 }
}

if shortcuts.contains(where: { if case .button = $0.trigger { true } else { false } }) {
  // Only listens: the app under the pointer gets the click as well
  let monitor = NSEvent.addGlobalMonitorForEvents(matching: .otherMouseDown) { event in
    let app = appUnderPointer()
    if let shortcut = shortcut(
      for: event.buttonNumber, modifiers(of: event), over: app, in: shortcuts)
    {
      run(shortcut.action, byMouse: true, over: app)
    }
  }
  if monitor == nil { log("could not listen for the mouse buttons") }
}

NSApplication.shared.run()
