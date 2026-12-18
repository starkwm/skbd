import CoreGraphics
import Testing

@testable import SkbdCore

@Suite("EventTapManager")
struct EventTapManagerTests {
  @Test("update(configuration:) replaces active hotkeys")
  func updateHotKeys() {
    let oldHotKey = HotKey(modifierFlags: [], key: 0, command: "old")
    let newHotKey = HotKey(modifierFlags: [], key: 1, command: "new")
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: Configuration(hotKeys: [oldHotKey]),
      frontmostApplication: { nil },
      executeHotKey: { executed.append($0.command) }
    )

    let oldEvent = makeKeyEvent(key: 0)
    let newEvent = makeKeyEvent(key: 1)

    manager.update(configuration: Configuration(hotKeys: [newHotKey]))

    #expect(manager.process(event: oldEvent, type: .keyDown) == oldEvent)
    #expect(manager.process(event: newEvent, type: .keyDown) == nil)
    #expect(executed == ["new"])
  }

  @Test("Non-keyDown events pass through untouched")
  func unhandledEvent() {
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: Configuration(),
      frontmostApplication: { nil },
      executeHotKey: { executed.append($0.command) }
    )

    let source = CGEventSource(stateID: .hidSystemState)
    let event = CGEvent(
      mouseEventSource: source,
      mouseType: .leftMouseDown,
      mouseCursorPosition: .zero,
      mouseButton: .left
    )!

    let result = manager.process(event: event, type: .leftMouseDown)

    #expect(result == event)
    #expect(executed.isEmpty)
  }

  @Test("Unmatched keyDown events pass through without executing")
  func unmatchedKey() {
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: Configuration(hotKeys: [HotKey(modifierFlags: .cmd, key: 0, command: "cmd")]),
      frontmostApplication: { nil },
      executeHotKey: { executed.append($0.command) }
    )

    let event = makeKeyEvent(key: 0)
    let result = manager.process(event: event, type: .keyDown)

    #expect(result == event)
    #expect(executed.isEmpty)
  }

  @Test("Consumed match executes the command and suppresses the event")
  func consumedKey() {
    let hotKey = HotKey(modifierFlags: .cmd, key: 0, command: "run")
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: Configuration(hotKeys: [hotKey]),
      frontmostApplication: { nil },
      executeHotKey: { executed.append($0.command) }
    )

    let event = makeKeyEvent(key: 0, flags: .maskCommand)
    let result = manager.process(event: event, type: .keyDown)

    #expect(result == nil)
    #expect(executed == ["run"])
  }

  @Test("Passthrough match executes the command and forwards the event")
  func passthroughKey() {
    let hotKey = HotKey(modifierFlags: [], key: 0, command: "run", passthrough: true)
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: Configuration(hotKeys: [hotKey]),
      frontmostApplication: { nil },
      executeHotKey: { executed.append($0.command) }
    )

    let event = makeKeyEvent(key: 0)
    let result = manager.process(event: event, type: .keyDown)

    #expect(result == event)
    #expect(executed == ["run"])
  }

  @Test("First matching binding wins")
  func firstMatchWins() {
    let first = HotKey(modifierFlags: .cmd, key: 0, command: "first", passthrough: true)
    let second = HotKey(modifierFlags: .cmd, key: 0, command: "second")
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: Configuration(hotKeys: [first, second]),
      frontmostApplication: { nil },
      executeHotKey: { executed.append($0.command) }
    )

    let event = makeKeyEvent(key: 0, flags: .maskCommand)
    let result = manager.process(event: event, type: .keyDown)

    #expect(result == event)
    #expect(executed == ["first"])
  }

  @Test("Blocklist suppresses execution only when a listed app is frontmost")
  func blocklist() {
    let hotKey = HotKey(modifierFlags: .cmd, key: 0, command: "run")
    let configuration = Configuration(hotKeys: [hotKey], blockList: ["Terminal"])
    var frontmost: String? = "Terminal"
    var executed: [String] = []
    let manager = EventTapManager(
      configuration: configuration,
      frontmostApplication: { frontmost },
      executeHotKey: { executed.append($0.command) }
    )

    let event = makeKeyEvent(key: 0, flags: .maskCommand)

    #expect(manager.process(event: event, type: .keyDown) == event)
    #expect(executed.isEmpty)

    frontmost = "Finder"

    #expect(manager.process(event: event, type: .keyDown) == nil)
    #expect(executed == ["run"])
  }

  private func makeKeyEvent(key: CGKeyCode, flags: CGEventFlags = []) -> CGEvent {
    let source = CGEventSource(stateID: .hidSystemState)
    let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true)!
    event.flags = flags

    return event
  }
}
