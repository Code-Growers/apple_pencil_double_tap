import Flutter
import UIKit
import XCTest

@testable import apple_pencil_double_tap

/// The gestures are tested in `integration_test`. These tests cover what Dart cannot see.
class RunnerTests: XCTestCase {
  func testUnknownMethodIsNotImplemented() {
    var answer: Any?
    let call = FlutterMethodCall(methodName: "unknown", arguments: nil)
    ApplePencilDoubleTapPlugin().handle(call) { answer = $0 }
    XCTAssertTrue(answer as AnyObject === FlutterMethodNotImplemented)
  }

  func testAttachingAgainAddsNoSecondInteraction() throws {
    let attached = expectation(
      for: NSPredicate { _, _ in ApplePencilDoubleTapPlugin.tryAttachPencilInteraction() }, evaluatedWith: nil)
    wait(for: [attached], timeout: 10)
    XCTAssertTrue(ApplePencilDoubleTapPlugin.tryAttachPencilInteraction())

    let view = try XCTUnwrap(ApplePencilDoubleTapPlugin.findRootViewController()?.view)
    XCTAssertEqual(view.interactions.filter { $0 is UIPencilInteraction }.count, 1)
  }
}
