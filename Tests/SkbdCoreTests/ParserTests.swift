import Carbon
import Testing

@testable import SkbdCore

@Suite("Parser")
struct ParserTests {
  @Test("Empty and comment-only input produces an empty configuration")
  func emptyAndComments() throws {
    let empty = try Parser.parse("")
    #expect(empty.hotKeys.isEmpty)
    #expect(empty.blockList.isEmpty)

    let comments = try Parser.parse(
      String(repeating: "# comment\n", count: 10_000) + "a: echo hello"
    )
    #expect(comments.hotKeys.count == 1)
    #expect(comments.hotKeys[0].key == kVK_ANSI_A)
    #expect(comments.hotKeys[0].command == "echo hello")
  }

  @Test("Keys without modifiers")
  func parseKey() throws {
    let input = """
      space: echo "space"
      a: echo "a"
      0x31: echo "space hex"
      -: echo "minus"
      [: echo "left bracket"
      ]: echo "right bracket"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 6)
    #expect(configuration.blockList.isEmpty)

    let expected: [(Int, String)] = [
      (kVK_Space, "echo \"space\""),
      (kVK_ANSI_A, "echo \"a\""),
      (0x31, "echo \"space hex\""),
      (kVK_ANSI_Minus, "echo \"minus\""),
      (kVK_ANSI_LeftBracket, "echo \"left bracket\""),
      (kVK_ANSI_RightBracket, "echo \"right bracket\""),
    ]

    for (hotKey, (expectedKey, expectedCommand)) in zip(configuration.hotKeys, expected) {
      #expect(hotKey.key == expectedKey)
      #expect(hotKey.modifierFlags == [])
      #expect(hotKey.command == expectedCommand)
    }
  }

  @Test("Single modifier bindings")
  func parseSingleModifier() throws {
    let input = """
      lctrl - space: echo "space"
      rcmd - a: echo "a"
      alt - 0x31: echo "space hex"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 3)
    #expect(configuration.blockList.isEmpty)

    #expect(configuration.hotKeys[0].key == kVK_Space)
    #expect(configuration.hotKeys[0].modifierFlags == .lctrl)
    #expect(configuration.hotKeys[0].command == "echo \"space\"")

    #expect(configuration.hotKeys[1].key == kVK_ANSI_A)
    #expect(configuration.hotKeys[1].modifierFlags == .rcmd)
    #expect(configuration.hotKeys[1].command == "echo \"a\"")

