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
import androidx.compose.foundation.layout.heightIn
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
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Constraints
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.resources.Res
import tech.ghemotoc.ui.resources.appStory__details
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** How much of a long blurb the page shows; Details has all of it. */
private const val BLURB_LINES = 3

/**
 * The blurb and "Details"; all of it is one button.
 *
 * The link follows the last word when both fit in three lines. After a longer blurb, which ends in
 * "…", it has its own line.
 */
@Composable
internal fun StoryBlurb(story: StoryPageAnswer, onOpenDetails: () -> Unit) {
    val details = stringResource(Res.string.appStory__details)
    val style = GhemotocText.body.inLanguage(story.languageCode)
    val together = withDetails(story.blurb.trim(), details)
    val measurer = rememberTextMeasurer()
    BoxWithConstraints(
        Modifier
            .fillMaxWidth()
            .clickable(role = Role.Button, onClick = onOpenDetails)
            .heightIn(min = GhemotocSize.touch),
        contentAlignment = Alignment.CenterStart,
    ) {
        val room = Constraints(maxWidth = constraints.maxWidth)
        val fits = measurer.measure(together, style, constraints = room).lineCount <= BLURB_LINES
        if (fits) {
            Text(together, style = style, color = GhemotocTokens.colors.body)
        } else {
            Column(verticalArrangement = Arrangement.spacedBy(GhemotocSpace.tiny)) {
                Text(
                    story.blurb.trim(),
                    style = style,
                    color = GhemotocTokens.colors.body,
                    maxLines = BLURB_LINES,
                    overflow = TextOverflow.Ellipsis,
                )
                Text(details, style = GhemotocText.buttonSmall, color = GhemotocTokens.colors.link)
            }
        }
    }
}

/** The blurb, a space and the link; the link alone for a story without a blurb. */
@Composable
private fun withDetails(blurb: String, details: String): AnnotatedString {
    val link = SpanStyle(color = GhemotocTokens.colors.link, fontWeight = FontWeight.SemiBold)
    return buildAnnotatedString {
        if (blurb.isNotEmpty()) append("$blurb ")
        withStyle(link) { append(details) }
    }
}
