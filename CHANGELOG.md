## 1.0.0-dev.1

Requires Flutter 3.44 / Dart 3.12, iOS 13 and Android API 21. Apps on older
Flutter versions keep resolving to 0.3.x.

### BREAKING

* Raises the minimum to Flutter 3.44 / Dart 3.12 and iOS 13 (from iOS 12).
* Migrates to built-in Kotlin: the plugin no longer applies the Kotlin Gradle
  Plugin. The Android build is Kotlin DSL with Java 17 and compileSdk 36.
* Moves the iOS sources to the Swift Package Manager layout. CocoaPods still
  works.
* Replaces the method channel with a typed Pigeon channel.
  `MethodChannelNativeCalendar` is removed. Tests can still replace
  `NativeCalendarPlatform.instance`.
* `CalendarEvent.endDate` is no longer nullable. It defaults to one hour after
  `startDate`.
* No implicit 15-minute alarm: `AndroidEventSettings.reminderMinutes` and
  `IosEventSettings.alarmMinutes` default to `null`. Pass
  `CalendarEvent.reminders` for alerts.
* `IosEventSettings.priority` is ignored. 0.3 wrote it into the event notes.
* On iOS, the deprecated `openCalendarWithEvent` completes when the editor
  closes, not when it opens.

### NEW

* `NativeCalendar.openEditor` returns an `EditorResult` (`saved`, `canceled`,
  `deleted` on iOS; `unknown` on Android).
* `NativeCalendar.insertEvent` returns the new event's identifier.
* `NativeCalendar.permissionStatus` and `requestPermission` with iOS 17
  write-only and full access levels (`CalendarPermission`, `CalendarAccess`).
* `CalendarException` with a `CalendarErrorCode` for every failure. A missing
  `Info.plist` key or manifest permission is reported by name
  (`missingUsageDescription`, `missingManifestPermission`) instead of a crash
  or a silent denial.
* Cross-platform `CalendarEvent.reminders`, `recurrence` (`RecurrenceRule`
  with `until` or `count`) and `availability` (`EventAvailability`).
* Typed Android settings: `AndroidAccessLevel`, `AndroidEventStatus`.
* iOS: `EKStructuredLocation` with coordinates and radius; `timeZone` applied.
* Android: a `<queries>` entry so the plugin reports `calendarAppUnavailable`
  when no calendar app is installed. The plugin declares no permissions.
* Swift Package Manager support (full pub.dev platform score).
* Main import `package:flutter_native_calendar/flutter_native_calendar.dart`.
  The 0.3 import still works.

### FIXED

* iOS 17+: calendar access uses `requestWriteOnlyAccessToEvents` /
  `requestFullAccessToEvents`; a write-only grant counts as access.
* iOS: the editor opens under the UIScene life cycle (iOS 27 SDK) from
  `registrar.viewController`, and no longer reads calendars it has no access
  to. A second editor while one is open is rejected.
* iOS: the privacy manifest ships with CocoaPods and Swift Package Manager.
* Android: a direct insert without `endDate` no longer fails.
* Android: an opaque ARGB `eventColor` no longer fails the insert.
* Android: all-day events are stored at UTC midnight and land on the right day.
* Android: the calendar for a direct insert is visible, synced and writable,
  primary first; there is no fallback to calendar id 1.
* Android: the permission listener is removed on detach, and a second
  concurrent request is rejected instead of leaving the first one pending.
* Android: the editor starts from the activity, sends only documented extras,
  and sends the recurrence rule.

### DEPRECATED (removed in 2.0)

* `openCalendarWithEvent`, `addEventToCalendar`, `hasCalendarPermissions`,
  `requestCalendarPermissions`.
* `AndroidEventSettings.eventStatus`, `visibility`, `hasAlarm`,
  `reminderMinutes`; `IosEventSettings.availability`, `alarmMinutes`,
  `priority`, `hasRecurrenceRules`, `recurrenceFrequency`,
  `recurrenceInterval`, `recurrenceEndDate`; the `toMap()` methods.

## 0.3.0

* **NEW**: Added structured location support - locations can now be strings or EventLocation objects with GPS coordinates, addresses, and detailed metadata
* **IMPROVED**: Completely refactored Android plugin with enhanced event handling, better calendar app compatibility, and improved reliability
* **CLEANUP**: Code organization improvements and removed obsolete files for better maintainability

## 0.2.0

* **BREAKING CHANGE**: Fixed critical iOS pods installation issue
* Fixed package naming inconsistency between pubspec.yaml and podspec
* Renamed iOS podspec from `native_calendar.podspec` to `flutter_native_calendar.podspec`
* Updated podspec metadata with correct author and homepage information
* Fixed iOS Podfile platform specification to iOS 12.0+
* Updated README.md with correct package name and import paths
* Corrected ProGuard rules package path for Android
* Updated minimum Android SDK to 19 for better calendar feature support

## 0.1.0

* Initial release of flutter_native_calendar plugin
* Add support for opening native calendar app and directly adding events with comprehensive platform-specific settings
