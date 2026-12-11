import 'package:flutter_native_calendar/native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 12, 25, 9);
  final end = DateTime.utc(2026, 12, 25, 10);

  group('CalendarEvent.toMap', () {
    test('sends the required fields and nulls for the rest', () {
      final map = CalendarEvent(title: 'Standup', startDate: start).toMap();

      expect(map, {
        'title': 'Standup',
        'description': null,
        'startDate': start.millisecondsSinceEpoch,
        'endDate': null,
        'location': null,
        'isAllDay': false,
        'timeZone': null,
        'url': null,
        'androidSettings': null,
        'iosSettings': null,
      });
    });

    test('sends dates as epoch milliseconds', () {
      final map = CalendarEvent(
        title: 'Standup',
        startDate: start,
        endDate: end,
        isAllDay: true,
        timeZone: 'Asia/Kolkata',
        url: 'https://example.com',
        description: 'Notes',
      ).toMap();

      expect(map['startDate'], 1798189200000);
      expect(map['endDate'], 1798192800000);
      expect(map['isAllDay'], isTrue);
      expect(map['timeZone'], 'Asia/Kolkata');
      expect(map['url'], 'https://example.com');
      expect(map['description'], 'Notes');
    });

    test('sends a string location as is', () {
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        location: 'Room A',
      ).toMap();

      expect(map['location'], 'Room A');
    });

    test('sends a structured location as a map', () {
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        location: const EventLocation.withCoordinates(
          title: 'HQ',
          latitude: 12.5,
          longitude: 77.25,
          address: '1 Main St',
          radius: 100,
          notes: 'Gate 2',
        ),
      ).toMap();

      expect(map['location'], {
        'title': 'HQ',
        'address': '1 Main St',
        'latitude': 12.5,
        'longitude': 77.25,
        'radius': 100.0,
        'notes': 'Gate 2',
      });
    });

    test('sends Android settings with their defaults', () {
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        androidSettings: const AndroidEventSettings(),
      ).toMap();

      expect(map['androidSettings'], {
        'calendarId': null,
        'eventStatus': 1,
        'visibility': 0,
        'hasAlarm': true,
        'reminderMinutes': [15],
        'eventColor': null,
      });
    });

    test('sends an opaque ARGB colour as its full value', () {
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        androidSettings: const AndroidEventSettings(eventColor: 0xFF2196F3),
      ).toMap();

      expect((map['androidSettings'] as Map)['eventColor'], 4280391411);
    });

    test('sends iOS settings with their defaults', () {
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        iosSettings: IosEventSettings(),
      ).toMap();

      expect(map['iosSettings'], {
        'calendarIdentifier': null,
        'availability': 1,
        'alarmMinutes': [15],
        'priority': 5,
        'hasRecurrenceRules': false,
        'recurrenceFrequency': null,
        'recurrenceInterval': null,
        'recurrenceEndDate': null,
      });
    });

    test('sends an empty alarm list, which means no alarm on iOS', () {
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        iosSettings: IosEventSettings(alarmMinutes: []),
      ).toMap();

      expect((map['iosSettings'] as Map)['alarmMinutes'], isEmpty);
    });

    test('sends recurrence as strings and epoch milliseconds', () {
      final until = DateTime.utc(2027, 3, 25);
      final map = CalendarEvent(
        title: 't',
        startDate: start,
        iosSettings: IosEventSettings(
          hasRecurrenceRules: true,
          recurrenceFrequency: RecurrenceFrequency.weekly,
          recurrenceInterval: 2,
          recurrenceEndDate: until,
        ),
      ).toMap();
      final ios = map['iosSettings'] as Map;

      expect(ios['hasRecurrenceRules'], isTrue);
      expect(ios['recurrenceFrequency'], 'weekly');
      expect(ios['recurrenceInterval'], 2);
      expect(ios['recurrenceEndDate'], until.millisecondsSinceEpoch);
    });
  });
}
