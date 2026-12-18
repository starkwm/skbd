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
    var modifierFlags: ModifierFlags = []

    if check(.modifier) {
      modifierFlags = try parseModifiers()
    }

    guard modifierFlags.isEmpty || match(.dash) else {
      throw ParserError.expectedDashAfterModifier
    }

    let key: UInt32

    if match(.key) {
      key = try parseKey()
    } else if match(.keyHex) {
      key = try parseKeyHex()
    } else if match(.literal) {
      let (literalKey, implicitModifiers) = try parseKeyLiteral()

      key = literalKey
      modifierFlags.insert(implicitModifiers)
    } else if match(.dash, .beginList, .endList) {
      key = try parseSyntaxKey()
    } else {
      throw ParserError.invalidKeyLiteral
    }

    let command: String
    let passthrough: Bool

    if match(.command) {
      command = try parseCommand()
      passthrough = false
    } else if match(.arrow) {
      command = try parseCommand()
      passthrough = true
    } else {
      throw ParserError.expectedCommandAfterKey
    }

    return HotKey(
      modifierFlags: modifierFlags,
      key: key,
      command: command,
      passthrough: passthrough
    )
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

  private func parseModifiers() throws(ParserError) -> ModifierFlags {
    var flags: ModifierFlags = []

    repeat {
      guard match(.modifier), let name = previous?.text, let modifier = ModifierFlags.get(name)
      else {
        throw ParserError.invalidModifierLiteral
      }

      flags.insert(modifier)
    } while match(.plus)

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
