import 'package:flutter/services.dart';
import 'package:flutter_native_calendar/src/messages.g.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeHostApi extends Fake implements NativeCalendarHostApi {
  final calls = <String>[];
  PlatformEvent? lastEvent;
  PlatformAccess? lastAccess;
  PlatformException? error;
  PlatformEditorResult editorResult = PlatformEditorResult.saved;
  PlatformPermission permission = PlatformPermission.notDetermined;
  String insertedId = '42';

  Future<T> _answer<T>(String name, T value) async {
    calls.add(name);
    if (error != null) throw error!;
    return value;
  }

  @override
  Future<String> getPlatformVersion() =>
      _answer('getPlatformVersion', 'Fake 1.0');

  @override
  Future<PlatformEditorResult> openEditor(PlatformEvent event) {
    lastEvent = event;
    return _answer('openEditor', editorResult);
  }

  @override
  Future<String> insertEvent(PlatformEvent event) {
    lastEvent = event;
    return _answer('insertEvent', insertedId);
  }

  @override
  Future<PlatformPermission> permissionStatus() =>
      _answer('permissionStatus', permission);

  @override
  Future<PlatformPermission> requestPermission(PlatformAccess access) {
    lastAccess = access;
    return _answer('requestPermission', permission);
  }
}
