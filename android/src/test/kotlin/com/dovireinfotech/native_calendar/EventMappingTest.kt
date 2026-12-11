package com.dovireinfotech.native_calendar

import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZoneOffset
import java.util.Locale
import java.util.TimeZone
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNull

internal class EventMappingTest {
    private val kolkata = TimeZone.getTimeZone("Asia/Kolkata")
    private val losAngeles = TimeZone.getTimeZone("America/Los_Angeles")

    private fun localMillis(zone: TimeZone, dateTime: LocalDateTime): Long =
        dateTime.atZone(ZoneId.of(zone.id)).toInstant().toEpochMilli()

    private fun utcMidnight(date: LocalDate): Long =
        date.atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()

    // --------------------------------------------------------------------------------------------------------------

    @Test
    fun numbersAreReadFromIntegerAndLong() {
        assertEquals(42L, EventMapping.toLong(42))
        assertEquals(1_800_000_000_000L, EventMapping.toLong(1_800_000_000_000L))
        assertEquals(7, EventMapping.toInt(7L))
        assertNull(EventMapping.toLong("42"))
        assertNull(EventMapping.toInt(null))
    }

    @Test
    fun opaqueArgbColorSentAsLongBecomesItsSignedInt() {
        val values = EventMapping.eventValues(
            mapOf(
                "title" to "t",
                "startDate" to 1_800_000_000_000L,
                "androidSettings" to mapOf("eventColor" to 0xFF2196F3L),
            ),
            calendarId = 3L,
            deviceZone = kolkata,
        )
        assertEquals(0xFF2196F3L.toInt(), values["eventColor"])
    }

    // --------------------------------------------------------------------------------------------------------------

    @Test
    fun timedEventWithoutEndLastsOneHour() {
        val start = 1_800_000_000_000L
        val values = EventMapping.eventValues(
            mapOf("title" to "t", "startDate" to start, "endDate" to null),
            calendarId = 3L,
            deviceZone = kolkata,
        )
        assertEquals(start, values["dtstart"])
        assertEquals(start + 3_600_000L, values["dtend"])
        assertEquals(0, values["allDay"])
        assertEquals("Asia/Kolkata", values["eventTimezone"])
        assertEquals(3L, values["calendar_id"])
    }

    @Test
    fun timedEventKeepsGivenEndAndTimeZone() {
        val values = EventMapping.eventValues(
            mapOf(
                "title" to "t",
                "startDate" to 1_800_000_000_000L,
                "endDate" to 1_800_000_900_000L,
                "timeZone" to "Europe/Berlin",
            ),
            calendarId = 3L,
            deviceZone = kolkata,
        )
        assertEquals(1_800_000_900_000L, values["dtend"])
        assertEquals("Europe/Berlin", values["eventTimezone"])
    }

    @Test
    fun smallTimestampSentAsIntegerIsAccepted() {
        val values = EventMapping.eventValues(
            mapOf("title" to "t", "startDate" to 1_000),
            calendarId = 3L,
            deviceZone = kolkata,
        )
        assertEquals(1_000L, values["dtstart"])
    }

    @Test
    fun missingStartFails() {
        assertFailsWith<IllegalArgumentException> {
            EventMapping.eventValues(mapOf("title" to "t"), calendarId = 3L, deviceZone = kolkata)
        }
    }

    // --------------------------------------------------------------------------------------------------------------

