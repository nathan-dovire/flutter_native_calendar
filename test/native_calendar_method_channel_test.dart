import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_native_calendar/native_calendar.dart';
import 'package:flutter_native_calendar/native_calendar_method_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final platform = MethodChannelNativeCalendar();
  const channel = MethodChannel('flutter_native_calendar');
  final event = CalendarEvent(
    title: 'Standup',
    startDate: DateTime.utc(2026, 12, 25, 9),
  );
  final calls = <MethodCall>[];

  void answerWith(Object? Function(MethodCall call) answer) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return answer(call);
    });
  }

  setUp(calls.clear);

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('getPlatformVersion', () async {
    answerWith((_) => '42');

    expect(await platform.getPlatformVersion(), '42');
  });

  group('the event methods send the event map', () {
    test('openCalendarWithEvent', () async {
      answerWith((_) => true);

      expect(await platform.openCalendarWithEvent(event), isTrue);
      expect(calls.single.method, 'openCalendarWithEvent');
      expect(calls.single.arguments, event.toMap());
    });

    test('addEventToCalendar', () async {
      answerWith((_) => true);

      expect(await platform.addEventToCalendar(event), isTrue);
      expect(calls.single.method, 'addEventToCalendar');
      expect(calls.single.arguments, event.toMap());
    });
  });

  final methods = <String, Future<bool> Function()>{
    'openCalendarWithEvent': () => platform.openCalendarWithEvent(event),
    'addEventToCalendar': () => platform.addEventToCalendar(event),
    'hasCalendarPermissions': platform.hasCalendarPermissions,
    'requestCalendarPermissions': platform.requestCalendarPermissions,
  };

  for (final MapEntry(key: name, value: invoke) in methods.entries) {
    group(name, () {
      test('returns true when the platform answers true', () async {
        answerWith((_) => true);

        expect(await invoke(), isTrue);
        expect(calls.single.method, name);
      });

      test('returns false when the platform answers false', () async {
        answerWith((_) => false);

        expect(await invoke(), isFalse);
      });

      test('returns false when the platform answers null', () async {
        answerWith((_) => null);

        expect(await invoke(), isFalse);
      });

      test('returns false on a PlatformException', () async {
        answerWith(
          (_) => throw PlatformException(
            code: 'ALREADY_REQUESTING',
            message: 'A calendar permission request is already in progress.',
          ),
        );

        expect(await invoke(), isFalse);
      });
    });
  }
}
