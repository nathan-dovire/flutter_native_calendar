import 'native_calendar.dart' show NativeCalendar;

/// A calendar event for [NativeCalendar.openEditor] and
/// [NativeCalendar.insertEvent].
class CalendarEvent {
  /// Creates an event.
  ///
  /// [endDate] defaults to one hour after [startDate] and must be after it
  /// (an all-day event may end on its start date). [location] takes a
  /// `String` or an [EventLocation].
  CalendarEvent({
    required this.title,
    required this.startDate,
    DateTime? endDate,
    this.description,
    this.location,
    this.isAllDay = false,
    this.timeZone,
    this.url,
    this.reminders = const [],
    this.recurrence,
    this.availability,
    this.androidSettings,
    this.iosSettings,
  }) : endDate = endDate ?? startDate.add(const Duration(hours: 1)),
       assert(
         location == null || location is String || location is EventLocation,
         'location must be a String or an EventLocation',
       ),
       assert(
         endDate == null ||
             endDate.isAfter(startDate) ||
             (isAllDay && !endDate.isBefore(startDate)),
         'endDate must be after startDate',
       ),
       assert(
         reminders.every((reminder) => !reminder.isNegative),
         'reminders are offsets before the start and cannot be negative',
       );

  /// The event title.
  final String title;

  /// The notes of the event.
  final String? description;

  /// When the event starts. For an all-day event, the date in the device's
  /// time zone counts; the time is ignored.
  final DateTime startDate;

  /// When the event ends. Defaults to one hour after [startDate]. For an
  /// all-day event, an end that is not at midnight covers its whole day.
  final DateTime endDate;

  /// A `String`, or an [EventLocation] with an address or coordinates.
  ///
  /// Use [eventLocation] to read it with a type.
  final dynamic location;

  /// Whether the event lasts whole days.
  final bool isAllDay;

  /// An IANA time zone name such as `Europe/Berlin` for a timed event.
  /// Defaults to the device's time zone. All-day events ignore it.
  final String? timeZone;

  /// A link for the event. iOS only; Android has no field for it.
  final String? url;

  /// Alerts before the start, for example `Duration(minutes: 15)`.
  ///
  /// Rounded down to whole minutes. Empty adds no alerts, but the calendar's
  /// own default alert may still apply. The Android editor ignores this
  /// list: calendar apps take no reminders from an intent.
  /// [NativeCalendar.insertEvent] applies it on both platforms.
  final List<Duration> reminders;

  /// How the event repeats, or `null` for a single event.
  final RecurrenceRule? recurrence;

  /// How the event shows in free/busy views. `null` keeps the platform
  /// default.
  final EventAvailability? availability;

  /// Settings that apply only on Android.
  final AndroidEventSettings? androidSettings;

  /// Settings that apply only on iOS.
  final IosEventSettings? iosSettings;

  /// [location] as an [EventLocation]; a `String` becomes its title.
  EventLocation? get eventLocation => switch (location) {
    EventLocation value => value,
    String value => EventLocation.simple(value),
    _ => null,
  };

  /// The 0.3 method channel map.
  @Deprecated('The channel format is internal; removed in 2.0')
  Map<String, dynamic> toMap() {
    final place = location;
    return {
      'title': title,
      'description': description,
      'startDate': startDate.millisecondsSinceEpoch,
      'endDate': endDate.millisecondsSinceEpoch,
      'location': place is EventLocation ? place.toMap() : place,
      'isAllDay': isAllDay,
      'timeZone': timeZone,
      'url': url,
      'androidSettings': androidSettings?.toMap(),
      'iosSettings': iosSettings?.toMap(),
    };
  }
}

// =====================================================================================================================

/// How often an event repeats.
enum RecurrenceFrequency {
  /// Every day.
  daily('daily'),

  /// Every week.
  weekly('weekly'),

  /// Every month.
  monthly('monthly'),

  /// Every year.
  yearly('yearly');

  const RecurrenceFrequency(this.value);

  /// The lowercase name, as used by the 0.3 channel.
  final String value;

  @override
  String toString() => value;
}

