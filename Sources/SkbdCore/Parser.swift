struct Parser {
  static func parse(_ buffer: String) throws(ParserError) -> Configuration {
    guard !buffer.unicodeScalars.contains("\0") else {
      throw .unexpectedNullCharacter
    }

    var parser = Parser(buffer: buffer)

    return try parser.parseConfiguration()
  }

  private let lexer: Lexer
  private var current: Token

  private init(buffer: String) {
    lexer = Lexer(with: buffer)
    current = lexer.getToken()
  }

  private mutating func parseConfiguration() throws(ParserError) -> Configuration {
    var configuration = Configuration()

    while true {
      switch current {
      case .endOfStream:
        return configuration
      case .directive(let name):
        advance()
        configuration.blockList = try parseBlocklist(directive: name)
      case .modifier, .key, .keyHex, .literal, .dash, .beginList, .endList:
        configuration.hotKeys.append(try parseHotKey())
      default:
        throw .expectedModifierOrKey
      }
    }
  }

  private mutating func parseHotKey() throws(ParserError) -> HotKey {
    var modifierFlags: ModifierFlags = []

    if case .modifier = current {
      modifierFlags = try parseModifiers()

      guard case .dash = current else {
        throw .expectedDashAfterModifier
      }

      advance()
    }

    let key: UInt32

    switch current {
    case .key(let name):
      advance()
      key = try keyCode(for: name)
    case .dash:
      advance()
      key = try keyCode(for: "-")
    case .beginList:
      advance()
      key = try keyCode(for: "[")
    case .endList:
      advance()
      key = try keyCode(for: "]")
    case .keyHex(let hex):
      advance()
      guard let code = UInt32(hex, radix: 16) else { throw .invalidKeyHex }
      key = code
    case .literal(let code, let implicitModifiers):
      advance()
      key = code
      modifierFlags.insert(implicitModifiers)
    default:
      throw .invalidKeyLiteral
    }

    let command: String
    let passthrough: Bool

    switch current {
    case .command(let text):
      advance()
      guard !text.isEmpty else { throw .invalidCommand }
      command = text
      passthrough = false
    case .arrow(let text):
      advance()
      guard !text.isEmpty else { throw .invalidCommand }
      command = text
      passthrough = true
    default:
      throw .expectedCommandAfterKey
    }

    return HotKey(
      modifierFlags: modifierFlags,
      key: key,
      command: command,
      passthrough: passthrough
    )
  }

  private mutating func parseBlocklist(directive: String) throws(ParserError) -> [String] {
    guard directive == ".blocklist" else { throw .invalidDirective }
    guard case .beginList = current else { throw .expectedLeftBracketAfterDirective }

    advance()

    var blockList: [String] = []

    while true {
      switch current {
      case .endList:
        advance()
        return blockList
      case .endOfStream:
        throw .expectedRightBracket
      case .string(let processName):
        advance()
        blockList.append(processName)
      default:
        throw .expectedStringLiteral
      }
    }
  }

  private mutating func parseModifiers() throws(ParserError) -> ModifierFlags {
    var flags: ModifierFlags = []

    while true {
      guard case .modifier(let modifier) = current else {
        throw .invalidModifierLiteral
      }

      advance()
      flags.insert(modifier)

      guard case .plus = current else {
        return flags
      }

      advance()
    }
  }

  private func keyCode(for key: String) throws(ParserError) -> UInt32 {
    guard let code = KeyCodes.keyCode(for: key) else {
      throw .invalidKey
    }

    return UInt32(code)
  }

  private mutating func advance() {
    current = lexer.getToken()
  }
}
