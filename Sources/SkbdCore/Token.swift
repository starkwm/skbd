enum Token {
  case modifier(ModifierFlags)
  case key(String)
  case keyHex(String)
  case literal(UInt32, ModifierFlags)
  case command(String)
  case arrow(String)
  case plus
  case dash
  case directive(String)
  case beginList
  case endList
  case string(String)
  case unknown(String)
  case endOfStream
}
