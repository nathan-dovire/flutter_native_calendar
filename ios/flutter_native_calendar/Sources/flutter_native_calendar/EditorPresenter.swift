import EventKit
import EventKitUI
import UIKit

/// Presents one EKEventEditViewController at a time and reports how it closed.
@MainActor
final class EditorPresenter: NSObject {
  private var completion: ((PlatformEditorResult) -> Void)?
  private weak var editor: EKEventEditViewController?
  private var watchdog: Timer?

  var isOpen: Bool { completion != nil }

  func present(
    _ editor: EKEventEditViewController,
    from host: UIViewController,
    completion: @escaping (PlatformEditorResult) -> Void
  ) {
    self.completion = completion
    self.editor = editor
    editor.editViewDelegate = self
    host.present(editor, animated: true) { [weak self] in
      self?.startWatchdog()
    }
  }

  /// A swipe-down dismissal may close the sheet without reaching the edit delegate. The editor's
  /// presentation delegate belongs to EventKitUI, so a timer notices the closed sheet instead.
  private func startWatchdog() {
    guard isOpen else { return }
    watchdog = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
      MainActor.assumeIsolated {
        guard let self = self else { return }
        if let editor = self.editor, editor.presentingViewController != nil || editor.isBeingPresented {
          return
        }
        self.finish(.canceled)
      }
    }
  }

  fileprivate func finish(_ result: PlatformEditorResult) {
    watchdog?.invalidate()
    watchdog = nil
    editor = nil
    let completion = self.completion
    self.completion = nil
    completion?(result)
  }

  // --------------------------------------------------------------------------------------------------------------------

  /// The view controller to present from: the registrar's Flutter view controller when it is in a
  /// window, else the key window of the foreground scene. Walks up to the topmost presented one.
  static func topViewController(from flutterViewController: UIViewController?) -> UIViewController? {
    var root = flutterViewController
    if root?.viewIfLoaded?.window == nil {
      root = foregroundKeyWindow()?.rootViewController ?? root
    }
    while let presented = root?.presentedViewController, !presented.isBeingDismissed {
      root = presented
    }
    return root
  }

  private static func foregroundKeyWindow() -> UIWindow? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let ordered =
      scenes.filter { $0.activationState == .foregroundActive }
      + scenes.filter { $0.activationState == .foregroundInactive }
    for scene in ordered {
      if let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first {
        return window
      }
    }
    return nil
  }
}

// ======================================================================================================================

extension EditorPresenter: EKEventEditViewDelegate {
  // EKEventEditViewDelegate carries no actor annotation, but EventKitUI calls it on the main thread.
  nonisolated func eventEditViewController(
    _ controller: EKEventEditViewController,
    didCompleteWith action: EKEventEditViewAction
  ) {
    MainActor.assumeIsolated {
      controller.dismiss(animated: true)
      switch action {
      case .saved: finish(.saved)
      case .canceled: finish(.canceled)
      case .deleted: finish(.deleted)
      @unknown default: finish(.unknown)
      }
    }
  }
}
