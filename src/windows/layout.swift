// Where windows go: the arithmetic of the cascade and of the displays, without any
// window or display in it. Positions are measured down from the top of the main display.

import CoreGraphics

let offsetStep: CGFloat = 32
/// With many windows, start again at the top left rather than go below this size
let minSizeRatio: CGFloat = 0.65

/// The same area measured down from the top of the main display. AppKit measures up
/// from its bottom.
func fromTop(_ area: CGRect, mainHeight: CGFloat) -> CGRect {
  CGRect(x: area.minX, y: mainHeight - area.maxY, width: area.width, height: area.height)
}

func near(_ a: CGRect, _ b: CGRect) -> Bool {
  abs(a.minX - b.minX) < 2 && abs(a.minY - b.minY) < 2 && abs(a.width - b.width) < 2
    && abs(a.height - b.height) < 2
}

/// The display that shows most of the frame
func displayIndex(of frame: CGRect, in areas: [CGRect]) -> Int {
  let shown = areas.map { area -> CGFloat in
    let part = area.intersection(frame)
    return part.isNull ? 0 : part.width * part.height
  }
  return shown.indices.max { shown[$0] < shown[$1] } ?? 0
}

/// How many steps down and to the right the cascade of this many windows takes
func cascadeSteps(in area: CGRect, windows: Int) -> Int {
  min(max(windows - 1, 0), Int(min(area.width, area.height) * (1 - minSizeRatio) / offsetStep))
}

/// Where the window goes that comes after this many others in the cascade
func cascadeFrame(_ placed: Int, steps: Int, in area: CGRect) -> CGRect {
  let shift = CGFloat(placed % (steps + 1)) * offsetStep
  let inset = CGFloat(steps) * offsetStep
  return CGRect(
    x: area.minX + shift, y: area.minY + shift, width: area.width - inset,
    height: area.height - inset)
}

/// The place in the cascade that a window has, or nil if it is no longer where the
/// cascade put it
func cascadeSlot(of frame: CGRect, in area: CGRect) -> Int? {
  let x = frame.minX - area.minX
  let y = frame.minY - area.minY
  let slot = Int((x / offsetStep).rounded())
  guard slot >= 0, abs(x - CGFloat(slot) * offsetStep) < 4,
    abs(y - CGFloat(slot) * offsetStep) < 4
  else { return nil }
  return slot
}

/// The same place on another display. Displays differ in size: this keeps the share
/// of the display that the window takes.
func translate(_ frame: CGRect, from: CGRect, to: CGRect) -> CGRect {
  let x = to.width / from.width
  let y = to.height / from.height
  return CGRect(
    x: to.minX + (frame.minX - from.minX) * x, y: to.minY + (frame.minY - from.minY) * y,
    width: min(frame.width * x, to.width), height: min(frame.height * y, to.height))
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
