import Darwin
import Foundation

// Replace the complete signed bundle without mutating files mapped by a live process.
// Keep the previous local build in the staging directory.
@main
struct Publish {
  static func main() throws {
    let stage = CommandLine.arguments[1]
    let destination = CommandLine.arguments[2]
    if FileManager.default.fileExists(atPath: destination) {
      guard renamex_np(stage, destination, UInt32(RENAME_SWAP)) == 0 else {
        throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
      }
      print("Prior build retained at", stage)
    } else {
      try FileManager.default.moveItem(atPath: stage, toPath: destination)
    }
  }
}
