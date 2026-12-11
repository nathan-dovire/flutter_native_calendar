import 'package:flutter_native_calendar/flutter_native_calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// Runs in a fresh `flutter create` app that declares no calendar permission
// and no usage description, so every call must fail with a setup error
// instead of a prompt or a crash. The editor is not opened: it needs a person.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final event = CalendarEvent(
    title: 'flutter_native_calendar smoke',
    startDate: DateTime.now().add(const Duration(days: 1)),
  );

  const setupErrors = {
    CalendarErrorCode.permissionDenied,
    CalendarErrorCode.missingUsageDescription,
    CalendarErrorCode.missingManifestPermission,
  };

  testWidgets('the host answers on the Pigeon channel', (tester) async {
    expect(await NativeCalendar.getPlatformVersion(), isNotEmpty);
  });

  testWidgets('a fresh install has no calendar access', (tester) async {
    expect(
      await NativeCalendar.permissionStatus(),
      anyOf(CalendarPermission.notDetermined, CalendarPermission.denied),
    );
  });

  testWidgets('requestPermission names the missing setup', (tester) async {
    await expectLater(
      NativeCalendar.requestPermission(),
      throwsA(
        isA<CalendarException>()
            .having(
              (e) => e.code,
              'code',
              anyOf(
                CalendarErrorCode.missingUsageDescription,
                CalendarErrorCode.missingManifestPermission,
              ),
            )
            .having((e) => e.details, 'details', isNotNull),
      ),
    );
  });

  testWidgets('insertEvent without access throws a setup error', (
    tester,
  ) async {
    await expectLater(
      NativeCalendar.insertEvent(event),
      throwsA(
        isA<CalendarException>().having(
          (e) => e.code,
          'code',
          isIn(setupErrors),
        ),
      ),
    );
  });

  testWidgets('the 0.3 wrapper still returns false', (tester) async {
    // ignore: deprecated_member_use
    expect(await NativeCalendar.addEventToCalendar(event), isFalse);
  });
}
