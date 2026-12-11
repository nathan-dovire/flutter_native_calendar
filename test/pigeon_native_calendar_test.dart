import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_calendar/flutter_native_calendar.dart';
import 'package:flutter_native_calendar/src/messages.g.dart';
import 'package:flutter_native_calendar/src/pigeon_native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeHostApi api;
  late PigeonNativeCalendar calendar;
  final event = CalendarEvent(
    title: 'Review',
    startDate: DateTime(2027, 3, 4, 9),
  );

  setUp(() {
    api = FakeHostApi();
    calendar = PigeonNativeCalendar(api: api);
  });

  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('is the default platform instance', () {
    expect(NativeCalendarPlatform.instance, isA<PigeonNativeCalendar>());
  });

  test('openEditor maps every result', () async {
    for (final (host, result) in [
      (PlatformEditorResult.saved, EditorResult.saved),
      (PlatformEditorResult.canceled, EditorResult.canceled),
      (PlatformEditorResult.deleted, EditorResult.deleted),
      (PlatformEditorResult.unknown, EditorResult.unknown),
    ]) {
      api.editorResult = host;
      expect(await calendar.openEditor(event), result);
    }
    expect(api.lastEvent?.title, 'Review');
  });

  test('openEditor resolves fields for the current platform', () async {
    // ignore: deprecated_member_use_from_same_package
    final e = CalendarEvent(
      title: 'a',
      startDate: DateTime(2027),
      iosSettings: const IosEventSettings(alarmMinutes: [9]),
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await calendar.openEditor(e);
    expect(api.lastEvent?.reminderMinutes, [9]);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await calendar.openEditor(e);
    expect(api.lastEvent?.reminderMinutes, isEmpty);
  });

  test('insertEvent returns the host id', () async {
    expect(await calendar.insertEvent(event), '42');
    expect(api.calls, ['insertEvent']);
  });

  test('permissionStatus maps every value', () async {
    for (final value in PlatformPermission.values) {
      api.permission = value;
      expect((await calendar.permissionStatus()).name, value.name);
    }
  });

  test('requestPermission passes the access level', () async {
    api.permission = PlatformPermission.writeOnly;
    expect(
      await calendar.requestPermission(CalendarAccess.writeOnly),
      CalendarPermission.writeOnly,
    );
    expect(api.lastAccess, PlatformAccess.writeOnly);
    await calendar.requestPermission(CalendarAccess.fullAccess);
    expect(api.lastAccess, PlatformAccess.fullAccess);
  });

  test('host errors become CalendarException', () async {
    api.error = PlatformException(
      code: 'missingManifestPermission',
      message: 'Add the permission.',
      details: 'android.permission.WRITE_CALENDAR',
    );
    for (final call in <Future<Object?> Function()>[
      () => calendar.openEditor(event),
      () => calendar.insertEvent(event),
      () => calendar.permissionStatus(),
      () => calendar.requestPermission(CalendarAccess.writeOnly),
    ]) {
      await expectLater(
        call(),
        throwsA(
          isA<CalendarException>()
              .having(
                (e) => e.code,
                'code',
                CalendarErrorCode.missingManifestPermission,
              )
              .having(
                (e) => e.details,
                'details',
                'android.permission.WRITE_CALENDAR',
              ),
        ),
      );
    }
  });

  test('getPlatformVersion passes through', () async {
    expect(await calendar.getPlatformVersion(), 'Fake 1.0');
  });
}
