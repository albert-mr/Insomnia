import XCTest
@testable import Insomnia

/// Fork: only a session ended by a shutdown, restart or logout comes back, once.
final class ForkPowerOffResumeTests: XCTestCase {
    func testOnlyASystemQuitOfAnActiveSessionResumesOnce() throws {
        let name = "insomnia-fork-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        XCTAssertFalse(PowerOffResume.take(defaults: defaults))
        for (active, systemQuit) in [(true, false), (false, true), (false, false)] {
            PowerOffResume.note(active: active, systemQuit: systemQuit, defaults: defaults)
            XCTAssertFalse(PowerOffResume.take(defaults: defaults))
        }
        PowerOffResume.note(active: true, systemQuit: true, defaults: defaults)
        XCTAssertTrue(PowerOffResume.take(defaults: defaults))
        XCTAssertFalse(PowerOffResume.take(defaults: defaults))
    }
}
