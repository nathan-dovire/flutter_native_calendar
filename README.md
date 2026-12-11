# Flutter Native Calendar

A Flutter plugin to add events to native calendar on Android and iOS with rich platform-specific settings and features.

## Features

- ✅ Open native calendar app with pre-filled event details
- ✅ Add events directly to calendar (with permissions)
- ✅ Request and check calendar permissions
- ✅ Platform-specific settings for Android and iOS
- ✅ Support for reminders, alarms, and advanced calendar features
- ✅ All-day events support
- ✅ Timezone support
- ✅ Structured location support with GPS coordinates and addresses

## Installation

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  flutter_native_calendar: ^0.3.1
```

Requires Flutter 3.27 or later (Dart 3.6), Android 5.0 (API 21) or later and iOS 12.0 or later.

Then run:

```bash
flutter pub get
```

## Platform Setup

`openCalendarWithEvent()` needs no permission and no setup on Android and on iOS 17 or later: the
system calendar editor opens, and the user saves the event. If that is all your app uses, skip
this section (on iOS 12 to 16, see the iOS notes below).

The setup below is for `addEventToCalendar()`, `hasCalendarPermissions()` and
`requestCalendarPermissions()`.

### Android Setup

#### 1. Add Permissions

Add the following permissions to your `android/app/src/main/AndroidManifest.xml`. They are needed
only for `addEventToCalendar()` and the permission methods:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    
    <!-- Calendar permissions -->
    <uses-permission android:name="android.permission.READ_CALENDAR" />
    <uses-permission android:name="android.permission.WRITE_CALENDAR" />
    
    <application>
        <!-- Your app configuration -->
    </application>
</manifest>
```

#### 2. ProGuard / R8

Nothing to do. The plugin ships its own consumer rules, which are applied to your app
automatically.

#### 3. Minimum SDK Version

The plugin needs `minSdk` 21 or higher, which every Flutter app template already meets.

### iOS Setup

#### 1. Add Privacy Usage Descriptions

On iOS 17 or later, `openCalendarWithEvent()` needs no key and no permission: the editor runs
outside your app and the user picks the calendar.

Add these keys to your `ios/Runner/Info.plist` if your app calls `addEventToCalendar()` or
`requestCalendarPermissions()`, or if it opens the editor on iOS 12 to 16:

```xml
<dict>
    <!-- Existing keys... -->

    <!-- iOS 17 and later: full access, asked for by requestCalendarPermissions() -->
    <key>NSCalendarsFullAccessUsageDescription</key>
    <string>Adds your bookings to your calendar.</string>

    <!-- iOS 12 to 16 -->
    <key>NSCalendarsUsageDescription</key>
    <string>Adds your bookings to your calendar.</string>
</dict>
```

| Key | Used on | When |
|-----|---------|------|
| `NSCalendarsFullAccessUsageDescription` | iOS 17 and later | `requestCalendarPermissions()`, before `addEventToCalendar()` |
| `NSCalendarsUsageDescription` | iOS 12 to 16 | `requestCalendarPermissions()`, before `addEventToCalendar()` or the editor |
| `NSCalendarsWriteOnlyAccessUsageDescription` | Not used by 0.3.x | 0.3.x asks for full access, so that `hasCalendarPermissions()` keeps meaning "can read and write" |

