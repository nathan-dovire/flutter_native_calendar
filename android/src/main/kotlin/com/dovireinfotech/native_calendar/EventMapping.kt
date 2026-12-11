package com.dovireinfotech.native_calendar

import android.provider.CalendarContract
import android.provider.CalendarContract.Calendars
import android.provider.CalendarContract.Events
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

// Pure functions without Android runtime types, so the JVM unit tests can cover them.
// CalendarContract names are compile-time constants and are inlined.

// ======================================================================================================================

internal object ErrorCodes {
    const val PERMISSION_DENIED = "permissionDenied"
    const val NO_WRITABLE_CALENDAR = "noWritableCalendar"
    const val INVALID_EVENT = "invalidEvent"
    const val CALENDAR_APP_UNAVAILABLE = "calendarAppUnavailable"
    const val MISSING_MANIFEST_PERMISSION = "missingManifestPermission"
    const val REQUEST_IN_PROGRESS = "requestInProgress"
    const val UNKNOWN = "unknown"
}

internal fun calendarError(code: String, message: String, details: Any? = null) =
    CalendarFlutterError(code, message, details)

private const val DAY_MILLIS = 24L * 60 * 60 * 1000
private val UTC: TimeZone = TimeZone.getTimeZone("UTC")

// ======================================================================================================================

internal fun validateEvent(event: PlatformEvent, knownZoneIds: Set<String>) {
    if (event.isAllDay) {
        if (event.endMillis < event.startMillis) {
            throw calendarError(ErrorCodes.INVALID_EVENT, "endDate is before startDate.")
        }
    } else if (event.endMillis <= event.startMillis) {
        throw calendarError(ErrorCodes.INVALID_EVENT, "endDate must be after startDate.")
    }
    event.timeZone?.let {
        if (it !in knownZoneIds) throw calendarError(ErrorCodes.INVALID_EVENT, "Unknown time zone: $it.", it)
    }
    if (event.reminderMinutes.any { it < 0 }) {
        throw calendarError(ErrorCodes.INVALID_EVENT, "Reminders must be zero or more minutes before the start.")
    }
    event.recurrence?.let {
        if (it.interval < 1) throw calendarError(ErrorCodes.INVALID_EVENT, "Recurrence interval must be 1 or more.")
        if (it.count != null && it.untilMillis != null) {
            throw calendarError(ErrorCodes.INVALID_EVENT, "Recurrence takes either until or count, not both.")
        }
        if (it.count != null && it.count < 1) {
            throw calendarError(ErrorCodes.INVALID_EVENT, "Recurrence count must be 1 or more.")
        }
    }
}

// ======================================================================================================================

internal data class CalendarRow(
    val id: Long,
    val visible: Boolean,
    val isPrimary: Boolean,
    val syncEvents: Boolean,
    val accessLevel: Int,
)

/** Visible, synced and writable calendars only; the primary one wins. */
internal fun pickCalendar(rows: List<CalendarRow>): Long? =
    rows.filter { it.visible && it.syncEvents && it.accessLevel >= Calendars.CAL_ACCESS_CONTRIBUTOR }
        .sortedByDescending { it.isPrimary }
        .firstOrNull()
        ?.id

// ======================================================================================================================

internal fun locationText(location: PlatformLocation): String {
    val lines = mutableListOf(location.title)
    val address = location.address
    if (!address.isNullOrBlank()) {
        lines += address
    } else if (location.latitude != null && location.longitude != null) {
        lines += String.format(Locale.ROOT, "%.6f, %.6f", location.latitude, location.longitude)
    }
    location.notes?.let { lines += it }
    return lines.filter { it.isNotBlank() }.joinToString("\n")
}

/** Start of the local calendar day of [millis] in [zone], expressed as UTC midnight. */
internal fun utcMidnightOfLocalDay(millis: Long, zone: TimeZone): Long {
    val local = Calendar.getInstance(zone).apply { timeInMillis = millis }
    return Calendar.getInstance(UTC).apply {
        clear()
        set(local.get(Calendar.YEAR), local.get(Calendar.MONTH), local.get(Calendar.DAY_OF_MONTH))
    }.timeInMillis
}

/**
 * CalendarContract wants all-day events at UTC midnight with an exclusive end. An end that is
 * not at local midnight covers its whole day, and the event lasts at least one day.
 */
internal fun allDayUtcRange(startMillis: Long, endMillis: Long, zone: TimeZone): Pair<Long, Long> {
    val start = utcMidnightOfLocalDay(startMillis, zone)
    var end = utcMidnightOfLocalDay(endMillis, zone)
    val endLocal = Calendar.getInstance(zone).apply { timeInMillis = endMillis }
    val endsAtMidnight = endLocal.get(Calendar.HOUR_OF_DAY) == 0 &&
        endLocal.get(Calendar.MINUTE) == 0 &&
        endLocal.get(Calendar.SECOND) == 0 &&
        endLocal.get(Calendar.MILLISECOND) == 0
    if (!endsAtMidnight) end += DAY_MILLIS
    if (end <= start) end = start + DAY_MILLIS
    return start to end
}

