import AppKit
import ImageIO

// Render only built-in artwork with the same localized names as the editor.
let folder = URL(fileURLWithPath: "docs/images")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
let frames: [(Phrase, Int)] = [
  (.iris, 0xEDEBFF), (.graphite, 0xE3E6EE), (.coral, 0xFFE5DC), (.mint, 0xD8F7ED),
  (.snow, 0xDCE7F9),
]
let roles = [0, 13, 1, 12, 5, 3, 20, 30, 42]
let W = 1200
let H = 156
for language in AppLanguage.allCases {
  let file = language == .english ? "presets-en.gif" : "presets.gif"
  let dest = CGImageDestinationCreateWithURL(
    folder.appendingPathComponent(file) as CFURL,
    "com.compuserve.gif" as CFString, frames.count, nil)!
  CGImageDestinationSetProperties(
    dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
  for (i, spec) in frames.enumerated() {
    let theme = Theme(base: Palette.sets[i])
    let c = CGContext(
      data: nil, width: W, height: H, bitsPerComponent: 8, bytesPerRow: W * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(NSColor(rgb: spec.1).cgColor)
    c.fill(CGRect(x: 0, y: 0, width: W, height: H))
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
    let title = NSAttributedString(
      string: LocalText.string(spec.0, in: language),
      attributes: [
        .font: NSFont.systemFont(ofSize: 30, weight: .bold),
        .foregroundColor: NSColor(rgb: 0x22233C),
      ])
    title.draw(
      at: NSPoint(x: (194 - title.size().width) / 2, y: (CGFloat(H) - title.size().height) / 2))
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
  guard CGImageDestinationFinalize(dest) else {
    throw Failure("Could not encode the preset gallery")
  }
}
