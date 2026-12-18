import Darwin
import Foundation
import SkbdCore

private func writeError(_ message: String) {
  fputs("\(message)\n", stderr)
  fflush(stderr)
}

let arguments = Arguments.parseOrExit()

if arguments.version {
  print("skbd \(Version.current)")
  exit(EXIT_SUCCESS)
}

let lock = FileLock()

do {
  try lock.acquire()
} catch .alreadyLocked {
  writeError("skbd is already running")
  exit(EXIT_FAILURE)
} catch .failed(let reason) {
  writeError("failed to acquire lock: \(reason)")
  exit(EXIT_FAILURE)
}

do {
  let configuration = try ConfigurationReloader.load(from: arguments.config)
  let eventTap = EventTapManager(configuration: configuration)

  guard eventTap.begin() else {
    writeError("error starting the event tap: failed to create event tap")
    writeError(AccessibilityPermission.guidance())
    exit(EXIT_FAILURE)
  }

  let reloader = ConfigurationReloader(
    url: arguments.config,
    onReload: { configuration in
      eventTap.update(configuration: configuration)
    },
    onError: { message in
      writeError(message)
    }
  )

  reloader.start()

  let terminationSignalSources = [SIGINT, SIGTERM].map { signalNumber in
    signal(signalNumber, SIG_IGN)

    let source = DispatchSource.makeSignalSource(signal: signalNumber, queue: .main)
    source.setEventHandler {
      CFRunLoopStop(CFRunLoopGetMain())
    }
    source.resume()
    return source
  }

  withExtendedLifetime((terminationSignalSources, reloader)) {
    CFRunLoopRun()
  }
} catch {
  writeError(error.description)
  exit(EXIT_FAILURE)
}
