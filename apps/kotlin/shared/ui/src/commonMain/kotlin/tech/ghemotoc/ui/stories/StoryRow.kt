/*
 * One story as a row: title, a line of facts and an arrow (APPS-HUB-1; the canvas's .row).
 * Who calls it: Home's New chapters list, Search and Browse, and later the writer pages.
 * What it calls next: whatever the screen passes as onOpen.
 */
package tech.ghemotoc.ui.stories

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.intl.LocaleList
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import tech.ghemotoc.ui.theme.GhemotocTokens

/** Text in the story's own language, so screen readers pronounce it right (WCAG 2.2, 3.1.2). */
fun TextStyle.inLanguage(languageCode: String?): TextStyle =
    if (languageCode.isNullOrBlank()) this else copy(localeList = LocaleList(languageCode))

/** Facts joined by middots, without the missing ones. */
fun metaLine(vararg facts: String?): String = facts.filterNot { it.isNullOrBlank() }.joinToString(" · ")

/**
 * A row that opens a story; the whole row is one button.
 *
 * @param story the story.
 * @param meta the line of facts under the title.
 * @param onOpen opens the story page.
 */
@Composable
fun StoryRow(story: StoryCardAnswer, meta: String, onOpen: () -> Unit, modifier: Modifier = Modifier) =
    TitleRow(story.title, meta, onOpen, modifier, story.languageCode)

/**
 * The same row for anything with a name, such as a writer.
 *
 * @param languageCode the language [title] is in, or null for the app's own.
 */
@Composable
fun TitleRow(
    title: String,
    meta: String,
    onOpen: () -> Unit,
    modifier: Modifier = Modifier,
    languageCode: String? = null,
) {
    val colors = GhemotocTokens.colors
    Column(modifier.fillMaxWidth().clickable(role = Role.Button, onClick = onOpen)) {
        Row(
            Modifier.fillMaxWidth().heightIn(min = 72.dp).padding(vertical = 12.dp),
            horizontalArrangement = Arrangement.spacedBy(16.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Column(Modifier.weight(1f)) {
                Text(
                    title,
                    style = MaterialTheme.typography.titleMedium.inLanguage(languageCode),
                    color = colors.heading,
                )
                Text(meta, style = MaterialTheme.typography.bodySmall, color = colors.meta)
            }
            ForwardArrow()
        }
        HorizontalDivider(color = colors.border)
    }
}

/** The arrow head at the end of a row, pointing the way reading goes; decoration, so screen readers skip it. */
@Composable
internal fun ForwardArrow() {
    val ink = GhemotocTokens.colors.meta
    Canvas(Modifier.size(24.dp)) {
        // The canvas's chevron on its 24 grid, turned round in a right-to-left language.
        fun across(x: Float) = (if (layoutDirection == LayoutDirection.Rtl) 24f - x else x).dp.toPx()
        val tip = Offset(across(15f), 12.dp.toPx())
        val line = 1.75.dp.toPx()
        drawLine(ink, Offset(across(9f), 6.dp.toPx()), tip, line, StrokeCap.Round)
        drawLine(ink, Offset(across(9f), 18.dp.toPx()), tip, line, StrokeCap.Round)
    }
}
