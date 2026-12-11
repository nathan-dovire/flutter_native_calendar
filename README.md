# flutter_native_calendar

Add events to the device calendar on Android and iOS. Open the system event
editor with no setup, or insert events directly with typed results and errors.

## Quick start

```dart
import 'package:flutter_native_calendar/flutter_native_calendar.dart';

await NativeCalendar.openEditor(CalendarEvent(title: 'Dentist', startDate: DateTime(2027, 3, 4, 9)));
```

That is all. The editor needs no permission, no `Info.plist` key and no
manifest entry on Android and on iOS 17+. The person reviews the event and
saves it to the calendar they choose.

## Versions

pub picks the newest version whose SDK constraint matches your Flutter SDK.

| Line | Flutter | Dart | iOS | Android | iOS packaging |
|---|---|---|---|---|---|
| 1.x | 3.44+ | 3.12+ | 13+ | API 21+ | Swift Package Manager and CocoaPods |
| 0.3.x | 3.27+ | 3.6+ | 12+ | API 21+ | CocoaPods |

The 0.3.x line gets bug fixes for 12 months after 1.0.0.

## Setup for direct insert

Skip this section if you only use `openEditor`.

`insertEvent` saves an event without any UI and needs calendar access.

```dart
final permission = await NativeCalendar.requestPermission(); // write-only by default
if (permission.canWrite) {
  final id = await NativeCalendar.insertEvent(
    CalendarEvent(
      title: 'Standup',
      startDate: DateTime(2027, 3, 4, 9, 30),
      reminders: const [Duration(minutes: 10)],
      recurrence: const RecurrenceRule(frequency: RecurrenceFrequency.weekly, count: 10),
    ),
  );
}
```

### iOS

Add the keys for the access you request to `ios/Runner/Info.plist`:

| Key | Needed when |
|---|---|
| `NSCalendarsWriteOnlyAccessUsageDescription` | iOS 17+, `requestPermission()` (write-only, the default) |
| `NSCalendarsFullAccessUsageDescription` | iOS 17+, `requestPermission(access: CalendarAccess.fullAccess)` |
| `NSCalendarsUsageDescription` | iOS 13 to 16, for both access levels and for `openEditor` |
| `NSContactsUsageDescription` | iOS 13 to 16, recommended: the editor may show contact names |

```xml
<key>NSCalendarsWriteOnlyAccessUsageDescription</key>
<string>Adds the events you book to your calendar.</string>
<key>NSCalendarsUsageDescription</key>
<string>Adds the events you book to your calendar.</string>
```

With write-only access, iOS saves the event to the person's default calendar
and `IosEventSettings.calendarIdentifier` is ignored. Ask for full access only
when you need to pick the calendar.

If a key is missing, the plugin throws `missingUsageDescription` and names
the key, instead of letting iOS end the app.

### Android

