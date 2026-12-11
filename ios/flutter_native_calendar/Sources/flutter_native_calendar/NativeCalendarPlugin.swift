import EventKit
import EventKitUI
import Flutter
import UIKit

public class NativeCalendarPlugin: NSObject, FlutterPlugin, NativeCalendarHostApi {
  private weak var registrar: FlutterPluginRegistrar?
  private let eventStore = EKEventStore()
  private var presenter: EditorPresenter?

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = NativeCalendarPlugin(registrar: registrar)
    NativeCalendarHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    NativeCalendarHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
  }

  // --------------------------------------------------------------------------------------------------------------------

  func getPlatformVersion() throws -> String {
    "iOS " + UIDevice.current.systemVersion
  }

  func openEditor(event: PlatformEvent, completion: @escaping (Result<PlatformEditorResult, Error>) -> Void) {
    onMain { [self] in
      do {
        try validate(event)
        // EventKitUI runs in the app's process before iOS 17 and crashes the app without this key.
        if #unavailable(iOS 17) {
          guard UsageKey.isPresent(UsageKey.legacy) else { throw UsageKey.missing(UsageKey.legacy) }
        }
        let presenter = self.presenter ?? EditorPresenter()
        self.presenter = presenter
        guard !presenter.isOpen else {
          throw calendarError(ErrorCode.editorAlreadyOpen, "An event editor is already open.")
        }
        guard let host = EditorPresenter.topViewController(from: registrar?.viewController) else {
          throw calendarError(ErrorCode.unknown, "No view controller to present the editor from.")
        }
        // Without full access the editor must not touch calendars; it saves to the one the person picks.
        var calendar: EKCalendar?
        if currentPermission() == .fullAccess, let identifier = event.iosCalendarIdentifier {
          calendar = try calendarOrThrow(identifier)
        }
        let editor = EKEventEditViewController()
        editor.eventStore = eventStore
        editor.event = makeEvent(event, store: eventStore, calendar: calendar)
        presenter.present(editor, from: host) { completion(.success($0)) }
      } catch {
        completion(.failure(calendarError(from: error)))
      }
    }
  }

  func insertEvent(event: PlatformEvent, completion: @escaping (Result<String, Error>) -> Void) {
    onMain { [self] in
      do {
        try validate(event)
        let status = currentPermission()
        guard status == .writeOnly || status == .fullAccess else { throw notAuthorized(status) }
        let calendar: EKCalendar
        if status == .fullAccess, let identifier = event.iosCalendarIdentifier {
          calendar = try calendarOrThrow(identifier)
        } else {
          // With write-only access this is a virtual calendar; EventKit saves to the person's default.
          guard let defaultCalendar = eventStore.defaultCalendarForNewEvents else {
            throw calendarError(ErrorCode.noWritableCalendar, "There is no default calendar for new events.")
          }
          calendar = defaultCalendar
        }
        let ekEvent = makeEvent(event, store: eventStore, calendar: calendar)
        try eventStore.save(ekEvent, span: .thisEvent, commit: true)
        completion(.success(ekEvent.eventIdentifier ?? ekEvent.calendarItemIdentifier))
      } catch {
        completion(.failure(calendarError(from: error)))
      }
    }
  }

  // --------------------------------------------------------------------------------------------------------------------

  func permissionStatus() throws -> PlatformPermission {
    currentPermission()
  }

  func requestPermission(access: PlatformAccess, completion: @escaping (Result<PlatformPermission, Error>) -> Void) {
    let key: String
    if #available(iOS 17, *) {
      key = access == .writeOnly ? UsageKey.writeOnly : UsageKey.fullAccess
    } else {
      key = UsageKey.legacy
    }
    // iOS terminates an app that asks for access without the matching usage description.
    guard UsageKey.isPresent(key) else {
      completion(.failure(UsageKey.missing(key)))
      return
    }
    let status = currentPermission()
    if status == .fullAccess || (access == .writeOnly && status == .writeOnly) {
      completion(.success(status))
      return
    }
    // EventKit calls back on an arbitrary queue.
    let done: (Bool, Error?) -> Void = { [weak self] granted, error in
      self?.onMain { [weak self] in
        guard let self = self else { return }
        let status = self.currentPermission()
        if let error = error, status == .notDetermined {
          completion(.failure(calendarError(from: error)))
          return
        }
        // Drops cached calendars from before the grant; skipped while an editor uses the store.
        if granted && !(self.presenter?.isOpen ?? false) {
          self.eventStore.reset()
        }
        completion(.success(status))
      }
    }
    if #available(iOS 17, *) {
      if access == .writeOnly {
        eventStore.requestWriteOnlyAccessToEvents(completion: done)
      } else {
        eventStore.requestFullAccessToEvents(completion: done)
      }
    } else {
      eventStore.requestAccess(to: .event, completion: done)
    }
  }

  // --------------------------------------------------------------------------------------------------------------------

  private func currentPermission() -> PlatformPermission {
    permission(from: EKEventStore.authorizationStatus(for: .event))
  }

  private func calendarOrThrow(_ identifier: String) throws -> EKCalendar {
    guard let calendar = eventStore.calendar(withIdentifier: identifier) else {
      throw calendarError(ErrorCode.invalidEvent, "No calendar with identifier \(identifier).", identifier)
    }
    return calendar
  }

  private func notAuthorized(_ status: PlatformPermission) -> CalendarPigeonError {
    let keys: [String]
    if #available(iOS 17, *) {
      keys = [UsageKey.writeOnly, UsageKey.fullAccess]
    } else {
      keys = [UsageKey.legacy]
    }
    if !keys.contains(where: { UsageKey.isPresent($0) }) {
      return UsageKey.missing(keys[0])
    }
    return calendarError(
      ErrorCode.permissionDenied,
      "Calendar access is \(status). Call requestPermission() first.")
  }

  private func onMain(_ body: @escaping @MainActor () -> Void) {
    if Thread.isMainThread {
      MainActor.assumeIsolated(body)
    } else {
      DispatchQueue.main.async { MainActor.assumeIsolated(body) }
    }
  }
}
