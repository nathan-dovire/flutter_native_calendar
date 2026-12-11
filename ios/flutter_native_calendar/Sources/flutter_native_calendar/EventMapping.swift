import CoreLocation
import EventKit
import Foundation

// ======================================================================================================================

enum ErrorCode {
  static let permissionDenied = "permissionDenied"
  static let noWritableCalendar = "noWritableCalendar"
  static let invalidEvent = "invalidEvent"
  static let missingUsageDescription = "missingUsageDescription"
  static let editorAlreadyOpen = "editorAlreadyOpen"
  static let unknown = "unknown"
}

func calendarError(_ code: String, _ message: String, _ details: String? = nil) -> CalendarPigeonError {
  CalendarPigeonError(code: code, message: message, details: details)
}

enum UsageKey {
  static let legacy = "NSCalendarsUsageDescription"
  static let writeOnly = "NSCalendarsWriteOnlyAccessUsageDescription"
  static let fullAccess = "NSCalendarsFullAccessUsageDescription"

  static func isPresent(_ key: String, in bundle: Bundle = .main) -> Bool {
    guard let value = bundle.object(forInfoDictionaryKey: key) as? String else { return false }
    return !value.isEmpty
  }

  static func missing(_ key: String) -> CalendarPigeonError {
    calendarError(
      ErrorCode.missingUsageDescription,
      "Add \(key) to ios/Runner/Info.plist.",
      key)
  }
}

// ======================================================================================================================

/// `EKAuthorizationStatus` by raw value: `.fullAccess` and `.writeOnly` only exist in the iOS 17 SDK
/// enum, and the deprecated `.authorized` shares its raw value (3) with `.fullAccess`.
func permission(from status: EKAuthorizationStatus) -> PlatformPermission {
  switch status.rawValue {
  case 0: return .notDetermined
  case 1: return .restricted
  case 2: return .denied
  case 3: return .fullAccess
  case 4: return .writeOnly
  default: return .denied
  }
}

func date(_ millis: Int64) -> Date {
  Date(timeIntervalSince1970: TimeInterval(millis) / 1000)
}

func validate(_ event: PlatformEvent) throws {
  if event.isAllDay {
    if event.endMillis < event.startMillis {
      throw calendarError(ErrorCode.invalidEvent, "endDate is before startDate.")
    }
  } else if event.endMillis <= event.startMillis {
    throw calendarError(ErrorCode.invalidEvent, "endDate must be after startDate.")
  }
  if let zone = event.timeZone, TimeZone(identifier: zone) == nil {
    throw calendarError(ErrorCode.invalidEvent, "Unknown time zone: \(zone).", zone)
  }
  if event.reminderMinutes.contains(where: { $0 < 0 }) {
    throw calendarError(ErrorCode.invalidEvent, "Reminders must be zero or more minutes before the start.")
  }
  if let url = event.url, URL(string: url) == nil {
    throw calendarError(ErrorCode.invalidEvent, "Invalid url: \(url).", url)
  }
  if let rule = event.recurrence {
    if rule.interval < 1 {
      throw calendarError(ErrorCode.invalidEvent, "Recurrence interval must be 1 or more.")
    }
    if rule.count != nil && rule.untilMillis != nil {
      throw calendarError(ErrorCode.invalidEvent, "Recurrence takes either until or count, not both.")
    }
    if let count = rule.count, count < 1 {
      throw calendarError(ErrorCode.invalidEvent, "Recurrence count must be 1 or more.")
    }
  }
}

func locationText(_ location: PlatformLocation) -> String {
  [location.title, location.address, location.notes]
    .compactMap { $0 }
    .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    .joined(separator: "\n")
}

func recurrenceRule(_ rule: PlatformRecurrence) -> EKRecurrenceRule {
  let frequency: EKRecurrenceFrequency
  switch rule.frequency {
  case .daily: frequency = .daily
  case .weekly: frequency = .weekly
  case .monthly: frequency = .monthly
  case .yearly: frequency = .yearly
  }
  var end: EKRecurrenceEnd?
  if let count = rule.count {
    end = EKRecurrenceEnd(occurrenceCount: Int(count))
  } else if let until = rule.untilMillis {
    end = EKRecurrenceEnd(end: date(until))
  }
  return EKRecurrenceRule(recurrenceWith: frequency, interval: Int(rule.interval), end: end)
}

/// Builds an unsaved event. The calendar is set only when `calendar` is given: the editor picks
/// its own default, and an insert passes the calendar it is allowed to use.
func makeEvent(_ event: PlatformEvent, store: EKEventStore, calendar: EKCalendar?) -> EKEvent {
  let ekEvent = EKEvent(eventStore: store)
  ekEvent.title = event.title
  ekEvent.startDate = date(event.startMillis)
  ekEvent.endDate = date(event.endMillis)
  ekEvent.isAllDay = event.isAllDay
  // All-day events float; a time zone would shift them.
  if !event.isAllDay, let zone = event.timeZone {
    ekEvent.timeZone = TimeZone(identifier: zone)
  }
  ekEvent.notes = event.notes
  if let url = event.url {
    ekEvent.url = URL(string: url)
  }
  if let location = event.location {
    let text = locationText(location)
    if let latitude = location.latitude, let longitude = location.longitude {
      let structured = EKStructuredLocation(title: text)
      structured.geoLocation = CLLocation(latitude: latitude, longitude: longitude)
      if let radius = location.radius {
        structured.radius = radius
      }
      ekEvent.structuredLocation = structured
    } else {
      ekEvent.location = text
    }
  }
  if !event.reminderMinutes.isEmpty {
    ekEvent.alarms = event.reminderMinutes.map { EKAlarm(relativeOffset: -TimeInterval($0) * 60) }
  }
  if let rule = event.recurrence {
    ekEvent.recurrenceRules = [recurrenceRule(rule)]
  }
  if let availability = event.availability {
    switch availability {
    case .busy: ekEvent.availability = .busy
    case .free: ekEvent.availability = .free
    case .tentative: ekEvent.availability = .tentative
    case .unavailable: ekEvent.availability = .unavailable
    }
  }
  if let calendar = calendar {
    ekEvent.calendar = calendar
  }
  return ekEvent
}

func calendarError(from error: Error) -> CalendarPigeonError {
  if let pigeonError = error as? CalendarPigeonError {
    return pigeonError
  }
  let nsError = error as NSError
  guard nsError.domain == EKErrorDomain, let code = EKError.Code(rawValue: nsError.code) else {
    return calendarError(ErrorCode.unknown, nsError.localizedDescription)
  }
  switch code {
  case .eventStoreNotAuthorized:
    return calendarError(ErrorCode.permissionDenied, nsError.localizedDescription)
  case .noCalendar, .calendarReadOnly, .calendarDoesNotAllowEvents:
    return calendarError(ErrorCode.noWritableCalendar, nsError.localizedDescription)
  default:
    return calendarError(ErrorCode.invalidEvent, nsError.localizedDescription)
  }
}
