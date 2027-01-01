/*
 * One story as a row, or anything else with a name and a line of facts (APPS-HUB-1; made of the
 * shared ListRow since S1-E16-17a).
 * Who calls it: Home, Search, Browse, Library, Write, Profile and the writer pages.
 * What it calls next: ListRow, and whatever the screen passes as onOpen.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.intl.LocaleList
import androidx.compose.ui.text.style.TextDirection
import tech.ghemotoc.core.rules.isRightToLeft
import tech.ghemotoc.core.rules.keptApart
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.ListRow
import tech.ghemotoc.ui.components.RowEnd
import tech.ghemotoc.ui.components.RowTo
import tech.ghemotoc.ui.components.titleLook
import tech.ghemotoc.ui.navigation.AppRoute
import tech.ghemotoc.ui.theme.GhemotocText

/**
 * Text in the story's own language, so screen readers pronounce it right (WCAG 2.2, 3.1.2) and
 * Arabic, Hebrew, Persian and Urdu run from right to left (S1-E16-62).
 */
fun TextStyle.inLanguage(languageCode: String?): TextStyle {
    if (languageCode.isNullOrBlank()) return this
    return copy(
        localeList = LocaleList(languageCode),
        textDirection = if (isRightToLeft(languageCode)) TextDirection.Rtl else textDirection,
    )
}

/** Facts joined by middots, without the missing ones. A name in Arabic or Hebrew keeps the order of the others. */
fun metaLine(vararg facts: String?): String =
    facts.filterNot { it.isNullOrBlank() }.joinToString(FACT_DOT) { keptApart(it.orEmpty()) }

/** Words that stay on one line together, such as "All ages": the spaces between them don't break. */
fun String.keptTogether(): String = replace(' ', NO_BREAK_SPACE)

internal const val NO_BREAK_SPACE = '\u00A0'

/** How long the last two words may be together: a longer pair could need a line of its own and break inside a word. */
private const val LONGEST_PAIR = 10

/**
 * A title whose last line doesn't hold one short word alone: "The Salt / Mine Choir", not "The Salt Mine /
 * Choir". The iPhone ignores Compose's LineBreak, so the space itself says it on both systems.
 * A title of two words stays as it is, because nothing would be left for the first line.
 *
 * @param longestPair how long the two words may be together; body text has room for more than a title.
 */
fun String.withoutLastWordAlone(longestPair: Int = LONGEST_PAIR): String {
    val words = trim().split(' ')
    val pair = words.takeLast(2).joinToString(" ")
    if (words.size <= 2 || pair.length > longestPair) return this
    return (words.dropLast(2) + pair.keptTogether()).joinToString(" ")
}

/**
 * A row that opens a story; the whole row is one button.
 *
 * @param story the story.
 * @param meta the line of facts under the title.
 * @param onOpen opens the story page.
 * @param end the one fact at the row's end, such as when it changed, or null.
 */
@Composable
fun StoryRow(story: StoryCardAnswer, meta: String, onOpen: () -> Unit, modifier: Modifier = Modifier, end: RowEnd? = null) =
    RowTo(AppRoute.Story(story.slug)) { TitleRow(story.title, meta, onOpen, modifier, story.languageCode, end) }

/**
 * The same row for anything with a name.
 *
 * @param languageCode the language [title] is in, or null for the app's own.
 * @param after stands at the very end, such as the row's menu.
 */
@Composable
fun TitleRow(
    title: String,
    meta: String,
    onOpen: () -> Unit,
    modifier: Modifier = Modifier,
    languageCode: String? = null,
    end: RowEnd? = null,
    after: @Composable () -> Unit = {},
) = ListRow(title, meta, titleLook(GhemotocText.titleRow.inLanguage(languageCode)), onOpen, modifier, end, after = after)
