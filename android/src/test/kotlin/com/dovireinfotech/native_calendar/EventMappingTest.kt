package com.dovireinfotech.native_calendar

import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

internal class EventMappingTest {
    private val kolkata = TimeZone.getTimeZone("Asia/Kolkata")
    private val losAngeles = TimeZone.getTimeZone("America/Los_Angeles")
    private val zones = TimeZone.getAvailableIDs().toSet()
    private val hour = 60L * 60 * 1000
    private val day = 24 * hour

    private fun millis(zone: TimeZone, year: Int, month: Int, dayOfMonth: Int, hourOfDay: Int = 0, minute: Int = 0) =
        Calendar.getInstance(zone).apply {
            clear()
            set(year, month - 1, dayOfMonth, hourOfDay, minute)
        }.timeInMillis

    private fun utc(year: Int, month: Int, dayOfMonth: Int) = millis(TimeZone.getTimeZone("UTC"), year, month, dayOfMonth)

    private fun event(
        start: Long = millis(kolkata, 2027, 3, 4, 9),
        end: Long = start + hour,
        isAllDay: Boolean = false,
        reminders: List<Long> = emptyList(),
        timeZone: String? = null,
        recurrence: PlatformRecurrence? = null,
    ) = PlatformEvent(
        title = "Review",
        startMillis = start,
        endMillis = end,
        isAllDay = isAllDay,
        reminderMinutes = reminders,
        timeZone = timeZone,
        recurrence = recurrence,
    )

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun validate_acceptsAValidEvent() {
        validateEvent(event(timeZone = "Europe/Berlin", reminders = listOf(0, 15)), zones)
    }

    @Test
    fun validate_rejectsAnEndAtOrBeforeTheStart() {
        val start = millis(kolkata, 2027, 3, 4, 9)
        for (end in listOf(start, start - 1)) {
            val error = assertFailsWith<CalendarFlutterError> { validateEvent(event(start = start, end = end), zones) }
            assertEquals(ErrorCodes.INVALID_EVENT, error.code)
        }
    }

    @Test
    fun validate_letsAnAllDayEventEndOnItsStart() {
        val start = millis(kolkata, 2027, 3, 4)
        validateEvent(event(start = start, end = start, isAllDay = true), zones)
    }

    @Test
    fun validate_rejectsAnUnknownTimeZone() {
        val error = assertFailsWith<CalendarFlutterError> { validateEvent(event(timeZone = "Mars/Olympus"), zones) }
        assertEquals("Mars/Olympus", error.details)
    }

    @Test
    fun validate_rejectsNegativeReminders() {
        assertFailsWith<CalendarFlutterError> { validateEvent(event(reminders = listOf(-5)), zones) }
    }

    @Test
    fun validate_rejectsBadRecurrence() {
        val bad = listOf(
            PlatformRecurrence(PlatformFrequency.DAILY, interval = 0),
            PlatformRecurrence(PlatformFrequency.DAILY, interval = 1, untilMillis = 1, count = 2),
            PlatformRecurrence(PlatformFrequency.DAILY, interval = 1, count = 0),
        )
        for (rule in bad) {
            assertFailsWith<CalendarFlutterError> { validateEvent(event(recurrence = rule), zones) }
        }
    }

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun pickCalendar_prefersThePrimaryWritableCalendar() {
        val rows = listOf(
            CalendarRow(id = 1, visible = true, isPrimary = false, syncEvents = true, accessLevel = 700),
            CalendarRow(id = 2, visible = true, isPrimary = true, syncEvents = true, accessLevel = 700),
        )
        assertEquals(2L, pickCalendar(rows))
    }

    @Test
    fun pickCalendar_skipsHiddenUnsyncedAndReadOnlyCalendars() {
        val rows = listOf(
            CalendarRow(id = 1, visible = false, isPrimary = true, syncEvents = true, accessLevel = 700),
            CalendarRow(id = 2, visible = true, isPrimary = true, syncEvents = false, accessLevel = 700),
            CalendarRow(id = 3, visible = true, isPrimary = true, syncEvents = true, accessLevel = 200),
            CalendarRow(id = 4, visible = true, isPrimary = false, syncEvents = true, accessLevel = 500),
        )
        assertEquals(4L, pickCalendar(rows))
    }

