import Foundation

struct HotKey {
  // Commands launch on a serial queue so the event tap callback returns without waiting on
  // process creation, and commands still start in the order their shortcuts were pressed.
  private static let launchQueue = DispatchQueue(
    label: "skbd.command-launcher",
    qos: .userInitiated
  )

  var modifierFlags: ModifierFlags = []
  var key: UInt32
  var command: String
  var passthrough = false

  func matches(key: UInt32, modifierFlags: ModifierFlags) -> Bool {
    self.key == key && ModifierFlags.matches(self.modifierFlags, modifierFlags)
  }

  func execute() {
    let command = command

    Self.launchQueue.async {
      Self.launch(command)
    }
  }

  private static func launch(_ command: String) {
    let shell =
      ProcessInfo.processInfo.environment["SHELL"].flatMap { $0.isEmpty ? nil : $0 } ?? "/bin/bash"

    let process = Process()
    process.executableURL = URL(fileURLWithPath: shell)
    process.arguments = ["-c", command]
    process.standardOutput = FileHandle.nullDevice
    process.standardError = FileHandle.nullDevice

    do {
      try process.run()
    } catch {
      fputs("error running command: \(error.localizedDescription)\n", stderr)
      fflush(stderr)
    }
  }
}
