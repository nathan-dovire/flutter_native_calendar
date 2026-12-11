// The deprecated 0.3 fields are read here on purpose: they map onto the 1.0 model.
// ignore_for_file: deprecated_member_use_from_same_package

import 'package:flutter/foundation.dart';

import 'calendar_event.dart';
import 'messages.g.dart';
import 'results.dart';

/// Resolves [event] for [platform]: the 0.3 platform fields fill the
/// cross-platform ones only when those are not set.
PlatformEvent toPlatformEvent(CalendarEvent event, TargetPlatform platform) {
  final isIos = platform == TargetPlatform.iOS;
  final android = event.androidSettings;
  final ios = event.iosSettings;
  final location = event.eventLocation;

  return PlatformEvent(
    title: event.title,
    startMillis: event.startDate.millisecondsSinceEpoch,
    endMillis: event.endDate.millisecondsSinceEpoch,
    isAllDay: event.isAllDay,
    reminderMinutes: _reminderMinutes(event, isIos),
    notes: event.description,
    location: location == null
        ? null
        : PlatformLocation(
            title: location.title,
            address: location.address,
            notes: location.notes,
            latitude: location.latitude,
            longitude: location.longitude,
            radius: location.radius,
          ),
    timeZone: event.timeZone,
    url: event.url,
    recurrence: _recurrence(event.recurrence ?? (isIos ? _legacyRecurrence(ios) : null)),
    availability: _availability(
      event.availability ?? (isIos ? _legacyAvailability(ios?.availability) : null),
    ),
    androidCalendarId: android?.calendarId,
    androidEventColor: android?.eventColor,
    androidAccessLevel: _accessLevel(
      android?.accessLevel ?? (android == null ? null : AndroidAccessLevel.values[android.visibility]),
    ),
    androidStatus: _status(
      android?.status ?? (android == null ? null : AndroidEventStatus.values[android.eventStatus]),
    ),
    iosCalendarIdentifier: ios?.calendarIdentifier,
  );
}

List<int> _reminderMinutes(CalendarEvent event, bool isIos) {
  if (event.reminders.isNotEmpty) {
    return [for (final reminder in event.reminders) reminder.inMinutes];
  }
  if (isIos) return [...?event.iosSettings?.alarmMinutes];
  final android = event.androidSettings;
  if (android == null || !android.hasAlarm) return const [];
  return [...?android.reminderMinutes];
}

RecurrenceRule? _legacyRecurrence(IosEventSettings? ios) {
  final frequency = ios?.recurrenceFrequency;
  if (ios == null || !ios.hasRecurrenceRules || frequency == null) return null;
  return RecurrenceRule(
    frequency: frequency,
    interval: ios.recurrenceInterval ?? 1,
    until: ios.recurrenceEndDate,
  );
}

EventAvailability? _legacyAvailability(int? value) => switch (value) {
      1 => EventAvailability.busy,
      2 => EventAvailability.free,
      3 => EventAvailability.tentative,
      4 => EventAvailability.unavailable,
      _ => null,
    };

PlatformRecurrence? _recurrence(RecurrenceRule? rule) {
  if (rule == null) return null;
  return PlatformRecurrence(
    frequency: switch (rule.frequency) {
      RecurrenceFrequency.daily => PlatformFrequency.daily,
      RecurrenceFrequency.weekly => PlatformFrequency.weekly,
      RecurrenceFrequency.monthly => PlatformFrequency.monthly,
      RecurrenceFrequency.yearly => PlatformFrequency.yearly,
    },
    interval: rule.interval,
    untilMillis: rule.until?.millisecondsSinceEpoch,
    count: rule.count,
  );
}

PlatformAvailability? _availability(EventAvailability? value) => switch (value) {
      null => null,
      EventAvailability.busy => PlatformAvailability.busy,
      EventAvailability.free => PlatformAvailability.free,
      EventAvailability.tentative => PlatformAvailability.tentative,
      EventAvailability.unavailable => PlatformAvailability.unavailable,
    };

PlatformAccessLevel? _accessLevel(AndroidAccessLevel? value) => switch (value) {
      null => null,
      AndroidAccessLevel.defaultAccess => PlatformAccessLevel.defaultAccess,
      AndroidAccessLevel.confidential => PlatformAccessLevel.confidential,
      AndroidAccessLevel.private => PlatformAccessLevel.privateAccess,
      AndroidAccessLevel.public => PlatformAccessLevel.publicAccess,
    };

PlatformEventStatus? _status(AndroidEventStatus? value) => switch (value) {
      null => null,
      AndroidEventStatus.tentative => PlatformEventStatus.tentative,
      AndroidEventStatus.confirmed => PlatformEventStatus.confirmed,
      AndroidEventStatus.canceled => PlatformEventStatus.canceled,
    };

EditorResult editorResultFrom(PlatformEditorResult value) => switch (value) {
      PlatformEditorResult.saved => EditorResult.saved,
      PlatformEditorResult.canceled => EditorResult.canceled,
      PlatformEditorResult.deleted => EditorResult.deleted,
      PlatformEditorResult.unknown => EditorResult.unknown,
    };

CalendarPermission permissionFrom(PlatformPermission value) => switch (value) {
      PlatformPermission.notDetermined => CalendarPermission.notDetermined,
      PlatformPermission.denied => CalendarPermission.denied,
      PlatformPermission.restricted => CalendarPermission.restricted,
      PlatformPermission.writeOnly => CalendarPermission.writeOnly,
      PlatformPermission.fullAccess => CalendarPermission.fullAccess,
    };

PlatformAccess accessTo(CalendarAccess value) => switch (value) {
      CalendarAccess.writeOnly => PlatformAccess.writeOnly,
      CalendarAccess.fullAccess => PlatformAccess.fullAccess,
    };
