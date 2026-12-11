import 'package:plugin_platform_interface/plugin_platform_interface.dart';

import 'calendar_event.dart';
import 'pigeon_native_calendar.dart';
import 'native_calendar.dart' show NativeCalendar;
import 'results.dart';

/// The interface the host implementation fulfils. Replace [instance] with a
/// fake in tests.
abstract class NativeCalendarPlatform extends PlatformInterface {
  /// Constructs a platform implementation.
  NativeCalendarPlatform() : super(token: _token);

  static final Object _token = Object();

  static NativeCalendarPlatform _instance = PigeonNativeCalendar();

  /// The implementation in use. Defaults to the Android and iOS host
  /// implementation.
  static NativeCalendarPlatform get instance => _instance;

  /// Sets the implementation. It must extend [NativeCalendarPlatform].
  static set instance(NativeCalendarPlatform instance) {
    PlatformInterface.verifyToken(instance, _token);
    _instance = instance;
  }

  /// See [NativeCalendar.openEditor].
  Future<EditorResult> openEditor(CalendarEvent event) {
    throw UnimplementedError('openEditor() has not been implemented.');
  }

  /// See [NativeCalendar.insertEvent].
  Future<String> insertEvent(CalendarEvent event) {
    throw UnimplementedError('insertEvent() has not been implemented.');
  }

  /// See [NativeCalendar.permissionStatus].
  Future<CalendarPermission> permissionStatus() {
    throw UnimplementedError('permissionStatus() has not been implemented.');
  }

  /// See [NativeCalendar.requestPermission].
  Future<CalendarPermission> requestPermission(CalendarAccess access) {
    throw UnimplementedError('requestPermission() has not been implemented.');
  }

  /// See [NativeCalendar.getPlatformVersion].
  Future<String?> getPlatformVersion() {
    throw UnimplementedError('getPlatformVersion() has not been implemented.');
  }
}
