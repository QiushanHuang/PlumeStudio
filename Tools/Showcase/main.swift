import AppKit
import ImageIO

// Render only the built-in artwork. This tool never reads the user's theme
// or the system cursor registry.
let folder = URL(fileURLWithPath: "docs/images")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let frames = [
  ("Iris", "鸢尾", 0xEDEBFF), ("Graphite", "石墨", 0xE3E6EE),
  ("Coral", "珊瑚", 0xFFE5DC), ("Mint", "薄荷", 0xD8F7ED), ("Snow", "初雪", 0xDCE7F9),
]
let roles = [0, 13, 1, 12, 5, 3, 20, 30, 42]
let W = 1200
let H = 156
let dest = CGImageDestinationCreateWithURL(
  folder.appendingPathComponent("presets.gif") as CFURL,
  "com.compuserve.gif" as CFString, frames.count, nil)!
CGImageDestinationSetProperties(
  dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
for (i, spec) in frames.enumerated() {
  let theme = Theme(base: Palette.sets[i])
  let c = CGContext(
    data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  c.setFillColor(NSColor(rgb: spec.2).cgColor)
  c.fill(CGRect(x: 0, y: 0, width: W, height: H))
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
  func printLabel(_ text: String, _ point: NSPoint, _ font: NSFont, _ rgb: Int) {
    NSString(string: text).draw(
      at: point, withAttributes: [.font: font, .foregroundColor: NSColor(rgb: rgb)])
  }
  printLabel(spec.0, NSPoint(x: 32, y: 80), .systemFont(ofSize: 29, weight: .bold), 0x22233C)
  printLabel(spec.1, NSPoint(x: 34, y: 43), .systemFont(ofSize: 22, weight: .medium), 0x48506D)
  c.setFillColor(NSColor(rgb: 0x20213B).withAlphaComponent(0.16).cgColor)
  c.fill(CGRect(x: 194, y: 30, width: 2, height: 96))
  for (j, number) in roles.enumerated() {
    let r = Role.find(number)
    let tile = theme.render(r, 156)
    let box = CGRect(x: 222 + j * 108, y: 39, width: 78, height: 78)
    c.interpolationQuality = .high
    c.draw(tile, in: box)
  }
  NSGraphicsContext.restoreGraphicsState()
  CGImageDestinationAddImage(
    dest, c.makeImage()!,
    [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1.9]] as CFDictionary)
}
guard CGImageDestinationFinalize(dest) else { throw Failure("Could not encode the preset gallery") }