Add the permissions to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.WRITE_CALENDAR" />
<uses-permission android:name="android.permission.READ_CALENDAR" />
```

`WRITE_CALENDAR` is required. `READ_CALENDAR` lets the plugin find a visible,
synced, writable calendar (the primary one first); without it, pass
`AndroidEventSettings(calendarId: ...)`. If a permission is missing from the
manifest, the plugin throws `missingManifestPermission` and names it.

No ProGuard rules are needed; the plugin ships its own.

## Events

| Field | Type | Notes |
|---|---|---|
| `title` | `String` | Required. |
| `startDate` | `DateTime` | Required. For all-day events only the date counts. |
| `endDate` | `DateTime?` | Defaults to one hour after the start. Must be after the start. |
| `isAllDay` | `bool` | All-day events use the date in the device's time zone. |
| `description` | `String?` | The event notes. |
| `location` | `String` or `EventLocation` | Coordinates become a Maps location on iOS. |
| `timeZone` | `String?` | IANA name, for example `Europe/Berlin`. Timed events only. |
| `url` | `String?` | iOS only. |
| `reminders` | `List<Duration>` | Alerts before the start. Empty adds none; the calendar's own default alert may still apply. |
| `recurrence` | `RecurrenceRule?` | Frequency, interval, and `until` or `count`. |
| `availability` | `EventAvailability?` | busy, free, tentative, unavailable (busy on Android). |
| `androidSettings` | `AndroidEventSettings?` | `calendarId`, `eventColor`, `accessLevel`, `status`. |
| `iosSettings` | `IosEventSettings?` | `calendarIdentifier` (full access only). |

`openEditor` returns an `EditorResult`. On iOS it completes when the editor
closes, with `saved`, `canceled` or `deleted` as EventKitUI reports it. On
Android it completes when the calendar app opens, with `unknown`.

## Errors

Every call throws a `CalendarException` with a `code`, a `message` and, for
setup errors, the missing key or permission in `details`.

| Code | Cause | Fix |
|---|---|---|
| `permissionDenied` | No calendar access yet, or the person refused it. | Call `requestPermission()`. If the status is `denied`, send the person to Settings. |
| `missingUsageDescription` | The `Info.plist` key in `details` is missing (iOS). | Add the key. See the setup section. |
| `missingManifestPermission` | The permission in `details` is missing from the manifest (Android). | Add the `<uses-permission>`. |
| `noWritableCalendar` | No calendar accepts new events. | Ask the person to add or enable a calendar account. |
| `invalidEvent` | The end is before the start, an unknown time zone or calendar id, or a bad recurrence. | Fix the event data; `message` names the field. |
| `calendarAppUnavailable` | No app on the device handles the event editor intent (Android). | Offer `insertEvent`, or ask the person to install a calendar app. |
| `editorAlreadyOpen` | An editor from this app is already on screen (iOS). | Wait for the first `openEditor` call to complete. |
| `requestInProgress` | A permission prompt is already open (Android). | Wait for the first `requestPermission` call to complete. |
| `unknown` | Anything else. | Read `message`. |

## Migrating from 0.3 to 1.0

0.3 code compiles on 1.0. The old methods and settings fields are deprecated
and removed in 2.0. The old import,
`package:flutter_native_calendar/native_calendar.dart`, still works.

| 0.3 | 1.0 |
|---|---|
| `openCalendarWithEvent(event)` returns `bool` | `openEditor(event)` returns `EditorResult` |
| `addEventToCalendar(event)` returns `bool` | `insertEvent(event)` returns the event id; throws `CalendarException` |
| `hasCalendarPermissions()` | `permissionStatus()`, then `.canWrite` |
| `requestCalendarPermissions()` | `requestPermission()` (write-only) or `requestPermission(access: CalendarAccess.fullAccess)` |
| `AndroidEventSettings(reminderMinutes: [15], hasAlarm: true)` | `CalendarEvent(reminders: [Duration(minutes: 15)])` |
| `IosEventSettings(alarmMinutes: [15])` | `CalendarEvent(reminders: [Duration(minutes: 15)])` |
| `IosEventSettings(hasRecurrenceRules: true, recurrenceFrequency: ..., recurrenceInterval: ..., recurrenceEndDate: ...)` | `CalendarEvent(recurrence: RecurrenceRule(frequency: ..., interval: ..., until: ...))` |
| `IosEventSettings(availability: 1)` | `CalendarEvent(availability: EventAvailability.busy)` |
| `IosEventSettings(priority: ...)` | Removed. iOS events have no priority; 0.3 wrote it into the notes. |
| `AndroidEventSettings(eventStatus: 1)` | `AndroidEventSettings(status: AndroidEventStatus.confirmed)` |
| `AndroidEventSettings(visibility: 2)` | `AndroidEventSettings(accessLevel: AndroidAccessLevel.private)` |
| `MethodChannelNativeCalendar` | Removed. The channel is internal; tests can replace `NativeCalendarPlatform.instance`. |

Behavior changes to check:

- There is no implicit 15-minute alarm. Pass `reminders` when you want one.
- `endDate` is never null: it defaults to one hour after the start on both
  platforms (0.3 failed the Android insert without it).
- On iOS, `openCalendarWithEvent` now completes when the editor closes.
- Recurrence and reminders now work on Android direct insert; recurrence is
  also sent to the Android editor.
- iOS 13 is the minimum (12 before).

## FAQ

**Which version do I get?**
pub resolves to the newest version that your Flutter SDK and your version
constraint allow. On Flutter older than 3.44 you get 0.3.x. On 3.44 or newer,
change your constraint to `^1.0.0` to get 1.x; apps on `^0.3.0` stay on 0.3.x.

**Why are there no reminders in the Android editor?**
Android's `ACTION_INSERT` intent has no reminder field, so calendar apps
apply their own defaults. Use `insertEvent` when exact reminders matter.

**Why is the editor result `unknown` on Android?**
Calendar apps do not report back whether the person saved the event.

**Does the iOS editor report `saved` without calendar access?**
The result comes from EventKitUI's `EKEventEditViewDelegate`. It has not yet
been confirmed on a device that EventKitUI reports `saved` when the app has no
calendar access on iOS 17+. Treat it as a hint, not as proof.

**Where does a write-only insert go on iOS?**
To the calendar the person set as default. The app cannot read it back.

**What does the plugin add to my app?**
On Android, a `<queries>` entry for the calendar insert intent (so it can
detect a missing calendar app) and no permissions. On iOS, a privacy manifest
and links to EventKit and EventKitUI.

## Contributing

The channel code is generated with [Pigeon](https://pub.dev/packages/pigeon).
After a change to `pigeons/messages.dart`, regenerate, format (Pigeon's Dart
output does not match `dart format`, and pub.dev scores formatting) and commit
the output:

```sh
dart run pigeon --input pigeons/messages.dart
dart format lib/src/messages.g.dart
```

Run `flutter analyze` and `flutter test` at the root. Kotlin unit tests run
inside an app: `tool/ci/make_app.sh /tmp/app`, then
`flutter build apk --config-only` in `/tmp/app`, then
`./gradlew :flutter_native_calendar:testDebugUnitTest` in `/tmp/app/android`.

## License

MIT. See [LICENSE](LICENSE).