    @Test
    fun allDayEventUsesUtcMidnightsOfTheLocalDate() {
        val start = localMillis(kolkata, LocalDateTime.of(2026, 12, 25, 0, 0))
        val values = EventMapping.eventValues(
            mapOf("title" to "t", "startDate" to start, "isAllDay" to true, "timeZone" to "Asia/Kolkata"),
            calendarId = 3L,
            deviceZone = kolkata,
        )
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 25)), values["dtstart"])
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 26)), values["dtend"])
        assertEquals(1, values["allDay"])
        assertEquals("UTC", values["eventTimezone"])
    }

    @Test
    fun allDayLateEveningWestOfUtcStaysOnTheLocalDate() {
        // 23:00 on 25 Dec in Los Angeles is already 26 Dec in UTC.
        val start = localMillis(losAngeles, LocalDateTime.of(2026, 12, 25, 23, 0))
        val (dtStart, dtEnd) = EventMapping.allDayRange(start, null, losAngeles)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 25)), dtStart)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 26)), dtEnd)
    }

    @Test
    fun allDayEndAtNextLocalMidnightIsOneDay() {
        val start = localMillis(kolkata, LocalDateTime.of(2026, 12, 25, 0, 0))
        val end = localMillis(kolkata, LocalDateTime.of(2026, 12, 26, 0, 0))
        val (dtStart, dtEnd) = EventMapping.allDayRange(start, end, kolkata)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 25)), dtStart)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 26)), dtEnd)
    }

    @Test
    fun allDayEndEqualToStartIsOneDay() {
        val start = localMillis(kolkata, LocalDateTime.of(2026, 12, 25, 0, 0))
        val (_, dtEnd) = EventMapping.allDayRange(start, start, kolkata)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 26)), dtEnd)
    }

    @Test
    fun allDayEndDuringALaterDayIncludesThatDay() {
        val start = localMillis(kolkata, LocalDateTime.of(2026, 12, 25, 9, 0))
        val end = localMillis(kolkata, LocalDateTime.of(2026, 12, 27, 10, 0))
        val (dtStart, dtEnd) = EventMapping.allDayRange(start, end, kolkata)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 25)), dtStart)
        assertEquals(utcMidnight(LocalDate.of(2026, 12, 28)), dtEnd)
    }

    @Test
    fun allDayAcrossDaylightSavingChange() {
        // Los Angeles moves to daylight time on 8 March 2026.
        val start = localMillis(losAngeles, LocalDateTime.of(2026, 3, 8, 0, 0))
        val end = localMillis(losAngeles, LocalDateTime.of(2026, 3, 9, 0, 0))
        val (dtStart, dtEnd) = EventMapping.allDayRange(start, end, losAngeles)
        assertEquals(utcMidnight(LocalDate.of(2026, 3, 8)), dtStart)
        assertEquals(utcMidnight(LocalDate.of(2026, 3, 9)), dtEnd)
    }

    // --------------------------------------------------------------------------------------------------------------

    @Test
    fun remindersDefaultToFifteenMinutes() {
        assertEquals(listOf(15), EventMapping.reminderMinutes(null))
        assertEquals(listOf(15), EventMapping.reminderMinutes(mapOf("reminderMinutes" to null)))
    }

    @Test
    fun remindersFollowTheSettings() {
        assertEquals(listOf(10, 60), EventMapping.reminderMinutes(mapOf("reminderMinutes" to listOf(10, 60L))))
        assertEquals(emptyList(), EventMapping.reminderMinutes(mapOf("reminderMinutes" to emptyList<Int>())))
        assertEquals(
            emptyList(),
            EventMapping.reminderMinutes(mapOf("hasAlarm" to false, "reminderMinutes" to listOf(10))),
        )
    }

    @Test
    fun hasAlarmMatchesTheReminders() {
        val base = mapOf("title" to "t", "startDate" to 1_800_000_000_000L)
        val withDefault = EventMapping.eventValues(base, 3L, kolkata)
        val withNone = EventMapping.eventValues(
            base + ("androidSettings" to mapOf("hasAlarm" to false)),
            3L,
            kolkata,
        )
        assertEquals(1, withDefault["hasAlarm"])
        assertEquals(0, withNone["hasAlarm"])
    }

    @Test
    fun statusAndAccessLevelComeFromTheSettings() {
        val values = EventMapping.eventValues(
            mapOf(
                "title" to "t",
                "startDate" to 1_800_000_000_000L,
                "androidSettings" to mapOf("eventStatus" to 0, "visibility" to 2L),
            ),
            calendarId = 3L,
            deviceZone = kolkata,
        )
        assertEquals(0, values["eventStatus"])
        assertEquals(2, values["accessLevel"])
    }

    // --------------------------------------------------------------------------------------------------------------

    @Test
    fun insertIntentSendsOnlyDocumentedExtras() {
        val extras = EventMapping.insertIntentExtras(
            mapOf(
                "title" to "t",
                "description" to "d",
                "startDate" to 1_800_000_000_000L,
                "endDate" to null,
                "isAllDay" to false,
                "androidSettings" to mapOf(
                    "visibility" to 2,
                    "hasAlarm" to true,
                    "reminderMinutes" to listOf(10),
                ),
            )
        )
        assertEquals(
            mapOf<String, Any>(
                "title" to "t",
                "description" to "d",
                "beginTime" to 1_800_000_000_000L,
                "allDay" to false,
                "accessLevel" to 2,
            ),
            extras,
        )
        assertFalse(extras.containsKey("hasAlarm"))
        assertFalse(extras.containsKey("reminderMinutes"))
    }

    @Test
    fun insertIntentWithoutSettingsHasNoAccessLevel() {
        val extras = EventMapping.insertIntentExtras(
            mapOf("title" to "t", "startDate" to 1_000, "endDate" to 2_000, "isAllDay" to true)
        )
        assertEquals(1_000L, extras["beginTime"])
        assertEquals(2_000L, extras["endTime"])
        assertEquals(true, extras["allDay"])
        assertFalse(extras.containsKey("accessLevel"))
    }

    // --------------------------------------------------------------------------------------------------------------

    @Test
    fun structuredLocationIsFlattenedToText() {
        val text = EventMapping.formatLocation(
            mapOf("title" to "HQ", "address" to "", "latitude" to null, "longitude" to null, "notes" to "Gate 2")
        )
        assertEquals("HQ\nGate 2", text)
    }

    @Test
    fun coordinatesUseADecimalPointInEveryLocale() {
        val saved = Locale.getDefault()
        Locale.setDefault(Locale.GERMANY)
        try {
            val text = EventMapping.formatLocation(
                mapOf("title" to "HQ", "latitude" to 48.1234561, "longitude" to 11.5)
            )
            assertEquals("HQ\nCoordinates: 48.123456, 11.500000", text)
        } finally {
            Locale.setDefault(saved)
        }
    }
}
