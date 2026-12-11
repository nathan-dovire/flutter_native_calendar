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

  testWidgets('a direct insert without permission returns false', (tester) async {
    expect(await NativeCalendar.addEventToCalendar(event), isFalse);
  });
}
