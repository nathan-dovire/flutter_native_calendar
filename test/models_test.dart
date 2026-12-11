import 'package:flutter/services.dart';
import 'package:flutter_native_calendar/flutter_native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2027, 3, 4, 9);

  group('CalendarEvent', () {
    test('endDate defaults to one hour after startDate', () {
      final event = CalendarEvent(title: 'a', startDate: start);
      expect(event.endDate, start.add(const Duration(hours: 1)));
    });

    test('an end before the start fails the assert', () {
      expect(
        () => CalendarEvent(
          title: 'a',
          startDate: start,
          endDate: start.subtract(const Duration(minutes: 1)),
        ),
        throwsAssertionError,
      );
    });

    test('a timed event cannot end at its start', () {
      expect(
        () => CalendarEvent(title: 'a', startDate: start, endDate: start),
        throwsAssertionError,
      );
    });

    test('an all-day event may end on its start date', () {
      final day = DateTime(2027, 3, 4);
      expect(
        CalendarEvent(
          title: 'a',
          startDate: day,
          endDate: day,
          isAllDay: true,
        ).endDate,
        day,
      );
    });

    test('a location must be a String or an EventLocation', () {
      expect(
        () => CalendarEvent(title: 'a', startDate: start, location: 42),
        throwsAssertionError,
      );
    });

    test('negative reminders fail the assert', () {
      expect(
        () => CalendarEvent(
          title: 'a',
          startDate: start,
          reminders: const [Duration(minutes: -5)],
        ),
        throwsAssertionError,
      );
    });

    test('eventLocation wraps a String', () {
      final event = CalendarEvent(
        title: 'a',
        startDate: start,
        location: 'Room 1',
      );
      expect(event.eventLocation?.title, 'Room 1');
      expect(event.eventLocation?.latitude, isNull);
    });

    test('eventLocation returns an EventLocation as is', () {
      const place = EventLocation.withCoordinates(
        title: 'HQ',
        latitude: 1,
        longitude: 2,
      );
      expect(
        CalendarEvent(
          title: 'a',
          startDate: start,
          location: place,
        ).eventLocation,
        same(place),
      );
    });
  });

  test(
    'settings and value types are const-constructible, deprecated fields included',
    () {
      const values = [
        AndroidEventSettings(),
        IosEventSettings(),
        AndroidEventSettings(
          calendarId: 1,
          eventColor: 0xFF000000,
          reminderMinutes: [15],
          hasAlarm: true,
        ),
        IosEventSettings(
          calendarIdentifier: 'a',
          alarmMinutes: [15],
          priority: 1,
        ),
        EventLocation.simple('Room'),
        EventLocation.withCoordinates(title: 'HQ', latitude: 1, longitude: 2),
        RecurrenceRule(frequency: RecurrenceFrequency.daily, count: 2),
        CalendarException(CalendarErrorCode.unknown),
      ];
      expect(values, hasLength(8));
    },
  );

  group('RecurrenceRule', () {
    test('defaults to an interval of 1 and no end', () {
      const rule = RecurrenceRule(frequency: RecurrenceFrequency.weekly);
      expect(rule.interval, 1);
      expect(rule.until, isNull);
      expect(rule.count, isNull);
    });

    test('rejects until and count together', () {
      expect(
        () => RecurrenceRule(
          frequency: RecurrenceFrequency.daily,
          until: DateTime(2028),
          count: 3,
        ),
        throwsAssertionError,
      );
    });

    test('rejects an interval below 1', () {
      expect(
        () => RecurrenceRule(frequency: RecurrenceFrequency.daily, interval: 0),
        throwsAssertionError,
      );
    });
  });

  group('CalendarPermission', () {
    test('canWrite is true for writeOnly and fullAccess only', () {
      expect(
        {for (final value in CalendarPermission.values) value: value.canWrite},
        {
          CalendarPermission.notDetermined: false,
          CalendarPermission.denied: false,
          CalendarPermission.restricted: false,
          CalendarPermission.writeOnly: true,
          CalendarPermission.fullAccess: true,
        },
      );
    });
  });

  group('CalendarException', () {
    test('maps every host code by name', () {
      for (final code in CalendarErrorCode.values) {
        final error = CalendarException.fromPlatformException(
          PlatformException(code: code.name),
        );
        expect(error.code, code);
      }
    });

    test(
      'maps an unknown host code to unknown and keeps message and details',
      () {
        final error = CalendarException.fromPlatformException(
          PlatformException(
            code: 'channel-error',
            message: 'no host',
            details: 'x',
          ),
        );
        expect(error.code, CalendarErrorCode.unknown);
        expect(error.message, 'no host');
        expect(error.details, 'x');
      },
    );

    test('toString names the code, message and details', () {
      const error = CalendarException(
        CalendarErrorCode.missingUsageDescription,
        message: 'Add the key.',
        details: 'NSCalendarsWriteOnlyAccessUsageDescription',
      );
      expect(
        error.toString(),
        'CalendarException(missingUsageDescription, Add the key., '
        'details: NSCalendarsWriteOnlyAccessUsageDescription)',
      );
    });
  });
}