Without `NSCalendarsFullAccessUsageDescription`, iOS 17 and later deny the request. The editor runs
outside your app only on iOS 17 and later. For iOS 16 and earlier, Apple asks apps that use EventKit
UI to include `NSCalendarsUsageDescription` and `NSContactsUsageDescription` (see
[Accessing the event store](https://developer.apple.com/documentation/eventkit/accessing-the-event-store)).
Whether the editor also needs a granted permission there is not tested for 0.3.x; if it does not
open, call `requestCalendarPermissions()` first.

Note: This plugin uses Swift on iOS. There is a known issue when adding a Swift-based plugin to an Objective‑C project. If you encounter build issues, see Flutter’s guidance on integrating Swift plugins into Objective‑C apps and apply the suggested workarounds.

#### 2. Minimum iOS Version

Ensure your `ios/Podfile` targets iOS 12.0 or higher:

```ruby
platform :ios, '12.0'
```

#### 3. EventKit Framework

Nothing to do. The pod links EventKit and EventKitUI, and it ships a privacy manifest
(`PrivacyInfo.xcprivacy`): the plugin collects no data.

## Usage

### Basic Example

```dart
import 'package:flutter_native_calendar/native_calendar.dart';

// Create a simple event
final event = CalendarEvent(
  title: 'Team Meeting',
  startDate: DateTime.now().add(Duration(hours: 1)),
  endDate: DateTime.now().add(Duration(hours: 2)),
  description: 'Discuss project progress and next steps',
  location: 'Conference Room A', // Simple string location
);

// Option 1: Open calendar app with pre-filled event (recommended)
// Note: On Android, custom reminders may not be respected - calendar app uses its defaults
bool success = await NativeCalendar.openCalendarWithEvent(event);
if (success) {
  print('Calendar opened successfully');
} else {
  print('Failed to open calendar');
}

// Option 2: Add event directly to calendar (requires permissions)
// Note: This method supports precise reminder control on all platforms
bool hasPermissions = await NativeCalendar.hasCalendarPermissions();
if (!hasPermissions) {
  hasPermissions = await NativeCalendar.requestCalendarPermissions();
}

if (hasPermissions) {
  bool eventAdded = await NativeCalendar.addEventToCalendar(event);
  if (eventAdded) {
    print('Event added successfully');
  }
}
```

### Structured Location Example

```dart
import 'package:flutter_native_calendar/native_calendar.dart';

// Create event with structured location data
final event = CalendarEvent(
  title: 'Business Meeting',
  startDate: DateTime.now().add(Duration(hours: 2)),
  endDate: DateTime.now().add(Duration(hours: 3)),
  description: 'Important client meeting',
  location: EventLocation.withCoordinates(
    title: 'Corporate Headquarters',
    address: '123 Business Ave, Suite 500, New York, NY 10001',
    latitude: 40.7128,
    longitude: -74.0060,
    radius: 100.0, // 100 meter radius for geofencing
    notes: 'Use the main entrance, ask for visitor pass',
  ),
);

await NativeCalendar.openCalendarWithEvent(event);
```

### Advanced Example with Platform-Specific Settings

```dart
import 'package:flutter_native_calendar/native_calendar.dart';

// Create event with platform-specific settings
final event = CalendarEvent(
  title: 'Important Business Meeting',
  startDate: DateTime.now().add(Duration(days: 1)),
  endDate: DateTime.now().add(Duration(days: 1, hours: 2)),
  description: 'Quarterly review meeting',
  location: 'Board Room, 15th Floor',
  timeZone: 'America/New_York',
  url: 'https://zoom.us/j/123456789',
  
  // Android-specific settings
  androidSettings: AndroidEventSettings(
    reminderMinutes: [15, 60], // 15 minutes and 1 hour before
    eventStatus: 1, // confirmed
    visibility: 2, // private
    hasAlarm: true,
  ),
  
  // iOS-specific settings
  iosSettings: IosEventSettings(
    alarmMinutes: [15, 60], // 15 minutes and 1 hour before (max 2 on iOS)
    availability: 1, // busy
    priority: 1, // high priority
  ),
);

// Add to calendar - ensures precise reminder control
// Note: Use addEventToCalendar() for exact reminder times, 
// or openCalendarWithEvent() for user-controlled creation
bool success = await NativeCalendar.addEventToCalendar(event);
```

### Recurring Event Example

```dart
import 'package:flutter_native_calendar/native_calendar.dart';

// Create a recurring event
final recurringEvent = CalendarEvent(
  title: 'Weekly Team Meeting',
  startDate: DateTime.now().add(Duration(days: 1)),
  endDate: DateTime.now().add(Duration(days: 1, hours: 1)),
  description: 'Weekly team sync meeting',
  location: 'Conference Room A',
  
  iosSettings: IosEventSettings(
    alarmMinutes: [15, 5], // Two alarms: 15 min and 5 min before
    availability: 1, // busy
    hasRecurrenceRules: true,
    recurrenceFrequency: RecurrenceFrequency.weekly,
    recurrenceInterval: 1, // Every week
    recurrenceEndDate: DateTime.now().add(Duration(days: 90)), // End after 3 months
  ),
);

await NativeCalendar.openCalendarWithEvent(recurringEvent);
```

### Recurrence Frequency

The plugin provides a `RecurrenceFrequency` enum for type-safe recurrence patterns:

```dart
enum RecurrenceFrequency {
  daily,    // Every day
  weekly,   // Every week
  monthly,  // Every month
  yearly,   // Every year
}

// Usage
iosSettings: IosEventSettings(
  hasRecurrenceRules: true,
  recurrenceFrequency: RecurrenceFrequency.weekly,
  recurrenceInterval: 2, // Every 2 weeks
)
```

### Android Alarm/Reminder Limitations

**Important**: There are significant differences between the two calendar integration methods on Android:

#### `openCalendarWithEvent()` - Intent Method (Recommended for User Control)
- ⚠️ **No Alarm Support**: Android has no documented intent extra for reminders, so `reminderMinutes` and `hasAlarm` are not sent to the calendar app
- Calendar apps use their own default reminder settings (typically 30 minutes)
- `visibility` is sent to the calendar app as the event's access level
- Users can manually adjust reminders in the calendar app interface
- Better for user-controlled event creation with app-specific defaults

#### `addEventToCalendar()` - Direct Addition (Full Alarm Control)
- ✅ **Full Alarm Support**: Creates exact reminders as specified in `reminderMinutes`
- Supports multiple reminders per event
- Requires calendar permissions (`READ_CALENDAR` and `WRITE_CALENDAR`)
- Events are added directly without user interaction
- Without `calendarId`, the event goes to the primary calendar, or else to the first visible, synced calendar the user can write to. If the device has no such calendar (for example no signed-in account), the call returns `false`

**Recommendation**: 
- Use `openCalendarWithEvent()` for better user experience and let users set their preferred reminders
- Use `addEventToCalendar()` when precise reminder control is required

### All-Day Event Example

```dart
final allDayEvent = CalendarEvent(
  title: 'Company Holiday',
  startDate: DateTime(2024, 12, 25),
  isAllDay: true,
  description: 'Christmas Day - Office Closed',
);

await NativeCalendar.openCalendarWithEvent(allDayEvent);
```

An all-day event covers the local calendar dates of `startDate` and `endDate`. Without `endDate`
it covers one day. An `endDate` at midnight is exclusive: `DateTime(2024, 12, 26)` ends the event
on 25 December.

### Permission Handling

```dart
// Check if permissions are granted
bool hasPermissions = await NativeCalendar.hasCalendarPermissions();

if (!hasPermissions) {
  // Request permissions
  bool granted = await NativeCalendar.requestCalendarPermissions();
  
  if (granted) {
    // Proceed with calendar operations
    print('Calendar permissions granted');
  } else {
    // Handle permission denial
    print('Calendar permissions denied');
    // Show explanation dialog or redirect to settings
  }
}
```

## API Reference

### CalendarEvent

| Property | Type | Description | Required |
|----------|------|-------------|----------|
| `title` | `String` | Event title | ✅ |
| `startDate` | `DateTime` | Event start date and time | ✅ |
| `endDate` | `DateTime?` | Event end date and time (default: one hour after `startDate`) | ❌ |
| `description` | `String?` | Event description/notes | ❌ |
| `location` | `String?` or `EventLocation?` | Event location (simple string or structured data) | ❌ |
| `isAllDay` | `bool` | Whether event is all-day (default: false) | ❌ |
| `timeZone` | `String?` | Timezone identifier | ❌ |
| `url` | `String?` | Associated URL | ❌ |
| `androidSettings` | `AndroidEventSettings?` | Android-specific settings | ❌ |
| `iosSettings` | `IosEventSettings?` | iOS-specific settings | ❌ |

### EventLocation

| Property | Type | Description | Required |
|----------|------|-------------|----------|
| `title` | `String` | Display name of the location | ✅ |
| `address` | `String?` | Full address | ❌ |
| `latitude` | `double?` | Latitude coordinate (-90 to 90) | ❌ |
| `longitude` | `double?` | Longitude coordinate (-180 to 180) | ❌ |
| `radius` | `double?` | Radius in meters (for geofencing) | ❌ |
| `notes` | `String?` | Additional location notes | ❌ |

**EventLocation Constructors:**
- `EventLocation.simple(String title)` - Creates a basic location with just a title
- `EventLocation.withCoordinates(...)` - Creates a location with GPS coordinates and full details

### AndroidEventSettings

| Property | Type | Description | Default |
|----------|------|-------------|---------|
| `calendarId` | `int?` | Target calendar ID (direct addition only) | `null` (primary writable calendar) |
| `eventStatus` | `int` | Event status (0=tentative, 1=confirmed, 2=canceled) | `1` |
| `visibility` | `int` | Visibility (0=default, 1=confidential, 2=private, 3=public); also sent to the editor | `0` |
| `hasAlarm` | `bool` | Whether to set reminders | `true` |
| `reminderMinutes` | `List<int>?` | Reminder times in minutes before event | `[15]` |
| `eventColor` | `int?` | Event color as ARGB integer, for example `0xFF2196F3` | `null` |

### IosEventSettings

| Property | Type | Description | Default |
|----------|------|-------------|---------|
| `calendarIdentifier` | `String?` | Target calendar identifier | `null` (default) |
| `availability` | `int` | Availability (1=busy, 2=free, 3=tentative, 4=unavailable) | `1` |
| `alarmMinutes` | `List<int>?` | Alarm times in minutes before event (max 2 alarms). `[]` adds no alarm (the calendar's own default alert, if the user set one, still applies); `null` adds one alarm 15 minutes before | `[15]` |
| `priority` | `int` | Priority (1-4=High, 5=Normal, 6-9=Low) - added to notes | `5` |
| `hasRecurrenceRules` | `bool` | Whether event has recurrence | `false` |
| `recurrenceFrequency` | `RecurrenceFrequency?` | Recurrence frequency enum (daily, weekly, monthly, yearly) | `null` |
| `recurrenceInterval` | `int?` | Recurrence interval (e.g., every 2 weeks) | `null` |
| `recurrenceEndDate` | `DateTime?` | Recurrence end date | `null` |

### Methods

#### `NativeCalendar.openCalendarWithEvent(CalendarEvent event)`
Opens the native calendar app with pre-filled event details. User can review and save manually.
- **Returns**: `Future<bool>` - true if the editor opened (not whether the user saved the event)
- **Permissions**: None on Android and on iOS 17 or later. On iOS 12 to 16, see the iOS setup notes

#### `NativeCalendar.addEventToCalendar(CalendarEvent event)`
Adds event directly to calendar without user interaction.
- **Returns**: `Future<bool>` - true if event was added successfully
- **Permissions**: Required (Android: WRITE_CALENDAR, READ_CALENDAR; iOS 17 and later: full access)

#### `NativeCalendar.hasCalendarPermissions()`
Checks if calendar permissions are granted.
- **Returns**: `Future<bool>` - true if the app can read and write events. On iOS 17 and later that is full access; write-only access returns false

#### `NativeCalendar.requestCalendarPermissions()`
Requests calendar permissions from user. On iOS 17 and later it asks for full access.
- **Returns**: `Future<bool>` - true if permissions granted. On Android, a second call while a request is still open returns false

## Troubleshooting

### Android Issues

1. **Permission Denied**: Ensure you've added calendar permissions to AndroidManifest.xml
2. **Calendar Not Opening**: Check if device has a calendar app installed
3. **Events Not Saving**: Verify WRITE_CALENDAR permission is granted, and that the device has a visible, synced calendar the user can write to

### iOS Issues

1. **Permission Denied**: Ensure `NSCalendarsFullAccessUsageDescription` (iOS 17 and later) and `NSCalendarsUsageDescription` (iOS 12 to 16) are in Info.plist
2. **Calendar Not Opening**: On iOS 12 to 16, check the usage description keys, then try `requestCalendarPermissions()` first
3. **Priority Support**: iOS EventKit doesn't support direct event priority. Priority is added as text to event notes (e.g., "[High Priority]")
4. **Alarm Limitations**: iOS allows maximum 2 alarms per event. Additional alarms in the list will be ignored. Use `alarmMinutes: []` for no alarm from the plugin; the calendar's default alert setting still applies
5. **Recurrence Support**: iOS supports recurring events through EKRecurrenceRule
6. **iOS Simulator**: Calendar permissions might behave differently on simulator vs device

### General Issues

1. **Plugin Not Found**: Run `flutter clean` and `flutter pub get`
2. **Build Errors**: Ensure minimum SDK/iOS versions are met
3. **Date Issues**: Always use UTC or properly handle timezones

## Example App

See the [example](example/) directory for a complete working app demonstrating all features.

## Contributing

Contributions are welcome! Please read our contributing guidelines and submit pull requests to our GitHub repository.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
