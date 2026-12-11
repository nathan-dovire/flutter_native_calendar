import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'calendar_event.dart';
import 'mapping.dart';
import 'messages.g.dart';
import 'platform_interface.dart';
import 'results.dart';

/// The Android and iOS implementation over a Pigeon host API.
class PigeonNativeCalendar extends NativeCalendarPlatform {
  /// Creates the implementation. Tests pass a fake [api].
  PigeonNativeCalendar({@visibleForTesting NativeCalendarHostApi? api})
      : _api = api ?? NativeCalendarHostApi();

  final NativeCalendarHostApi _api;

  @override
  Future<EditorResult> openEditor(CalendarEvent event) => _guard(() async {
        return editorResultFrom(await _api.openEditor(toPlatformEvent(event, defaultTargetPlatform)));
      });

  @override
  Future<String> insertEvent(CalendarEvent event) => _guard(() {
        return _api.insertEvent(toPlatformEvent(event, defaultTargetPlatform));
      });

  @override
  Future<CalendarPermission> permissionStatus() => _guard(() async {
        return permissionFrom(await _api.permissionStatus());
      });

  @override
  Future<CalendarPermission> requestPermission(CalendarAccess access) => _guard(() async {
        return permissionFrom(await _api.requestPermission(accessTo(access)));
      });

  @override
  Future<String?> getPlatformVersion() => _api.getPlatformVersion();

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      throw CalendarException.fromPlatformException(error);
    }
  }
}