/// A repeat rule: every [interval] [frequency] units, until a date or for a
/// number of occurrences.
class RecurrenceRule {
  /// Creates a rule. Give [until] or [count], or neither for no end.
  const RecurrenceRule({
    required this.frequency,
    this.interval = 1,
    this.until,
    this.count,
  }) : assert(interval > 0, 'interval must be 1 or more'),
       assert(until == null || count == null, 'give until or count, not both'),
       assert(count == null || count > 0, 'count must be 1 or more');

  /// The unit of repetition.
  final RecurrenceFrequency frequency;

  /// Repeat every this many units, for example 2 for every other week.
  final int interval;

  /// The last moment an occurrence can start.
  final DateTime? until;

  /// The number of occurrences, the first one included.
  final int? count;
}

/// How an event shows in free/busy views.
enum EventAvailability {
  /// Busy.
  busy,

  /// Free.
  free,

  /// Tentative.
  tentative,

  /// Unavailable (iOS). Android has no such value and uses busy.
  unavailable,
}

// =====================================================================================================================

/// A place for an event: a title, plus an address or coordinates.
///
/// On iOS, coordinates become an `EKStructuredLocation` that Maps can open.
/// On Android, the location is text: the title, then the address (or the
/// coordinates when there is no address), then the notes.
class EventLocation {
  /// Creates a location.
  const EventLocation({
    required this.title,
    this.address,
    this.latitude,
    this.longitude,
    this.radius,
    this.notes,
  }) : assert(
         latitude == null || (latitude >= -90 && latitude <= 90),
         'Latitude must be between -90 and 90',
       ),
       assert(
         longitude == null || (longitude >= -180 && longitude <= 180),
         'Longitude must be between -180 and 180',
       ),
       assert(radius == null || radius > 0, 'Radius must be positive');

  /// A location with only a title.
  const EventLocation.simple(String title) : this(title: title);

  /// A location with coordinates.
  const EventLocation.withCoordinates({
    required String title,
    required double latitude,
    required double longitude,
    String? address,
    double? radius,
    String? notes,
  }) : this(
         title: title,
         address: address,
         latitude: latitude,
         longitude: longitude,
         radius: radius,
         notes: notes,
       );

  /// The name of the place.
  final String title;

  /// The postal address.
  final String? address;

  /// Latitude in degrees.
  final double? latitude;

  /// Longitude in degrees.
  final double? longitude;

  /// Radius in meters around the coordinates (iOS).
  final double? radius;

  /// Extra text shown with the location.
  final String? notes;

  /// The 0.3 method channel map.
  @Deprecated('The channel format is internal; removed in 2.0')
  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'notes': notes,
    };
  }

  @override
  String toString() => title;
}

// =====================================================================================================================

/// Who can see an event on Android (`Events.ACCESS_LEVEL`).
enum AndroidAccessLevel {
  /// The calendar's default.
  defaultAccess,

  /// Confidential.
  confidential,

  /// Private.
  private,

  /// Public.
  public,
}

/// The status of an event on Android (`Events.STATUS`).
enum AndroidEventStatus {
  /// Tentative.
  tentative,

  /// Confirmed.
  confirmed,

  /// Canceled.
  canceled,
}

/// Settings that apply only on Android.
class AndroidEventSettings {
  /// Creates Android settings.
  const AndroidEventSettings({
    this.calendarId,
    this.eventColor,
    this.accessLevel,
    this.status,
    @Deprecated('Use status; removed in 2.0') this.eventStatus = 1,
    @Deprecated('Use accessLevel; removed in 2.0') this.visibility = 0,
    @Deprecated('Use CalendarEvent.reminders; removed in 2.0')
    this.hasAlarm = true,
    @Deprecated('Use CalendarEvent.reminders; removed in 2.0')
    this.reminderMinutes,
  }) : assert(
         eventStatus >= 0 && eventStatus <= 2,
         'Event status must be 0 (tentative), 1 (confirmed), or 2 (canceled)',
       ),
       assert(
         visibility >= 0 && visibility <= 3,
         'Visibility must be between 0 and 3',
       ),
       assert(
         calendarId == null || calendarId >= 0,
         'Calendar ID must be non-negative',
       );

  /// The `Calendars._ID` to insert into. `null` picks the primary visible,
  /// synced and writable calendar. Direct insert only.
  final int? calendarId;

  /// An ARGB colour such as `0xFF2196F3`. Direct insert only.
  final int? eventColor;

