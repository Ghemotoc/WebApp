/*
 * Words that aren't text yet: a line of the app's texts with what goes into its gaps (S1-E16-23).
 * Who calls it: noteText() makes them, so the rules for a notification can be tested without a
 * screen; NotificationsPage reads them.
 * What it calls next: the app's texts.
 */
package tech.ghemotoc.ui.inbox

import androidx.compose.runtime.Composable
import kotlin.time.Instant
import org.jetbrains.compose.resources.PluralStringResource
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.pluralStringResource
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.data.clockTime

/** A line in the reader's language, once [read] on a screen. */
sealed interface Words {
    /** Something people wrote, such as a title or a name. */
    data class Plain(val text: String) : Words

    /** A line of the app's texts. @property gaps what fills %1, %2 and so on. */
    data class Line(val text: StringResource, val gaps: List<Words> = emptyList()) : Words

    /** A line that depends on a number. @property gaps what fills %1, %2 and so on. */
    data class Counted(val text: PluralStringResource, val count: Int, val gaps: List<Words>) : Words

    /** One after the other, with [between] in the middle. */
    data class Joined(val parts: List<Words>, val between: String) : Words

    /** The same line as a title: a capital first, and without the colon a "who" ends with. */
    data class AsTitle(val words: Words) : Words

    /** A time on this phone's clock, such as "18:30". */
    data class ClockTime(val moment: Instant) : Words
}

/** The line [text] with [gaps] filled in. */
internal fun words(text: StringResource, vararg gaps: Words): Words = Words.Line(text, gaps.toList())

/** What someone wrote, or nothing. */
internal fun plain(text: String?): Words = Words.Plain(text.orEmpty())

/** The words themselves. */
@Composable
fun Words.read(): String = when (this) {
    is Words.Plain -> text
    is Words.Line -> stringResource(text, *gaps.map { it.read() }.toTypedArray())
    is Words.Counted -> pluralStringResource(text, count, *gaps.map { it.read() }.toTypedArray())
    is Words.Joined -> parts.map { it.read() }.joinToString(between)
    is Words.AsTitle -> titleCase(words.read())
    is Words.ClockTime -> clockTime(moment)
}

/** "Moderation team" from "Moderation team:", "Changed the rating" from "changed the rating". */
fun titleCase(line: String): String = line.removeSuffix(":").replaceFirstChar { it.titlecase() }
