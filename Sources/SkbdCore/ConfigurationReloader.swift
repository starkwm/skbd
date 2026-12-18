import Dispatch
import Foundation

public final class ConfigurationReloader: Sendable {
  public static func load(from url: URL) throws(ConfigurationReloaderError) -> Configuration {
    let input: String

    do {
      input = try ConfigurationLoader.load(from: url)
    } catch {
      throw ConfigurationReloaderError.loadFailed(error)
    }

    do {
      return try Parser(with: input).parse()
    } catch {
      throw ConfigurationReloaderError.parseFailed(error)
    }
  }

  private let watcher: ConfigurationWatcher

  public convenience init(
    url: URL,
    onReload: @escaping @Sendable (Configuration) -> Void,
    onError: @escaping @Sendable (String) -> Void
  ) {
    self.init(
      url: url,
      debounceInterval: .milliseconds(200),
      onReload: onReload,
      onError: onError
    )
  }

  init(
    url: URL,
    debounceInterval: DispatchTimeInterval,
    onReload: @escaping @Sendable (Configuration) -> Void,
    onError: @escaping @Sendable (String) -> Void
  ) {
    watcher = ConfigurationWatcher(url: url, debounceInterval: debounceInterval) {
      do {
        onReload(try Self.load(from: url))
      } catch {
        onError("\(error)")
      }
    }
  }

  public func start() {
    watcher.start()
  }
}

public enum ConfigurationReloaderError: Error, CustomStringConvertible {
  case loadFailed(Error)
  case parseFailed(ParserError)

  public var description: String {
    switch self {
    case .loadFailed(let error):
      return "failed to load configuration: \(error.localizedDescription)"
    case .parseFailed(let error):
      return "error parsing the configuration file: \(error)"
    }
  }
}