  /// Who can see the event.
  final AndroidAccessLevel? accessLevel;

  /// The event status. Direct insert only.
  final AndroidEventStatus? status;

  /// 0 = tentative, 1 = confirmed, 2 = canceled.
  @Deprecated('Use status; removed in 2.0')
  final int eventStatus;

  /// 0 = default, 1 = confidential, 2 = private, 3 = public.
  @Deprecated('Use accessLevel; removed in 2.0')
  final int visibility;

  /// `false` drops [reminderMinutes].
  @Deprecated('Use CalendarEvent.reminders; removed in 2.0')
  final bool hasAlarm;

  /// Minutes before the start. Used only when [CalendarEvent.reminders] is
  /// empty. Since 1.0 there is no implicit 15-minute default.
  @Deprecated('Use CalendarEvent.reminders; removed in 2.0')
  final List<int>? reminderMinutes;

  /// The 0.3 method channel map.
  @Deprecated('The channel format is internal; removed in 2.0')
  Map<String, dynamic> toMap() {
    return {
      'calendarId': calendarId,
      'eventStatus': eventStatus,
      'visibility': visibility,
      'hasAlarm': hasAlarm,
      'reminderMinutes': reminderMinutes,
      'eventColor': eventColor,
    };
  }
}

/// Settings that apply only on iOS.
class IosEventSettings {
  /// Creates iOS settings.
  const IosEventSettings({
    this.calendarIdentifier,
    @Deprecated('Use CalendarEvent.availability; removed in 2.0')
    this.availability = 1,
    @Deprecated('Use CalendarEvent.reminders; removed in 2.0')
    this.alarmMinutes,
    @Deprecated(
      'iOS events have no priority; ignored since 1.0, removed in 2.0',
    )
    this.priority = 5,
    @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
    this.hasRecurrenceRules = false,
    @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
    this.recurrenceFrequency,
    @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
    this.recurrenceInterval,
    @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
    this.recurrenceEndDate,
  }) : assert(
         availability >= 0 && availability <= 4,
         'Availability must be between 0 and 4',
       ),
       assert(
         priority >= 0 && priority <= 9,
         'Priority must be between 0 and 9',
       ),
       assert(
         !hasRecurrenceRules || recurrenceFrequency != null,
         'Recurrence frequency is required when hasRecurrenceRules is true',
       ),
       assert(
         recurrenceInterval == null || recurrenceInterval > 0,
         'Recurrence interval must be positive',
       );

  /// The `EKCalendar.calendarIdentifier` to use. Honored only with full
  /// access; with write-only access the person's default calendar is used.
  final String? calendarIdentifier;

  /// 0 = not supported, 1 = busy, 2 = free, 3 = tentative, 4 = unavailable.
  @Deprecated('Use CalendarEvent.availability; removed in 2.0')
  final int availability;

  /// Minutes before the start. Used only when [CalendarEvent.reminders] is
  /// empty. Since 1.0 there is no implicit 15-minute default.
  @Deprecated('Use CalendarEvent.reminders; removed in 2.0')
  final List<int>? alarmMinutes;

  /// Ignored since 1.0. 0.3 wrote it into the notes.
  @Deprecated('iOS events have no priority; ignored since 1.0, removed in 2.0')
  final int priority;

  /// Whether [recurrenceFrequency] applies.
  @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
  final bool hasRecurrenceRules;

  /// The repeat unit.
  @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
  final RecurrenceFrequency? recurrenceFrequency;

  /// Repeat every this many units.
  @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
  final int? recurrenceInterval;

  /// The end of the repetition.
  @Deprecated('Use CalendarEvent.recurrence; removed in 2.0')
  final DateTime? recurrenceEndDate;

  /// The 0.3 method channel map.
  @Deprecated('The channel format is internal; removed in 2.0')
  Map<String, dynamic> toMap() {
    return {
      'calendarIdentifier': calendarIdentifier,
      'availability': availability,
      'alarmMinutes': alarmMinutes,
      'priority': priority,
      'hasRecurrenceRules': hasRecurrenceRules,
      'recurrenceFrequency': recurrenceFrequency?.value,
      'recurrenceInterval': recurrenceInterval,
      'recurrenceEndDate': recurrenceEndDate?.millisecondsSinceEpoch,
    };
  }
}
