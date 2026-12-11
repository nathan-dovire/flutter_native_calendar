// The deprecated 0.3 methods are under test here.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter/services.dart';
import 'package:flutter_native_calendar/flutter_native_calendar.dart';
import 'package:flutter_native_calendar/src/messages.g.dart';
import 'package:flutter_native_calendar/src/pigeon_native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeHostApi api;
  final event = CalendarEvent(
    title: 'Review',
    startDate: DateTime(2027, 3, 4, 9),
  );

  setUp(() {
    api = FakeHostApi();
    NativeCalendarPlatform.instance = PigeonNativeCalendar(api: api);
  });

  group('1.0 API', () {
    test('openEditor', () async {
      expect(await NativeCalendar.openEditor(event), EditorResult.saved);
    });

    test('insertEvent', () async {
      expect(await NativeCalendar.insertEvent(event), '42');
    });

    test('requestPermission asks for write-only access by default', () async {
      await NativeCalendar.requestPermission();
      expect(api.lastAccess, PlatformAccess.writeOnly);
    });

    test('permissionStatus', () async {
      api.permission = PlatformPermission.fullAccess;
      expect(
        await NativeCalendar.permissionStatus(),
        CalendarPermission.fullAccess,
      );
    });

    test('getPlatformVersion', () async {
      expect(await NativeCalendar.getPlatformVersion(), 'Fake 1.0');
    });
  });

  group('0.3 wrappers', () {
    test('openCalendarWithEvent returns true when the editor opened', () async {
      api.editorResult = PlatformEditorResult.canceled;
      expect(await NativeCalendar.openCalendarWithEvent(event), isTrue);
    });

    test('addEventToCalendar returns true after an insert', () async {
      expect(await NativeCalendar.addEventToCalendar(event), isTrue);
      expect(api.calls, ['insertEvent']);
    });

    test(
      'hasCalendarPermissions is true for write-only and full access',
      () async {
        final answers = <PlatformPermission, bool>{};
        for (final value in PlatformPermission.values) {
          api.permission = value;
          answers[value] = await NativeCalendar.hasCalendarPermissions();
        }
        expect(answers, {
          PlatformPermission.notDetermined: false,
          PlatformPermission.denied: false,
          PlatformPermission.restricted: false,
          PlatformPermission.writeOnly: true,
          PlatformPermission.fullAccess: true,
        });
      },
    );

    test('requestCalendarPermissions asks for full access', () async {
      api.permission = PlatformPermission.fullAccess;
      expect(await NativeCalendar.requestCalendarPermissions(), isTrue);
      expect(api.lastAccess, PlatformAccess.fullAccess);
    });

    test('every wrapper returns false on a CalendarException', () async {
      api.error = PlatformException(code: 'permissionDenied');
      expect(await NativeCalendar.openCalendarWithEvent(event), isFalse);
      expect(await NativeCalendar.addEventToCalendar(event), isFalse);
      expect(await NativeCalendar.hasCalendarPermissions(), isFalse);
      expect(await NativeCalendar.requestCalendarPermissions(), isFalse);
    });
  });
}
