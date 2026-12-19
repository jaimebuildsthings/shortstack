// Cascades the windows of every visible app, each on the display it is on, then quits.
// Started with a number, it brings that window of the cascade to the front instead.
// Started with "fill", it makes the window in use as large as its display allows, or
// puts it back where it was if it already is.
// Started with "display" and "left", "right", "up", "down" or "next", it moves the
// window in use to the display on that side, or to the next one.
// Built into ~/Applications/Shortstack.app by the install script, and started
// by Shortstack Daemon.app when a shortcut for "cascade" or "window N" is pressed.
//
// This is the only part of shortstack that needs permission to control other apps.
// What happened to each app is written to ~/Library/Logs/Shortstack.log.

import AppKit
import ApplicationServices

let offsetStep: CGFloat = 32
/// With many windows, start again at the top left rather than go below this size
let minSizeRatio: CGFloat = 0.65

var report = ["\(Date()) allowed: \(AXIsProcessTrusted())"]
/// Whether macOS kept an app from this one, for lack of permission
var refused = false

func attribute(_ element: AXUIElement, _ name: String) -> (AXError, CFTypeRef?) {
  var value: CFTypeRef?
  let error = AXUIElementCopyAttributeValue(element, name as CFString, &value)
  return (error, value)
}

func isTrue(_ element: AXUIElement, _ name: String) -> Bool {
  attribute(element, name).1 as? Bool ?? false
}

func setPosition(_ window: AXUIElement, _ point: CGPoint) -> AXError {
  var point = point
  return AXUIElementSetAttributeValue(
    window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &point)!)
}

func setSize(_ window: AXUIElement, _ size: CGSize) -> AXError {
  var size = size
  return AXUIElementSetAttributeValue(
    window, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &size)!)
}

/// Moves and resizes a window. Returns whether it moved, and what happened, for the
/// log.
func place(_ window: AXUIElement, _ target: CGRect) -> (moved: Bool, note: String) {
  // An app fits a new size to the display around the place where the window still
  // is, and can then keep it too large for the new place. So: the size, the
  // position, and the size again.
  _ = setSize(window, target.size)
  let moved = setPosition(window, target.origin)
  let resized = setSize(window, target.size)
  var note = "move \(moved.rawValue), resize \(resized.rawValue)"
  if let now = frame(of: window), !near(now, target) {
    func text(_ rect: CGRect) -> String {
      "\(Int(rect.minX)),\(Int(rect.minY)) \(Int(rect.width))x\(Int(rect.height))"
    }
    note += ", is at \(text(now)), not \(text(target))"
  }
  return (moved == .success, note)
}

/// Apps with a window on screen, the one at the back first
func visibleApps() -> [NSRunningApplication] {
  let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
  let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
  var pids: [pid_t] = []
  for window in windows where window[kCGWindowLayer as String] as? Int == 0 {
    if let pid = window[kCGWindowOwnerPID as String] as? pid_t, !pids.contains(pid) {
      pids.append(pid)
    }
  }
  return pids.reversed()
    .compactMap { NSRunningApplication(processIdentifier: $0) }
    .filter { $0.activationPolicy == .regular }
}

/// Why a window should stay as it is, or nil if it can be cascaded
func skipReason(_ window: AXUIElement) -> String? {
  if isTrue(window, kAXMinimizedAttribute) { return "minimized" }
  if isTrue(window, "AXFullScreen") { return "full screen" }
  let subrole = attribute(window, kAXSubroleAttribute).1 as? String ?? "unknown"
  return subrole == kAXStandardWindowSubrole ? nil : subrole
}

/// The app's windows that can be cascaded, the one at the back first
func movableWindows(of app: NSRunningApplication, _ element: AXUIElement) -> [AXUIElement] {
  let name = app.localizedName ?? "pid \(app.processIdentifier)"
  let (error, value) = attribute(element, kAXWindowsAttribute)
  guard error == .success, let windows = value as? [AXUIElement] else {
    report.append("\(name): cannot list windows (\(error.rawValue))")
    if error == .apiDisabled { refused = true }
    return []
  }
  let reasons = windows.map(skipReason)
  report.append("\(name): " + reasons.map { $0.map { "skip (\($0))" } ?? "cascade" }
    .joined(separator: ", "))
  return zip(windows, reasons).filter { $0.1 == nil }.map { $0.0 }.reversed()
}

/// The part of each display that windows can use, the main display first
func displayAreas() -> [CGRect] {
  // AppKit measures up from the bottom of the main display, window positions
  // down from its top
  let screens = NSScreen.screens
  guard let main = screens.first else { return [] }
  return screens.map {
    let area = $0.visibleFrame
    return CGRect(
      x: area.minX, y: main.frame.height - area.maxY, width: area.width, height: area.height)
  }
}

