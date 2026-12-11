import 'dart:async';
import 'dart:io';

import 'package:flutter_native_calendar/flutter_native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Runs the real platform code. Grant calendar access before the run, so no
// prompt blocks it:
//   iOS simulator: xcrun simctl privacy <udid> grant calendar com.example.nativeCalendarExample
//   Android:       adb shell pm grant com.dovireinfotech.native_calendar_example android.permission.WRITE_CALENDAR
//                  adb shell pm grant com.dovireinfotech.native_calendar_example android.permission.READ_CALENDAR
// Without access, the insert tests are skipped.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final tomorrow = DateTime.now().add(const Duration(days: 1));
  final start = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 15);

  Future<bool> hasAccess() async =>
      (await NativeCalendar.permissionStatus()).canWrite;

  testWidgets('permissionStatus answers without a prompt', (tester) async {
    expect(
      CalendarPermission.values,
      contains(await NativeCalendar.permissionStatus()),
    );
  });

  testWidgets('insertEvent saves a timed event with every option', (
    tester,
  ) async {
    if (!await hasAccess()) {
      return markTestSkipped('no calendar access granted');
    }
    final id = await NativeCalendar.insertEvent(
      CalendarEvent(
        title: 'flutter_native_calendar timed',
        startDate: start,
        endDate: start.add(const Duration(minutes: 30)),
        description: 'integration test',
        location: const EventLocation.withCoordinates(
          title: 'Ferry Building',
          address: '1 Ferry Building, San Francisco',
          latitude: 37.7955,
          longitude: -122.3937,
          radius: 100,
        ),
        timeZone: 'America/Los_Angeles',
        url: 'https://example.com',
        reminders: const [Duration(minutes: 10), Duration(hours: 1)],
        recurrence: const RecurrenceRule(
          frequency: RecurrenceFrequency.weekly,
          count: 3,
        ),
        availability: EventAvailability.free,
        androidSettings: const AndroidEventSettings(
          eventColor: 0xFF2196F3,
          accessLevel: AndroidAccessLevel.private,
          status: AndroidEventStatus.tentative,
        ),
      ),
    );
    expect(id, isNotEmpty);
  });

  testWidgets('insertEvent saves an all-day event without an end date', (
    tester,
  ) async {
    if (!await hasAccess()) {
      return markTestSkipped('no calendar access granted');
    }
    final day = DateTime(tomorrow.year, tomorrow.month, tomorrow.day);
    final id = await NativeCalendar.insertEvent(
      CalendarEvent(
        title: 'flutter_native_calendar all-day',
        startDate: day,
        isAllDay: true,
      ),
    );
    expect(id, isNotEmpty);
  });

  testWidgets('an unknown time zone is an invalidEvent', (tester) async {
    await expectLater(
      NativeCalendar.insertEvent(
        CalendarEvent(title: 'x', startDate: start, timeZone: 'Mars/Olympus'),
      ),
      throwsA(
        isA<CalendarException>().having(
          (e) => e.code,
          'code',
          CalendarErrorCode.invalidEvent,
        ),
      ),
    );
  });

  testWidgets('the editor opens, and a second one is rejected on iOS', (
    tester,
  ) async {
    final event = CalendarEvent(
      title: 'flutter_native_calendar editor',
      startDate: start,
    );
    final first = NativeCalendar.openEditor(event);
    if (Platform.isAndroid) {
      // Android returns once the calendar app starts; an image without one reports that.
      try {
        expect(await first, EditorResult.unknown);
      } on CalendarException catch (error) {
        expect(error.code, CalendarErrorCode.calendarAppUnavailable);
      }
      return;
    }
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      NativeCalendar.openEditor(event),
      throwsA(
        isA<CalendarException>().having(
          (e) => e.code,
          'code',
          CalendarErrorCode.editorAlreadyOpen,
        ),
      ),
    );
    unawaited(first);
  });
}
