class Parser {
  private let lexer: Lexer

  private var current: Token
  private var previous: Token?

  private var atEnd: Bool { current.type == .endOfStream }

  private let containsNullCharacter: Bool

  init(with buffer: String) {
    containsNullCharacter = buffer.unicodeScalars.contains("\0")
    lexer = Lexer(with: buffer)
    current = lexer.getToken()
  }

  func parse() throws(ParserError) -> Configuration {
    guard !containsNullCharacter else {
      throw ParserError.unexpectedNullCharacter
    }

    var configuration = Configuration()
    while !atEnd {
      if check(.directive) {
        configuration.blockList = try parseBlocklist()
      } else if check(.modifier, .key, .keyHex, .literal, .dash, .beginList, .endList) {
        configuration.hotKeys.append(try parseHotKey())
      } else {
        throw ParserError.expectedModifierOrKey
      }
    }
    return configuration
  }

  private func parseHotKey() throws(ParserError) -> HotKey {
    var hotKey = HotKey()

    if match(.modifier) {
      hotKey.modifierFlags = try parseModifier()
    }

    guard hotKey.modifierFlags.isEmpty || match(.dash) else {
      throw ParserError.expectedDashAfterModifier
    }

    if match(.key) {
      hotKey.key = try parseKey()
    } else if match(.keyHex) {
      hotKey.key = try parseKeyHex()
    } else if match(.literal) {
      let (key, modifierFlags) = try parseKeyLiteral()

      hotKey.key = key
      hotKey.modifierFlags.insert(modifierFlags)
    } else if match(.dash, .beginList, .endList) {
      hotKey.key = try parseSyntaxKey()
    } else {
      throw ParserError.invalidKeyLiteral
    }

    if match(.command) {
      hotKey.command = try parseCommand()
    } else if match(.arrow) {
      hotKey.command = try parseCommand()
      hotKey.passthrough = true
    } else {
      throw ParserError.expectedCommandAfterKey
    }

    return hotKey
  }

  private func parseBlocklist() throws(ParserError) -> [String] {
    advance()

    guard previous?.text == ".blocklist" else { throw ParserError.invalidDirective }

    guard match(.beginList) else { throw ParserError.expectedLeftBracketAfterDirective }

    var blockList: [String] = []

    while !check(.endList) && !atEnd {
      guard match(.string) else { throw ParserError.expectedStringLiteral }
      guard let processName = previous?.text else { throw ParserError.expectedStringLiteral }

      blockList.append(processName)
    }

    guard match(.endList) else { throw ParserError.expectedRightBracket }

    return blockList
  }

  private func parseModifier() throws(ParserError) -> ModifierFlags {
    guard let modifier = previous?.text else { throw ParserError.invalidModifierLiteral }
    guard let value = ModifierFlags.get(modifier) else { throw ParserError.invalidModifierLiteral }

    var flags = value

    if match(.plus) {
      advance()
      flags.insert(try parseModifier())
    }

    return flags
  }

  private func parseKey() throws(ParserError) -> UInt32 {
    guard let key = previous?.text else { throw ParserError.invalidKey }

    guard let keyCode = KeyCodes.keyCode(for: key) else {
      throw ParserError.invalidKey
    }

    return UInt32(keyCode)
  }

  private func parseKeyHex() throws(ParserError) -> UInt32 {
    guard let key = previous?.text else { throw ParserError.invalidKeyHex }
    guard let keyCode = UInt32(key, radix: 16) else { throw ParserError.invalidKeyHex }

    return keyCode
  }

  private func parseKeyLiteral() throws(ParserError) -> (UInt32, ModifierFlags) {
    guard let key = previous?.text else { throw ParserError.invalidKeyLiteral }

    guard let (code, requiresFn) = KeyCodes.specialKeys[key] else {
      throw ParserError.invalidKeyLiteral
    }

    return (UInt32(code), requiresFn ? .fn : [])
  }

  private func parseSyntaxKey() throws(ParserError) -> UInt32 {
    let key =
      switch previous?.type {
      case .dash: "-"
      case .beginList: "["
      case .endList: "]"
      default: throw ParserError.invalidKey
      }

    guard let keyCode = KeyCodes.keyCode(for: key) else {
      throw ParserError.invalidKey
    }

    return UInt32(keyCode)
  }

  private func parseCommand() throws(ParserError) -> String {
    guard let command = previous?.text, !command.isEmpty else {
      throw ParserError.invalidCommand
    }

    return command
  }

  private func advance() {
    previous = current
    current = lexer.getToken()
  }

  private func check(_ types: TokenType...) -> Bool {
    guard !atEnd else { return false }

    return types.contains(current.type)
  }

  private func match(_ types: TokenType...) -> Bool {
    guard !atEnd && types.contains(current.type) else { return false }

    advance()

    return true
  }
}