func frame(of window: AXUIElement) -> CGRect? {
  var frame = CGRect.zero
  guard let position = attribute(window, kAXPositionAttribute).1,
    let size = attribute(window, kAXSizeAttribute).1,
    // An app can answer with something else than a position and a size
    CFGetTypeID(position) == AXValueGetTypeID(), CFGetTypeID(size) == AXValueGetTypeID(),
    AXValueGetValue(position as! AXValue, .cgPoint, &frame.origin),
    AXValueGetValue(size as! AXValue, .cgSize, &frame.size)
  else { return nil }
  return frame
}

/// The display that shows most of the window
func displayIndex(of window: AXUIElement, in areas: [CGRect]) -> Int {
  guard let frame = frame(of: window) else { return 0 }
  let shown = areas.map { area -> CGFloat in
    let part = area.intersection(frame)
    return part.isNull ? 0 : part.width * part.height
  }
  return shown.indices.max { shown[$0] < shown[$1] } ?? 0
}

func cascade() -> Int {
  let areas = displayAreas()
  guard !areas.isEmpty else { return 0 }

  // Find all windows first: their number on a display decides how large they can be
  var groups: [(app: AXUIElement, windows: [(window: AXUIElement, display: Int)])] = []
  var totals = areas.map { _ in 0 }
  for app in visibleApps() {
    let element = AXUIElementCreateApplication(app.processIdentifier)
    // Do not wait long for an app that hangs
    AXUIElementSetMessagingTimeout(element, 2)
    let windows = movableWindows(of: app, element).map {
      (window: $0, display: displayIndex(of: $0, in: areas))
    }
    for item in windows { totals[item.display] += 1 }
    if !windows.isEmpty { groups.append((element, windows)) }
  }

  let steps = zip(areas, totals).map { area, total in
    min(max(total - 1, 0), Int(min(area.width, area.height) * (1 - minSizeRatio) / offsetStep))
  }
  var placed = areas.map { _ in 0 }

  for group in groups {
    let front = AXUIElementSetAttributeValue(
      group.app, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
    if front != .success { report.append("bring to front: \(front.rawValue)") }
    usleep(50_000)

    for (window, display) in group.windows {
      let area = areas[display]
      let shift = CGFloat(placed[display] % (steps[display] + 1)) * offsetStep
      let inset = CGFloat(steps[display]) * offsetStep
      let (moved, note) = place(
        window,
        CGRect(
          x: area.minX + shift, y: area.minY + shift, width: area.width - inset,
          height: area.height - inset))
      let raised = AXUIElementPerformAction(window, kAXRaiseAction as CFString)
      report.append("display \(display + 1): \(note), raise \(raised.rawValue)")
      if moved { placed[display] += 1 }
    }
  }
  return placed.reduce(0, +)
}

/// The window that has the focus, in the app in use, and the process of that app
func focusedWindow() -> (pid: pid_t, window: AXUIElement)? {
  guard let app = NSWorkspace.shared.frontmostApplication, app != .current else { return nil }
  let element = AXUIElementCreateApplication(app.processIdentifier)
  AXUIElementSetMessagingTimeout(element, 2)
  let (error, window) = attribute(element, kAXFocusedWindowAttribute)
  if error == .apiDisabled { refused = true }
  guard let window, CFGetTypeID(window) == AXUIElementGetTypeID() else {
    report.append("\(app.localizedName ?? "app"): no window has the focus (\(error.rawValue))")
    return nil
  }
  return (app.processIdentifier, window as! AXUIElement)
}

/// The display in use: the one of the window that has the focus, or else the one
/// with the pointer
func currentDisplay(in areas: [CGRect]) -> Int {
  if let window = focusedWindow()?.window { return displayIndex(of: window, in: areas) }
  let pointer = NSEvent.mouseLocation
  return NSScreen.screens.firstIndex { $0.frame.contains(pointer) } ?? 0
}

/// Where a window was before it was filled, and where it is since
struct Filled: Codable {
  let before: CGRect
  let after: CGRect
}

/// The filled windows, by the number that macOS gives a window until it is closed
let filledFile = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
  .appendingPathComponent("shortstack/filled.json")

func near(_ a: CGRect, _ b: CGRect) -> Bool {
  abs(a.minX - b.minX) < 2 && abs(a.minY - b.minY) < 2 && abs(a.width - b.width) < 2
    && abs(a.height - b.height) < 2
}

func windowList(_ options: CGWindowListOption) -> [[String: Any]] {
  CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
}

/// The number of the frontmost window of the process that has this frame
func windowNumber(_ pid: pid_t, _ frame: CGRect) -> Int? {
  for window in windowList([.optionOnScreenOnly, .excludeDesktopElements])
  where window[kCGWindowOwnerPID as String] as? pid_t == pid {
    if let bounds = window[kCGWindowBounds as String] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: bounds), near(rect, frame)
    {
      return window[kCGWindowNumber as String] as? Int
    }
  }
  return nil
}

