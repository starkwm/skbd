final class Lexer {
  private let buffer: String
  private var position: String.Index
  private var current: Character

  private var atEnd: Bool { position >= buffer.endIndex }

  init(with buffer: String) {
    self.buffer = buffer
    position = self.buffer.startIndex
    current = self.buffer.isEmpty ? "\0" : self.buffer[position]
  }

  func getToken() -> Token {
    advanceWhile(\.isWhitespace)

    while current == "#" {
      advanceWhile { !$0.isNewline }
      advanceWhile(\.isWhitespace)
    }

    if atEnd {
      return .endOfStream
    }

    switch current {
    case ":":
      advance()
      return .command(readCommandAfterSeparator())
    case "+":
      advance()
      return .plus
    case "-":
      if peek() == ">" {
        advance(by: 2)
        return .arrow(readCommandAfterSeparator())
      }

      advance()
      return .dash
    case "[":
      advance()
      return .beginList
    case "]":
      advance()
      return .endList
    case "\"":
      return .string(readString())
    case ".":
      if peek().isLetter {
        return .directive(readWhile { $0 == "." || $0.isLetter || $0.isNumber })
      }

      return consumeSingleCharacter(as: Token.key)
    case ",", "`", "=", "'", ";", "\\", "/":
      return consumeSingleCharacter(as: Token.key)
    case _ where current.isNumber:
      if current == "0" && peek() == "x" {
        advance(by: 2)
        return .keyHex(readWhile(\.isHexDigit))
      }

      return consumeSingleCharacter(as: Token.key)
    case _ where current.isLetter:
      return token(for: readWhile { $0.isLetter || $0.isNumber })
    default:
      return consumeSingleCharacter(as: Token.unknown)
    }
  }

  private func advance(by n: Int = 1) {
    position = buffer.index(position, offsetBy: n, limitedBy: buffer.endIndex) ?? buffer.endIndex
    current = position < buffer.endIndex ? buffer[position] : "\0"
  }

  private func advanceWhile(_ predicate: (Character) -> Bool) {
    while !atEnd && predicate(current) {
      advance()
    }
  }

  private func readWhile(_ predicate: (Character) -> Bool) -> String {
    let start = position
    advanceWhile(predicate)

    return String(buffer[start..<position])
  }

  private func consumeSingleCharacter(as makeToken: (String) -> Token) -> Token {
    let text = String(current)
    advance()

    return makeToken(text)
  }

  private func peek() -> Character {
    let nextIndex = buffer.index(after: position)

    return nextIndex < buffer.endIndex ? buffer[nextIndex] : "\0"
  }

  private func readCommand() -> String {
    let start = position

    while !atEnd && !current.isNewline {
      if current == "\\" {
        advance()
      }

      advance()
    }

    return String(buffer[start..<position])
  }

  private func readCommandAfterSeparator() -> String {
    advanceWhile { $0.isWhitespace && !$0.isNewline }

    guard !atEnd && current.isNewline else {
      return readCommand()
    }

    var indented = false

    while !atEnd && current.isWhitespace {
      indented = !current.isNewline
      advance()
    }

    return indented ? readCommand() : ""
  }

  private func readString() -> String {
    advance()

    let result = readWhile { $0 != "\"" }

    if !atEnd {
      advance()
    }

    return result
  }

  private func token(for identifier: String) -> Token {
    if identifier.count == 1 {
      return .key(identifier)
    }

    if let modifier = ModifierFlags.get(identifier) {
      return .modifier(modifier)
    }

    if let (code, requiresFn) = KeyCodes.specialKeys[identifier] {
      return .literal(UInt32(code), requiresFn ? .fn : [])
    }

    return .unknown(identifier)
  }
}
