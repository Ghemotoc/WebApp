/*
 * Emails about messages and their quiet hours (S1-E16-37; the website's messageEmails.ts, idea 6 of
 * bundle IDEAS-2).
 * Who calls it: MemberSettingsRepository reads and saves it; Settings › Messages draws it.
 * What it calls next: nothing.
 */
package tech.ghemotoc.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable

private const val HALF_HOUR = 30
private const val HOUR = 60
private const val DAY = 24 * HOUR

/** The latest start and the earliest end the database takes under 18 (Q50), in minutes. */
private const val LATEST_START = 22 * HOUR
private const val EARLIEST_END = 7 * HOUR
private const val NOON = 12 * HOUR

/**
 * The member's choices. The defaults are the safest reading of an answer without them: emails on,
 * quiet hours on and kept.
 *
 * @property quietFrom when quiet hours start, such as "21:00".
 * @property mustKeepQuietHours under 18, or age unknown: quiet hours stay on and cover 22:00 to 07:00.
 */
@Serializable
data class MessageEmails(
    @SerialName("emails_on") val areOn: Boolean = true,
    @SerialName("quiet_hours_on") val hasQuietHours: Boolean = true,
    @SerialName("quiet_from") val quietFrom: String = "21:00",
    @SerialName("quiet_until") val quietUntil: String = "07:00",
    @SerialName("must_keep_quiet_hours") val mustKeepQuietHours: Boolean = true,
) {
    /** Whether the hours count now. */
    val showsHours: Boolean get() = mustKeepQuietHours || hasQuietHours

    /**
     * The starts that can be picked: every half hour the database takes, and the one in use. The end
     * is left out, because quiet hours can't start and end together.
     */
    fun startTimes(): List<String> =
        times(if (mustKeepQuietHours) NOON..LATEST_START else 0..<DAY, inUse = quietFrom, other = quietUntil)

    /** The ends that can be picked, in the same way. */
    fun endTimes(): List<String> =
        times(if (mustKeepQuietHours) EARLIEST_END..NOON else 0..<DAY, inUse = quietUntil, other = quietFrom)
}

/** The half hours in [range], with the one in use, in order. */
private fun times(range: IntRange, inUse: String, other: String): List<String> =
    ((range step HALF_HOUR).map(::timeText) + inUse).distinct().filter { it != other }.sorted()

/** Minutes after midnight as "HH:MM", the way the database writes a time. */
private fun timeText(minutes: Int): String =
    "${(minutes / HOUR).toString().padStart(2, '0')}:${(minutes % HOUR).toString().padStart(2, '0')}"