/// Makes the window that has the focus as large as its display allows. Puts it back
/// where it was if it is still as this left it the last time.
func fill() -> Bool {
  let areas = displayAreas()
  guard !areas.isEmpty, let (pid, window) = focusedWindow(), let before = frame(of: window)
  else { return false }

  // Forget the windows that are closed
  let open = Set(windowList(.optionAll).compactMap { $0[kCGWindowNumber as String] as? Int })
  var filled =
    (try? JSONDecoder().decode([Int: Filled].self, from: Data(contentsOf: filledFile))) ?? [:]
  filled = filled.filter { open.contains($0.key) }

  let number = windowNumber(pid, before)
  let target: CGRect
  if let number, let last = filled[number], near(before, last.after) {
    target = last.before
    filled[number] = nil
    report.append("fill: back to where window \(number) was")
  } else {
    target = areas[displayIndex(of: window, in: areas)]
    report.append("fill: window \(number.map(String.init) ?? "without a number")")
  }
  let (moved, note) = place(window, target)
  report.append(note)

  // An app can keep its window smaller than asked: remember what it became
  if let number, target != filled[number]?.before, let after = frame(of: window),
    !near(before, after)
  {
    filled[number] = Filled(before: before, after: after)
  }
  try? FileManager.default.createDirectory(
    at: filledFile.deletingLastPathComponent(), withIntermediateDirectories: true)
  try? JSONEncoder().encode(filled).write(to: filledFile, options: .atomic)
  return moved
}

/// The display on that side of this one. "next" is the one after it, and the first
/// one after the last.
func display(_ side: String, of index: Int, in areas: [CGRect]) -> Int? {
  let from = areas[index]
  // How far a display lies to that side, measured between the centers, and
  // whether it is next to this one or only further that way
  let distance: (CGRect) -> CGFloat
  let beside: (CGRect) -> Bool
  let half: CGFloat
  let sideways = side == "left" || side == "right"
  switch side {
  case "left": distance = { from.midX - $0.midX }
  case "right": distance = { $0.midX - from.midX }
  case "up": distance = { from.midY - $0.midY }
  case "down": distance = { $0.midY - from.midY }
  default: return areas.count > 1 ? (index + 1) % areas.count : nil
  }
  if sideways {
    beside = { min($0.maxY, from.maxY) - max($0.minY, from.minY) > 1 }
    half = from.width / 2
  } else {
    beside = { min($0.maxX, from.maxX) - max($0.minX, from.minX) > 1 }
    half = from.height / 2
  }
  let others = areas.indices.filter { $0 != index && distance(areas[$0]) > 1 }
  // A display that only touches a corner counts if it is clearly on that side
  var found = others.filter { beside(areas[$0]) }
  if found.isEmpty { found = others.filter { distance(areas[$0]) >= half } }
  return found.min { distance(areas[$0]) < distance(areas[$1]) }
}

/// Moves the window that has the focus to the display on that side, to the same
/// place there
func moveToDisplay(_ side: String) -> Bool {
  let areas = displayAreas()
  guard let window = focusedWindow()?.window, let frame = frame(of: window) else { return false }
  let index = displayIndex(of: window, in: areas)
  guard let target = display(side, of: index, in: areas) else {
    report.append("display \(side): there is none, from display \(index + 1) of \(areas.count)")
    return false
  }
  let from = areas[index]
  let to = areas[target]
  // Displays differ in size: keep the share of the display that the window takes
  let x = to.width / from.width
  let y = to.height / from.height
  let origin = CGPoint(
    x: to.minX + (frame.minX - from.minX) * x, y: to.minY + (frame.minY - from.minY) * y)
  let size = CGSize(width: min(frame.width * x, to.width), height: min(frame.height * y, to.height))
  let (moved, note) = place(window, CGRect(origin: origin, size: size))
  report.append("display \(side): from \(index + 1) to \(target + 1), \(note)")
  return moved
}

