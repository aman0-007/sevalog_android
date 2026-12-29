package tech.sai9.sevalog.ui

import tech.sai9.sevalog.data.Event
import tech.sai9.sevalog.data.INDIA
import java.math.BigDecimal
import java.math.RoundingMode
import java.time.Instant
import java.time.format.DateTimeFormatter
import java.util.Locale

private fun format(pattern: String) = DateTimeFormatter.ofPattern(pattern, Locale.ENGLISH).withZone(INDIA)

private val DAY = format("EEE, d MMM yyyy")
private val LONG_DAY = format("EEEE, d MMMM")
private val WEEKDAY = format("EEE")
private val MONTH = format("MMM")
private val DAY_NUMBER = format("dd")
private val TIME = format("h:mm a")
private val DAY_AND_TIME = format("d MMM, h:mm a")

fun Event.dayText(): String = DAY.format(startsAt)
fun Event.timeText(): String = listOfNotNull(startTime?.let { startsAt }, endTime?.let { endsAt }).joinToString(" – ") { TIME.format(it) }
fun Event.monthText(): String = MONTH.format(startsAt).uppercase()
fun Event.dayNumber(): String = DAY_NUMBER.format(startsAt)
fun Event.weekdayText(): String = WEEKDAY.format(startsAt)
fun Instant.longDayText(): String = LONG_DAY.format(this)
fun Instant.dayText(): String = DAY.format(this)
fun Instant.dayAndTimeText(): String = DAY_AND_TIME.format(this)

/** 3.0 → "3", 2.50 → "2.5" */
fun hoursText(hours: Double?): String =
    BigDecimal(hours ?: 0.0).setScale(2, RoundingMode.HALF_UP).stripTrailingZeros().toPlainString()

fun hoursLabel(hours: Double?): String = hoursText(hours).let { if (it == "1") "1 hour" else "$it hours" }
