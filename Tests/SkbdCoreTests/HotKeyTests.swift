import Foundation
import Testing

@testable import SkbdCore

@Suite("HotKey")
struct HotKeyTests {
  @Test("Run the command in the configured shell")
  func execute() async throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: file) }

    let hotKey = HotKey(
      modifierFlags: .cmd,
      key: 0,
      command: "echo skbd > '\(file.path)'"
    )

    hotKey.execute()

    let deadline = ContinuousClock.now.advanced(by: .seconds(5))

    while (try? String(contentsOf: file, encoding: .utf8)) != "skbd\n"
      && ContinuousClock.now < deadline
    {
      try await Task.sleep(for: .milliseconds(10))
    }

    #expect(try String(contentsOf: file, encoding: .utf8) == "skbd\n")
  }

  @Test("Match keys and modifiers")
  func matches() {
    let binding = HotKey(modifierFlags: .cmd, key: 0, command: "true")

    #expect(binding.matches(key: 0, modifierFlags: .cmd))
    #expect(binding.matches(key: 0, modifierFlags: .lcmd))
    #expect(!binding.matches(key: 1, modifierFlags: .cmd))
    #expect(!binding.matches(key: 0, modifierFlags: .alt))
  }
}
