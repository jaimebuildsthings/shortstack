// Draws the icon of the apps: a short stack of cascaded windows.
//
// Run "swift assets/icon.swift" after changing it. It writes Shortstack.icns
// next to this file, which is kept in the repository so that the install script
// does not have to draw, and icon.png for the README.

import AppKit

/// A colour from 0xRRGGBB
func colour(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
  CGColor(
    red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
    blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Draws the icon on a canvas of 1024 points, with the origin at the top left
func draw(_ context: CGContext) {
  let space = CGColorSpace(name: CGColorSpace.sRGB)!

  // The plate has the size and the corners of the icons of macOS, which leave a
  // margin for the shadow
  let plate = CGPath(
    roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
    cornerWidth: 186, cornerHeight: 186, transform: nil)
  context.saveGState()
  context.setShadow(offset: CGSize(width: 0, height: -12), blur: 24, color: colour(0x000000, 0.3))
  context.addPath(plate)
  context.setFillColor(colour(0xF58A2A))
  context.fillPath()
  context.restoreGState()

  context.saveGState()
  context.addPath(plate)
  context.clip()
  let gradient = CGGradient(
    colorsSpace: space, colors: [colour(0xFFC55A), colour(0xEE6A1F)] as CFArray,
    locations: [0, 1])!
  context.drawLinearGradient(
    gradient, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])
  context.restoreGState()

  // Three windows, from the back to the front
  let fills = [0xFFD596, 0xFFE8C2, 0xFFFAF0]
  for (index, fill) in fills.enumerated() {
    let frame = CGRect(
      x: 222 + 70 * CGFloat(index), y: 270 + 72 * CGFloat(index), width: 440, height: 340)
    let window = CGPath(roundedRect: frame, cornerWidth: 48, cornerHeight: 48, transform: nil)

    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -14), blur: 30, color: colour(0x7A2E00, 0.35))
    context.addPath(window)
    context.setFillColor(colour(fill))
    context.fillPath()
    context.restoreGState()

    guard index == fills.count - 1 else { continue }
    // The title bar of the window in front, with its three buttons
    context.saveGState()
    context.addPath(window)
    context.clip()
    context.setFillColor(colour(0xFFE2B0))
    context.fill(CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: 84))
    context.setFillColor(colour(0xF0842C))
    for button in 0..<3 {
      context.fillEllipse(
        in: CGRect(
          x: frame.minX + 34 + 50 * CGFloat(button), y: frame.minY + 26, width: 32, height: 32))
    }
    context.restoreGState()
  }
}

/// The icon as a PNG of this many pixels on a side
func png(_ pixels: Int) -> Data {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
    bytesPerRow: 0, bitsPerPixel: 0)!
  let context = NSGraphicsContext(bitmapImageRep: bitmap)!.cgContext
  let scale = CGFloat(pixels) / 1024
  // Core Graphics has its origin at the bottom left
  context.translateBy(x: 0, y: CGFloat(pixels))
  context.scaleBy(x: scale, y: -scale)
  draw(context)
  return bitmap.representation(using: .png, properties: [:])!
}

// An icns file is a header and then the PNG of each size, each under its type
var icons = Data()
for (type, pixels) in [
  ("ic07", 128), ("ic08", 256), ("ic09", 512), ("ic10", 1024),
  ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512),
] {
  let image = png(pixels)
  icons.append(type.data(using: .ascii)!)
  withUnsafeBytes(of: UInt32(image.count + 8).bigEndian) { icons.append(contentsOf: $0) }
  icons.append(image)
}
var file = "icns".data(using: .ascii)!
withUnsafeBytes(of: UInt32(icons.count + 8).bigEndian) { file.append(contentsOf: $0) }
file.append(icons)
let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
try file.write(to: folder.appendingPathComponent("Shortstack.icns"))
// For the README, which cannot show an icns file
try png(256).write(to: folder.appendingPathComponent("icon.png"))
