## 0.3.1

Bug fixes. No API change and no new setup.

**iOS**

* **FIXED**: `requestCalendarPermissions()` never showed a prompt in apps built with the iOS 17 SDK or later. It now asks for full access on iOS 17 and later; `hasCalendarPermissions()` returns true for full access.
* **FIXED**: `openCalendarWithEvent()` finds the screen to present from through the active window scene, so the editor opens in apps that use the UIScene life cycle (required by Xcode 27).
* **FIXED**: On iOS 17 and later, `openCalendarWithEvent()` no longer reads the app's calendars without access; the editor needs no permission and lets the user pick the calendar.
* **FIXED**: The privacy manifest (`PrivacyInfo.xcprivacy`) now ships with the pod.

**Android**

* **FIXED**: `addEventToCalendar()` without `endDate` failed; the event now lasts one hour, as on iOS.
* **FIXED**: `addEventToCalendar()` failed when `eventColor` had full alpha (for example `0xFF2196F3`).
* **FIXED**: All-day events added with `addEventToCalendar()` could land on the wrong day; they now use UTC midnights as Android requires.
* **FIXED**: `addEventToCalendar()` without `calendarId` could write to a hidden, read-only or missing calendar. It now uses the primary calendar, or else the first visible, synced calendar the user can write to, and returns `false` when there is none.
* **FIXED**: A second `requestCalendarPermissions()` call while one was open left the first call waiting forever; it now returns `false`. The permission listener is removed when the activity goes away.
* **CHANGED**: `openCalendarWithEvent()` no longer sends the undocumented `hasAlarm` and `reminderMinutes` intent extras, which calendar apps ignore. It now sends `visibility` as the event's access level.
* **CLEANUP**: Removed keep rules for Android framework classes from the consumer ProGuard rules.

**Other**

* `pubspec.yaml` states the real minimum, Flutter 3.27 (Dart 3.6 was already required).
* README: `openCalendarWithEvent()` needs no setup on Android and iOS 17 or later; the three iOS usage description keys are explained; removed the manual ProGuard and EventKit steps and the unused reminders key; corrected the minimum Android SDK (21).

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
