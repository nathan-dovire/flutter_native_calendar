// Pigeon input for the host API. After a change, regenerate with
//   dart run pigeon --input pigeons/messages.dart
//   dart format lib/src/messages.g.dart
// and commit the generated files.
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartPackageName: 'flutter_native_calendar',
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut:
        'android/src/main/kotlin/com/dovireinfotech/native_calendar/Messages.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.dovireinfotech.native_calendar',
      errorClassName: 'CalendarFlutterError',
    ),
    swiftOut:
        'ios/flutter_native_calendar/Sources/flutter_native_calendar/Messages.g.swift',
    swiftOptions: SwiftOptions(errorClassName: 'CalendarPigeonError'),
  ),
)
enum PlatformEditorResult { saved, canceled, deleted, unknown }

enum PlatformPermission {
  notDetermined,
  denied,
  restricted,
  writeOnly,
  fullAccess,
}

enum PlatformAccess { writeOnly, fullAccess }

enum PlatformFrequency { daily, weekly, monthly, yearly }

enum PlatformAvailability { busy, free, tentative, unavailable }

enum PlatformAccessLevel {
  defaultAccess,
  confidential,
  privateAccess,
  publicAccess,
}

enum PlatformEventStatus { tentative, confirmed, canceled }

class PlatformLocation {
  PlatformLocation({
    required this.title,
    this.address,
    this.notes,
    this.latitude,
    this.longitude,
    this.radius,
  });

  String title;
  String? address;
  String? notes;
  double? latitude;
  double? longitude;
  double? radius;
}

class PlatformRecurrence {
  PlatformRecurrence({
    required this.frequency,
    required this.interval,
    this.untilMillis,
    this.count,
  });

  PlatformFrequency frequency;
  int interval;
  int? untilMillis;
  int? count;
}

/// One event as the host sees it: every field already resolved for the
/// platform that receives it (reminders, recurrence, availability).
class PlatformEvent {
  PlatformEvent({
    required this.title,
    required this.startMillis,
    required this.endMillis,
    required this.isAllDay,
    required this.reminderMinutes,
    this.notes,
    this.location,
    this.timeZone,
    this.url,
    this.recurrence,
    this.availability,
    this.androidCalendarId,
    this.androidEventColor,
    this.androidAccessLevel,
    this.androidStatus,
    this.iosCalendarIdentifier,
  });

  String title;
  int startMillis;
  int endMillis;
  bool isAllDay;
  List<int> reminderMinutes;
  String? notes;
  PlatformLocation? location;
  String? timeZone;
  String? url;
  PlatformRecurrence? recurrence;
  PlatformAvailability? availability;
  int? androidCalendarId;
  int? androidEventColor;
  PlatformAccessLevel? androidAccessLevel;
  PlatformEventStatus? androidStatus;
  String? iosCalendarIdentifier;
}

@HostApi()
abstract class NativeCalendarHostApi {
  String getPlatformVersion();

  @asyncCallback
  PlatformEditorResult openEditor(PlatformEvent event);

  /// Returns the identifier of the new event.
  @asyncCallback
  String insertEvent(PlatformEvent event);

  PlatformPermission permissionStatus();

  @asyncCallback
  PlatformPermission requestPermission(PlatformAccess access);
}
