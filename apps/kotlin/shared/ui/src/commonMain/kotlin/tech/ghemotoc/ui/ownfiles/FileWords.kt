/*
 * The words the app prints in a file, read while the file is being made (S1-E16-41).
 *
 * A file is made away from the screen, so its texts can't come from stringResource().
 * Who calls it: every file maker in ui/ownfiles.
 * What it calls next: the app texts, in the language the screen shows.
 */
package tech.ghemotoc.ui.ownfiles

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import kotlin.time.Instant
import org.jetbrains.compose.resources.ExperimentalResourceApi
import org.jetbrains.compose.resources.ResourceEnvironment
import org.jetbrains.compose.resources.StringResource
import org.jetbrains.compose.resources.getString
import org.jetbrains.compose.resources.rememberResourceEnvironment
import tech.ghemotoc.core.rules.groupedNumber
import tech.ghemotoc.data.dayOf
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.allStringResources
import tech.ghemotoc.ui.resources.appProfile__longDate
import tech.ghemotoc.ui.signin.monthNames
import tech.ghemotoc.ui.story.interfaceLanguage

/** The app texts for a file. @property language the interface language. */
class FileWords(val language: String, private val environment: ResourceEnvironment) {
    /** A text with its blanks filled in; without [values] the blanks stay, for filledWith(). */
    suspend fun text(text: StringResource, vararg values: Any): String =
        if (values.isEmpty()) getString(environment, text) else getString(environment, text, *values)

    /**
     * A text found by its key, for the many words named after a value in the database, such as
     * "atlas__characters__role__" and "minor".
     *
     * @return "" for a value this version of the app doesn't know.
     */
    @OptIn(ExperimentalResourceApi::class)
    suspend fun named(start: String, value: String): String =
        Res.allStringResources[start + value]?.let { text(it) }.orEmpty()

    /** "17 October 2026" for a moment as the database writes it; "" when it isn't one. */
    suspend fun date(moment: String): String {
        val day = dayOf(Instant.parseOrNull(moment) ?: return "")
        return text(Res.string.appProfile__longDate, day.day.toString(), text(monthNames[day.month - 1]), day.year.toString())
    }

    /** "60,000", as the language writes it. */
    fun number(count: Int): String = groupedNumber(count, language)
}

/** The words for the files a screen makes. */
@OptIn(ExperimentalResourceApi::class)
@Composable
fun rememberFileWords(): FileWords {
    val environment = rememberResourceEnvironment()
    val language = interfaceLanguage()
    return remember(environment, language) { FileWords(language, environment) }
}
