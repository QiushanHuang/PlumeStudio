import AppKit

let url = URL(fileURLWithPath: "build/Plume.iconset")
try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
for n in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let size = n * scale
    let c = canvas(size)
    let factor = Double(size) / 1024
    c.scaleBy(x: factor, y: factor)
    c.addPath(
      CGPath(
        roundedRect: CGRect(x: 85, y: 85, width: 854, height: 854), cornerWidth: 196,
        cornerHeight: 196, transform: nil))
    c.saveGState()
    c.clip()
    let gradient = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
      colors: [
        NSColor(rgb: 0x9982FF).cgColor, NSColor(rgb: 0x5141E7).cgColor,
        NSColor(rgb: 0x30259B).cgColor,
      ] as CFArray, locations: [0, 0.56, 1])!
    c.drawLinearGradient(
      gradient, start: CGPoint(x: 210, y: 940), end: CGPoint(x: 815, y: 85),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.setStrokeColor(NSColor.white.withAlphaComponent(0.24).cgColor)
    c.setLineWidth(7)
    for n in [182.0, 300.0, 412.0] {
      c.strokeEllipse(in: CGRect(x: 512 - n, y: 512 - n, width: n * 2, height: n * 2))
    }
    c.restoreGState()
    let theme = Theme(base: Palette(ink: 0xffffff, edge: 0xffffff, accent: 0x5345EE, weight: 0.75))
    c.setShadow(
      offset: CGSize(width: 0, height: -Double(size) * 0.025), blur: Double(size) * 0.04,
      color: NSColor.black.withAlphaComponent(0.33).cgColor)
    c.draw(theme.render(Role.all[0], size), in: CGRect(x: 173, y: 131, width: 746, height: 746))
    c.setFillColor(NSColor(rgb: 0x74FFD7).cgColor)
    c.fillEllipse(in: CGRect(x: 603, y: 647, width: 127, height: 127))
    let file = "icon_\(n)x\(n)" + (scale == 2 ? "@2x" : "") + ".png"
    try NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
      .write(to: url.appendingPathComponent(file))
  }
}
