/*
 * The top of the story page: cover, title, facts and moods on the sky band, yellow for a
 * cookbook (APPS-HUB-2; S1-E16-18c; S1-E16-26; boards B01, B26 and K05).
 * Who calls it: StoryPage, and the page of a story that can't be read in this country.
 * What it calls next: StoryCover for the cover and StoryWords for the facts.
 */
package tech.ghemotoc.ui.story

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.widthIn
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
import tech.ghemotoc.ui.components.hasHeadBeside
import tech.ghemotoc.ui.components.headTop
import tech.ghemotoc.ui.components.windowSize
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

/**
 * The band. The title stands under the cover as text, so the cover says nothing itself. On a wide
 * window the words stand beside the cover (board B01 on a tablet).
 *
 * @param beside what else has room beside the cover on a wide window: the blurb and the buttons.
 */
@Composable
internal fun StoryHero(story: StoryPageAnswer, onOpenWriter: () -> Unit, beside: @Composable () -> Unit = {}) {
    val isBeside = hasHeadBeside(windowSize())
    val edge = if (isBeside) GhemotocSpace.pageMargin else GhemotocSpace.headEdge
    Box(
        Modifier
            .fillMaxWidth()
            .background(headColour(story))
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
            .padding(start = edge, end = edge, top = headTop(), bottom = GhemotocSpace.headFoot),
        contentAlignment = Alignment.TopCenter,
    ) {
        if (isBeside) HeadBeside(story, onOpenWriter, beside) else HeadUnder(story, onOpenWriter)
    }
}

/** A phone's head: the words in the middle, under the cover. */
@Composable
private fun HeadUnder(story: StoryPageAnswer, onOpenWriter: () -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        HeadCover(story)
        HeroWords(story, onOpenWriter, TextAlign.Center, Modifier.padding(top = GhemotocSpace.large))
    }
}

/** A wide window's head: the words start beside the cover, in the page's own column. */
@Composable
private fun HeadBeside(story: StoryPageAnswer, onOpenWriter: () -> Unit, beside: @Composable () -> Unit) {
    Row(
        Modifier.widthIn(max = GhemotocSize.columnMax).fillMaxWidth(),
        horizontalArrangement = Arrangement.spacedBy(GhemotocSpace.section),
    ) {
        HeadCover(story)
        Column(Modifier.weight(1f)) {
            HeroWords(story, onOpenWriter, TextAlign.Start, Modifier)
            Column(Modifier.padding(top = GhemotocSpace.small), Arrangement.spacedBy(GhemotocSpace.large)) { beside() }
        }
    }
}

/** The cover, without words for a screen reader: the title is said beside it. */
@Composable
private fun HeadCover(story: StoryPageAnswer) =
    StoryCover(story.title, story.shownWriter, coverFor(story.coverSource), GhemotocSize.coverStory)

/** The title, the facts and the moods. @param modifier for the title, the first of them. */
@Composable
private fun HeroWords(story: StoryPageAnswer, onOpenWriter: () -> Unit, align: TextAlign, modifier: Modifier) {
    Text(
        story.title,
        modifier = modifier.semantics { heading() },
        style = GhemotocText.titleStory.inLanguage(story.languageCode),
        color = GhemotocTokens.colors.onCard,
        textAlign = align,
    )
    HeroFacts(story, onOpenWriter, align)
    if (story.moods.isNotEmpty()) HeroMoods(story, align)
}

/**
 * "Lia · 15 chapters · All ages · In 21 libraries". The writer's name is underlined and the whole line opens their
 * page, because a name alone is too low to tap (48 dp). A classic whose author has no page can't be tapped.
 */
@Composable
private fun HeroFacts(story: StoryPageAnswer, onOpenWriter: () -> Unit, align: TextAlign) {
    val rating = stringResource(ratingName(story.labels.rating)).keptTogether()
    val facts = metaLine(chapterCountLine(story), rating, libraryCountLine(story)?.keptTogether())
    val hasPage = !story.isClassic || story.writer.classicAuthor?.slug != null
    val line = buildAnnotatedString {
        if (hasPage) withStyle(WriterName) { append(story.shownWriter) } else append(story.shownWriter)
        append(FACT_DOT + facts)
    }
    val tap = if (hasPage) Modifier.clickable(role = Role.Button, onClick = onOpenWriter) else Modifier
    // Beside a cover the line starts exactly under the title.
    val room = if (align == TextAlign.Center) GhemotocSpace.small else GhemotocSpace.none
    Box(tap.heightIn(min = GhemotocSize.touch).padding(horizontal = room), contentAlignment = Alignment.Center) {
        FactsText(line, style = GhemotocText.meta, color = GhemotocTokens.colors.onCard, textAlign = align)
    }
}

/** How the writer's name stands out in the line. */
private val WriterName = SpanStyle(fontWeight = FontWeight.SemiBold, textDecoration = TextDecoration.Underline)

/** "Dark · Tense", the moods the writer picked, under the facts. */
@Composable
private fun HeroMoods(story: StoryPageAnswer, align: TextAlign) = FactsText(
    metaLine(*moodNames(story).toTypedArray()),
    style = GhemotocText.buttonSmall,
    color = GhemotocTokens.colors.onCard,
    textAlign = align,
)