    #expect(configuration.hotKeys[2].key == kVK_Space)
    #expect(configuration.hotKeys[2].modifierFlags == .alt)
    #expect(configuration.hotKeys[2].command == "echo \"space hex\"")
  }

  @Test("Comma and period keys")
  func parseCommaAndPeriodKeys() throws {
    let input = """
      cmd - ,: echo "comma"
      cmd - .: echo "period"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 2)

    #expect(configuration.hotKeys[0].key == kVK_ANSI_Comma)
    #expect(configuration.hotKeys[0].modifierFlags == .cmd)
    #expect(configuration.hotKeys[0].command == "echo \"comma\"")

    #expect(configuration.hotKeys[1].key == kVK_ANSI_Period)
    #expect(configuration.hotKeys[1].modifierFlags == .cmd)
    #expect(configuration.hotKeys[1].command == "echo \"period\"")
  }

  @Test("Symbol keys")
  func parseSymbolKeys() throws {
    let input = """
      cmd - `: echo "backtick"
      cmd - -: echo "minus"
      cmd - =: echo "equal"
      cmd - [: echo "left bracket"
      cmd - ]: echo "right bracket"
      cmd - ': echo "quote"
      cmd - ;: echo "semicolon"
      cmd - \\: echo "backslash"
      cmd - /: echo "slash"
      """

    let configuration = try Parser.parse(input)

    let expectedKeys = [
      kVK_ANSI_Grave,
      kVK_ANSI_Minus,
      kVK_ANSI_Equal,
      kVK_ANSI_LeftBracket,
      kVK_ANSI_RightBracket,
      kVK_ANSI_Quote,
      kVK_ANSI_Semicolon,
      kVK_ANSI_Backslash,
      kVK_ANSI_Slash,
    ]

    #expect(configuration.hotKeys.count == expectedKeys.count)

    for (hotKey, expectedKey) in zip(configuration.hotKeys, expectedKeys) {
      #expect(hotKey.key == expectedKey)
      #expect(hotKey.modifierFlags == .cmd)
    }
  }

  @Test("Multiple and composite modifiers")
  func parseMultipleModifiers() throws {
    let input = """
      lctrl + lshift - space: echo "space"
      rcmd + lcmd + rshift - a: echo "a"
      fn + alt - 0x31: echo "space hex"
      meh - 5: echo "meh"
      hyper - b: echo "hyper"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 5)
    #expect(configuration.blockList.isEmpty)

    #expect(configuration.hotKeys[0].key == kVK_Space)
    #expect(configuration.hotKeys[0].modifierFlags == [.lctrl, .lshift])
    #expect(configuration.hotKeys[0].command == "echo \"space\"")

    #expect(configuration.hotKeys[1].key == kVK_ANSI_A)
    #expect(configuration.hotKeys[1].modifierFlags == [.rcmd, .lcmd, .rshift])
    #expect(configuration.hotKeys[1].command == "echo \"a\"")

    #expect(configuration.hotKeys[2].key == kVK_Space)
    #expect(configuration.hotKeys[2].modifierFlags == [.fn, .alt])
    #expect(configuration.hotKeys[2].command == "echo \"space hex\"")

    #expect(configuration.hotKeys[3].key == kVK_ANSI_5)
    #expect(configuration.hotKeys[3].modifierFlags == [.alt, .ctrl, .shift])
    #expect(configuration.hotKeys[3].command == "echo \"meh\"")

    #expect(configuration.hotKeys[4].key == kVK_ANSI_B)
    #expect(configuration.hotKeys[4].modifierFlags == [.alt, .cmd, .ctrl, .shift])
    #expect(configuration.hotKeys[4].command == "echo \"hyper\"")
  }

  @Test("Named keys with implicit fn modifier")
  func implicitFn() throws {
    let input = """
      lctrl - up: echo "lctrl + up"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 1)
    #expect(configuration.blockList.isEmpty)

    #expect(configuration.hotKeys[0].key == kVK_UpArrow)
    #expect(configuration.hotKeys[0].modifierFlags == [.lctrl, .fn])
    #expect(configuration.hotKeys[0].command == "echo \"lctrl + up\"")
  }

  @Test("Backslash-continued multiline command")
  func multilineCommand() throws {
    let input = """
      lctrl - up: echo \\
      "lctrl + up"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 1)
    #expect(configuration.blockList.isEmpty)

    #expect(configuration.hotKeys[0].key == kVK_UpArrow)
    #expect(configuration.hotKeys[0].modifierFlags == [.lctrl, .fn])
    #expect(
      configuration.hotKeys[0].command == """
        echo \\
        "lctrl + up"
        """
    )
  }

  @Test("Indented command on the following line")
  func commandOnFollowingLine() throws {
    let input = """
      cmd - a:

          echo \\
            "a"
      cmd - b ->
      \techo "b"
      .blocklist ["Finder"]
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 2)
    #expect(configuration.blockList == ["Finder"])

    #expect(configuration.hotKeys[0].key == kVK_ANSI_A)
    #expect(
      configuration.hotKeys[0].command == """
        echo \\
              "a"
        """
    )
    #expect(configuration.hotKeys[0].passthrough == false)

    #expect(configuration.hotKeys[1].key == kVK_ANSI_B)
    #expect(configuration.hotKeys[1].command == "echo \"b\"")
    #expect(configuration.hotKeys[1].passthrough == true)
  }

  @Test("Passthrough arrow")
  func passthrough() throws {
    let input = """
      lctrl - space-> echo "space passthrough"
      rcmd - a: echo "a consumed"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 2)
    #expect(configuration.blockList.isEmpty)

    #expect(configuration.hotKeys[0].key == kVK_Space)
    #expect(configuration.hotKeys[0].modifierFlags == .lctrl)
    #expect(configuration.hotKeys[0].command == "echo \"space passthrough\"")
    #expect(configuration.hotKeys[0].passthrough == true)

    #expect(configuration.hotKeys[1].key == kVK_ANSI_A)
    #expect(configuration.hotKeys[1].modifierFlags == .rcmd)
    #expect(configuration.hotKeys[1].command == "echo \"a consumed\"")
    #expect(configuration.hotKeys[1].passthrough == false)
  }

  @Test("Blocklist with hotkeys and last-directive-wins replacement")
  func parseBlocklist() throws {
    let input = """
      .blocklist [
        "Safari"
        "Terminal"
      ]
      lctrl - space: echo "space"
      .blocklist [
        "Finder"
      ]
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 1)
    #expect(configuration.blockList == ["Finder"])
    #expect(configuration.hotKeys[0].key == kVK_Space)
    #expect(configuration.hotKeys[0].modifierFlags == .lctrl)
    #expect(configuration.hotKeys[0].command == "echo \"space\"")
  }

  @Test("Option modifier aliases")
  func optionAliases() throws {
    let input = """
      opt - space: echo "opt space"
      lopt - a: echo "lopt a"
      ropt - 0x31: echo "ropt space hex"
      """

    let configuration = try Parser.parse(input)

    #expect(configuration.hotKeys.count == 3)
    #expect(configuration.blockList.isEmpty)

    #expect(configuration.hotKeys[0].key == kVK_Space)
    #expect(configuration.hotKeys[0].modifierFlags == .alt)
    #expect(configuration.hotKeys[0].command == "echo \"opt space\"")

    #expect(configuration.hotKeys[1].key == kVK_ANSI_A)
    #expect(configuration.hotKeys[1].modifierFlags == .lalt)
    #expect(configuration.hotKeys[1].command == "echo \"lopt a\"")

    #expect(configuration.hotKeys[2].key == kVK_Space)
    #expect(configuration.hotKeys[2].modifierFlags == .ralt)
    #expect(configuration.hotKeys[2].command == "echo \"ropt space hex\"")
  }

  @Test("Rejects a single letter absent from the active keyboard layout")
  func unmappedKey() throws {
    let letters = "abcdefghijklmnopqrstuvwxyzαβγδεζηθικλμνξοπρστυφχψω"
    let key = try #require(letters.first { KeyCodes.keyCode(for: String($0)) == nil })

    #expect(throws: ParserError.invalidKey) {
      try Parser.parse("\(key): echo unmapped")
    }
  }

  @Test(
    "Invalid configuration",
    arguments: [
      ("iterm: open -a iTerm2.app", ParserError.expectedModifierOrKey),
      ("ctrl a: echo hello", .expectedDashAfterModifier),
      ("ctrl + shift - a", .expectedCommandAfterKey),
      ("cmd - 0", .expectedCommandAfterKey),
      (".invalid []", .invalidDirective),
      (".blocklist [\"Terminal\"", .expectedRightBracket),
      (".blocklist [Terminal]", .expectedStringLiteral),
      (".blocklist Terminal", .expectedLeftBracketAfterDirective),
      ("ctrl +", .invalidModifierLiteral),
      ("ctrl + \"shift\" - space: echo hello", .invalidModifierLiteral),
      ("ctrl + invalidmod - space: echo hello", .invalidModifierLiteral),
      ("ctrl + shift - 0xGG: echo hello", .invalidKeyHex),
      ("ctrl + shift - foo: echo hello", .invalidKeyLiteral),
      ("cmd + rctrl - §: echo \"unknown\"", .invalidKeyLiteral),
      ("cmd + rctrl - f100: echo \"unknown\"", .invalidKeyLiteral),
      ("ctrl + shift - a:", .invalidCommand),
      ("cmd - a:\n.blocklist [\"Finder\"]", .invalidCommand),
      ("cmd - a:\ncmd - b: echo b", .invalidCommand),
      ("cmd - a ->\n\ncmd - b: echo b", .invalidCommand),
      ("a: echo a\n\u{0}b: echo b", .unexpectedNullCharacter),
      ("a: echo \u{0}a", .unexpectedNullCharacter),
    ]
  )
  func invalidInput(input: String, error: ParserError) {
    #expect(throws: error) {
      try Parser.parse(input)
    }
  }
}
