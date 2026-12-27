#if DEBUG
  import Flutter
  import ObjectiveC
  import UIKit

  /// Hands the plugin Apple Pencil gestures the way UIKit does, because a simulator has no Pencil.
  ///
  /// The gestures go to the delegate of the interaction that the plugin attached to the app's view. A test
  /// therefore covers everything but the hardware. Only `integration_test` uses this, and only debug builds have it.
  enum PencilGestureSimulator {
    static func register(with messenger: FlutterBinaryMessenger) {
      FlutterMethodChannel(
        name: "apple_pencil_double_tap_example/pencil_simulator", binaryMessenger: messenger
      ).setMethodCallHandler { call, result in
        guard #available(iOS 17.5, *) else {
          return result(FlutterError(code: "unsupported", message: "Needs iOS 17.5", details: nil))
        }
        let found = interactions()
        if call.method == "interactions" { return result(found.count) }
        guard let interaction = found.first, let delegate = interaction.delegate else {
          return result(FlutterError(code: "detached", message: "No Pencil interaction", details: nil))
        }
        let given = call.arguments as? [String: Any] ?? [:]
        let action = given["action"] as? Int ?? 0
        switch call.method {
        case "legacyTap":
          prefer(action, for: #selector(getter: UIPencilInteraction.preferredTapAction)) {
            delegate.pencilInteractionDidTap?(interaction)
          }
        case "tap":
          let tap = unsafeBitCast(FakeGesture(given), to: UIPencilInteraction.Tap.self)
          prefer(action, for: #selector(getter: UIPencilInteraction.preferredTapAction)) {
            delegate.pencilInteraction?(interaction, didReceiveTap: tap)
          }
        case "squeeze":
          let squeeze = unsafeBitCast(FakeGesture(given), to: UIPencilInteraction.Squeeze.self)
          prefer(action, for: #selector(getter: UIPencilInteraction.preferredSqueezeAction)) {
            delegate.pencilInteraction?(interaction, didReceiveSqueeze: squeeze)
          }
        default:
          return result(FlutterMethodNotImplemented)
        }
        result(nil)
      }
    }

    /// Every Pencil interaction in the app's windows.
    private static func interactions() -> [UIPencilInteraction] {
      func inside(_ view: UIView) -> [UIPencilInteraction] {
        view.interactions.compactMap { $0 as? UIPencilInteraction } + view.subviews.flatMap(inside)
      }
      return UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }.flatMap(\.windows).flatMap(inside)
    }

    /// Runs `body` as if the person had chosen this action in Settings.
    private static func prefer(_ action: Int, for getter: Selector, during body: () -> Void) {
      let method = class_getClassMethod(UIPencilInteraction.self, getter)!
      let chosen: @convention(block) (AnyObject) -> Int = { _ in action }
      let original = method_setImplementation(method, imp_implementationWithBlock(chosen))
      body()
      method_setImplementation(method, original)
    }
  }

  /// Answers the same messages as `UIPencilInteraction.Tap` and `.Squeeze`, which only UIKit can create.
  @available(iOS 17.5, *)
  private final class FakeGesture: NSObject {
    @objc let timestamp = ProcessInfo.processInfo.systemUptime
    @objc let phase: UInt
    @objc let hoverPose: FakeHoverPose?

    init(_ given: [String: Any]) {
      phase = given["phase"] as? UInt ?? 0
      hoverPose = (given["pose"] as? [Double]).map(FakeHoverPose.init)
    }
  }

  @available(iOS 17.5, *)
  private final class FakeHoverPose: NSObject {
    @objc let location: CGPoint
    @objc let zOffset: CGFloat

    init(_ pose: [Double]) {
      location = CGPoint(x: pose[0], y: pose[1])
      zOffset = pose[2]
    }
  }
#endif
