import Carbon
import Testing

@testable import SkbdCore

@Suite("ModifierFlags")
struct ModifierFlagsTests {
  private static let lookupCases: [(String, ModifierFlags?)] = [
    ("opt", .alt),
    ("lopt", .lalt),
    ("ropt", .ralt),
    ("meh", [.alt, .ctrl, .shift]),
    ("hyper", [.alt, .cmd, .ctrl, .shift]),
    ("unknown", nil),
  ]

  private static let eventFlagCases: [(CGEventFlags, ModifierFlags)] = [
    ([], []),
    (.maskShift, .shift),
    (.maskSecondaryFn, .fn),
    ([.maskAlternate, .maskCommand, .maskControl, .maskShift], [.alt, .cmd, .ctrl, .shift]),
    (CGEventFlags(rawValue: UInt64(NX_DEVICELALTKEYMASK)).union(.maskAlternate), .lalt),
    (CGEventFlags(rawValue: UInt64(NX_DEVICERALTKEYMASK)).union(.maskAlternate), .ralt),
    (CGEventFlags(rawValue: UInt64(NX_DEVICELCMDKEYMASK)).union(.maskCommand), .lcmd),
    (CGEventFlags(rawValue: UInt64(NX_DEVICERCMDKEYMASK)).union(.maskCommand), .rcmd),
    (CGEventFlags(rawValue: UInt64(NX_DEVICELCTLKEYMASK)).union(.maskControl), .lctrl),
    (CGEventFlags(rawValue: UInt64(NX_DEVICERCTLKEYMASK)).union(.maskControl), .rctrl),
    (CGEventFlags(rawValue: UInt64(NX_DEVICELSHIFTKEYMASK)).union(.maskShift), .lshift),
    (CGEventFlags(rawValue: UInt64(NX_DEVICERSHIFTKEYMASK)).union(.maskShift), .rshift),
    (
      CGEventFlags(
        rawValue: UInt64(NX_DEVICELALTKEYMASK | NX_DEVICERALTKEYMASK | NX_DEVICELCMDKEYMASK)
      ).union([.maskAlternate, .maskCommand]),
      [.lalt, .ralt, .lcmd]
    ),
  ]

  private static let matchingCases: [(ModifierFlags, ModifierFlags)] = [
    (.lalt, .lalt),
    (.ralt, .ralt),
    (.lcmd, .lcmd),
    (.rcmd, .rcmd),
    (.lctrl, .lctrl),
    (.rctrl, .rctrl),
    (.lshift, .lshift),
    (.rshift, .rshift),
    (.fn, .fn),
    (.alt, .lalt),
    (.alt, .ralt),
    (.alt, .alt),
    (.alt, [.lalt, .ralt]),
    (.cmd, .lcmd),
    (.cmd, .rcmd),
    (.cmd, .cmd),
    (.cmd, [.lcmd, .rcmd]),
    (.ctrl, .lctrl),
    (.ctrl, .rctrl),
    (.ctrl, .ctrl),
    (.ctrl, [.lctrl, .rctrl]),
    (.shift, .lshift),
    (.shift, .rshift),
    (.shift, .shift),
    (.shift, [.lshift, .rshift]),
    ([.lalt, .rcmd, .lctrl, .rshift], [.lalt, .rcmd, .lctrl, .rshift]),
    ([.alt, .cmd, .ctrl, .shift], [.lalt, .rcmd, .lctrl, .rshift]),
    ([.alt, .cmd, .ctrl, .shift], [.ralt, .lcmd, .rctrl, .lshift]),
  ]

  private static let mismatchedCases: [(ModifierFlags, ModifierFlags)] = [
    (.lalt, .ralt),
    (.lcmd, .cmd),
    (.lalt, [.lalt, .ralt]),
    ([.lalt, .ralt], .lalt),
    (.cmd, [.cmd, .shift]),
    ([.cmd, .fn], .cmd),
    (.cmd, [.cmd, .fn]),
    ([], .cmd),
    (.cmd, []),
  ]

  @Test("get(_:) resolves aliases, composite modifiers, and unknown names", arguments: lookupCases)
  func lookup(name: String, expected: ModifierFlags?) {
    #expect(ModifierFlags.get(name) == expected)
  }

  @Test(
    "from(_:) maps CGEventFlags including left and right device masks",
    arguments: eventFlagCases
  )
  func fromEventFlags(eventFlags: CGEventFlags, expected: ModifierFlags) {
    #expect(ModifierFlags.from(eventFlags) == expected)
  }

  @Test(
    "matches(_:_:) accepts matching side-specific, generic, and combined modifiers",
    arguments: matchingCases
  )
  func matchingModifiers(binding: ModifierFlags, event: ModifierFlags) {
    #expect(ModifierFlags.matches(binding, event))
  }

  @Test("matches(_:_:) rejects different modifiers", arguments: mismatchedCases)
  func mismatchedModifiers(binding: ModifierFlags, event: ModifierFlags) {
    #expect(!ModifierFlags.matches(binding, event))
  }
}
