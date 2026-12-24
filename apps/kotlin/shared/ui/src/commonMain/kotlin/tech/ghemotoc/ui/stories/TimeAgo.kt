/*
 * "2 hours ago" / "acum 2 ore" for a moment the database sent (APPS-HUB-1; Kotlin port of the
 * website's src/features/comments/lib/timeAgo.ts).
 * Who calls it: every list of stories and chapters; the rows show the short words at their end.
 * What it calls next: the plural texts in src/locales appHome.json.
 *
 * The website asks the browser for these words. Kotlin has no such service on both phones, so the
 * words are texts of our own, with Romanian's three plural forms.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.runtime.Composable
import kotlin.time.Clock
import kotlin.time.Duration
import kotlin.time.Instant
import org.jetbrains.compose.resources.PluralStringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appHome__agoShort__days
import tech.ghemotoc.ui.resources.appHome__agoShort__hours
import tech.ghemotoc.ui.resources.appHome__agoShort__minutes
import tech.ghemotoc.ui.resources.appHome__agoShort__months
import tech.ghemotoc.ui.resources.appHome__agoShort__now
import tech.ghemotoc.ui.resources.appHome__agoShort__weeks
import tech.ghemotoc.ui.resources.appHome__agoShort__years
import tech.ghemotoc.ui.resources.appHome__ago__days
import tech.ghemotoc.ui.resources.appHome__ago__hours
import tech.ghemotoc.ui.resources.appHome__ago__minutes
import tech.ghemotoc.ui.resources.appHome__ago__months
import tech.ghemotoc.ui.resources.appHome__ago__now
import tech.ghemotoc.ui.resources.appHome__ago__weeks
import tech.ghemotoc.ui.resources.appHome__ago__years

private const val SECONDS_IN_A_MINUTE = 60L
private const val SECONDS_IN_AN_HOUR = 3_600L
private const val SECONDS_IN_A_DAY = 86_400L

/** The units a time is told in, largest first, with the website's lengths. */
enum class AgoUnit(val seconds: Long) {
    YEARS(365 * SECONDS_IN_A_DAY),
    MONTHS(30 * SECONDS_IN_A_DAY),
    WEEKS(7 * SECONDS_IN_A_DAY),
    DAYS(SECONDS_IN_A_DAY),
    HOURS(SECONDS_IN_AN_HOUR),
    MINUTES(SECONDS_IN_A_MINUTE),
}

/** How long ago something was: [count] of [unit]. */
data class Ago(val count: Int, val unit: AgoUnit)

/**
 * The largest unit [elapsed] has reached, rounded down ("3 days", never "2.6").
 *
 * @return null under a minute, and for a moment ahead of the phone's clock.
 */
fun agoFor(elapsed: Duration): Ago? {
    val seconds = elapsed.inWholeSeconds
    val unit = AgoUnit.entries.firstOrNull { seconds >= it.seconds } ?: return null
    return Ago((seconds / unit.seconds).toInt(), unit)
}

/** The plural text of a unit. */
private fun textFor(unit: AgoUnit): PluralStringResource = when (unit) {
    AgoUnit.YEARS -> Res.plurals.appHome__ago__years
    AgoUnit.MONTHS -> Res.plurals.appHome__ago__months
    AgoUnit.WEEKS -> Res.plurals.appHome__ago__weeks
    AgoUnit.DAYS -> Res.plurals.appHome__ago__days
    AgoUnit.HOURS -> Res.plurals.appHome__ago__hours
    AgoUnit.MINUTES -> Res.plurals.appHome__ago__minutes
}

/**
 * How long ago [timestamp] was, in the reader's language.
 *
 * @param timestamp the moment as the database sends it (ISO 8601).
 * @return the words, or null when there is no moment or it can't be read; the caller leaves it out.
 */
@Composable
fun timeAgo(timestamp: String?): String? {
    val moment = timestamp?.let { Instant.parseOrNull(it) } ?: return null
    val ago = agoFor(Clock.System.now() - moment) ?: return stringResource(Res.string.appHome__ago__now)
    return pluralStringResource(textFor(ago.unit), ago.count, ago.count)
}

/** The short text of a time, for the end of a row: "4 h", "1 w", "2 mo". */
@Composable
private fun shortWords(ago: Ago?): String = when (ago?.unit) {
    null -> stringResource(Res.string.appHome__agoShort__now)
    AgoUnit.MINUTES -> stringResource(Res.string.appHome__agoShort__minutes, ago.count)
    AgoUnit.HOURS -> stringResource(Res.string.appHome__agoShort__hours, ago.count)
    AgoUnit.DAYS -> stringResource(Res.string.appHome__agoShort__days, ago.count)
    AgoUnit.WEEKS -> stringResource(Res.string.appHome__agoShort__weeks, ago.count)
    AgoUnit.MONTHS -> pluralStringResource(Res.plurals.appHome__agoShort__months, ago.count, ago.count)
    AgoUnit.YEARS -> pluralStringResource(Res.plurals.appHome__agoShort__years, ago.count, ago.count)
}

/**
 * How long ago [timestamp] was, for the end of a row: short to the eye, whole for screen readers.
 *
 * @param spoken puts the whole time in a sentence, such as "last update 2 days ago".
 * @return null when there is no moment or it can't be read; the row then has no end.
 */
@Composable
internal fun timeAtEnd(timestamp: String?, spoken: @Composable (String) -> String = { it }): RowEnd? {
    val moment = timestamp?.let { Instant.parseOrNull(it) } ?: return null
    val whole = timeAgo(timestamp) ?: return null
    return RowEnd(shortWords(agoFor(Clock.System.now() - moment)), spoken(whole))
}
