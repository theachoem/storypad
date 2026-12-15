import Flutter
import UIKit

/// Where iOS draws the status bar, so Flutter can line things up with it. On iPhone Duo the status bar is a block at
/// the top of a side rail, and its icons aren't centered in the side inset iOS reports (Flutter only sees the inset),
/// so the FAB reads the block's frame to sit on the icons' line. See `lib/widgets/sp_status_bar_frame.dart`.
class StatusBarFrameService {
  /// Routes a `default_platform_channel` call to this service if it's one of
  /// ours, returning whether it was handled — see `AppDelegate.swift`.
  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) -> Bool {
    switch call.method {
    case "StatusBarFrameService.fetch":
      result(fetch())
      return true
    default:
      return false
    }
  }

  /// The status bar's frame and its scene's size, in points; nil when there's no scene or the status bar is hidden.
  private static func fetch() -> [String: Double]? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    guard
      let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
      let frame = scene.statusBarManager?.statusBarFrame,
      !frame.isEmpty
    else { return nil }

    let bounds = scene.coordinateSpace.bounds
    return [
      "left": Double(frame.minX),
      "top": Double(frame.minY),
      "width": Double(frame.width),
      "height": Double(frame.height),
      "sceneWidth": Double(bounds.width),
      "sceneHeight": Double(bounds.height),
    ]
  }
}