/// Puts the app in front. Returns how, for the log.
func activate(_ app: NSRunningApplication, _ element: AXUIElement) -> String {
  // Asked this way, macOS only brings the main window of the app forward. It may
  // ignore an app in the background that asks, so check that it happened.
  if app.activate(options: []) {
    for _ in 1...6 {
      RunLoop.current.run(until: Date().addingTimeInterval(0.05))
      if NSWorkspace.shared.frontmostApplication == app { return "front" }
    }
  }
  // This brings all windows of the app forward, on every display
  let front = AXUIElementSetAttributeValue(
    element, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
  return "front with all windows \(front.rawValue)"
}

/// Brings a window of the cascade on the display in use to the front. They are
/// counted from the one at the top left.
func raise(_ number: Int) -> Bool {
  let areas = displayAreas()
  let current = currentDisplay(in: areas)
  var stack:
    [(slot: Int, app: NSRunningApplication, element: AXUIElement, window: AXUIElement)] = []
  for app in visibleApps() {
    let element = AXUIElementCreateApplication(app.processIdentifier)
    AXUIElementSetMessagingTimeout(element, 2)
    for window in movableWindows(of: app, element) {
      guard let frame = frame(of: window) else { continue }
      guard displayIndex(of: window, in: areas) == current else { continue }
      let x = frame.minX - areas[current].minX
      let y = frame.minY - areas[current].minY
      let slot = Int((x / offsetStep).rounded())
      // Only windows that are still where the cascade put them
      guard slot >= 0, abs(x - CGFloat(slot) * offsetStep) < 4,
        abs(y - CGFloat(slot) * offsetStep) < 4
      else { continue }
      stack.append((slot, app, element, window))
    }
  }
  // With more windows than places, some share one: those keep their order
  stack = stack.enumerated().sorted { ($0.element.slot, $0.offset) < ($1.element.slot, $1.offset) }
    .map { $0.element }
  guard stack.indices.contains(number - 1) else {
    report.append("no window \(number): the cascade on display \(current + 1) has \(stack.count)")
    return false
  }
  let target = stack[number - 1]
  let raised = AXUIElementPerformAction(target.window, kAXRaiseAction as CFString)
  let main = AXUIElementSetAttributeValue(
    target.window, kAXMainAttribute as CFString, kCFBooleanTrue)
  let front = activate(target.app, target.element)
  report.append(
    "display \(current + 1), window \(number) of \(stack.count): raise \(raised.rawValue), "
      + "main \(main.rawValue), \(front)")
  return raised == .success
}

NSApplication.shared.setActivationPolicy(.accessory)

// With a number, brings that window of the cascade to the front
let number = CommandLine.arguments.dropFirst().compactMap { Int($0) }.first
let done: Bool
if CommandLine.arguments.contains("fill") {
  done = fill()
} else if let side = CommandLine.arguments.firstIndex(of: "display"),
  CommandLine.arguments.indices.contains(side + 1)
{
  done = moveToDisplay(CommandLine.arguments[side + 1])
} else if let number {
  done = raise(number)
} else {
  let placed = cascade()
  report.append("cascaded \(placed) windows")
  done = placed > 0
}
// Nothing to do is not worth an alert, missing permission is
var failed: String?
if !done {
  if refused || !AXIsProcessTrusted() {
    failed = "Shortstack is not allowed to move windows"
  } else {
    NSSound.beep()
  }
}

let log = FileManager.default.homeDirectoryForCurrentUser
  .appendingPathComponent("Library/Logs/Shortstack.log")
try? (report.joined(separator: "\n") + "\n").write(to: log, atomically: true, encoding: .utf8)

if let failed {
  if !AXIsProcessTrusted() {
    // Adds the app to the recently requested ones in System Settings, and on some
    // macOS versions shows a prompt. Only the user can give the permission.
    let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
    _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
  }
  let alert = NSAlert()
  alert.messageText = failed
  alert.informativeText = """
    Allow Shortstack in System Settings > Privacy & Security > System & App \
    Protection Override (Accessibility before macOS 27.3). If it is already listed \
    there, remove it and add it again: a rebuilt app needs a new permission.

    Details are in ~/Library/Logs/Shortstack.log.
    """
  alert.addButton(withTitle: "Open System Settings")
  alert.addButton(withTitle: "Cancel")
  // The app is started in the background
  alert.window.level = .floating
  NSApplication.shared.activate(ignoringOtherApps: true)
  if alert.runModal() == .alertFirstButtonReturn {
    // Despite its name, this is the link of the Override page from macOS 27.3 on
    let page = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
    NSWorkspace.shared.open(URL(string: page)!)
  }
}
