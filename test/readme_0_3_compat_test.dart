// The code examples of the 0.3.0 README, copied verbatim into function bodies
// (README.md at 7d87467, "## Usage"). They must compile on 1.x with
// deprecation infos only. Two README fragments are not complete code and are
// left out: the "### Recurrence Frequency" enum listing and its
// `iosSettings:` argument fragment.
//
// Without the ignore line, the analyzer reports avoid_print (5) and
// unused_local_variable (1), both from the README code itself. Deprecations
// are silent inside this package; an app sees them as deprecated_member_use.
// ignore_for_file: avoid_print, unused_local_variable

import 'package:flutter_native_calendar/native_calendar.dart';
import 'package:flutter_native_calendar/src/pigeon_native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

// 0.3 README, "### Basic Example".
Future<void> basicExample() async {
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
}

// 0.3 README, "### Structured Location Example".
Future<void> structuredLocationExample() async {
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
}

// 0.3 README, "### Advanced Example with Platform-Specific Settings".
Future<void> advancedExample() async {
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
}

// 0.3 README, "### Recurring Event Example".
Future<void> recurringExample() async {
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
      recurrenceEndDate: DateTime.now().add(
        Duration(days: 90),
      ), // End after 3 months
    ),
  );

  await NativeCalendar.openCalendarWithEvent(recurringEvent);
}

// 0.3 README, "### All-Day Event Example".
Future<void> allDayExample() async {
  final allDayEvent = CalendarEvent(
    title: 'Company Holiday',
    startDate: DateTime(2024, 12, 25),
    isAllDay: true,
    description: 'Christmas Day - Office Closed',
  );

  await NativeCalendar.openCalendarWithEvent(allDayEvent);
}

// 0.3 README, "### Permission Handling".
Future<void> permissionHandling() async {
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
}

void main() {
  setUp(
    () => NativeCalendarPlatform.instance = PigeonNativeCalendar(
      api: FakeHostApi(),
    ),
  );

  test('the 0.3 README examples run on 1.x', () async {
    await basicExample();
    await structuredLocationExample();
    await advancedExample();
    await recurringExample();
    await allDayExample();
    await permissionHandling();
  });
}
