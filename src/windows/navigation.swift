// What the buttons of a mouse can do in other apps: go back or forward, and press keys.
// How to send the swipe comes from LinearMouse, https://linearmouse.app (MIT License, Copyright (c) 2021-2026 LinearMouse).

import AppKit
import Carbon.HIToolbox

/// Sends the swipe that a trackpad sends to go back or forward
func swipe(back: Bool) {
  // macOS does not document these numbers. They are those of WebKit's
  // CoreGraphicsTestSPI.h and of IOHIDEventTypes.h.
  let type = CGEventField(rawValue: 110)!
  let direction = CGEventField(rawValue: 115)!
  let phase = CGEventField(rawValue: 132)!
  let navigationSwipe: Int64 = 16
  let (began, ended): (Int64, Int64) = (1, 4)
  let (left, right): (Int64, Int64) = (4, 8)
  for step in [began, ended] {
    guard let event = CGEvent(source: nil) else { return }
    event.type = CGEventType(rawValue: UInt32(NSEvent.EventType.gesture.rawValue))!
    event.setIntegerValueField(type, value: navigationSwipe)
    event.setIntegerValueField(phase, value: step)
    if step == began { event.setIntegerValueField(direction, value: back ? left : right) }
    event.post(tap: .cgSessionEventTap)
  }
}

/// The modifiers of a shortcut, as an event has them
func eventFlags(_ modifiers: Int) -> CGEventFlags {
  let flags: [(Int, CGEventFlags)] = [
    (controlKey, .maskControl), (optionKey, .maskAlternate), (cmdKey, .maskCommand),
    (shiftKey, .maskShift),
  ]
  return CGEventFlags(flags.filter { modifiers & $0.0 != 0 }.map { $0.1 })
}

/// Presses and releases the keys, in the app in use
func press(_ keyCode: CGKeyCode, _ modifiers: Int) {
  for down in [true, false] {
    let event = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: down)
    guard let event else { return }
    // macOS marks the arrow keys with these two. Not the other flags that are set: those
    // are the keys that the user still holds down.
    let ofTheKey = event.flags.intersection([.maskNumericPad, .maskSecondaryFn])
    event.flags = eventFlags(modifiers).union(ofTheKey)
    event.post(tap: .cgSessionEventTap)
  }
}
