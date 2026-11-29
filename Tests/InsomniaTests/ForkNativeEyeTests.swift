import AppKit
import SwiftUI
import XCTest
@testable import Insomnia

/// Fork: in on/off mode the eye is a template image the menu bar can dim,
/// in an item as wide as a system icon.
final class ForkNativeEyeTests: XCTestCase {
    @MainActor
    func testOnOffModeIsAsWideAsASystemIcon() {
        _ = NSApplication.shared
        let harness = Harness()
        defer { harness.home.destroy() }
        let manager = harness.makeManager()
        manager.config.oneClickStart = true
        manager.config.clickEnds = true
        let root = StatusRootView(
            model: MenuBarModel(), manager: manager,
            onTapIcon: {}, onTapPill: { _ in }, onTapCountdown: {},
            onHoldEnd: {}, onWidthChange: { _ in }
        )
        XCTAssertEqual(StatusItemController.makeHostingView(root).fittingSize.width, 24, accuracy: 0.001)
    }

    @MainActor
    func testFramesAreTemplatesThatBlink() {
        let frames = NativeEyeView.frames
        XCTAssertEqual(frames.count, NativeEyeView.frameCount + 1)
        XCTAssertTrue(frames.allSatisfy(\.isTemplate))
        XCTAssertNotEqual(frames.first?.tiffRepresentation, frames.last?.tiffRepresentation)
    }
}
