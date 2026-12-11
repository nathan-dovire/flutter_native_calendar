package com.dovireinfotech.native_calendar

import android.provider.CalendarContract
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.Locale
import java.util.TimeZone

/**
 * Maps the event map sent by Dart to CalendarContract columns and insert intent extras.
 *
 * Free of Android runtime types, so it runs in JVM unit tests: it only reads compile-time
 * column name constants and returns plain maps that the plugin copies into ContentValues or an
 * Intent.
 */
internal object EventMapping {
    const val HOUR_MS = 60L * 60L * 1000L
    const val DAY_MS = 24L * HOUR_MS
    const val DEFAULT_REMINDER_MINUTES = 15

    private val UTC: TimeZone = TimeZone.getTimeZone("UTC")

    // A Dart int crosses the channel as Integer or Long depending on its size.
    fun toLong(value: Any?): Long? = (value as? Number)?.toLong()

    fun toInt(value: Any?): Int? = (value as? Number)?.toInt()

    fun defaultEnd(startMillis: Long): Long = startMillis + HOUR_MS

    /**
     * Returns DTSTART and DTEND for an all-day event: UTC midnights that cover the calendar dates
     * of [startMillis] and [endMillis] in [zone]. An end at local midnight is exclusive, and a
     * missing end, or one not after the start, gives a single day.
     */
    fun allDayRange(startMillis: Long, endMillis: Long?, zone: TimeZone): Pair<Long, Long> {
        val start = utcMidnightOfLocalDate(startMillis, zone)
        val lastDay = if (endMillis != null && endMillis > startMillis) {
            utcMidnightOfLocalDate(endMillis - 1, zone)
        } else {
            start
        }
        return start to lastDay + DAY_MS
    }

    fun utcMidnightOfLocalDate(millis: Long, zone: TimeZone): Long {
        val local = GregorianCalendar(zone).apply { timeInMillis = millis }
        return GregorianCalendar(UTC).apply {
            clear()
            set(local.get(Calendar.YEAR), local.get(Calendar.MONTH), local.get(Calendar.DAY_OF_MONTH))
        }.timeInMillis
    }

    fun reminderMinutes(androidSettings: Map<*, *>?): List<Int> {
        val hasAlarm = androidSettings?.get("hasAlarm") as? Boolean ?: true
        if (!hasAlarm) return emptyList()
        val minutes = androidSettings?.get("reminderMinutes") as? List<*>
            ?: return listOf(DEFAULT_REMINDER_MINUTES)
        return minutes.map(::parseReminderMinutes)
    }

    fun parseReminderMinutes(value: Any?): Int = when (value) {
        is Number -> value.toInt()
        is String -> value.toIntOrNull() ?: DEFAULT_REMINDER_MINUTES
        else -> DEFAULT_REMINDER_MINUTES
    }

    /** Values for a direct insert into CalendarContract.Events. */
    fun eventValues(eventData: Map<*, *>, calendarId: Long, deviceZone: TimeZone): Map<String, Any> {
        val settings = eventData["androidSettings"] as? Map<*, *>
        val start = requireNotNull(toLong(eventData["startDate"])) { "startDate is required" }
        val end = toLong(eventData["endDate"])
        val isAllDay = eventData["isAllDay"] as? Boolean ?: false

        val values = linkedMapOf<String, Any>()
        values[CalendarContract.Events.CALENDAR_ID] = calendarId
        values[CalendarContract.Events.TITLE] = eventData["title"] as String
        (eventData["description"] as? String)?.let { values[CalendarContract.Events.DESCRIPTION] = it }
        eventData["location"]?.let { values[CalendarContract.Events.EVENT_LOCATION] = formatLocation(it) }

        if (isAllDay) {
            // CalendarContract requires UTC midnights and the UTC time zone for all-day events.
            val (dtStart, dtEnd) = allDayRange(start, end, deviceZone)
            values[CalendarContract.Events.DTSTART] = dtStart
            values[CalendarContract.Events.DTEND] = dtEnd
            values[CalendarContract.Events.ALL_DAY] = 1
            values[CalendarContract.Events.EVENT_TIMEZONE] = "UTC"
        } else {
            values[CalendarContract.Events.DTSTART] = start
            values[CalendarContract.Events.DTEND] = end ?: defaultEnd(start)
            values[CalendarContract.Events.ALL_DAY] = 0
            values[CalendarContract.Events.EVENT_TIMEZONE] =
                eventData["timeZone"] as? String ?: deviceZone.id
        }

        values[CalendarContract.Events.STATUS] = toInt(settings?.get("eventStatus")) ?: 1
        values[CalendarContract.Events.ACCESS_LEVEL] = toInt(settings?.get("visibility")) ?: 0
        toInt(settings?.get("eventColor"))?.let { values[CalendarContract.Events.EVENT_COLOR] = it }
        values[CalendarContract.Events.HAS_ALARM] = if (reminderMinutes(settings).isEmpty()) 0 else 1
        return values
    }

    /** Extras for an ACTION_INSERT intent. Only extras the calendar provider documents. */
    fun insertIntentExtras(eventData: Map<*, *>): Map<String, Any> {
        val settings = eventData["androidSettings"] as? Map<*, *>
        val extras = linkedMapOf<String, Any>()
        extras[CalendarContract.Events.TITLE] = eventData["title"] as String
        (eventData["description"] as? String)?.let { extras[CalendarContract.Events.DESCRIPTION] = it }
        eventData["location"]?.let { extras[CalendarContract.Events.EVENT_LOCATION] = formatLocation(it) }
        extras[CalendarContract.EXTRA_EVENT_BEGIN_TIME] =
            requireNotNull(toLong(eventData["startDate"])) { "startDate is required" }
        toLong(eventData["endDate"])?.let { extras[CalendarContract.EXTRA_EVENT_END_TIME] = it }
        extras[CalendarContract.EXTRA_EVENT_ALL_DAY] = eventData["isAllDay"] as? Boolean ?: false
        (eventData["timeZone"] as? String)?.let { extras[CalendarContract.Events.EVENT_TIMEZONE] = it }
        toInt(settings?.get("visibility"))?.let { extras[CalendarContract.Events.ACCESS_LEVEL] = it }
        return extras
    }

    fun formatLocation(locationData: Any): String = when (locationData) {
        is String -> locationData
        is Map<*, *> -> {
            val parts = mutableListOf<String>()
            (locationData["title"] as? String)?.let { parts.add(it) }
            (locationData["address"] as? String)?.takeIf { it.isNotEmpty() }?.let { parts.add(it) }
            val latitude = (locationData["latitude"] as? Number)?.toDouble()
            val longitude = (locationData["longitude"] as? Number)?.toDouble()
            if (latitude != null && longitude != null) {
                // Locale.ROOT: a decimal comma would make "48,123456, 11,123456" unreadable.
                val lat = String.format(Locale.ROOT, "%.6f", latitude)
                val lng = String.format(Locale.ROOT, "%.6f", longitude)
                parts.add("Coordinates: $lat, $lng")
            }
            (locationData["notes"] as? String)?.takeIf { it.isNotEmpty() }?.let { parts.add(it) }
            parts.joinToString("\n")
        }
        else -> locationData.toString()
    }
}
