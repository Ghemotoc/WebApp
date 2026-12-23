/*
 * The top of the story page: cover, title, facts and moods on the sky band, yellow for a
 * cookbook (APPS-HUB-2; S1-E16-18c; S1-E16-26; boards B01, B26 and K05).
 * Who calls it: StoryPage, and the page of a story that can't be read in this country.
 * What it calls next: StoryCover for the cover and StoryWords for the facts.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withStyle
import org.jetbrains.compose.resources.stringResource
import tech.ghemotoc.core.api.StoryPageAnswer
import tech.ghemotoc.ui.components.FACT_DOT
import tech.ghemotoc.ui.components.FactsText
import tech.ghemotoc.ui.covers.StoryCover
import tech.ghemotoc.ui.covers.coverFor
import tech.ghemotoc.ui.stories.inLanguage
import tech.ghemotoc.ui.stories.keptTogether
import tech.ghemotoc.ui.stories.metaLine
import tech.ghemotoc.ui.theme.GhemotocSize
import tech.ghemotoc.ui.theme.GhemotocSpace
import tech.ghemotoc.ui.theme.GhemotocText
import tech.ghemotoc.ui.theme.GhemotocTokens

/** The color behind the cover: yellow says cookbook, as on the board. */
@Composable
internal fun headColour(story: StoryPageAnswer?): Color {
    val colors = GhemotocTokens.colors
    return if (story?.cookbook == null) colors.cardSky else colors.cardYellow
}

/** The band. The title stands under the cover as text, so the cover says nothing itself. */
@Composable
internal fun StoryHero(story: StoryPageAnswer, onOpenWriter: () -> Unit) {
    val colors = GhemotocTokens.colors
    Column(
        Modifier
            .fillMaxWidth()
            .background(headColour(story))
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = GhemotocSpace.headEdge, end = GhemotocSpace.headEdge, bottom = GhemotocSpace.headFoot),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        StoryCover(story.title, story.shownWriter, coverFor(story.coverSource), GhemotocSize.coverStory)
        Text(
            story.title,
            modifier = Modifier.padding(top = GhemotocSpace.large).semantics { heading() },
            style = GhemotocText.titleStory.inLanguage(story.languageCode),
            color = colors.onCard,
            textAlign = TextAlign.Center,
        )
        HeroFacts(story, onOpenWriter)
        if (story.moods.isNotEmpty()) HeroMoods(story)
    }
}

/**
 * "Lia · 15 chapters · All ages". The writer's name is underlined and the whole line opens their
 * page, because a name alone is too low to tap (48 dp). A classic's author has no page here.
 */
@Composable
private fun HeroFacts(story: StoryPageAnswer, onOpenWriter: () -> Unit) {
    val facts = metaLine(chapterCountLine(story), stringResource(ratingName(story.labels.rating)).keptTogether())
    val line = buildAnnotatedString {
        if (story.isClassic) append(story.shownWriter) else withStyle(WriterName) { append(story.shownWriter) }
        append(FACT_DOT + facts)
    }
    val tap = if (story.isClassic) Modifier else Modifier.clickable(role = Role.Button, onClick = onOpenWriter)
    Box(tap.heightIn(min = GhemotocSize.touch).padding(horizontal = GhemotocSpace.small), contentAlignment = Alignment.Center) {
        FactsText(
            line,
            style = GhemotocText.meta,
            color = GhemotocTokens.colors.onCard,
            textAlign = TextAlign.Center,
        )
    }
}

/** How the writer's name stands out in the line. */
private val WriterName = SpanStyle(fontWeight = FontWeight.SemiBold, textDecoration = TextDecoration.Underline)

/** "Dark · Tense", the moods the writer picked, under the facts. */
@Composable
private fun HeroMoods(story: StoryPageAnswer) = FactsText(
    metaLine(*moodNames(story).toTypedArray()),
    style = GhemotocText.buttonSmall,
    color = GhemotocTokens.colors.onCard,
    textAlign = TextAlign.Center,
)
