/*
 * The top of the story page: cover, title, facts and moods on the sky band (APPS-HUB-2; boards B01
 * and B26).
 * Who calls it: StoryPage.
 * What it calls next: StoryCover for the cover and StoryWords for the facts.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryMoodAnswer
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coverFor
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The cover's width on the story page. */
internal val STORY_COVER_WIDTH = 184.dp

/** The band. The title stands under the cover as text, so the cover says nothing itself. */
@Composable
internal fun StoryHero(story: StoryPageAnswer, onOpenWriter: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier
            .fillMaxWidth()
            .background(colors.cardSky)
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = 24.dp, end = 24.dp, bottom = 20.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        StoryCover(story.title, story.shownWriter, coverFor(story.coverSource), STORY_COVER_WIDTH)
        Text(
            story.title,
            modifier = Modifier.padding(top = 8.dp).semantics { heading() },
            style = MaterialTheme.typography.headlineMedium.inLanguage(story.languageCode),
            color = colors.onCard,
            textAlign = TextAlign.Center,
        )
        if (!story.isClassic) WriterLink(story.shownWriter, onOpenWriter)
        val rating = stringResource(ratingName(story.labels.rating))
        Text(
            metaLine(story.shownWriter.takeIf { story.isClassic }, chapterCountLine(story), rating),
            style = MaterialTheme.typography.bodySmall,
            color = colors.onCard,
            textAlign = TextAlign.Center,
        )
        if (story.moods.isNotEmpty()) MoodRow(story.moods, colors.onCard)
    }
}

/** The writer's name on a line of its own: 48 dp to tap, which a word inside the facts can't have. */
@Composable
private fun WriterLink(name: String, onOpen: () -> Unit) {
    TextButton(onClick = onOpen, modifier = Modifier.heightIn(min = 48.dp)) {
        Text(
            name,
            style = MaterialTheme.typography.bodyMedium.copy(textDecoration = TextDecoration.Underline),
            color = GhemotocTokens.colors.onCard,
            textAlign = TextAlign.Center,
        )
    }
}

/** Each mood's line icon with its word; they wrap onto a second line at large text. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun MoodRow(moods: List<StoryMoodAnswer>, colour: Color) {
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(16.dp, Alignment.CenterHorizontally),
        verticalArrangement = Arrangement.spacedBy(4.dp),
    ) {
        moods.forEach { mood ->
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                moodIcon(mood.slug)?.let { Icon(it, contentDescription = null, Modifier.size(20.dp), tint = colour) }
                Text(mood.nameIn(interfaceLanguage()), style = MaterialTheme.typography.bodySmall, color = colour)
            }
        }
    }
}
