public struct Configuration {
  var hotKeys: [HotKey]
  var blockList: [String]

  init(hotKeys: [HotKey] = [], blockList: [String] = []) {
    self.hotKeys = hotKeys
    self.blockList = blockList
  }
}