    @Test
    fun pickCalendar_returnsNullWithoutAWritableCalendar() {
        assertNull(pickCalendar(emptyList()))
        assertNull(pickCalendar(listOf(CalendarRow(1, visible = true, isPrimary = true, syncEvents = true, accessLevel = 100))))
    }

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun allDay_mapsTheLocalDateToUtcMidnight() {
        // 2027-03-04 00:00 in Kolkata is 2027-03-03 18:30 UTC: a naive conversion lands on the wrong day.
        val start = millis(kolkata, 2027, 3, 4)
        assertEquals(utc(2027, 3, 4) to utc(2027, 3, 5), allDayUtcRange(start, start + hour, kolkata))
    }

    @Test
    fun allDay_worksWestOfUtc() {
        val start = millis(losAngeles, 2027, 12, 25)
        assertEquals(utc(2027, 12, 25) to utc(2027, 12, 26), allDayUtcRange(start, start, losAngeles))
    }

    @Test
    fun allDay_anEndAtMidnightIsExclusive() {
        val start = millis(kolkata, 2027, 3, 4)
        val end = millis(kolkata, 2027, 3, 6)
        assertEquals(utc(2027, 3, 4) to utc(2027, 3, 6), allDayUtcRange(start, end, kolkata))
    }

    @Test
    fun allDay_anEndDuringADayCoversThatDay() {
        val start = millis(kolkata, 2027, 3, 4)
        val end = millis(kolkata, 2027, 3, 5, 10)
        assertEquals(utc(2027, 3, 4) to utc(2027, 3, 6), allDayUtcRange(start, end, kolkata))
    }

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun rrule_writesFrequencyIntervalAndCount() {
        assertEquals("FREQ=WEEKLY;INTERVAL=2;COUNT=5", rrule(PlatformRecurrence(PlatformFrequency.WEEKLY, 2, count = 5), false, kolkata))
        assertEquals("FREQ=DAILY", rrule(PlatformRecurrence(PlatformFrequency.DAILY, 1), false, kolkata))
    }

    @Test
    fun rrule_writesUntilInUtcForTimedEvents() {
        val until = millis(kolkata, 2027, 6, 1, 9)
        assertEquals(
            "FREQ=MONTHLY;UNTIL=20270601T033000Z",
            rrule(PlatformRecurrence(PlatformFrequency.MONTHLY, 1, untilMillis = until), false, kolkata),
        )
    }

    @Test
    fun rrule_writesUntilAsADateForAllDayEvents() {
        val until = millis(kolkata, 2027, 6, 1)
        assertEquals(
            "FREQ=YEARLY;UNTIL=20270601",
            rrule(PlatformRecurrence(PlatformFrequency.YEARLY, 1, untilMillis = until), true, kolkata),
        )
    }

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun locationText_joinsTitleAddressAndNotes() {
        val text = locationText(PlatformLocation("HQ", address = "1 Main St", notes = "Gate B", latitude = 1.0, longitude = 2.0))
        assertEquals("HQ\n1 Main St\nGate B", text)
    }

    @Test
    fun numbersUseDotsUnderAGermanDefaultLocale() {
        val saved = Locale.getDefault()
        Locale.setDefault(Locale.GERMANY)
        try {
            assertEquals("HQ\n48.123456, 11.500000", locationText(PlatformLocation("HQ", latitude = 48.123456, longitude = 11.5)))
            val until = millis(kolkata, 2027, 6, 1, 9)
            assertEquals(
                "FREQ=DAILY;UNTIL=20270601T033000Z",
                rrule(PlatformRecurrence(PlatformFrequency.DAILY, 1, untilMillis = until), false, kolkata),
            )
        } finally {
            Locale.setDefault(saved)
        }
    }

    @Test
    fun locationText_usesCoordinatesWhenThereIsNoAddress() {
        assertEquals("HQ\n52.500000, 13.400000", locationText(PlatformLocation("HQ", latitude = 52.5, longitude = 13.4)))
    }

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun eventValues_aTimedEventGetsDtendAndTheDeviceZone() {
        val e = event()
        val values = eventValues(e, calendarId = 3, deviceZone = kolkata)
        assertEquals(3L, values["calendar_id"])
        assertEquals("Review", values["title"])
        assertEquals(e.startMillis, values["dtstart"])
        assertEquals(e.endMillis, values["dtend"])
        assertEquals("Asia/Kolkata", values["eventTimezone"])
        assertEquals(0, values["allDay"])
        assertEquals(0, values["hasAlarm"])
        assertFalse("duration" in values)
        assertFalse("rrule" in values)
    }

