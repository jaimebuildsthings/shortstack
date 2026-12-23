// What the app under the pointer is, and what it does with the side buttons of a mouse.

import AppKit

/// The bundle identifier of the app whose window is under the pointer
func appUnderPointer() -> String? {
  guard let pointer = CGEvent(source: nil)?.location else { return nil }
  let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
  let windows = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
  // The window in front comes first
  for window in windows where window[kCGWindowLayer as String] as? Int == 0 {
    if let bounds = window[kCGWindowBounds as String] as? NSDictionary,
      let rect = CGRect(dictionaryRepresentation: bounds), rect.contains(pointer),
      let pid = window[kCGWindowOwnerPID as String] as? pid_t
    {
      return NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
    }
  }
  return nil
}

/// Whether the app ignores the side buttons and goes back on a swipe instead. Other
/// apps, such as Chrome, get the press of the button itself, and a swipe on top of it
/// would take them back twice.
/// The list comes from LinearMouse, https://linearmouse.app (MIT License, Copyright (c)
/// 2021-2026 LinearMouse).
func needsSwipe(_ bundleIdentifier: String) -> Bool {
  bundleIdentifier.hasPrefix("com.apple.")
    || bundleIdentifier.hasPrefix("com.binarynights.ForkLift")
    || ["org.mozilla.firefox", "com.operasoftware.Opera"].contains(bundleIdentifier)
}
