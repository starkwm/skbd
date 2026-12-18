import Foundation
import Testing

@testable import SkbdCore

@Suite("FileLock")
struct FileLockTests {
  @Test("A failed contender leaves the active lock intact")
  func contention() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: file) }

    let owner = FileLock(path: file.path)

    try owner.acquire()

    do {
      let contender = FileLock(path: file.path)

      #expect(throws: FileLockError.alreadyLocked) {
        try contender.acquire()
      }
    }

    let next = FileLock(path: file.path)

    #expect(throws: FileLockError.alreadyLocked) {
      try next.acquire()
    }

    owner.release()
    try next.acquire()

    let contender = FileLock(path: file.path)

    #expect(throws: FileLockError.alreadyLocked) {
      try contender.acquire()
    }
  }

  @Test("Acquiring twice keeps the same lock")
  func repeatedAcquire() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: file) }

    let lock = FileLock(path: file.path)

    try lock.acquire()
    try lock.acquire()
    lock.release()

    let next = FileLock(path: file.path)

    try next.acquire()
  }

  @Test("Deallocating a lock releases it for another contender")
  func releaseOnDeinit() throws {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: file) }

    do {
      let owner = FileLock(path: file.path)
      try owner.acquire()
    }

    let next = FileLock(path: file.path)

    try next.acquire()
  }

  @Test("Missing parent directory reports an open failure")
  func missingDirectory() {
    let path = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString)
      .appendingPathComponent("skbd.lock").path
    let lock = FileLock(path: path)

    #expect(throws: FileLockError.failed(reason: "failed to open lock file")) {
      try lock.acquire()
    }
  }
}
