import 'package:flutter/foundation.dart';

import 'calendar_event.dart';
import 'platform_interface.dart';
import 'results.dart';

/// Adds events to the device calendar on Android and iOS.
///
/// ```dart
/// final result = await NativeCalendar.openEditor(
///   CalendarEvent(title: 'Dentist', startDate: DateTime(2027, 3, 4, 9)),
/// );
/// ```
class NativeCalendar {
  static NativeCalendarPlatform get _platform =>
      NativeCalendarPlatform.instance;

  /// Opens the system event editor, filled with [event], for the person to
  /// review and save.
  ///
  /// Needs no permission and no setup on Android and on iOS 17+. On iOS 13
  /// to 16 the app's `Info.plist` needs `NSCalendarsUsageDescription`.
  ///
  /// On iOS the future completes when the editor closes, with the action
  /// EventKitUI reports. On Android it completes once the calendar app opens,
  /// with [EditorResult.unknown].
  ///
  /// Throws a [CalendarException] with [CalendarErrorCode.calendarAppUnavailable],
  /// [CalendarErrorCode.editorAlreadyOpen], [CalendarErrorCode.invalidEvent]
  /// or [CalendarErrorCode.missingUsageDescription].
  static Future<EditorResult> openEditor(CalendarEvent event) =>
      _platform.openEditor(event);

  /// Saves [event] without any UI and returns the new event's identifier
  /// (`EKEvent.eventIdentifier` on iOS, the `Events._ID` on Android).
  ///
  /// Needs [CalendarPermission.writeOnly] or better; see [requestPermission].
  /// Throws a [CalendarException] when access is missing, when no calendar
  /// accepts events, or when the event is invalid.
  static Future<String> insertEvent(CalendarEvent event) =>
      _platform.insertEvent(event);

  /// The calendar access the app has now. Never shows a prompt.
  static Future<CalendarPermission> permissionStatus() =>
      _platform.permissionStatus();

  /// Asks the person for calendar access and returns the resulting status.
  ///
  /// [CalendarAccess.writeOnly] is enough for [insertEvent]. On iOS 17+ it
  /// needs `NSCalendarsWriteOnlyAccessUsageDescription` in `Info.plist`, and
  /// [CalendarAccess.fullAccess] needs `NSCalendarsFullAccessUsageDescription`;
  /// iOS 13 to 16 use `NSCalendarsUsageDescription` for both. On Android the
  /// manifest needs `WRITE_CALENDAR`, plus `READ_CALENDAR` for full access or
  /// to let the plugin pick a calendar.
  ///
  /// Throws a [CalendarException] with
  /// [CalendarErrorCode.missingUsageDescription] or
  /// [CalendarErrorCode.missingManifestPermission] when that setup is missing,
  /// instead of a crash or a silent denial.
  static Future<CalendarPermission> requestPermission({
    CalendarAccess access = CalendarAccess.writeOnly,
  }) => _platform.requestPermission(access);

  /// The host OS and version, for example `iOS 27.2`.
  static Future<String?> getPlatformVersion() => _platform.getPlatformVersion();

  // -------------------------------------------------------------------------------------------------------------------

  /// Opens the editor and returns `true` when it was shown.
  ///
  /// Since 1.0 the future completes when the editor closes on iOS.
  @Deprecated('Use openEditor; removed in 2.0')
  static Future<bool> openCalendarWithEvent(CalendarEvent event) async {
    try {
      await openEditor(event);
      return true;
    } on CalendarException catch (error) {
      debugPrint('flutter_native_calendar: $error');
      return false;
    }
  }

  /// Inserts the event and returns `true` on success.
  @Deprecated('Use insertEvent; removed in 2.0')
  static Future<bool> addEventToCalendar(CalendarEvent event) async {
    try {
      await insertEvent(event);
      return true;
    } on CalendarException catch (error) {
      debugPrint('flutter_native_calendar: $error');
      return false;
    }
  }

  /// Whether the app can insert events.
  @Deprecated('Use permissionStatus; removed in 2.0')
  static Future<bool> hasCalendarPermissions() async {
    try {
      return (await permissionStatus()).canWrite;
    } on CalendarException catch (error) {
      debugPrint('flutter_native_calendar: $error');
      return false;
    }
  }

  /// Asks for full access, as 0.3 did, and returns whether the app can
  /// insert events.
  @Deprecated('Use requestPermission; removed in 2.0')
  static Future<bool> requestCalendarPermissions() async {
    try {
      return (await requestPermission(
        access: CalendarAccess.fullAccess,
      )).canWrite;
    } on CalendarException catch (error) {
      debugPrint('flutter_native_calendar: $error');
      return false;
    }
  }
}
