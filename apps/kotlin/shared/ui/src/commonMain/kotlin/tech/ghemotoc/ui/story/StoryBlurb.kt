/*
 * The writer's blurb on the story page, with the way to the Details window (S1-E16-18c; board B01).
 * Who calls it: StoryPage.
 * What it calls next: StoryActions.openDetails.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Constraints
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.components.hasLargeText
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__details
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How much of a long blurb the page shows at normal text size; Details has all of it. */
private const val BLURB_LINES = 3

/**
 * The blurb and "Details"; all of it is one button.
 *
 * The link follows the last word when both fit in three lines. After a longer blurb, which ends in
 * "…", it has its own line. The "…" never stands inside a word. At large text three lines hold only a
 * few words, so the page then shows the whole blurb (Sasha, 1 Jan 2027).
 *
 * @param isOnBand true on the colored band beside a cover, where the words take the band's own color.
 */
@Composable
internal fun StoryBlurb(story: StoryPageAnswer, onOpenDetails: () -> Unit, isOnBand: Boolean = false) {
    val details = stringResource(Res.string.appStory__details)
    val style = GhemotocText.body.inLanguage(story.languageCode)
    val colors = GhemotocTokens.colors
    val words = if (isOnBand) colors.onCard else colors.body
    // The link's own color is too faint on the band, so there it is underlined, as the writer's name is.
    val link = if (isOnBand) {
        SpanStyle(colors.onCard, fontWeight = FontWeight.SemiBold, textDecoration = TextDecoration.Underline)
    } else {
        SpanStyle(colors.link, fontWeight = FontWeight.SemiBold)
    }
    val together = withDetails(story.blurb.trim(), details, link)
    val measurer = rememberTextMeasurer()
    BoxWithConstraints(
        Modifier
            .fillMaxWidth()
            // One line is lower than a finger. Compose still takes a tap just above or under it.
            .clickable(role = Role.Button, onClick = onOpenDetails),
        contentAlignment = Alignment.CenterStart,
    ) {
        val room = Constraints(maxWidth = constraints.maxWidth)
        val fits = hasLargeText() || measurer.measure(together, style, constraints = room).lineCount <= BLURB_LINES
        if (fits) {
            Text(together, Modifier.fillMaxWidth(), style = style, color = words)
        } else {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                val shown = cutAfterWord(story.blurb.trim()) { measurer.measure(it, style, constraints = room).lineCount <= BLURB_LINES }
                // The limit cuts only a text without spaces.
                Text(shown, Modifier.fillMaxWidth(), style = style, color = words, maxLines = BLURB_LINES, overflow = TextOverflow.Ellipsis)
                Text(withDetails("", details, link), style = GhemotocText.buttonSmall)
            }
        }
    }
}

/** The blurb, a space and the link; the link alone for a story without a blurb. */
private fun withDetails(blurb: String, details: String, link: SpanStyle): AnnotatedString = buildAnnotatedString {
    if (blurb.isNotEmpty()) append("$blurb ")
    withStyle(link) { append(details) }
}

/**
 * The longest beginning of [text] that fits, ended after a whole word with "…".
 *
 * @param fits says whether some words have room; it is asked a few times only, not once a word.
 * @return [text] itself when all of it fits, or when it has no space to end at, as in Chinese or Japanese.
 */
fun cutAfterWord(text: String, fits: (String) -> Boolean): String {
    if (fits(text)) return text
    // Step 1: every place where a word ends.
    val ends = text.indices.filter { it > 0 && text[it].isWhitespace() && !text[it - 1].isWhitespace() }
    // Step 2: halve the choice until the last end that fits is found.
    var found = -1
    var high = ends.lastIndex
    while (found < high) {
        val middle = (found + high + 1) / 2
        if (fits(beginning(text, ends[middle]))) found = middle else high = middle - 1
    }
    return if (found < 0) text else beginning(text, ends[found])
}

/** The text up to [end] with "…", without a comma or a full stop before it. */
private fun beginning(text: String, end: Int): String = text.substring(0, end).trimEnd(',', ';', ':', '.', '-', '–', '—', ' ') + "…"
