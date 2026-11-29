import XCTest
@testable import Insomnia

/// Fork: an off click during the start's 5 s read-back skips the rest of the
/// wait, so the end runs at once. Fake sudo and pmset scripts; nothing real.
final class ForkInstantOffTests: XCTestCase {
    func testAnAbandonedStartSkipsTheReadBackWait() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("insomnia-fork-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let calls = dir.appendingPathComponent("calls").path
        func script(_ name: String) throws -> String {
            let url = dir.appendingPathComponent(name)
            try TestScripts.write("#!/bin/sh\nprintf '\(name) %s\\n' \"$*\" >> '\(calls)'\n", to: url)
            return url.path
        }
        let sleepGuard = PmsetSleepGuard(
            sudo: try script("sudo"), pmset: try script("pmset"), timeout: 5, stopGrace: 1,
            settleWait: { _ in try await Task.sleep(for: .seconds(30)) }
        )
        let lock = RecoveryLock(url: dir.appendingPathComponent(".recovery.lock"))
        let handle = try XCTUnwrap(try lock.tryAcquire())
        defer { handle.release() }
        let began = Date()
        try await RecoveryLock.$held.withValue(handle) {
            try await sleepGuard.setSleepDisabled(true, abandoned: { true })
        }
        XCTAssertLessThan(Date().timeIntervalSince(began), 2)
        let lines = try String(contentsOfFile: calls, encoding: .utf8).split(separator: "\n")
        XCTAssertEqual(lines.count, 1, "the disable ran, the read-back did not")
        XCTAssertTrue(lines[0].hasPrefix("sudo -n"))
    }
}
