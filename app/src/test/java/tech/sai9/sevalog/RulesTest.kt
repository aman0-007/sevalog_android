package tech.sai9.sevalog

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import tech.sai9.sevalog.data.Event
import tech.sai9.sevalog.data.EventLists
import tech.sai9.sevalog.data.EventState
import tech.sai9.sevalog.data.QrCode
import tech.sai9.sevalog.data.stateAt
import tech.sai9.sevalog.ui.hoursLabel
import tech.sai9.sevalog.ui.hoursText
import tech.sai9.sevalog.ui.timeText
import java.time.Instant

class RulesTest {
    private val event = Event("1", "Drive", date = "2026-12-30", startTime = "10:00:00", endTime = "13:00:00", registrationOpen = true)
    private fun at(time: String) = Instant.parse("2026-12-30T${time}:00+05:30".let { java.time.OffsetDateTime.parse(it).toInstant().toString() })

    @Test
    fun `event times are Indian times`() {
        assertEquals(Instant.parse("2026-12-30T04:30:00Z"), event.startsAt)
        assertEquals("10:00 AM – 1:00 PM", event.timeText().replace('\u202f', ' '))
    }

    @Test
    fun `check-in opens 30 minutes before the start and ends with the event`() {
        val mine = event.copy(myStatus = "registered")
        assertEquals(EventState.Registered, mine.stateAt(at("09:29")))
        assertEquals(EventState.CanCheckIn, mine.stateAt(at("09:30")))
        assertEquals(EventState.CanCheckIn, mine.stateAt(at("12:59")))
        assertEquals(EventState.NotRecorded, mine.stateAt(at("13:01")))
    }

    @Test
    fun `check-out stays possible after the end, until it is done`() {
        val present = event.copy(myStatus = "present")
        assertEquals(EventState.CanCheckOut, present.stateAt(at("14:00")))
        assertEquals(EventState.Attended, present.copy(checkOutTime = "x").stateAt(at("14:00")))
        assertEquals(EventState.Attended, present.copy(status = "completed").stateAt(at("14:00")))
    }

    @Test
    fun `registration follows the server's flags`() {
        val now = at("08:00")
        assertEquals(EventState.CanRegister, event.stateAt(now))
        assertEquals(EventState.CanRegister, event.copy(myStatus = "withdrawn").stateAt(now))
        assertEquals(EventState.CanJoinWaitlist, event.copy(isFull = true).stateAt(now))
        assertEquals(EventState.RegistrationClosed, event.copy(registrationOpen = false).stateAt(now))
        assertEquals(EventState.Waitlisted, event.copy(myStatus = "waitlisted").stateAt(now))
        assertEquals(EventState.Cancelled, event.copy(myStatus = "registered", status = "cancelled").stateAt(now))
        assertEquals(EventState.Ended, event.stateAt(at("13:01")))
    }

    @Test
    fun `lists are sorted by nearness`() {
        val next = event.copy(id = "2", date = "2026-12-31", myStatus = "registered")
        val old = event.copy(id = "3", date = "2026-12-01")
        val older = event.copy(id = "4", date = "2026-11-01")
        val lists = EventLists(listOf(next, older, event, old), at("08:00"))
        assertEquals(listOf("1", "2"), lists.upcoming.map { it.id })
        assertEquals(listOf("2"), lists.mine.map { it.id })
        assertEquals(listOf("3", "4"), lists.past.map { it.id })
    }

    @Test
    fun `a code knows whether it is for check-in or check-out`() {
        assertEquals(QrCode.Action.CheckIn, QrCode.parse(qr("checkin"))?.action)
        assertEquals(QrCode.Action.CheckOut, QrCode.parse(" ${qr("checkout")}\n")?.action)
    }

    @Test
    fun `other codes are refused`() {
        for (text in listOf("", "https://example.org/a.b.c", "a.b.c", "1.2", qr("other"), "x.${"é".repeat(5)}.y")) assertNull(text, QrCode.parse(text))
    }

    @Test
    fun `hours without useless zeros`() {
        assertEquals("3", hoursText(3.0))
        assertEquals("2.5", hoursText(2.50))
        assertEquals("100", hoursText(100.0))
        assertEquals("0", hoursText(null))
        assertEquals("1 hour", hoursLabel(1.0))
    }
}