internal fun rrule(recurrence: PlatformRecurrence, isAllDay: Boolean, zone: TimeZone): String {
    val frequency = when (recurrence.frequency) {
        PlatformFrequency.DAILY -> "DAILY"
        PlatformFrequency.WEEKLY -> "WEEKLY"
        PlatformFrequency.MONTHLY -> "MONTHLY"
        PlatformFrequency.YEARLY -> "YEARLY"
    }
    val parts = mutableListOf("FREQ=$frequency")
    if (recurrence.interval > 1) parts += "INTERVAL=${recurrence.interval}"
    recurrence.count?.let { parts += "COUNT=$it" }
    recurrence.untilMillis?.let { until ->
        parts += if (isAllDay) {
            val local = Calendar.getInstance(zone).apply { timeInMillis = until }
            "UNTIL=" + String.format(
                Locale.ROOT, "%04d%02d%02d",
                local.get(Calendar.YEAR), local.get(Calendar.MONTH) + 1, local.get(Calendar.DAY_OF_MONTH),
            )
        } else {
            val utc = Calendar.getInstance(UTC).apply { timeInMillis = until }
            "UNTIL=" + String.format(
                Locale.ROOT, "%04d%02d%02dT%02d%02d%02dZ",
                utc.get(Calendar.YEAR), utc.get(Calendar.MONTH) + 1, utc.get(Calendar.DAY_OF_MONTH),
                utc.get(Calendar.HOUR_OF_DAY), utc.get(Calendar.MINUTE), utc.get(Calendar.SECOND),
            )
        }
    }
    return parts.joinToString(";")
}

internal fun availabilityValue(availability: PlatformAvailability): Int = when (availability) {
    PlatformAvailability.BUSY, PlatformAvailability.UNAVAILABLE -> Events.AVAILABILITY_BUSY
    PlatformAvailability.FREE -> Events.AVAILABILITY_FREE
    PlatformAvailability.TENTATIVE -> Events.AVAILABILITY_TENTATIVE
}

internal fun accessLevelValue(level: PlatformAccessLevel): Int = when (level) {
    PlatformAccessLevel.DEFAULT_ACCESS -> Events.ACCESS_DEFAULT
    PlatformAccessLevel.CONFIDENTIAL -> Events.ACCESS_CONFIDENTIAL
    PlatformAccessLevel.PRIVATE_ACCESS -> Events.ACCESS_PRIVATE
    PlatformAccessLevel.PUBLIC_ACCESS -> Events.ACCESS_PUBLIC
}

internal fun statusValue(status: PlatformEventStatus): Int = when (status) {
    PlatformEventStatus.TENTATIVE -> Events.STATUS_TENTATIVE
    PlatformEventStatus.CONFIRMED -> Events.STATUS_CONFIRMED
    PlatformEventStatus.CANCELED -> Events.STATUS_CANCELED
}

// ======================================================================================================================

/** Columns for a direct insert into CalendarContract.Events. */
internal fun eventValues(event: PlatformEvent, calendarId: Long, deviceZone: TimeZone): Map<String, Any> {
    val values = linkedMapOf<String, Any>(
        Events.CALENDAR_ID to calendarId,
        Events.TITLE to event.title,
        Events.ALL_DAY to if (event.isAllDay) 1 else 0,
        Events.HAS_ALARM to if (event.reminderMinutes.isEmpty()) 0 else 1,
    )
    val (start, end) = if (event.isAllDay) {
        allDayUtcRange(event.startMillis, event.endMillis, deviceZone)
    } else {
        event.startMillis to event.endMillis
    }
    values[Events.DTSTART] = start
    values[Events.EVENT_TIMEZONE] = if (event.isAllDay) "UTC" else event.timeZone ?: deviceZone.id

    val recurrence = event.recurrence
    if (recurrence == null) {
        values[Events.DTEND] = end
    } else {
        // A recurring event takes DURATION instead of DTEND.
        values[Events.RRULE] = rrule(recurrence, event.isAllDay, deviceZone)
        values[Events.DURATION] = if (event.isAllDay) {
            "P${(end - start) / DAY_MILLIS}D"
        } else {
            "P${(end - start) / 1000}S"
        }
    }

    event.notes?.let { values[Events.DESCRIPTION] = it }
    event.location?.let { values[Events.EVENT_LOCATION] = locationText(it) }
    event.availability?.let { values[Events.AVAILABILITY] = availabilityValue(it) }
    event.androidAccessLevel?.let { values[Events.ACCESS_LEVEL] = accessLevelValue(it) }
    event.androidStatus?.let { values[Events.STATUS] = statusValue(it) }
    // An opaque ARGB colour arrives as a Long above 2^31; toInt() keeps the bit pattern.
    event.androidEventColor?.let { values[Events.EVENT_COLOR] = it.toInt() }
    return values
}

/** Extras for ACTION_INSERT, limited to the ones CalendarContract documents. */
internal fun editorExtras(event: PlatformEvent, deviceZone: TimeZone): Map<String, Any> {
    val extras = linkedMapOf<String, Any>(
        Events.TITLE to event.title,
        CalendarContract.EXTRA_EVENT_BEGIN_TIME to event.startMillis,
        CalendarContract.EXTRA_EVENT_END_TIME to event.endMillis,
        CalendarContract.EXTRA_EVENT_ALL_DAY to event.isAllDay,
    )
    event.notes?.let { extras[Events.DESCRIPTION] = it }
    event.location?.let { extras[Events.EVENT_LOCATION] = locationText(it) }
    event.recurrence?.let { extras[Events.RRULE] = rrule(it, event.isAllDay, deviceZone) }
    event.availability?.let { extras[Events.AVAILABILITY] = availabilityValue(it) }
    event.androidAccessLevel?.let { extras[Events.ACCESS_LEVEL] = accessLevelValue(it) }
    return extras
}
