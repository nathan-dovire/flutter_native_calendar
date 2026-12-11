import 'package:flutter/foundation.dart';
import 'package:flutter_native_calendar/native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final event = CalendarEvent(
    title: 'flutter_native_calendar smoke',
    startDate: DateTime.now().add(const Duration(days: 1)),
  );

  testWidgets('the native side answers on the channel', (tester) async {
    expect(await NativeCalendar.getPlatformVersion(), isNotEmpty);
  });

  testWidgets('a fresh install has no calendar permission', (tester) async {
    expect(await NativeCalendar.hasCalendarPermissions(), isFalse);
  });

  testWidgets('a direct insert without permission returns false',
      (tester) async {
    expect(await NativeCalendar.addEventToCalendar(event), isFalse);
  });

  // Last: the editor stays on screen. Android emulator images may have no
  // calendar app, so the check runs on iOS only.
  testWidgets(
    'the editor opens without permission',
    (tester) async {
      expect(await NativeCalendar.openCalendarWithEvent(event), isTrue);
    },
    skip: defaultTargetPlatform != TargetPlatform.iOS,
  );
}
