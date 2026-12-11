import 'package:flutter/services.dart';

import 'native_calendar.dart' show NativeCalendar;

/// How the system event editor closed.
enum EditorResult {
  /// The person saved the event (iOS).
  saved,

  /// The person closed the editor without saving (iOS).
  canceled,

  /// The person deleted the event in the editor (iOS).
  deleted,

  /// The platform does not report the outcome. Android calendar apps never
  /// report back, so Android always returns this value.
  unknown,
}

/// The calendar access the app has.
enum CalendarPermission {
  /// The app has not asked yet.
  notDetermined,

  /// The person refused access, or Android will no longer show the prompt.
  denied,

  /// A policy (for example parental controls) blocks access (iOS).
  restricted,

  /// The app can add events but cannot read calendars (iOS 17+). On Android,
  /// `WRITE_CALENDAR` is granted without `READ_CALENDAR`.
  writeOnly,

  /// The app can read and write calendars.
  fullAccess;

  /// Whether [NativeCalendar.insertEvent] can add events with this access.
  bool get canWrite => this == writeOnly || this == fullAccess;
}

/// The access level to ask for in [NativeCalendar.requestPermission].
enum CalendarAccess {
  /// Enough to insert events. On iOS 17+ the person cannot pick the calendar
  /// in advance; the event goes to their default calendar.
  writeOnly,

  /// Read and write. Needed to choose a calendar by identifier on iOS.
  fullAccess,
}

/// Why a calendar call failed.
enum CalendarErrorCode {
  /// The person has not granted the needed access. Call
  /// [NativeCalendar.requestPermission] first.
  permissionDenied,

  /// There is no calendar that accepts new events.
  noWritableCalendar,

  /// The event data is not valid, for example the end is before the start.
  invalidEvent,

  /// No app on the device can show the event editor (Android).
  calendarAppUnavailable,

  /// The app's `Info.plist` lacks the usage description key named in
  /// [CalendarException.details] (iOS).
  missingUsageDescription,

  /// The app's `AndroidManifest.xml` lacks the permission named in
  /// [CalendarException.details] (Android).
  missingManifestPermission,

  /// An event editor is already open (iOS).
  editorAlreadyOpen,

  /// A permission prompt is already open (Android).
  requestInProgress,

  /// Any other failure. [CalendarException.message] has the platform text.
  unknown,
}

/// A failed calendar call, with a [code] to act on.
class CalendarException implements Exception {
  /// Creates an exception with [code], an optional [message] and [details].
  const CalendarException(this.code, {this.message, this.details});

  /// Converts a [PlatformException] from the host into a [CalendarException].
  factory CalendarException.fromPlatformException(PlatformException error) {
    final code =
        CalendarErrorCode.values.asNameMap()[error.code] ??
        CalendarErrorCode.unknown;
    return CalendarException(
      code,
      message: error.message,
      details: error.details,
    );
  }

  /// What went wrong.
  final CalendarErrorCode code;

  /// A readable explanation from the platform.
  final String? message;

  /// Extra data: the missing Info.plist key or manifest permission, the
  /// unknown time zone, or the unknown calendar identifier.
  final Object? details;

  @override
  String toString() {
    final buffer = StringBuffer('CalendarException(${code.name}');
    if (message != null) buffer.write(', $message');
    if (details != null) buffer.write(', details: $details');
    buffer.write(')');
    return buffer.toString();
  }
}
