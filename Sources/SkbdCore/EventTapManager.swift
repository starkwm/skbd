import AppKit
import CoreGraphics

public final class EventTapManager: @unchecked Sendable {
  private var eventTap: CFMachPort?
  private var runLoopSource: CFRunLoopSource?

  private var configuration: Configuration
  private let frontmostApplication: () -> String?
  private let executeHotKey: (HotKey) -> Void

  public convenience init(configuration: Configuration) {
    self.init(
      configuration: configuration,
      frontmostApplication: { NSWorkspace.shared.frontmostApplication?.localizedName },
      executeHotKey: { $0.execute() }
    )
  }

  init(
    configuration: Configuration,
    frontmostApplication: @escaping () -> String? = {
      NSWorkspace.shared.frontmostApplication?.localizedName
    },
    executeHotKey: @escaping (HotKey) -> Void = { $0.execute() }
  ) {
    self.configuration = configuration
    self.frontmostApplication = frontmostApplication
    self.executeHotKey = executeHotKey
  }

  deinit {
    if let eventTap {
      CGEvent.tapEnable(tap: eventTap, enable: false)
      CFMachPortInvalidate(eventTap)
    }

    if let runLoopSource {
      CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
    }
  }

  public func begin() -> Bool {
    guard eventTap == nil, runLoopSource == nil else { return true }

    let callback: CGEventTapCallBack = { _, type, event, refcon in
      guard let refcon else { return Unmanaged.passUnretained(event) }

      let manager = Unmanaged<EventTapManager>.fromOpaque(refcon).takeUnretainedValue()
      let result = manager.process(event: event, type: type)

      guard let result else { return nil }

      return Unmanaged.passUnretained(result)
    }

    eventTap = CGEvent.tapCreate(
      tap: .cghidEventTap,
      place: .headInsertEventTap,
      options: .defaultTap,
      eventsOfInterest: (1 << CGEventType.keyDown.rawValue),
      callback: callback,
      userInfo: Unmanaged.passUnretained(self).toOpaque()
    )

    guard let eventTap else { return false }

    runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, eventTap, 0)

    CFRunLoopAddSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
    CGEvent.tapEnable(tap: eventTap, enable: true)

    return true
  }

  public func update(configuration: Configuration) {
    self.configuration = configuration
  }

  func process(event: CGEvent, type: CGEventType) -> CGEvent? {
    switch type {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
      guard let eventTap else { return event }

      let reason = type == .tapDisabledByTimeout ? "timeout" : "user input"
      fputs("event tap disabled by \(reason), re-enabling\n", stderr)
      fflush(stderr)

      CGEvent.tapEnable(tap: eventTap, enable: true)
    case .keyDown:
      let key = UInt32(event.getIntegerValueField(.keyboardEventKeycode))
      let modifierFlags = ModifierFlags.from(event.flags)

      guard
        let hotKey = configuration.hotKeys.first(where: {
          $0.matches(key: key, modifierFlags: modifierFlags)
        })
      else { return event }

      if isFrontmostApplicationBlocked() { return event }

      executeHotKey(hotKey)

      return hotKey.passthrough ? event : nil
    default:
      break
    }

    return event
  }

  // Looking up the frontmost application is a call to another process, so only make it for
  // key presses that match a shortcut and only when something is blocked.
  private func isFrontmostApplicationBlocked() -> Bool {
    guard !configuration.blockList.isEmpty else { return false }

    guard let processName = frontmostApplication() else {
      return false
    }

    return configuration.blockList.contains(processName)
  }
}
