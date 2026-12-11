// These tests cover how the deprecated 0.3 fields map onto 1.0.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter/foundation.dart';
import 'package:flutter_native_calendar/flutter_native_calendar.dart';
import 'package:flutter_native_calendar/src/mapping.dart';
import 'package:flutter_native_calendar/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2027, 3, 4, 9);
  const android = TargetPlatform.android;
  const ios = TargetPlatform.iOS;

  CalendarEvent event({
    List<Duration> reminders = const [],
    RecurrenceRule? recurrence,
    EventAvailability? availability,
    AndroidEventSettings? androidSettings,
    IosEventSettings? iosSettings,
    Object? location,
  }) => CalendarEvent(
    title: 'Review',
    startDate: start,
    description: 'Notes',
    location: location,
    timeZone: 'Europe/Berlin',
    url: 'https://example.com',
    reminders: reminders,
    recurrence: recurrence,
    availability: availability,
    androidSettings: androidSettings,
    iosSettings: iosSettings,
  );

  test('copies the core fields', () {
    final mapped = toPlatformEvent(event(), ios);
    expect(mapped.title, 'Review');
    expect(mapped.startMillis, start.millisecondsSinceEpoch);
    expect(
      mapped.endMillis,
      start.add(const Duration(hours: 1)).millisecondsSinceEpoch,
    );
    expect(mapped.isAllDay, isFalse);
    expect(mapped.notes, 'Notes');
    expect(mapped.timeZone, 'Europe/Berlin');
    expect(mapped.url, 'https://example.com');
    expect(mapped.reminderMinutes, isEmpty);
    expect(mapped.recurrence, isNull);
    expect(mapped.availability, isNull);
  });

  group('location', () {
    test('a String becomes a title-only location', () {
      final mapped = toPlatformEvent(event(location: 'Room 1'), android);
      expect(mapped.location?.title, 'Room 1');
      expect(mapped.location?.latitude, isNull);
    });

    test('an EventLocation keeps every field', () {
      const place = EventLocation(
        title: 'HQ',
        address: '1 Main St',
        latitude: 52.5,
        longitude: 13.4,
        radius: 50,
        notes: 'Gate B',
      );
      final mapped = toPlatformEvent(event(location: place), ios).location!;
      expect(
        [
          mapped.title,
          mapped.address,
          mapped.latitude,
          mapped.longitude,
          mapped.radius,
          mapped.notes,
        ],
        ['HQ', '1 Main St', 52.5, 13.4, 50.0, 'Gate B'],
      );
    });
  });

  group('reminders', () {
    test(
      'cross-platform reminders apply on both platforms, in whole minutes',
      () {
        final e = event(
          reminders: const [
            Duration(minutes: 15),
            Duration(hours: 1, seconds: 59),
          ],
        );
        expect(toPlatformEvent(e, ios).reminderMinutes, [15, 60]);
        expect(toPlatformEvent(e, android).reminderMinutes, [15, 60]);
      },
    );

    test('cross-platform reminders win over the deprecated fields', () {
      final e = event(
        reminders: const [Duration(minutes: 5)],
        androidSettings: const AndroidEventSettings(reminderMinutes: [30]),
        iosSettings: const IosEventSettings(alarmMinutes: [30]),
      );
      expect(toPlatformEvent(e, ios).reminderMinutes, [5]);
      expect(toPlatformEvent(e, android).reminderMinutes, [5]);
    });

    test(
      'alarmMinutes applies on iOS only, reminderMinutes on Android only',
      () {
        final e = event(
          androidSettings: const AndroidEventSettings(
            reminderMinutes: [10, 60],
          ),
          iosSettings: const IosEventSettings(alarmMinutes: [20]),
        );
        expect(toPlatformEvent(e, ios).reminderMinutes, [20]);
        expect(toPlatformEvent(e, android).reminderMinutes, [10, 60]);
      },
    );

    test('hasAlarm false drops reminderMinutes', () {
      final e = event(
        androidSettings: const AndroidEventSettings(
          hasAlarm: false,
          reminderMinutes: [10],
        ),
      );
      expect(toPlatformEvent(e, android).reminderMinutes, isEmpty);
    });

    test('platform settings with no alarm fields add no reminders', () {
      final e = event(
        androidSettings: const AndroidEventSettings(),
        iosSettings: const IosEventSettings(),
      );
      expect(toPlatformEvent(e, ios).reminderMinutes, isEmpty);
      expect(toPlatformEvent(e, android).reminderMinutes, isEmpty);
    });

    test('an empty alarmMinutes list means no alarm', () {
      final e = event(iosSettings: const IosEventSettings(alarmMinutes: []));
      expect(toPlatformEvent(e, ios).reminderMinutes, isEmpty);
    });
  });

  group('recurrence', () {
    test('a RecurrenceRule maps on both platforms', () {
      final until = DateTime(2027, 6, 1);
      final e = event(
        recurrence: RecurrenceRule(
          frequency: RecurrenceFrequency.weekly,
          interval: 2,
          until: until,
        ),
      );
      for (final platform in [ios, android]) {
        final rule = toPlatformEvent(e, platform).recurrence!;
        expect(rule.frequency, PlatformFrequency.weekly);
        expect(rule.interval, 2);
        expect(rule.untilMillis, until.millisecondsSinceEpoch);
        expect(rule.count, isNull);
      }
    });

    test('a count maps', () {
      final e = event(
        recurrence: const RecurrenceRule(
          frequency: RecurrenceFrequency.daily,
          count: 5,
        ),
      );
      expect(toPlatformEvent(e, android).recurrence!.count, 5);
    });

    test('the deprecated iOS recurrence fields apply on iOS only', () {
      final end = DateTime(2027, 9, 1);
      final e = event(
        iosSettings: IosEventSettings(
          hasRecurrenceRules: true,
          recurrenceFrequency: RecurrenceFrequency.monthly,
          recurrenceInterval: 3,
          recurrenceEndDate: end,
        ),
      );
      final rule = toPlatformEvent(e, ios).recurrence!;
      expect(rule.frequency, PlatformFrequency.monthly);
      expect(rule.interval, 3);
      expect(rule.untilMillis, end.millisecondsSinceEpoch);
      expect(toPlatformEvent(e, android).recurrence, isNull);
    });

    test('hasRecurrenceRules false ignores the frequency', () {
      final e = event(
        iosSettings: const IosEventSettings(
          recurrenceFrequency: RecurrenceFrequency.daily,
        ),
      );
      expect(toPlatformEvent(e, ios).recurrence, isNull);
    });
  });

  group('availability', () {
    test('the cross-platform value applies on both platforms', () {
      final e = event(availability: EventAvailability.free);
      expect(toPlatformEvent(e, ios).availability, PlatformAvailability.free);
      expect(
        toPlatformEvent(e, android).availability,
        PlatformAvailability.free,
      );
    });

    test('the deprecated iOS int maps on iOS; 0 means not set', () {
      PlatformAvailability? on(int value) => toPlatformEvent(
        event(iosSettings: IosEventSettings(availability: value)),
        ios,
      ).availability;
      expect(
        [on(0), on(1), on(2), on(3), on(4)],
        [
          null,
          PlatformAvailability.busy,
          PlatformAvailability.free,
          PlatformAvailability.tentative,
          PlatformAvailability.unavailable,
        ],
      );
    });
  });

  group('Android settings', () {
    test('typed fields map', () {
      final mapped = toPlatformEvent(
        event(
          androidSettings: const AndroidEventSettings(
            calendarId: 7,
            eventColor: 0xFF2196F3,
            accessLevel: AndroidAccessLevel.private,
            status: AndroidEventStatus.tentative,
          ),
        ),
        android,
      );
      expect(mapped.androidCalendarId, 7);
      expect(mapped.androidEventColor, 0xFF2196F3);
      expect(mapped.androidAccessLevel, PlatformAccessLevel.privateAccess);
      expect(mapped.androidStatus, PlatformEventStatus.tentative);
    });

    test('the deprecated ints map when the typed fields are null', () {
      final mapped = toPlatformEvent(
        event(
          androidSettings: const AndroidEventSettings(
            eventStatus: 2,
            visibility: 3,
          ),
        ),
        android,
      );
      expect(mapped.androidAccessLevel, PlatformAccessLevel.publicAccess);
      expect(mapped.androidStatus, PlatformEventStatus.canceled);
    });

    test('no Android settings means no Android fields', () {
      final mapped = toPlatformEvent(event(), android);
      expect(mapped.androidAccessLevel, isNull);
      expect(mapped.androidStatus, isNull);
      expect(mapped.androidCalendarId, isNull);
    });
  });

  test('the iOS calendar identifier passes through', () {
    final e = event(
      iosSettings: const IosEventSettings(calendarIdentifier: 'cal-1'),
    );
    expect(toPlatformEvent(e, ios).iosCalendarIdentifier, 'cal-1');
  });
}