    @Test
    fun eventValues_anExplicitTimeZoneWins() {
        assertEquals("Europe/Berlin", eventValues(event(timeZone = "Europe/Berlin"), 1, kolkata)["eventTimezone"])
    }

    @Test
    fun eventValues_anAllDayEventUsesUtc() {
        val start = millis(kolkata, 2027, 3, 4)
        val values = eventValues(event(start = start, end = start + hour, isAllDay = true, timeZone = "Europe/Berlin"), 1, kolkata)
        assertEquals("UTC", values["eventTimezone"])
        assertEquals(1, values["allDay"])
        assertEquals(utc(2027, 3, 4), values["dtstart"])
        assertEquals(utc(2027, 3, 5), values["dtend"])
    }

    @Test
    fun eventValues_aRecurringEventUsesDurationInsteadOfDtend() {
        val values = eventValues(event(recurrence = PlatformRecurrence(PlatformFrequency.WEEKLY, 1, count = 3)), 1, kolkata)
        assertEquals("FREQ=WEEKLY;COUNT=3", values["rrule"])
        assertEquals("P3600S", values["duration"])
        assertFalse("dtend" in values)
    }

    @Test
    fun eventValues_aRecurringAllDayEventUsesDays() {
        val start = millis(kolkata, 2027, 3, 4)
        val end = millis(kolkata, 2027, 3, 6)
        val values = eventValues(
            event(start = start, end = end, isAllDay = true, recurrence = PlatformRecurrence(PlatformFrequency.YEARLY, 1)),
            1,
            kolkata,
        )
        assertEquals("P2D", values["duration"])
    }

    @Test
    fun eventValues_anOpaqueColourKeepsItsBits() {
        val values = eventValues(event().copy(androidEventColor = 0xFF2196F3), 1, kolkata)
        assertEquals(0xFF2196F3.toInt(), values["eventColor"])
    }

    @Test
    fun eventValues_mapsOptionalColumns() {
        val values = eventValues(
            event(reminders = listOf(10)).copy(
                notes = "Agenda",
                location = PlatformLocation("Room 1"),
                availability = PlatformAvailability.UNAVAILABLE,
                androidAccessLevel = PlatformAccessLevel.PRIVATE_ACCESS,
                androidStatus = PlatformEventStatus.TENTATIVE,
            ),
            1,
            kolkata,
        )
        assertEquals("Agenda", values["description"])
        assertEquals("Room 1", values["eventLocation"])
        assertEquals(0, values["availability"])
        assertEquals(2, values["accessLevel"])
        assertEquals(0, values["eventStatus"])
        assertEquals(1, values["hasAlarm"])
    }

    // ------------------------------------------------------------------------------------------------------------------

    @Test
    fun editorExtras_useOnlyDocumentedKeys() {
        val extras = editorExtras(
            event(recurrence = PlatformRecurrence(PlatformFrequency.DAILY, 1)).copy(
                notes = "Agenda",
                location = PlatformLocation("Room 1"),
                availability = PlatformAvailability.FREE,
                androidAccessLevel = PlatformAccessLevel.PUBLIC_ACCESS,
            ),
            kolkata,
        )
        assertEquals(
            setOf("title", "beginTime", "endTime", "allDay", "description", "eventLocation", "rrule", "availability", "accessLevel"),
            extras.keys,
        )
        assertEquals(false, extras["allDay"])
        assertEquals(1, extras["availability"])
        assertEquals(3, extras["accessLevel"])
        assertTrue(extras["beginTime"] is Long)
    }

    @Test
    fun editorExtras_leaveRemindersOut() {
        assertFalse(editorExtras(event(reminders = listOf(15)), kolkata).keys.any { it.contains("alarm", ignoreCase = true) || it.contains("reminder", ignoreCase = true) })
    }
}
